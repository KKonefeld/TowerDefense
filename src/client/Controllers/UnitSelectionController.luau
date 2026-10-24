--[[
	UnitSelectionController.luau — Phase 4 client selection for placed units.
	Clicking a placed unit part selects it (resolved by the server-issued
	unitInstanceId attribute when present, otherwise by proximity to the
	occupied build node) and the selected unit's info is pushed to UnitPanel
	through the onSelection callback. Deselects on every phase change.
	Upgrade/Sell requests go through RemoteClient only.
]]

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Engine = Shared:WaitForChild("engine")
local ConfigFolder = Engine:WaitForChild("config")

local MapsConfig = require(ConfigFolder:WaitForChild("MapsConfig"))

local RemoteClient = require(script.Parent.Parent.RemoteClient)

local UnitSelectionController = {}

local units: { [string]: { id: string, unitId: string, nodeId: string, level: number } } = {}
local nodeById = {}
local selectedId: string? = nil
local onSelection: (({ id: string, unitId: string, nodeId: string, level: number }?) -> ())? = nil

local PROXIMITY_THRESHOLD = 6 -- build nodes are >= ~12 studs apart

local function unitFromPart(part: BasePart): string?
	-- Preferred: server-issued instance id attribute (the contract id is a
	-- server-generated GUID string broadcast with UnitPlaced).
	local attributeId = part:GetAttribute("unitInstanceId")
	if attributeId ~= nil and units[attributeId] ~= nil then
		return attributeId
	end
	-- Fallback: nearest occupied build node (works with any unit part naming).
	local bestId = nil
	local bestDistance = PROXIMITY_THRESHOLD
	for id, unit in pairs(units) do
		local node = nodeById[unit.nodeId]
		if node ~= nil then
			local dx = part.Position.X - node.position.x
			local dz = part.Position.Z - node.position.z
			local distance = math.sqrt(dx * dx + dz * dz)
			if distance < bestDistance then
				bestDistance = distance
				bestId = id
			end
		end
	end
	return bestId
end

local function handleInputBegan(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local ray = camera:ViewportPointToRay(input.Position.X, input.Position.Y)
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000)
	local id = nil
	if result ~= nil then
		id = unitFromPart(result.Instance)
	end
	UnitSelectionController.select(id)
end

local function refreshSelection()
	if onSelection == nil then
		return
	end
	if selectedId == nil or units[selectedId] == nil then
		onSelection(nil)
		return
	end
	local unit = units[selectedId]
	onSelection({
		id = unit.id,
		unitId = unit.unitId,
		nodeId = unit.nodeId,
		level = unit.level,
	})
end

function UnitSelectionController.select(id: string?)
	if id ~= nil and units[id] == nil then
		id = nil
	end
	selectedId = id
	refreshSelection()
end

function UnitSelectionController.clearSelection()
	UnitSelectionController.select(nil)
end

function UnitSelectionController.setOnSelection(listener)
	onSelection = listener
end

function UnitSelectionController.start(snapshot)
	local map = MapsConfig.Maps[MapsConfig.defaultMapId]
	if map ~= nil then
		for _, node in ipairs(map.buildNodes) do
			nodeById[node.id] = node
		end
	end

	if snapshot ~= nil then
		for _, unit in ipairs(snapshot.units or {}) do
			units[unit.id] = {
				id = unit.id,
				unitId = unit.unitId,
				nodeId = unit.nodeId,
				level = unit.level or 1,
			}
		end
	end

	UserInputService.InputBegan:Connect(handleInputBegan)

	RemoteClient.onUnitPlaced(function(payload)
		units[payload.unitInstanceId] = {
			id = payload.unitInstanceId,
			unitId = payload.unitId,
			nodeId = payload.nodeId,
			level = payload.level or 1,
		}
	end)
	RemoteClient.onUnitUpgraded(function(payload)
		local unit = units[payload.unitInstanceId]
		if unit ~= nil and payload.level ~= nil then
			unit.level = payload.level
			if selectedId == unit.id then
				refreshSelection()
			end
		end
	end)
	RemoteClient.onUnitSold(function(payload)
		units[payload.unitInstanceId] = nil
		if selectedId == payload.unitInstanceId then
			UnitSelectionController.clearSelection()
		end
	end)
	-- Deselect on any phase change (contract AC). On Lobby (restart) also
	-- rebuild the units mirror from the authoritative snapshot, because
	-- GetGameState is the single source of truth after a full reset.
	RemoteClient.onPhaseChanged(function(payload)
		if payload.phase == "Lobby" then
			units = {}
			local state = RemoteClient.GetGameState()
			if state ~= nil then
				for _, unit in ipairs(state.units or {}) do
					units[unit.id] = {
						id = unit.id,
						unitId = unit.unitId,
						nodeId = unit.nodeId,
						level = unit.level or 1,
					}
				end
			end
		end
		UnitSelectionController.clearSelection()
	end)
end

return UnitSelectionController
