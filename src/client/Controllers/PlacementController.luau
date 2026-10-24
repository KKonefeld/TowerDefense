--[[
	PlacementController.luau — ghost placement for Phase 4 client.
	A ghost Part follows the mouse (mouse.Hit) and snaps onto build nodes
	from MapsConfig. Validity is a client-side UX hint only: node free
	(from UnitPlaced/UnitSold broadcasts + boot snapshot), phase ==
	Building (PhaseChanged) and manpower >= unit.cost (EconomyChanged).
	The server re-validates every PlaceUnit request — this controller never
	treats its own hint as authority.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Engine = Shared:WaitForChild("engine")
local ConfigFolder = Engine:WaitForChild("config")

local MapsConfig = require(ConfigFolder:WaitForChild("MapsConfig"))
local UnitsConfig = require(ConfigFolder:WaitForChild("UnitsConfig"))
local SkinsConfig = require(ConfigFolder:WaitForChild("SkinsConfig"))

local RemoteClient = require(script.Parent.Parent.RemoteClient)
local Style = require(script.Parent.Parent.UI.Style)

local PlacementController = {}

local map = nil
local selectedUnitId: string? = nil
local phase = "Lobby"
local manpower = 0
local occupiedNodes: { [string]: boolean } = {}
local ghost: Part? = nil
local mouse = nil

local function nodeAt(hitPosition: Vector3)
	if map == nil then
		return nil
	end
	for _, node in ipairs(map.buildNodes) do
		local size = node.size or { x = 4, y = 1, z = 4 }
		if math.abs(hitPosition.X - node.position.x) <= size.x / 2
			and math.abs(hitPosition.Z - node.position.z) <= size.z / 2
		then
			return node
		end
	end
	return nil
end

local function isNodeValid(node)
	if node == nil or selectedUnitId == nil then
		return false
	end
	local unit = UnitsConfig.Units[selectedUnitId]
	if unit == nil or occupiedNodes[node.id] then
		return false
	end
	return manpower >= unit.cost
end

local function updateGhost()
	if ghost == nil or mouse == nil then
		return
	end
	local unitId = selectedUnitId
	local unit = unitId ~= nil and UnitsConfig.Units[unitId] or nil
	if unit == nil or phase ~= "Building" then
		ghost.Transparency = 1
		return
	end

	local skin = SkinsConfig.Skins[unitId]
	local size = skin and skin.size or unit.size
	ghost.Size = Vector3.new(size.x, size.y, size.z)

	local hitPosition = mouse.Hit.Position
	local node = nodeAt(hitPosition)
	if node ~= nil then
		ghost.Position = Vector3.new(node.position.x, node.position.y + size.y / 2, node.position.z)
		if isNodeValid(node) then
			ghost.Color = Style.Colors.Valid
		else
			ghost.Color = Style.Colors.Invalid
		end
		ghost.Transparency = 0.45
	else
		ghost.Position = Vector3.new(hitPosition.X, hitPosition.Y + size.y / 2, hitPosition.Z)
		ghost.Color = Style.Colors.Invalid
		ghost.Transparency = 0.65
	end
end

local function handleInputBegan(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end
	if mouse == nil or selectedUnitId == nil or phase ~= "Building" then
		return
	end
	local node = nodeAt(mouse.Hit.Position)
	if node == nil or not isNodeValid(node) then
		return
	end
	RemoteClient.PlaceUnit(selectedUnitId, node.id)
end

function PlacementController.start(snapshot)
	map = MapsConfig.Maps[MapsConfig.defaultMapId]
	mouse = Players.LocalPlayer:GetMouse()

	if snapshot ~= nil then
		phase = snapshot.phase or phase
		manpower = snapshot.manpower or manpower
		for _, unit in ipairs(snapshot.units or {}) do
			if unit.nodeId ~= nil then
				occupiedNodes[unit.nodeId] = true
			end
		end
	end

	ghost = Instance.new("Part")
	ghost.Name = "PlacementGhost"
	ghost.Anchored = true
	ghost.CanCollide = false
	ghost.CanQuery = false
	ghost.CanTouch = false
	ghost.CastShadow = false
	ghost.Material = Enum.Material.SmoothPlastic
	ghost.Transparency = 1
	ghost.Parent = Workspace

	mouse.Move:Connect(updateGhost)
	UserInputService.InputBegan:Connect(handleInputBegan)

	RemoteClient.onPhaseChanged(function(payload)
		phase = payload.phase or phase
		if phase == "Lobby" then
			-- Restart resync: rebuild local mirrors from the authoritative
			-- snapshot (the server already broadcast UnitSold per removed
			-- unit and EconomyChanged per player).
			occupiedNodes = {}
			local state = RemoteClient.GetGameState()
			if state ~= nil then
				manpower = state.manpower or manpower
				for _, unit in ipairs(state.units or {}) do
					if unit.nodeId ~= nil then
						occupiedNodes[unit.nodeId] = true
					end
				end
			end
		end
		if phase ~= "Building" then
			PlacementController.clearSelection()
		end
		updateGhost()
	end)
	RemoteClient.onEconomyChanged(function(payload)
		manpower = payload.manpower or manpower
		updateGhost()
	end)
	RemoteClient.onUnitPlaced(function(payload)
		if payload.nodeId ~= nil then
			occupiedNodes[payload.nodeId] = true
			updateGhost()
		end
	end)
	RemoteClient.onUnitSold(function(payload)
		if payload.nodeId ~= nil then
			occupiedNodes[payload.nodeId] = nil
			updateGhost()
		end
	end)

	updateGhost()
end

function PlacementController.selectUnit(unitId: string?)
	selectedUnitId = unitId
	updateGhost()
end

function PlacementController.clearSelection()
	selectedUnitId = nil
	updateGhost()
end

return PlacementController
