--[[
	UnitSelectionController.luau — clicks placed units on the battlefield
	for inspection, upgrading (E), selling (X), cycling TargetMode (T),
	and showing the selected unit's ground range circle (RangeRingVFX).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Engine = Shared:WaitForChild("engine")
local ConfigFolder = Engine:WaitForChild("config")

local MapsConfig = require(ConfigFolder:WaitForChild("MapsConfig"))
local UnitsConfig = require(ConfigFolder:WaitForChild("UnitsConfig"))

local RemoteClient = require(script.Parent.Parent.RemoteClient)

local UnitSelectionController = {}

local RANGE_RING_TEX = "rbxassetid://139909679557739"
local TARGET_MODES = { "first", "last", "strong", "closest" }
local ACTIVE_PHASES = { Building = true, Defending = true, Intermission = true }

local units: { [string]: { id: string, unitId: string, nodeId: string?, position: any?, level: number, targetMode: string } } = {}
local nodeById = {}
local selectedId: string? = nil
local currentPhase = "Lobby"
local onSelection: ((any?) -> ())? = nil
local rangeRingPart: Part? = nil

local function resolveIdFromHit(hitInstance: Instance?): string?
	local cur = hitInstance
	while cur ~= nil and cur ~= Workspace do
		local attr = cur:GetAttribute("unitInstanceId")
		if type(attr) == "string" and units[attr] ~= nil then
			return attr
		end
		cur = cur.Parent
	end
	if hitInstance ~= nil and hitInstance:IsA("BasePart") then
		local bestId = nil
		local bestDistance = 4.5
		for id, unit in pairs(units) do
			local pos = unit.position or (unit.nodeId and nodeById[unit.nodeId] and nodeById[unit.nodeId].position)
			if pos ~= nil then
				local dx = hitInstance.Position.X - pos.x
				local dz = hitInstance.Position.Z - pos.z
				local distance = math.sqrt(dx * dx + dz * dz)
				if distance < bestDistance then
					bestDistance = distance
					bestId = id
				end
			end
		end
		return bestId
	end
	return nil
end

local function updateRangeRing(unitData)
	if rangeRingPart == nil then
		return
	end
	if unitData == nil or unitData.position == nil then
		rangeRingPart.Position = Vector3.new(0, -500, 0)
		return
	end
	local unitCfg = UnitsConfig.Units[unitData.unitId]
	local atk = unitCfg and unitCfg.upgrade.attacks[unitData.level or 1]
	local range = atk and atk.range or 18
	rangeRingPart.Size = Vector3.new(range * 2, 0.08, range * 2)
	rangeRingPart.Position = Vector3.new(unitData.position.x, unitData.position.y + 0.18, unitData.position.z)
end

local function refreshSelection()
	if selectedId == nil or units[selectedId] == nil then
		updateRangeRing(nil)
		if onSelection ~= nil then
			onSelection(nil)
		end
		return
	end
	local unit = units[selectedId]
	local payload = {
		id = unit.id,
		unitId = unit.unitId,
		nodeId = unit.nodeId,
		position = unit.position,
		level = unit.level,
		targetMode = unit.targetMode,
	}
	updateRangeRing(payload)
	if onSelection ~= nil then
		onSelection(payload)
	end
end

local function cycleTargetMode(unit)
	local cur = unit.targetMode or "first"
	local nextMode = TARGET_MODES[1]
	for idx, mode in ipairs(TARGET_MODES) do
		if mode == cur then
			nextMode = TARGET_MODES[idx + 1] or TARGET_MODES[1]
			break
		end
	end
	RemoteClient.SetTargetMode(unit.id, nextMode)
end

local function handleInputBegan(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType == Enum.UserInputType.Keyboard and selectedId ~= nil and units[selectedId] ~= nil then
		local unit = units[selectedId]
		if input.KeyCode == Enum.KeyCode.E then
			RemoteClient.UpgradeUnit(unit.id)
			return
		elseif input.KeyCode == Enum.KeyCode.X or input.KeyCode == Enum.KeyCode.Backspace then
			RemoteClient.SellUnit(unit.id)
			return
		elseif input.KeyCode == Enum.KeyCode.T then
			cycleTargetMode(unit)
			return
		elseif input.KeyCode == Enum.KeyCode.Escape then
			UnitSelectionController.clearSelection()
			return
		end
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local ray = camera:ViewportPointToRay(input.Position.X, input.Position.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	if character ~= nil then
		params.FilterDescendantsInstances = { character }
	end
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 1200, params)
	local id = result and resolveIdFromHit(result.Instance) or nil
	UnitSelectionController.select(id)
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

function UnitSelectionController.cycleTargetMode(unitInstanceId: string)
	local unit = units[unitInstanceId]
	if unit ~= nil then
		cycleTargetMode(unit)
	end
end

local function loadUnitsFromSnapshot(state)
	units = {}
	nodeById = {}
	local mapId = (state and state.mapId) or MapsConfig.defaultMapId
	local map = MapsConfig.Maps[mapId] or MapsConfig.Maps[MapsConfig.defaultMapId]
	if map ~= nil then
		for _, node in ipairs(map.buildNodes or {}) do
			nodeById[node.id] = node
		end
	end
	if state ~= nil then
		currentPhase = state.phase or currentPhase
		for _, unit in ipairs(state.units or {}) do
			local cfg = UnitsConfig.Units[unit.unitId]
			units[unit.id] = {
				id = unit.id,
				unitId = unit.unitId,
				nodeId = unit.nodeId,
				position = unit.position or (unit.nodeId and nodeById[unit.nodeId] and nodeById[unit.nodeId].position),
				level = unit.level or 1,
				targetMode = unit.targetMode or (cfg and cfg.targetMode) or "first",
			}
		end
	end
end

function UnitSelectionController.start(snapshot)
	loadUnitsFromSnapshot(snapshot)

	rangeRingPart = Instance.new("Part")
	rangeRingPart.Name = "SelectedUnitRangeRing"
	rangeRingPart.Anchored = true
	rangeRingPart.CanCollide = false
	rangeRingPart.CanQuery = false
	rangeRingPart.CanTouch = false
	rangeRingPart.CastShadow = false
	rangeRingPart.Transparency = 1
	rangeRingPart.Size = Vector3.new(20, 0.08, 20)
	rangeRingPart.Position = Vector3.new(0, -500, 0)
	rangeRingPart.Parent = Workspace

	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = RANGE_RING_TEX
	decal.Color3 = Color3.fromRGB(246, 198, 78)
	decal.Transparency = 0.1
	decal.Parent = rangeRingPart

	UserInputService.InputBegan:Connect(handleInputBegan)

	RemoteClient.onUnitPlaced(function(payload)
		local cfg = UnitsConfig.Units[payload.unitId]
		units[payload.unitInstanceId] = {
			id = payload.unitInstanceId,
			unitId = payload.unitId,
			nodeId = payload.nodeId,
			position = payload.position or (payload.nodeId and nodeById[payload.nodeId] and nodeById[payload.nodeId].position),
			level = payload.level or 1,
			targetMode = payload.targetMode or (cfg and cfg.targetMode) or "first",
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
	RemoteClient.onTargetModeChanged(function(payload)
		local unit = units[payload.unitInstanceId]
		if unit ~= nil and payload.targetMode ~= nil then
			unit.targetMode = payload.targetMode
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
	RemoteClient.onPhaseChanged(function(payload)
		currentPhase = payload.phase or currentPhase
		if currentPhase == "Lobby" then
			loadUnitsFromSnapshot(RemoteClient.GetGameState())
		end
		if ACTIVE_PHASES[currentPhase] == nil then
			UnitSelectionController.clearSelection()
		end
	end)
end

return UnitSelectionController
