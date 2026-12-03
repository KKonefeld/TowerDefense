--[[
	PlacementController.luau — freeform unit placement with 3D ghost rig & range ring.
	Raycasts specifically against WalkablePlacement ground surfaces (Floor,
	terraces, hills, stone overlooks), validates live via shared pure
	PlacementValidator (map bounds, road clearance, water zones, unit spacing),
	renders a translucent 3D rig ghost + RangeRingVFX, and sends freeform
	{ x, y, z } positions to RemoteClient.PlaceUnit.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Engine = Shared:WaitForChild("engine")
local ConfigFolder = Engine:WaitForChild("config")

local MapsConfig = require(ConfigFolder:WaitForChild("MapsConfig"))
local UnitsConfig = require(ConfigFolder:WaitForChild("UnitsConfig"))
local SkinsConfig = require(ConfigFolder:WaitForChild("SkinsConfig"))
local BalanceConfig = require(ConfigFolder:WaitForChild("BalanceConfig"))
local PlacementValidator = require(Engine:WaitForChild("PlacementValidator"))

local RemoteClient = require(script.Parent.Parent.RemoteClient)
local Style = require(script.Parent.Parent.UI.Style)

local PlacementController = {}

local RANGE_RING_TEX = "rbxassetid://139909679557739"
local ACTIVE_PHASES = { Building = true, Defending = true, Intermission = true }

local map = nil
local selectedUnitId: string? = nil
local phase = "Lobby"
local manpower = 0
local placedUnitsById: { [string]: { x: number, y: number, z: number } } = {}
local myUnits: { [string]: boolean } = {}
local myUnitCount = 0
local myUserId: string? = nil

local ghostContainer: Instance? = nil
local ghostHighlight: Highlight? = nil
local ghostUnitId: string? = nil
local rangePart: Part? = nil
local rangeDecal: Decal? = nil
local lastAimPos: Vector3? = nil
local lastAimValid = false

local selectionClearedListener: (() -> ())? = nil

local function buildPlacedList()
	local list = {}
	for _, pos in pairs(placedUnitsById) do
		table.insert(list, pos)
	end
	return list
end

local function raycastWalkableGround(screenX: number, screenY: number): Vector3?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local mapFolder = Workspace:FindFirstChild("Map")
	if mapFolder == nil then
		return nil
	end
	local candidates = {}
	for _, tagged in ipairs(CollectionService:GetTagged("WalkablePlacement")) do
		if tagged:IsDescendantOf(mapFolder) then
			table.insert(candidates, tagged)
		end
	end
	if #candidates == 0 then
		local floor = mapFolder:FindFirstChild("Floor")
		if floor ~= nil then
			table.insert(candidates, floor)
		end
	end
	if #candidates == 0 then
		return nil
	end
	if Workspace:FindFirstChildOfClass("Terrain") then
		table.insert(candidates, Workspace.Terrain)
	end

	local ray = camera:ViewportPointToRay(screenX, screenY)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = candidates
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 1200, params)
	if result ~= nil then
		if result.Instance ~= Workspace.Terrain or (result.Position.Y <= 6.0 and result.Normal.Y >= 0.80) then
			return result.Position
		end
	end
	return nil
end

local function checkValidity(pos: Vector3, unit): boolean
	if unit == nil or ACTIVE_PHASES[phase] == nil then
		return false
	end
	if BalanceConfig.maxUnitsPerPlayer ~= nil and myUnitCount >= BalanceConfig.maxUnitsPerPlayer then
		return false
	end
	if manpower < unit.cost then
		return false
	end
	if map == nil then
		return false
	end
	local check = PlacementValidator.validatePosition(
		{ x = pos.X, y = pos.Y, z = pos.Z },
		map,
		buildPlacedList(),
		BalanceConfig
	)
	return check.ok
end

local function destroyGhost()
	if ghostContainer ~= nil then
		ghostContainer:Destroy()
		ghostContainer = nil
	end
	ghostHighlight = nil
	ghostUnitId = nil
end

local function ensureGhost(unitId: string)
	if ghostContainer ~= nil and ghostUnitId == unitId then
		return
	end
	destroyGhost()
	ghostUnitId = unitId

	local models = ReplicatedStorage:FindFirstChild("UnitModels")
	local template = models and models:FindFirstChild(unitId) or nil
	if template ~= nil then
		local clone = template:Clone()
		clone.Name = "PlacementGhostRig"
		for _, desc in ipairs(clone:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Anchored = true
				desc.CanCollide = false
				desc.CanQuery = false
				desc.CanTouch = false
				desc.CastShadow = false
				if desc.Name ~= "HumanoidRootPart" and desc.Name ~= "RootPart" then
					desc.Transparency = math.max(desc.Transparency, 0.35)
				end
			elseif desc:IsA("ParticleEmitter") or desc:IsA("BillboardGui") or desc:IsA("Folder") and desc.Name == "AnimSaves" then
				desc:Destroy()
			end
		end
		local hl = Instance.new("Highlight")
		hl.Name = "GhostTint"
		hl.FillTransparency = 0.45
		hl.OutlineTransparency = 0.05
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Parent = clone
		clone.Parent = Workspace
		ghostContainer = clone
		ghostHighlight = hl
	else
		local unit = UnitsConfig.Units[unitId]
		local skin = SkinsConfig.Skins[unitId]
		local size = skin and skin.size or (unit and unit.size) or { x = 1.2, y = 2.5, z = 1.2 }
		local part = Instance.new("Part")
		part.Name = "PlacementGhost"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = 0.45
		part.Size = Vector3.new(size.x, size.y, size.z)
		part.Parent = Workspace
		ghostContainer = part
	end
end

local function updateGhost()
	if selectedUnitId == nil or ACTIVE_PHASES[phase] == nil then
		destroyGhost()
		if rangePart ~= nil then
			rangePart.Position = Vector3.new(0, -500, 0)
		end
		lastAimPos = nil
		lastAimValid = false
		return
	end

	local unit = UnitsConfig.Units[selectedUnitId]
	if unit == nil then
		return
	end

	local mouseLoc = UserInputService:GetMouseLocation()
	local hitPos = raycastWalkableGround(mouseLoc.X, mouseLoc.Y)
	if hitPos == nil then
		destroyGhost()
		if rangePart ~= nil then
			rangePart.Position = Vector3.new(0, -500, 0)
		end
		lastAimPos = nil
		lastAimValid = false
		return
	end

	ensureGhost(selectedUnitId)
	local valid = checkValidity(hitPos, unit)
	lastAimPos = hitPos
	lastAimValid = valid

	local tintColor = valid and Style.Colors.Valid or Style.Colors.Invalid
	if ghostContainer ~= nil then
		if ghostContainer:IsA("Model") then
			local cf, size = ghostContainer:GetBoundingBox()
			local pivotY = ghostContainer:GetPivot().Position.Y
			local bboxBottom = cf.Position.Y - size.Y * 0.5
			local footOffset = pivotY - bboxBottom
			ghostContainer:PivotTo(CFrame.new(hitPos.X, hitPos.Y + footOffset, hitPos.Z))
			if ghostHighlight ~= nil then
				ghostHighlight.FillColor = tintColor
				ghostHighlight.OutlineColor = tintColor
			end
		elseif ghostContainer:IsA("BasePart") then
			ghostContainer.Position = Vector3.new(hitPos.X, hitPos.Y + ghostContainer.Size.Y * 0.5, hitPos.Z)
			ghostContainer.Color = tintColor
		end
	end

	if rangePart ~= nil and rangeDecal ~= nil then
		local range = unit.upgrade.attacks[1].range or 18
		rangePart.Size = Vector3.new(range * 2, 0.08, range * 2)
		rangePart.Position = Vector3.new(hitPos.X, hitPos.Y + 0.16, hitPos.Z)
		rangeDecal.Color3 = valid and Color3.fromRGB(232, 188, 86) or Style.Colors.Invalid
	end
end

local function handleInputBegan(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.Escape then
		if selectedUnitId ~= nil then
			PlacementController.clearSelection()
			if selectionClearedListener ~= nil then
				selectionClearedListener()
			end
		end
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end
	if selectedUnitId == nil or ACTIVE_PHASES[phase] == nil then
		return
	end
	updateGhost()
	if lastAimPos ~= nil and lastAimValid then
		RemoteClient.PlaceUnit(selectedUnitId, {
			x = lastAimPos.X,
			y = lastAimPos.Y,
			z = lastAimPos.Z,
		})
	end
end

local function syncFromState(state)
	if state == nil then
		return
	end
	phase = state.phase or phase
	manpower = state.manpower or manpower
	local mapId = state.mapId or MapsConfig.defaultMapId
	map = MapsConfig.Maps[mapId] or MapsConfig.Maps[MapsConfig.defaultMapId]
	placedUnitsById = {}
	myUnits = {}
	myUnitCount = 0
	for _, unit in ipairs(state.units or {}) do
		local pos = unit.position
		if pos == nil and unit.nodeId ~= nil and map ~= nil then
			for _, node in ipairs(map.buildNodes or {}) do
				if node.id == unit.nodeId then
					pos = node.position
					break
				end
			end
		end
		if pos ~= nil and unit.id ~= nil then
			placedUnitsById[unit.id] = pos
		end
		if myUserId ~= nil and unit.ownerId == myUserId and unit.id ~= nil then
			myUnits[unit.id] = true
			myUnitCount += 1
		end
	end
end

function PlacementController.start(snapshot)
	map = MapsConfig.Maps[MapsConfig.defaultMapId]
	local player = Players.LocalPlayer
	myUserId = player and tostring(player.UserId) or nil
	syncFromState(snapshot)

	rangePart = Instance.new("Part")
	rangePart.Name = "PlacementRangeRing"
	rangePart.Anchored = true
	rangePart.CanCollide = false
	rangePart.CanQuery = false
	rangePart.CanTouch = false
	rangePart.CastShadow = false
	rangePart.Transparency = 1
	rangePart.Size = Vector3.new(20, 0.08, 20)
	rangePart.Position = Vector3.new(0, -500, 0)
	rangePart.Parent = Workspace

	rangeDecal = Instance.new("Decal")
	rangeDecal.Face = Enum.NormalId.Top
	rangeDecal.Texture = RANGE_RING_TEX
	rangeDecal.Transparency = 0.15
	rangeDecal.Parent = rangePart

	RunService.RenderStepped:Connect(function()
		if selectedUnitId ~= nil and ACTIVE_PHASES[phase] ~= nil then
			updateGhost()
		end
	end)
	UserInputService.InputBegan:Connect(handleInputBegan)

	RemoteClient.onPhaseChanged(function(payload)
		phase = payload.phase or phase
		if phase == "Lobby" or phase == "Building" then
			syncFromState(RemoteClient.GetGameState())
		end
		if ACTIVE_PHASES[phase] == nil then
			PlacementController.clearSelection()
		end
		updateGhost()
	end)
	RemoteClient.onEconomyChanged(function(payload)
		manpower = payload.manpower or manpower
	end)
	RemoteClient.onUnitPlaced(function(payload)
		if payload.unitInstanceId ~= nil then
			if payload.position ~= nil then
				placedUnitsById[payload.unitInstanceId] = payload.position
			elseif payload.nodeId ~= nil and map ~= nil then
				for _, node in ipairs(map.buildNodes or {}) do
					if node.id == payload.nodeId then
						placedUnitsById[payload.unitInstanceId] = node.position
						break
					end
				end
			end
			if myUserId ~= nil and payload.ownerId == myUserId and not myUnits[payload.unitInstanceId] then
				myUnits[payload.unitInstanceId] = true
				myUnitCount += 1
			end
		end
	end)
	RemoteClient.onUnitSold(function(payload)
		if payload.unitInstanceId ~= nil then
			placedUnitsById[payload.unitInstanceId] = nil
			if myUnits[payload.unitInstanceId] then
				myUnits[payload.unitInstanceId] = nil
				myUnitCount = math.max(0, myUnitCount - 1)
			end
		end
	end)
end

function PlacementController.selectUnit(unitId: string?)
	selectedUnitId = unitId
	updateGhost()
end

function PlacementController.clearSelection()
	selectedUnitId = nil
	updateGhost()
end

function PlacementController.onCleared(listener: () -> ())
	selectionClearedListener = listener
end

function PlacementController.syncExternalMap(mapId: string, newPhase: string?)
	map = MapsConfig.Maps[mapId] or MapsConfig.Maps[MapsConfig.defaultMapId]
	if newPhase ~= nil then
		phase = newPhase
	end
	placedUnitsById = {}
	myUnits = {}
	myUnitCount = 0
	updateGhost()
end

return PlacementController
