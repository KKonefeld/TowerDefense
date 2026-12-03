--[[
	config_schema_spec.luau — Config.validateAll against the real config
	modules (must pass) and against broken fixtures (each must be rejected
	with a message naming the offending field/reference).
]]

local Harness = require("../harness")
local Config = require("../../src/shared/engine/Config")

local UnitsConfig = require("../../src/shared/engine/config/UnitsConfig")
local EnemiesConfig = require("../../src/shared/engine/config/EnemiesConfig")
local WavesConfig = require("../../src/shared/engine/config/WavesConfig")
local MapsConfig = require("../../src/shared/engine/config/MapsConfig")
local BalanceConfig = require("../../src/shared/engine/config/BalanceConfig")
local FactionsConfig = require("../../src/shared/engine/config/FactionsConfig")
local SkinsConfig = require("../../src/shared/engine/config/SkinsConfig")

local function buildValidConfigs()
	return Config.fromModules(UnitsConfig, EnemiesConfig, WavesConfig, MapsConfig, BalanceConfig, FactionsConfig, SkinsConfig)
end

Harness.describe("Config.validateAll", function()
	Harness.it("accepts the real shipped config modules", function()
		local result = Config.validateAll(buildValidConfigs())
		if not result.ok then
			Harness.fail("valid configs rejected: " .. table.concat(result.errors, " | "))
		end
		Harness.expect(#result.errors).toBe(0)
	end)

	Harness.it("rejects broken fixtures with the offending field or reference", function()
		local fixtures = {
			{
				name = "missing attack override level",
				mutate = function(configs)
					configs.units.musketeer.upgrade.attacks[3] = nil
				end,
				fragment = "upgrade.attacks",
			},
			{
				name = "upgrade cost key above maxLevel",
				mutate = function(configs)
					configs.units.musketeer.upgrade.costs[4] = 999
				end,
				fragment = "upgrade.costs",
			},
			{
				name = "unit faction cross-reference",
				mutate = function(configs)
					configs.units.musketeer.factionId = "atlantis"
				end,
				fragment = "atlantis",
			},
			{
				name = "wave enemy cross-reference",
				mutate = function(configs)
					configs.waves.kircholm1605.waves[1].spawns[1].enemyId = "dragon"
				end,
				fragment = "dragon",
			},
			{
				name = "waves map cross-reference",
				mutate = function(configs)
					configs.waves.kircholm1605.mapId = "vienna1683"
				end,
				fragment = "vienna1683",
			},
			{
				name = "skin unit cross-reference",
				mutate = function(configs)
					configs.skins.musketeer.unitId = "ninja"
				end,
				fragment = "ninja",
			},
			{
				name = "waypoints shorter than 2",
				mutate = function(configs)
					configs.maps.kircholm1605.waypoints = { { x = 0, y = 0, z = 0 } }
				end,
				fragment = "waypoints",
			},
			{
				name = "duplicate build node ids",
				mutate = function(configs)
					configs.maps.kircholm1605.buildNodes[2].id = configs.maps.kircholm1605.buildNodes[1].id
				end,
				fragment = "buildNodes",
			},
			{
				name = "difficulty id mismatch with key",
				mutate = function(configs)
					configs.waves.kircholm1605.difficulties.hard.id = "hardcore"
				end,
				fragment = "difficulties",
			},
			{
				name = "invalid target mode",
				mutate = function(configs)
					configs.units.pikeman.targetMode = "nearest"
				end,
				fragment = "targetMode",
			},
			{
				name = "projectile missing projectileSpeed",
				mutate = function(configs)
					configs.units.cannoneer.upgrade.attacks[1].projectileSpeed = nil
				end,
				fragment = "projectileSpeed",
			},
			{
				name = "missing unit displayName",
				mutate = function(configs)
					configs.units.musketeer.displayName = nil
				end,
				fragment = "displayName",
			},
			{
				name = "missing balance simTickHz",
				mutate = function(configs)
					configs.balance.simTickHz = nil
				end,
				fragment = "simTickHz",
			},
			{
				name = "unknown defaultMapId",
				mutate = function(configs)
					configs.defaultMapId = "nope"
				end,
				fragment = "defaultMapId",
			},
			{
				name = "color channel out of range",
				mutate = function(configs)
					configs.enemies.raider.color.g = 1.5
				end,
				fragment = "color",
			},
			{
				name = "unit id mismatch with key",
				mutate = function(configs)
					configs.units.musketeer.id = "pikeman"
				end,
				fragment = ".id",
			},
		}

		for _, fixture in ipairs(fixtures) do
			local configs = Harness.deepCopy(buildValidConfigs())
			fixture.mutate(configs)
			local result = Config.validateAll(configs)
			if result.ok then
				Harness.fail("fixture '" .. fixture.name .. "' should have been rejected")
			end
			Harness.expect(result.errors).toContainError(fixture.fragment)
		end
	end)

	Harness.it("accumulates multiple failures instead of stopping at the first", function()
		local configs = Harness.deepCopy(buildValidConfigs())
		configs.units.musketeer.displayName = nil
		configs.units.pikeman.cost = -5
		configs.balance.maxEnemiesAlive = nil
		local result = Config.validateAll(configs)
		Harness.expect(result.ok).toBeFalsey()
		Harness.expect(#result.errors >= 3).toBeTruthy()
	end)

	Harness.it("rejects additional broken fixtures with the offending field or reference", function()
		local fixtures = {
			{
				name = "enemy id mismatch with key",
				mutate = function(configs)
					configs.enemies.raider.id = "skirmisher"
				end,
				fragment = ".id",
			},
			{
				name = "enemy maxHp zero",
				mutate = function(configs)
					configs.enemies.raider.maxHp = 0
				end,
				fragment = "maxHp",
			},
			{
				name = "enemy unknown ability kind",
				mutate = function(configs)
					configs.enemies.raider.abilities = { { kind = "teleport" } }
				end,
				fragment = "kind",
			},
			{
				name = "enemy speedBoost multiplier zero",
				mutate = function(configs)
					configs.enemies.skirmisher.abilities[1].multiplier = 0
				end,
				fragment = "multiplier",
			},
			{
				name = "unit slow multiplier above 1",
				mutate = function(configs)
					configs.units.musketeer.upgrade.attacks[1].ability.multiplier = 1.5
				end,
				fragment = "multiplier",
			},
			{
				name = "unit damageBoost multiplier below 1",
				mutate = function(configs)
					configs.units.winged_hussar.upgrade.attacks[1].ability.multiplier = 0.5
				end,
				fragment = "multiplier",
			},
			{
				name = "unit multiShot count zero",
				mutate = function(configs)
					configs.units.cannoneer.upgrade.attacks[1].ability = { kind = "multiShot", count = 0 }
				end,
				fragment = "count",
			},
			{
				name = "unit sellRefundRatio above 1",
				mutate = function(configs)
					configs.units.musketeer.sellRefundRatio = 1.5
				end,
				fragment = "sellRefundRatio",
			},
			{
				name = "invalid unlock source",
				mutate = function(configs)
					configs.units.musketeer.unlock.source = "store"
				end,
				fragment = "unlock.source",
			},
			{
				name = "negative attack damage",
				mutate = function(configs)
					configs.units.pikeman.upgrade.attacks[1].damage = -1
				end,
				fragment = "damage",
			},
			{
				name = "splashRadius on hitscan delivery",
				mutate = function(configs)
					configs.units.musketeer.upgrade.attacks[1].splashRadius = 5
				end,
				fragment = "splashRadius",
			},
			{
				name = "wave spawn count zero",
				mutate = function(configs)
					configs.waves.kircholm1605.waves[1].spawns[1].count = 0
				end,
				fragment = "count",
			},
			{
				name = "wave spawn interval zero",
				mutate = function(configs)
					configs.waves.kircholm1605.waves[1].spawns[1].interval = 0
				end,
				fragment = "interval",
			},
			{
				name = "negative wave rewardBonus",
				mutate = function(configs)
					configs.waves.kircholm1605.waves[2].rewardBonus = -1
				end,
				fragment = "rewardBonus",
			},
			{
				name = "endless hpGrowth below 1",
				mutate = function(configs)
					configs.waves.kircholm1605.endless.hpGrowth = 0.9
				end,
				fragment = "hpGrowth",
			},
			{
				name = "endless speedCap below 1",
				mutate = function(configs)
					configs.waves.kircholm1605.endless.speedCap = 0.5
				end,
				fragment = "speedCap",
			},
			{
				name = "endless enabled non-boolean",
				mutate = function(configs)
					configs.waves.kircholm1605.endless.enabled = "yes"
				end,
				fragment = "enabled",
			},
			{
				name = "difficulty negative hpMult",
				mutate = function(configs)
					configs.waves.kircholm1605.difficulties.normal.hpMult = -1
				end,
				fragment = "hpMult",
			},
			{
				name = "difficulty missing displayName",
				mutate = function(configs)
					configs.waves.kircholm1605.difficulties.hard.displayName = nil
				end,
				fragment = "displayName",
			},
			{
				name = "rewardAttribution is not lastHit",
				mutate = function(configs)
					configs.balance.rewardAttribution = "split"
				end,
				fragment = "rewardAttribution",
			},
			{
				name = "speed tiers missing the 1 (normal) tier",
				mutate = function(configs)
					configs.balance.speedMultiplierTiers = { 2, 3 }
				end,
				fragment = "speedMultiplierTiers",
			},
			{
				name = "non-positive speed tier entry",
				mutate = function(configs)
					configs.balance.speedMultiplierTiers = { 1, 0 }
				end,
				fragment = "speedMultiplierTiers",
			},
			{
				name = "maxPlayers zero",
				mutate = function(configs)
					configs.balance.maxPlayers = 0
				end,
				fragment = "maxPlayers",
			},
			{
				name = "maxUnitsPerPlayer zero",
				mutate = function(configs)
					configs.balance.maxUnitsPerPlayer = 0
				end,
				fragment = "maxUnitsPerPlayer",
			},
			{
				name = "voteMajorityRatio out of range",
				mutate = function(configs)
					configs.balance.voteMajorityRatio = 1
				end,
				fragment = "voteMajorityRatio",
			},
			{
				name = "faction playable non-boolean",
				mutate = function(configs)
					configs.factions.plc.playable = "yes"
				end,
				fragment = "playable",
			},
			{
				name = "skin missing displayName",
				mutate = function(configs)
					configs.skins.musketeer.displayName = nil
				end,
				fragment = "displayName",
			},
			{
				name = "map startLives zero",
				mutate = function(configs)
					configs.maps.kircholm1605.startLives = 0
				end,
				fragment = "startLives",
			},
			{
				name = "branch weight zero",
				mutate = function(configs)
					configs.maps.kircholm1605.branches = {
						{ waypoints = { { x = 0, y = 0, z = 0 }, { x = 1, y = 0, z = 0 } }, weight = 0 },
					}
				end,
				fragment = "weight",
			},
			{
				name = "camera missing lookAt",
				mutate = function(configs)
					configs.maps.kircholm1605.camera.lookAt = nil
				end,
				fragment = "lookAt",
			},
			{
				name = "unknown factionRestriction",
				mutate = function(configs)
					configs.maps.kircholm1605.factionRestriction = "atlantis"
				end,
				fragment = "factionRestriction",
			},
			{
				name = "upgrade maxLevel zero",
				mutate = function(configs)
					configs.units.musketeer.upgrade.maxLevel = 0
				end,
				fragment = "maxLevel",
			},
			{
				name = "upgrade attack key above maxLevel",
				mutate = function(configs)
					configs.units.musketeer.upgrade.attacks[4] = configs.units.musketeer.upgrade.attacks[1]
				end,
				fragment = "upgrade.attacks",
			},
			{
				name = "negative unit cost",
				mutate = function(configs)
					configs.units.musketeer.cost = -1
				end,
				fragment = "cost",
			},
		}

		for _, fixture in ipairs(fixtures) do
			local configs = Harness.deepCopy(buildValidConfigs())
			fixture.mutate(configs)
			local result = Config.validateAll(configs)
			if result.ok then
				Harness.fail("fixture '" .. fixture.name .. "' should have been rejected")
			end
			Harness.expect(result.errors).toContainError(fixture.fragment)
		end
	end)

	Harness.it("rejects a nil configs argument", function()
		local result = Config.validateAll(nil)
		Harness.expect(result.ok).toBeFalsey()
		Harness.expect(result.errors).toContainError("configs")
	end)
end)
