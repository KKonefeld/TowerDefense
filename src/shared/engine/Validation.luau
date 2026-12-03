--[[
	Validation.luau — pure remote payload validators (no Roblox namespace).
	Validates payload SHAPE and config membership only. State predicates
	(phase, occupancy/spacing, ownership, affordability, gacha unlocks)
	belong to RemoteHandlers + PlacementValidator on the server.
	Remote names are single-sourced here so Remotes.luau, RemoteHandlers
	and headless tests share the exact same contract strings.
]]

local Validation = {}

-- Client → Server remotes (the validated inbound surface).
local RemoteNames = {
	"SelectFaction",
	"SelectDifficulty",
	"EnterBuilding",
	"StartWave",
	"SkipWave",
	"PlaceUnit",
	"UpgradeUnit",
	"SellUnit",
	"SetTargetMode",
	"ToggleSpeed",
	"RestartGame",
	"SummonUnit",
	"SelectMode",
	"SelectMap",
	"GetGameState",
}

local function isTable(value)
	return type(value) == "table"
end

local function isString(value)
	return type(value) == "string"
end

local function isFiniteNumber(value)
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function addError(errors, message)
	table.insert(errors, message)
end

local MAX_ID_LENGTH = 64 -- unitId / nodeId / factionId / difficultyId / mapId
local MAX_INSTANCE_ID_LENGTH = 128 -- server-issued unitInstanceId GUIDs
local MAX_COORD_ABS = 1000 -- coarse payload sanity cap before map bounds check

local function isOversized(value, maxLength)
	return type(value) == "string" and #value > maxLength
end

local function validateSelectFaction(payload, configs, errors)
	if not isTable(payload) then
		addError(errors, "SelectFaction payload must be a table")
		return
	end
	local factionId = payload.factionId
	if not isString(factionId) or factionId == "" then
		addError(errors, "SelectFaction.factionId must be a non-empty string")
		return
	end
	if isOversized(factionId, MAX_ID_LENGTH) then
		addError(errors, "SelectFaction.factionId exceeds the " .. tostring(MAX_ID_LENGTH) .. " character limit")
		return
	end
	local factions = configs.factions
	if not isTable(factions) or factions[factionId] == nil then
		addError(errors, "SelectFaction.factionId '" .. factionId .. "' does not exist in FactionsConfig")
		return
	end
	if factions[factionId].playable ~= true then
		addError(errors, "SelectFaction.factionId '" .. factionId .. "' is not playable")
	end
end

local function validateSelectDifficulty(payload, configs, errors)
	if not isTable(payload) then
		addError(errors, "SelectDifficulty payload must be a table")
		return
	end
	local difficultyId = payload.difficulty
	if not isString(difficultyId) or difficultyId == "" then
		addError(errors, "SelectDifficulty.difficulty must be a non-empty string")
		return
	end
	if isOversized(difficultyId, MAX_ID_LENGTH) then
		addError(errors, "SelectDifficulty.difficulty exceeds the " .. tostring(MAX_ID_LENGTH) .. " character limit")
		return
	end
	local defaultMapId = configs.defaultMapId
	local mapWaves = isTable(configs.waves) and configs.waves[defaultMapId]
	local difficulties = mapWaves and mapWaves.difficulties
	if not isTable(difficulties) or difficulties[difficultyId] == nil then
		addError(errors, "SelectDifficulty.difficulty '" .. difficultyId .. "' does not exist for map '" .. tostring(defaultMapId) .. "'")
	end
end

local function validateEmptyPayload(payload, remoteName, errors)
	if not isTable(payload) then
		addError(errors, remoteName .. " payload must be a table")
	end
end

local function findBuildNode(map, nodeId)
	if not isTable(map) or not isTable(map.buildNodes) then
		return nil
	end
	for _, node in ipairs(map.buildNodes) do
		if node.id == nodeId then
			return node
		end
	end
	return nil
end

local function validatePlaceUnit(payload, configs, errors)
	if not isTable(payload) then
		addError(errors, "PlaceUnit payload must be a table")
		return
	end
	local unitId = payload.unitId
	if not isString(unitId) or unitId == "" then
		addError(errors, "PlaceUnit.unitId must be a non-empty string")
		return
	end
	if isOversized(unitId, MAX_ID_LENGTH) then
		addError(errors, "PlaceUnit.unitId exceeds the " .. tostring(MAX_ID_LENGTH) .. " character limit")
		return
	end

	local units = configs.units
	local unit = isTable(units) and units[unitId] or nil
	if unit == nil then
		addError(errors, "PlaceUnit.unitId '" .. unitId .. "' does not exist in UnitsConfig")
		return
	end
	-- Catalog units explicitly disabled (unlockedByDefault == false) are invalid;
	-- gacha exclusives pass layer 1 and are gated by UnlockService on the server.
	local unlock = unit.unlock
	if unlock == nil or (unlock.source ~= "gacha" and unlock.unlockedByDefault ~= true) then
		addError(errors, "PlaceUnit.unitId '" .. unitId .. "' is not unlocked")
		return
	end

	local nodeId = payload.nodeId
	local position = payload.position
	if nodeId == nil and position == nil then
		addError(errors, "PlaceUnit requires either nodeId or position")
		return
	end

	if nodeId ~= nil then
		if not isString(nodeId) or nodeId == "" then
			addError(errors, "PlaceUnit.nodeId must be a non-empty string")
			return
		end
		if isOversized(nodeId, MAX_ID_LENGTH) then
			addError(errors, "PlaceUnit.nodeId exceeds the " .. tostring(MAX_ID_LENGTH) .. " character limit")
			return
		end
		local defaultMapId = configs.defaultMapId
		local map = isTable(configs.maps) and configs.maps[defaultMapId]
		if map == nil then
			addError(errors, "PlaceUnit: default map '" .. tostring(defaultMapId) .. "' does not exist in MapsConfig")
		elseif not isTable(map.buildNodes) or #map.buildNodes == 0 then
			addError(errors, "PlaceUnit.nodeId '" .. nodeId .. "' rejected: map has empty buildNodes")
		elseif findBuildNode(map, nodeId) == nil then
			addError(errors, "PlaceUnit.nodeId '" .. nodeId .. "' does not exist in map '" .. tostring(defaultMapId) .. "' buildNodes")
		end
	end

	if position ~= nil then
		if not isTable(position)
			or not isFiniteNumber(position.x)
			or not isFiniteNumber(position.y)
			or not isFiniteNumber(position.z)
		then
			addError(errors, "PlaceUnit.position must be a finite {x,y,z} triple")
			return
		end
		if math.abs(position.x) > MAX_COORD_ABS or math.abs(position.y) > MAX_COORD_ABS or math.abs(position.z) > MAX_COORD_ABS then
			addError(errors, "PlaceUnit.position exceeds coordinate limits")
		end
	end
end

local function validateUnitIdPayload(payload, remoteName, errors)
	if not isTable(payload) then
		addError(errors, remoteName .. " payload must be a table")
		return
	end
	local unitInstanceId = payload.unitInstanceId
	if not isString(unitInstanceId) or unitInstanceId == "" then
		addError(errors, remoteName .. ".unitInstanceId must be a non-empty string")
		return
	end
	if isOversized(unitInstanceId, MAX_INSTANCE_ID_LENGTH) then
		addError(errors, remoteName .. ".unitInstanceId exceeds the " .. tostring(MAX_INSTANCE_ID_LENGTH) .. " character limit")
	end
end

local VALID_TARGET_MODES = {
	first = true,
	last = true,
	strong = true,
	closest = true,
}

local function validateSetTargetMode(payload, _configs, errors)
	validateUnitIdPayload(payload, "SetTargetMode", errors)
	if not isTable(payload) then
		return
	end
	local mode = payload.targetMode
	if not isString(mode) or VALID_TARGET_MODES[mode] == nil then
		addError(errors, "SetTargetMode.targetMode must be one of first, last, strong, closest")
	end
end

local function validateToggleSpeed(payload, configs, errors)
	if not isTable(payload) then
		addError(errors, "ToggleSpeed payload must be a table")
		return
	end
	local multiplier = payload.multiplier
	if not isFiniteNumber(multiplier) then
		addError(errors, "ToggleSpeed.multiplier must be a number")
		return
	end
	local balance = configs.balance
	local tiers = balance and balance.speedMultiplierTiers
	if not isTable(tiers) then
		addError(errors, "ToggleSpeed: BalanceConfig.speedMultiplierTiers is missing")
		return
	end
	local found = false
	for _, tier in ipairs(tiers) do
		if tier == multiplier then
			found = true
			break
		end
	end
	if not found then
		addError(errors, "ToggleSpeed.multiplier " .. tostring(multiplier) .. " is not one of BalanceConfig.speedMultiplierTiers")
	end
end

local VALID_MODES = {
	story = true,
	endless = true,
}

local function validateSelectMode(payload, _configs, errors)
	if not isTable(payload) then
		addError(errors, "SelectMode payload must be a table")
		return
	end
	local modeId = payload.modeId
	if not isString(modeId) or modeId == "" then
		addError(errors, "SelectMode.modeId must be a non-empty string")
		return
	end
	if isOversized(modeId, MAX_ID_LENGTH) then
		addError(errors, "SelectMode.modeId exceeds the " .. tostring(MAX_ID_LENGTH) .. " character limit")
		return
	end
	if VALID_MODES[modeId] == nil then
		addError(errors, "SelectMode.modeId '" .. modeId .. "' must be 'story' or 'endless'")
	end
end

local function validateSelectMap(payload, configs, errors)
	if not isTable(payload) then
		addError(errors, "SelectMap payload must be a table")
		return
	end
	local mapId = payload.mapId
	if not isString(mapId) or mapId == "" then
		addError(errors, "SelectMap.mapId must be a non-empty string")
		return
	end
	if isOversized(mapId, MAX_ID_LENGTH) then
		addError(errors, "SelectMap.mapId exceeds the " .. tostring(MAX_ID_LENGTH) .. " character limit")
		return
	end
	if not isTable(configs.maps) or configs.maps[mapId] == nil then
		addError(errors, "SelectMap.mapId '" .. mapId .. "' does not exist in MapsConfig")
	end
end

local VALIDATORS = {
	SelectFaction = validateSelectFaction,
	SelectDifficulty = validateSelectDifficulty,
	EnterBuilding = function(payload, _configs, errors)
		validateEmptyPayload(payload, "EnterBuilding", errors)
	end,
	StartWave = function(payload, _configs, errors)
		validateEmptyPayload(payload, "StartWave", errors)
	end,
	SkipWave = function(payload, _configs, errors)
		validateEmptyPayload(payload, "SkipWave", errors)
	end,
	PlaceUnit = validatePlaceUnit,
	UpgradeUnit = function(payload, _configs, errors)
		validateUnitIdPayload(payload, "UpgradeUnit", errors)
	end,
	SellUnit = function(payload, _configs, errors)
		validateUnitIdPayload(payload, "SellUnit", errors)
	end,
	SetTargetMode = validateSetTargetMode,
	ToggleSpeed = validateToggleSpeed,
	RestartGame = function(payload, _configs, errors)
		validateEmptyPayload(payload, "RestartGame", errors)
	end,
	SummonUnit = function(payload, _configs, errors)
		validateEmptyPayload(payload, "SummonUnit", errors)
	end,
	SelectMode = validateSelectMode,
	SelectMap = validateSelectMap,
	GetGameState = function(payload, _configs, errors)
		validateEmptyPayload(payload, "GetGameState", errors)
	end,
}

function Validation.validate(remoteName, payload, configs)
	local errors = {}
	if not isString(remoteName) or VALIDATORS[remoteName] == nil then
		addError(errors, "unknown remote: " .. tostring(remoteName))
		return { ok = false, errors = errors }
	end
	if not isTable(configs) then
		addError(errors, "configs must be a table")
		return { ok = false, errors = errors }
	end
	VALIDATORS[remoteName](payload, configs, errors)
	return { ok = #errors == 0, errors = errors }
end

for _, name in ipairs(RemoteNames) do
	Validation["validate" .. name] = function(payload, configs)
		return Validation.validate(name, payload, configs)
	end
end

Validation.RemoteNames = RemoteNames

return Validation
