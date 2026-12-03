--[[
	Config.luau — aggregate config loading + schema validation (PURE, no
	Roblox namespace). Server boot does:
		local configs = Config.fromModules(UnitsConfig, EnemiesConfig, ...)
		local result = Config.validateAll(configs)
		if not result.ok then error(table.concat(result.errors, "\n")) end
	Checks: required fields, types, unique ids, cross-references
	(WavesConfig.mapId ∈ MapsConfig, WavesConfig.enemyId ∈ EnemiesConfig,
	UnitsConfig.factionId ∈ FactionsConfig, SkinsConfig.unitId ∈ UnitsConfig),
	waypoints >= 2, build node id uniqueness, upgrade.attacks covering
	1..maxLevel, upgrade.costs keys within 1..maxLevel, valid wave
	references, difficulty key == id.
]]

local Config = {}

local VALID_TARGET_MODES = { first = true, last = true, strong = true, closest = true }
local VALID_DELIVERY_TYPES = { hitscan = true, projectile = true }
local VALID_UNLOCK_SOURCES = { catalog = true, gacha = true }

-- ---------- primitive helpers ----------

local function isTable(value)
	return type(value) == "table"
end

local function isString(value)
	return type(value) == "string"
end

local function isNonEmptyString(value)
	return type(value) == "string" and value ~= ""
end

local function isNumber(value)
	return type(value) == "number" and value == value -- rejects NaN
end

local function isInteger(value)
	return isNumber(value) and value == math.floor(value) and value ~= math.huge and value ~= -math.huge
end

local function isVec3(value)
	return isTable(value) and isNumber(value.x) and isNumber(value.y) and isNumber(value.z)
end

local function isColor(value)
	if not isTable(value) then
		return false
	end
	local r = value.r
	local g = value.g
	local b = value.b
	return isNumber(r) and isNumber(g) and isNumber(b)
		and r >= 0 and r <= 1
		and g >= 0 and g <= 1
		and b >= 0 and b <= 1
end

-- ---------- field validators ----------

local function validateUnitAbility(ability, path, errors)
	if not isTable(ability) then
		table.insert(errors, path .. " must be a table")
		return
	end
	local kind = ability.kind
	if kind == "slow" then
		if not isNumber(ability.multiplier) or ability.multiplier < 0 or ability.multiplier > 1 then
			table.insert(errors, path .. ".multiplier must be a number in [0, 1]")
		end
		if not isNumber(ability.duration) or ability.duration <= 0 then
			table.insert(errors, path .. ".duration must be a number > 0")
		end
	elseif kind == "stun" then
		if not isNumber(ability.duration) or ability.duration <= 0 then
			table.insert(errors, path .. ".duration must be a number > 0")
		end
	elseif kind == "damageBoost" then
		if not isNumber(ability.multiplier) or ability.multiplier < 1 then
			table.insert(errors, path .. ".multiplier must be a number >= 1")
		end
	elseif kind == "multiShot" then
		if not isInteger(ability.count) or ability.count < 1 then
			table.insert(errors, path .. ".count must be an integer >= 1")
		end
	else
		table.insert(errors, path .. ".kind must be one of slow, stun, damageBoost, multiShot")
	end
end

local function validateAttackBlock(attack, path, errors)
	if not isTable(attack) then
		table.insert(errors, path .. " must be a table")
		return
	end
	if VALID_DELIVERY_TYPES[attack.delivery] == nil then
		table.insert(errors, path .. ".delivery must be 'hitscan' or 'projectile'")
	end
	if not isNumber(attack.damage) or attack.damage < 0 then
		table.insert(errors, path .. ".damage must be a number >= 0")
	end
	if not isNumber(attack.range) or attack.range < 0 then
		table.insert(errors, path .. ".range must be a number >= 0")
	end
	if not isNumber(attack.fireRate) or attack.fireRate <= 0 then
		table.insert(errors, path .. ".fireRate must be a number > 0")
	end
	if attack.delivery == "projectile" then
		if not isNumber(attack.projectileSpeed) or attack.projectileSpeed <= 0 then
			table.insert(errors, path .. ".projectileSpeed must be a number > 0 for projectile delivery")
		end
	elseif attack.projectileSpeed ~= nil then
		table.insert(errors, path .. ".projectileSpeed is only valid for projectile delivery")
	end
	if attack.splashRadius ~= nil then
		if attack.delivery ~= "projectile" then
			table.insert(errors, path .. ".splashRadius is only valid for projectile delivery")
		elseif not isNumber(attack.splashRadius) or attack.splashRadius < 0 then
			table.insert(errors, path .. ".splashRadius must be a number >= 0")
		end
	end
	if VALID_TARGET_MODES[attack.targetMode] == nil then
		table.insert(errors, path .. ".targetMode must be one of first, last, strong, closest")
	end
	if attack.ability ~= nil then
		validateUnitAbility(attack.ability, path .. ".ability", errors)
	end
end

local function validateUnit(unitId, unit, ctx, errors)
	local path = "Units." .. unitId
	if not isTable(unit) then
		table.insert(errors, path .. " must be a table")
		return
	end
	if unit.id ~= unitId then
		table.insert(errors, path .. ".id must match its map key ('" .. unitId .. "')")
	end
	if not isNonEmptyString(unit.displayName) then
		table.insert(errors, path .. ".displayName must be a non-empty string")
	end
	if not isString(unit.description) then
		table.insert(errors, path .. ".description must be a string")
	end
	if unit.thumbnail ~= nil and not isNonEmptyString(unit.thumbnail) then
		table.insert(errors, path .. ".thumbnail must be a non-empty string when present")
	end
	if not isNonEmptyString(unit.factionId) or not isTable(ctx.factions) or ctx.factions[unit.factionId] == nil then
		table.insert(errors, path .. ".factionId must reference an existing faction ('" .. tostring(unit.factionId) .. "')")
	end
	if not isNumber(unit.cost) or unit.cost < 0 then
		table.insert(errors, path .. ".cost must be a number >= 0")
	end
	if not isVec3(unit.size) then
		table.insert(errors, path .. ".size must be a {x,y,z} number triple")
	end
	if VALID_TARGET_MODES[unit.targetMode] == nil then
		table.insert(errors, path .. ".targetMode must be one of first, last, strong, closest")
	end

	local upgrade = unit.upgrade
	if not isTable(upgrade) then
		table.insert(errors, path .. ".upgrade must be a table")
	else
		local maxLevel = upgrade.maxLevel
		if not isInteger(maxLevel) or maxLevel < 1 then
			table.insert(errors, path .. ".upgrade.maxLevel must be an integer >= 1")
			maxLevel = -1
		end
		if upgrade.costs ~= nil then
			if not isTable(upgrade.costs) then
				table.insert(errors, path .. ".upgrade.costs must be a table")
			else
				for level, cost in pairs(upgrade.costs) do
					if not isInteger(level) or level < 1 or level > maxLevel then
						table.insert(errors, path .. ".upgrade.costs keys must be integers within 1..maxLevel (got " .. tostring(level) .. ")")
					end
					if not isNumber(cost) or cost < 0 then
						table.insert(errors, path .. ".upgrade.costs[" .. tostring(level) .. "] must be a number >= 0")
					end
				end
			end
		end
		if not isTable(upgrade.attacks) then
			table.insert(errors, path .. ".upgrade.attacks must be a table")
		elseif maxLevel >= 1 then
			for level = 1, maxLevel do
				if upgrade.attacks[level] == nil then
					table.insert(errors, path .. ".upgrade.attacks is missing level " .. tostring(level))
				else
					validateAttackBlock(upgrade.attacks[level], path .. ".upgrade.attacks[" .. tostring(level) .. "]", errors)
				end
			end
			for level in pairs(upgrade.attacks) do
				if not isInteger(level) or level < 1 or level > maxLevel then
					table.insert(errors, path .. ".upgrade.attacks keys must be integers within 1..maxLevel (got " .. tostring(level) .. ")")
				end
			end
		end
	end

	if unit.sellRefundRatio ~= nil then
		if not isNumber(unit.sellRefundRatio) or unit.sellRefundRatio <= 0 or unit.sellRefundRatio > 1 then
			table.insert(errors, path .. ".sellRefundRatio must be a number in (0, 1]")
		end
	end

	local unlock = unit.unlock
	if not isTable(unlock) then
		table.insert(errors, path .. ".unlock must be a table")
	else
		if VALID_UNLOCK_SOURCES[unlock.source] == nil then
			table.insert(errors, path .. ".unlock.source must be 'catalog' or 'gacha'")
		end
		if unlock.rarity ~= nil and not isString(unlock.rarity) then
			table.insert(errors, path .. ".unlock.rarity must be a string when present")
		end
		if type(unlock.unlockedByDefault) ~= "boolean" then
			table.insert(errors, path .. ".unlock.unlockedByDefault must be a boolean")
		end
	end
end

local function validateEnemyAbility(ability, path, errors)
	if not isTable(ability) then
		table.insert(errors, path .. " must be a table")
		return
	end
	local kind = ability.kind
	if kind == "speedBoost" then
		if not isNumber(ability.multiplier) or ability.multiplier <= 0 then
			table.insert(errors, path .. ".multiplier must be a number > 0")
		end
	elseif kind == "regen" then
		if not isNumber(ability.hpPerSec) or ability.hpPerSec < 0 then
			table.insert(errors, path .. ".hpPerSec must be a number >= 0")
		end
	elseif kind == "armor" then
		if not isNumber(ability.flatReduction) or ability.flatReduction < 0 then
			table.insert(errors, path .. ".flatReduction must be a number >= 0")
		end
	else
		table.insert(errors, path .. ".kind must be one of speedBoost, regen, armor")
	end
end

local function validateEnemy(enemyId, enemy, errors)
	local path = "Enemies." .. enemyId
	if not isTable(enemy) then
		table.insert(errors, path .. " must be a table")
		return
	end
	if enemy.id ~= enemyId then
		table.insert(errors, path .. ".id must match its map key ('" .. enemyId .. "')")
	end
	if not isNonEmptyString(enemy.displayName) then
		table.insert(errors, path .. ".displayName must be a non-empty string")
	end
	if not isNumber(enemy.maxHp) or enemy.maxHp <= 0 then
		table.insert(errors, path .. ".maxHp must be a number > 0")
	end
	if not isNumber(enemy.speed) or enemy.speed < 0 then
		table.insert(errors, path .. ".speed must be a number >= 0")
	end
	if not isNumber(enemy.reward) or enemy.reward < 0 then
		table.insert(errors, path .. ".reward must be a number >= 0")
	end
	if not isNumber(enemy.damage) or enemy.damage < 0 then
		table.insert(errors, path .. ".damage must be a number >= 0")
	end
	if not isVec3(enemy.size) then
		table.insert(errors, path .. ".size must be a {x,y,z} number triple")
	end
	if not isColor(enemy.color) then
		table.insert(errors, path .. ".color must be an {r,g,b} triple with channels in 0..1")
	end
	local abilities = enemy.abilities
	if abilities ~= nil then
		if not isTable(abilities) then
			table.insert(errors, path .. ".abilities must be a table")
		else
			for index, ability in ipairs(abilities) do
				validateEnemyAbility(ability, path .. ".abilities[" .. tostring(index) .. "]", errors)
			end
		end
	end
end

local function validateWave(mapId, waveIndex, wave, ctx, errors)
	local path = "Waves." .. mapId .. ".waves[" .. tostring(waveIndex) .. "]"
	if not isTable(wave) then
		table.insert(errors, path .. " must be a table")
		return
	end
	if not isInteger(wave.waveNumber) or wave.waveNumber < 1 then
		table.insert(errors, path .. ".waveNumber must be an integer >= 1")
	end
	local spawns = wave.spawns
	if not isTable(spawns) or #spawns < 1 then
		table.insert(errors, path .. ".spawns must be a non-empty array")
	else
		for index, spawn in ipairs(spawns) do
			local spawnPath = path .. ".spawns[" .. tostring(index) .. "]"
			if not isTable(spawn) then
				table.insert(errors, spawnPath .. " must be a table")
			else
				if not isNonEmptyString(spawn.enemyId) or not isTable(ctx.enemies) or ctx.enemies[spawn.enemyId] == nil then
					table.insert(errors, spawnPath .. ".enemyId must reference an existing enemy ('" .. tostring(spawn.enemyId) .. "')")
				end
				if not isInteger(spawn.count) or spawn.count < 1 then
					table.insert(errors, spawnPath .. ".count must be an integer >= 1")
				end
				if not isNumber(spawn.interval) or spawn.interval <= 0 then
					table.insert(errors, spawnPath .. ".interval must be a number > 0")
				end
				if spawn.delay ~= nil and (not isNumber(spawn.delay) or spawn.delay < 0) then
					table.insert(errors, spawnPath .. ".delay must be a number >= 0 when present")
				end
			end
		end
	end
	if wave.rewardBonus ~= nil and (not isNumber(wave.rewardBonus) or wave.rewardBonus < 0) then
		table.insert(errors, path .. ".rewardBonus must be a number >= 0 (default 0)")
	end
end

local function validateMapWaves(mapId, mapWaves, ctx, errors)
	local path = "Waves." .. mapId
	if not isTable(mapWaves) then
		table.insert(errors, path .. " must be a table")
		return
	end
	if mapWaves.mapId ~= mapId then
		table.insert(errors, path .. ".mapId must match its map key ('" .. mapId .. "')")
	end
	if not isTable(ctx.maps) or ctx.maps[mapWaves.mapId] == nil then
		table.insert(errors, path .. ".mapId must reference an existing map ('" .. tostring(mapWaves.mapId) .. "')")
	end

	local waves = mapWaves.waves
	if not isTable(waves) or #waves < 1 then
		table.insert(errors, path .. ".waves must be a non-empty array")
	else
		for index, wave in ipairs(waves) do
			validateWave(mapId, index, wave, ctx, errors)
		end
	end

	local endless = mapWaves.endless
	if not isTable(endless) then
		table.insert(errors, path .. ".endless must be a table")
	else
		if type(endless.enabled) ~= "boolean" then
			table.insert(errors, path .. ".endless.enabled must be a boolean")
		end
		if not isInteger(endless.startWave) or endless.startWave < 1 then
			table.insert(errors, path .. ".endless.startWave must be an integer >= 1")
		end
		if not isNumber(endless.startReward) or endless.startReward < 0 then
			table.insert(errors, path .. ".endless.startReward must be a number >= 0")
		end
		if not isNumber(endless.hpGrowth) or endless.hpGrowth < 1 then
			table.insert(errors, path .. ".endless.hpGrowth must be a number >= 1")
		end
		if not isNumber(endless.speedGrowth) or endless.speedGrowth < 1 then
			table.insert(errors, path .. ".endless.speedGrowth must be a number >= 1")
		end
		if not isNumber(endless.speedCap) or endless.speedCap < 1 then
			table.insert(errors, path .. ".endless.speedCap must be a number >= 1")
		end
		if not isNumber(endless.countGrowth) or endless.countGrowth < 0 then
			table.insert(errors, path .. ".endless.countGrowth must be a number >= 0")
		end
		if not isNumber(endless.rewardGrowth) or endless.rewardGrowth < 1 then
			table.insert(errors, path .. ".endless.rewardGrowth must be a number >= 1")
		end
	end

	local difficulties = mapWaves.difficulties
	if not isTable(difficulties) or next(difficulties) == nil then
		table.insert(errors, path .. ".difficulties must be a non-empty map")
	else
		for key, difficulty in pairs(difficulties) do
			local diffPath = path .. ".difficulties." .. tostring(key)
			if not isTable(difficulty) then
				table.insert(errors, diffPath .. " must be a table")
			else
				if difficulty.id ~= key then
					table.insert(errors, diffPath .. ".id must match its map key ('" .. tostring(key) .. "')")
				end
				if not isNonEmptyString(difficulty.displayName) then
					table.insert(errors, diffPath .. ".displayName must be a non-empty string")
				end
				if not isNumber(difficulty.hpMult) or difficulty.hpMult <= 0 then
					table.insert(errors, diffPath .. ".hpMult must be a number > 0")
				end
				if not isNumber(difficulty.speedMult) or difficulty.speedMult <= 0 then
					table.insert(errors, diffPath .. ".speedMult must be a number > 0")
				end
				if not isNumber(difficulty.rewardMult) or difficulty.rewardMult < 0 then
					table.insert(errors, diffPath .. ".rewardMult must be a number >= 0")
				end
			end
		end
	end
end

local function validateMap(mapId, map, ctx, errors)
	local path = "Maps." .. mapId
	if not isTable(map) then
		table.insert(errors, path .. " must be a table")
		return
	end
	if map.id ~= mapId then
		table.insert(errors, path .. ".id must match its map key ('" .. mapId .. "')")
	end
	if not isNonEmptyString(map.displayName) then
		table.insert(errors, path .. ".displayName must be a non-empty string")
	end

	local waypoints = map.waypoints
	if not isTable(waypoints) or #waypoints < 2 then
		table.insert(errors, path .. ".waypoints must be an array with at least 2 points")
	else
		for index, point in ipairs(waypoints) do
			if not isVec3(point) then
				table.insert(errors, path .. ".waypoints[" .. tostring(index) .. "] must be a {x,y,z} number triple")
			end
		end
	end

	local branches = map.branches
	if branches ~= nil then
		if not isTable(branches) then
			table.insert(errors, path .. ".branches must be a table")
		else
			for index, branch in ipairs(branches) do
				local branchPath = path .. ".branches[" .. tostring(index) .. "]"
				if not isTable(branch) then
					table.insert(errors, branchPath .. " must be a table")
				else
					local branchWaypoints = branch.waypoints
					if not isTable(branchWaypoints) or #branchWaypoints < 2 then
						table.insert(errors, branchPath .. ".waypoints must be an array with at least 2 points")
					else
						for pointIndex, point in ipairs(branchWaypoints) do
							if not isVec3(point) then
								table.insert(errors, branchPath .. ".waypoints[" .. tostring(pointIndex) .. "] must be a {x,y,z} number triple")
							end
						end
					end
					if not isNumber(branch.weight) or branch.weight <= 0 then
						table.insert(errors, branchPath .. ".weight must be a number > 0")
					end
				end
			end
		end
	end

	local buildNodes = map.buildNodes
	if not isTable(buildNodes) or #buildNodes < 1 then
		table.insert(errors, path .. ".buildNodes must be a non-empty array")
	else
		local seenIds = {}
		for index, node in ipairs(buildNodes) do
			local nodePath = path .. ".buildNodes[" .. tostring(index) .. "]"
			if not isTable(node) then
				table.insert(errors, nodePath .. " must be a table")
			else
				if not isNonEmptyString(node.id) then
					table.insert(errors, nodePath .. ".id must be a non-empty string")
				elseif seenIds[node.id] then
					table.insert(errors, path .. ".buildNodes has duplicate id '" .. node.id .. "'")
				else
					seenIds[node.id] = true
				end
				if not isVec3(node.position) then
					table.insert(errors, nodePath .. ".position must be a {x,y,z} number triple")
				end
				if node.size ~= nil and not isVec3(node.size) then
					table.insert(errors, nodePath .. ".size must be a {x,y,z} number triple when present")
				end
			end
		end
	end

	if not isInteger(map.startLives) or map.startLives <= 0 then
		table.insert(errors, path .. ".startLives must be an integer > 0")
	end
	if not isColor(map.groundColor) then
		table.insert(errors, path .. ".groundColor must be an {r,g,b} triple with channels in 0..1")
	end
	if not isColor(map.pathColor) then
		table.insert(errors, path .. ".pathColor must be an {r,g,b} triple with channels in 0..1")
	end
	if not isColor(map.nodeColor) then
		table.insert(errors, path .. ".nodeColor must be an {r,g,b} triple with channels in 0..1")
	end

	local camera = map.camera
	if not isTable(camera) then
		table.insert(errors, path .. ".camera must be a table")
	else
		if not isVec3(camera.position) then
			table.insert(errors, path .. ".camera.position must be a {x,y,z} number triple")
		end
		if not isVec3(camera.lookAt) then
			table.insert(errors, path .. ".camera.lookAt must be a {x,y,z} number triple")
		end
	end

	if map.factionRestriction ~= nil then
		if not isNonEmptyString(map.factionRestriction) or not isTable(ctx.factions) or ctx.factions[map.factionRestriction] == nil then
			table.insert(errors, path .. ".factionRestriction must reference an existing faction ('" .. tostring(map.factionRestriction) .. "')")
		end
	end
	if map.waterZones ~= nil then
		if not isTable(map.waterZones) then
			table.insert(errors, path .. ".waterZones must be a table when present")
		else
			for index, zone in ipairs(map.waterZones) do
				local zonePath = path .. ".waterZones[" .. tostring(index) .. "]"
				if not isTable(zone) or not isNumber(zone.x) or not isNumber(zone.z) or not isNumber(zone.width) or not isNumber(zone.depth) then
					table.insert(errors, zonePath .. " must define numeric x, z, width, depth")
				end
			end
		end
	end
end

local function validateBalance(balance, errors)
	local path = "Balance"
	if not isTable(balance) then
		table.insert(errors, path .. " must be a table")
		return
	end
	if not isNumber(balance.startingManpower) or balance.startingManpower < 0 then
		table.insert(errors, path .. ".startingManpower must be a number >= 0")
	end
	if balance.rewardAttribution ~= "lastHit" then
		table.insert(errors, path .. ".rewardAttribution must be 'lastHit' (v1)")
	end
	if not isNumber(balance.defaultSellRefundRatio) or balance.defaultSellRefundRatio <= 0 or balance.defaultSellRefundRatio > 1 then
		table.insert(errors, path .. ".defaultSellRefundRatio must be a number in (0, 1]")
	end
	if not isNumber(balance.defaultUpgradeCostFactor) or balance.defaultUpgradeCostFactor < 1 then
		table.insert(errors, path .. ".defaultUpgradeCostFactor must be a number >= 1")
	end
	if not isNumber(balance.intermissionDuration) or balance.intermissionDuration < 0 then
		table.insert(errors, path .. ".intermissionDuration must be a number >= 0")
	end
	local tiers = balance.speedMultiplierTiers
	if not isTable(tiers) or #tiers < 1 then
		table.insert(errors, path .. ".speedMultiplierTiers must be a non-empty array")
	else
		local hasNormalTier = false
		for index, tier in ipairs(tiers) do
			if not isNumber(tier) or tier <= 0 then
				table.insert(errors, path .. ".speedMultiplierTiers[" .. tostring(index) .. "] must be a number > 0")
			end
			if tier == 1 then
				hasNormalTier = true
			end
		end
		if not hasNormalTier then
			table.insert(errors, path .. ".speedMultiplierTiers must contain 1 (normal speed)")
		end
	end
	if not isInteger(balance.simTickHz) or balance.simTickHz < 1 then
		table.insert(errors, path .. ".simTickHz must be an integer >= 1")
	end
	if not isInteger(balance.simMaxCatchupTicks) or balance.simMaxCatchupTicks < 1 then
		table.insert(errors, path .. ".simMaxCatchupTicks must be an integer >= 1")
	end
	if not isInteger(balance.maxEnemiesAlive) or balance.maxEnemiesAlive < 1 then
		table.insert(errors, path .. ".maxEnemiesAlive must be an integer >= 1")
	end
	if not isInteger(balance.maxPlayers) or balance.maxPlayers < 1 then
		table.insert(errors, path .. ".maxPlayers must be an integer >= 1")
	end
	if not isInteger(balance.maxUnitsPerPlayer) or balance.maxUnitsPerPlayer < 1 then
		table.insert(errors, path .. ".maxUnitsPerPlayer must be an integer >= 1")
	end
	if not isNumber(balance.voteMajorityRatio) or balance.voteMajorityRatio < 0 or balance.voteMajorityRatio >= 1 then
		table.insert(errors, path .. ".voteMajorityRatio must be a number in [0, 1)")
	end
end

local function validateFaction(factionId, faction, errors)
	local path = "Factions." .. factionId
	if not isTable(faction) then
		table.insert(errors, path .. " must be a table")
		return
	end
	if faction.id ~= factionId then
		table.insert(errors, path .. ".id must match its map key ('" .. factionId .. "')")
	end
	if not isNonEmptyString(faction.displayName) then
		table.insert(errors, path .. ".displayName must be a non-empty string")
	end
	if not isColor(faction.color) then
		table.insert(errors, path .. ".color must be an {r,g,b} triple with channels in 0..1")
	end
	if not isString(faction.description) then
		table.insert(errors, path .. ".description must be a string")
	end
	if type(faction.playable) ~= "boolean" then
		table.insert(errors, path .. ".playable must be a boolean")
	end
end

local function validateSkin(unitId, skin, ctx, errors)
	local path = "Skins." .. unitId
	if not isTable(skin) then
		table.insert(errors, path .. " must be a table")
		return
	end
	if skin.unitId ~= unitId then
		table.insert(errors, path .. ".unitId must match its map key ('" .. unitId .. "')")
	end
	if not isNonEmptyString(skin.unitId) or not isTable(ctx.units) or ctx.units[skin.unitId] == nil then
		table.insert(errors, path .. ".unitId must reference an existing unit ('" .. tostring(skin.unitId) .. "')")
	end
	if not isNonEmptyString(skin.displayName) then
		table.insert(errors, path .. ".displayName must be a non-empty string")
	end
	if not isColor(skin.color) then
		table.insert(errors, path .. ".color must be an {r,g,b} triple with channels in 0..1")
	end
	if not isVec3(skin.size) then
		table.insert(errors, path .. ".size must be a {x,y,z} number triple")
	end
end

-- ---------- aggregate ----------

-- configs: { units, enemies, waves, maps, defaultMapId, factions, skins, balance }
function Config.validateAll(configs)
	local errors = {}
	if not isTable(configs) then
		return { ok = false, errors = { "configs must be a table" } }
	end

	local ctx = {
		units = configs.units,
		enemies = configs.enemies,
		waves = configs.waves,
		maps = configs.maps,
		defaultMapId = configs.defaultMapId,
		factions = configs.factions,
		skins = configs.skins,
		balance = configs.balance,
	}

	if not isTable(ctx.units) or next(ctx.units) == nil then
		table.insert(errors, "configs.units must be a non-empty id-keyed map")
	else
		for unitId, unit in pairs(ctx.units) do
			if not isNonEmptyString(unitId) then
				table.insert(errors, "configs.units contains a non-string key")
			else
				validateUnit(unitId, unit, ctx, errors)
			end
		end
	end

	if not isTable(ctx.enemies) or next(ctx.enemies) == nil then
		table.insert(errors, "configs.enemies must be a non-empty id-keyed map")
	else
		for enemyId, enemy in pairs(ctx.enemies) do
			if not isNonEmptyString(enemyId) then
				table.insert(errors, "configs.enemies contains a non-string key")
			else
				validateEnemy(enemyId, enemy, errors)
			end
		end
	end

	if not isTable(ctx.factions) or next(ctx.factions) == nil then
		table.insert(errors, "configs.factions must be a non-empty id-keyed map")
	else
		for factionId, faction in pairs(ctx.factions) do
			if not isNonEmptyString(factionId) then
				table.insert(errors, "configs.factions contains a non-string key")
			else
				validateFaction(factionId, faction, errors)
			end
		end
	end

	if not isTable(ctx.waves) or next(ctx.waves) == nil then
		table.insert(errors, "configs.waves must be a non-empty mapId-keyed map")
	else
		for mapId, mapWaves in pairs(ctx.waves) do
			if not isNonEmptyString(mapId) then
				table.insert(errors, "configs.waves contains a non-string key")
			else
				validateMapWaves(mapId, mapWaves, ctx, errors)
			end
		end
	end

	if not isTable(ctx.maps) or next(ctx.maps) == nil then
		table.insert(errors, "configs.maps must be a non-empty id-keyed map")
	else
		for mapId, map in pairs(ctx.maps) do
			if not isNonEmptyString(mapId) then
				table.insert(errors, "configs.maps contains a non-string key")
			else
				validateMap(mapId, map, ctx, errors)
			end
		end
	end

	if not isNonEmptyString(ctx.defaultMapId) then
		table.insert(errors, "configs.defaultMapId must be a non-empty string")
	elseif not isTable(ctx.maps) or ctx.maps[ctx.defaultMapId] == nil then
		table.insert(errors, "configs.defaultMapId must reference an existing map ('" .. ctx.defaultMapId .. "')")
	end

	if ctx.skins ~= nil then
		if not isTable(ctx.skins) then
			table.insert(errors, "configs.skins must be a table")
		else
			for unitId, skin in pairs(ctx.skins) do
				if not isNonEmptyString(unitId) then
					table.insert(errors, "configs.skins contains a non-string key")
				else
					validateSkin(unitId, skin, ctx, errors)
				end
			end
		end
	end

	validateBalance(ctx.balance, errors)

	return { ok = #errors == 0, errors = errors }
end

-- Assembles the aggregate configs table from the 7 config modules.
function Config.fromModules(UnitsConfig, EnemiesConfig, WavesConfig, MapsConfig, BalanceConfig, FactionsConfig, SkinsConfig)
	return {
		units = UnitsConfig.Units,
		enemies = EnemiesConfig.Enemies,
		waves = WavesConfig.Maps,
		maps = MapsConfig.Maps,
		defaultMapId = MapsConfig.defaultMapId,
		factions = FactionsConfig.Factions,
		skins = SkinsConfig.Skins,
		balance = BalanceConfig,
	}
end

return Config
