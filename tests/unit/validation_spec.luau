--[[
	validation_spec.luau — every remote in the contract table: valid payloads
	pass, invalid shapes / non-member config ids fail. No state checks here
	(those belong to RemoteHandlers).
]]

local Harness = require("../harness")
local Validation = require("../../src/shared/engine/Validation")
local Config = require("../../src/shared/engine/Config")

local UnitsConfig = require("../../src/shared/engine/config/UnitsConfig")
local EnemiesConfig = require("../../src/shared/engine/config/EnemiesConfig")
local WavesConfig = require("../../src/shared/engine/config/WavesConfig")
local MapsConfig = require("../../src/shared/engine/config/MapsConfig")
local BalanceConfig = require("../../src/shared/engine/config/BalanceConfig")
local FactionsConfig = require("../../src/shared/engine/config/FactionsConfig")
local SkinsConfig = require("../../src/shared/engine/config/SkinsConfig")

local function buildConfigs()
	return Config.fromModules(UnitsConfig, EnemiesConfig, WavesConfig, MapsConfig, BalanceConfig, FactionsConfig, SkinsConfig)
end

local function contains(list, value)
	for _, entry in ipairs(list) do
		if entry == value then
			return true
		end
	end
	return false
end

Harness.describe("Validation.validate", function()
	Harness.it("accepts a valid PlaceUnit payload", function()
		local result = Validation.validate("PlaceUnit", { unitId = "musketeer", nodeId = "n1" }, buildConfigs())
		if not result.ok then
			Harness.fail("valid PlaceUnit rejected: " .. table.concat(result.errors, " | "))
		end
		Harness.expect(result.ok).toBeTruthy()
	end)

	Harness.it("rejects unknown or locked unit ids", function()
		Harness.expect(Validation.validate("PlaceUnit", { unitId = "catapult", nodeId = "n1" }, buildConfigs()).errors)
			.toContainError("catapult")

		local locked = Harness.deepCopy(buildConfigs())
		locked.units.musketeer.unlock.unlockedByDefault = false
		Harness.expect(Validation.validate("PlaceUnit", { unitId = "musketeer", nodeId = "n1" }, locked).errors)
			.toContainError("unlocked")
	end)

	Harness.it("rejects unknown node ids", function()
		Harness.expect(Validation.validate("PlaceUnit", { unitId = "musketeer", nodeId = "n99" }, buildConfigs()).errors)
			.toContainError("n99")
	end)

	Harness.it("rejects malformed payload shapes", function()
		Harness.expect(Validation.validate("PlaceUnit", { unitId = 123, nodeId = "n1" }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("PlaceUnit", { unitId = "musketeer" }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("PlaceUnit", nil, buildConfigs()).ok).toBeFalsey()
	end)

	Harness.it("validates UpgradeUnit / SellUnit unitInstanceId payloads", function()
		Harness.expect(Validation.validate("UpgradeUnit", { unitInstanceId = "u-abc-1" }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(Validation.validate("SellUnit", { unitInstanceId = "u-abc-1" }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(Validation.validate("UpgradeUnit", { unitInstanceId = "" }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("SellUnit", { unitInstanceId = 42 }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("SellUnit", {}, buildConfigs()).ok).toBeFalsey()
	end)

	Harness.it("validates ToggleSpeed against BalanceConfig tiers", function()
		Harness.expect(Validation.validate("ToggleSpeed", { multiplier = 1 }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(Validation.validate("ToggleSpeed", { multiplier = 2 }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(Validation.validate("ToggleSpeed", { multiplier = 1.5 }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("ToggleSpeed", { multiplier = "2" }, buildConfigs()).ok).toBeFalsey()
	end)

	Harness.it("validates SelectFaction against playable factions", function()
		Harness.expect(Validation.validate("SelectFaction", { factionId = "plc" }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(Validation.validate("SelectFaction", { factionId = "sweden" }, buildConfigs()).ok).toBeFalsey() -- playable = false
		Harness.expect(Validation.validate("SelectFaction", { factionId = "atlantis" }, buildConfigs()).errors)
			.toContainError("atlantis")
	end)

	Harness.it("validates SelectDifficulty against the default map's difficulties", function()
		Harness.expect(Validation.validate("SelectDifficulty", { difficulty = "normal" }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(Validation.validate("SelectDifficulty", { difficulty = "hard" }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(Validation.validate("SelectDifficulty", { difficulty = "nightmare" }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(Validation.validate("SelectDifficulty", { difficulty = "hell" }, buildConfigs()).ok).toBeFalsey()
	end)

	Harness.it("accepts empty payloads for StartWave, SkipWave, EnterBuilding, RestartGame, GetGameState", function()
		for _, remoteName in ipairs({ "StartWave", "SkipWave", "EnterBuilding", "RestartGame", "GetGameState" }) do
			if not Validation.validate(remoteName, {}, buildConfigs()).ok then
				Harness.fail(remoteName .. " with {} payload should be valid")
			end
			Harness.expect(Validation.validate(remoteName, nil, buildConfigs()).ok).toBeFalsey()
		end
	end)

	Harness.it("rejects unknown remotes", function()
		Harness.expect(Validation.validate("HackGame", {}, buildConfigs()).errors).toContainError("unknown")
	end)

	Harness.it("rejects negative, zero and oversized speed multipliers", function()
		Harness.expect(Validation.validate("ToggleSpeed", { multiplier = -1 }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("ToggleSpeed", { multiplier = 0 }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("ToggleSpeed", { multiplier = 999 }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("ToggleSpeed", { multiplier = 1e9 }, buildConfigs()).ok).toBeFalsey()
	end)

	Harness.it("rejects NaN speed multipliers", function()
		Harness.expect(Validation.validate("ToggleSpeed", { multiplier = 0 / 0 }, buildConfigs()).ok).toBeFalsey()
	end)

	Harness.it("rejects non-table payloads for every remote", function()
		for _, remoteName in ipairs(Validation.RemoteNames) do
			Harness.expect(Validation.validate(remoteName, nil, buildConfigs()).ok).toBeFalsey()
			Harness.expect(Validation.validate(remoteName, "hack", buildConfigs()).ok).toBeFalsey()
			Harness.expect(Validation.validate(remoteName, 42, buildConfigs()).ok).toBeFalsey()
		end
	end)

	Harness.it("ignores extra payload fields that cannot forge server state", function()
		local payload = { unitId = "musketeer", nodeId = "n1", manpower = 999999, level = 99, hack = true }
		Harness.expect(Validation.validate("PlaceUnit", payload, buildConfigs()).ok).toBeTruthy()
	end)

	Harness.it("rejects empty string ids for SelectFaction and SelectDifficulty", function()
		Harness.expect(Validation.validate("SelectFaction", { factionId = "" }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("SelectDifficulty", { difficulty = "" }, buildConfigs()).ok).toBeFalsey()
	end)

	Harness.it("rejects every node id when the default map has no build nodes", function()
		local configs = Harness.deepCopy(buildConfigs())
		configs.maps.kircholm1605.buildNodes = {}
		Harness.expect(Validation.validate("PlaceUnit", { unitId = "musketeer", nodeId = "n1" }, configs).errors)
			.toContainError("buildNodes")
	end)

	Harness.it("accepts freeform PlaceUnit position and rejects out-of-range/NaN", function()
		Harness.expect(Validation.validate("PlaceUnit", { unitId = "musketeer", position = { x = -12, y = 0, z = 30 } }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(Validation.validate("PlaceUnit", { unitId = "musketeer", position = { x = 0 / 0, y = 0, z = 0 } }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("PlaceUnit", { unitId = "musketeer", position = { x = 5000, y = 0, z = 0 } }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("PlaceUnit", { unitId = "musketeer", position = "bad" }, buildConfigs()).ok).toBeFalsey()
	end)

	Harness.it("validates SetTargetMode payloads", function()
		Harness.expect(Validation.validate("SetTargetMode", { unitInstanceId = "u-1", targetMode = "strong" }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(Validation.validate("SetTargetMode", { unitInstanceId = "u-1", targetMode = "weakest" }, buildConfigs()).ok).toBeFalsey()
		Harness.expect(Validation.validate("SetTargetMode", { unitInstanceId = "", targetMode = "first" }, buildConfigs()).ok).toBeFalsey()
	end)

	Harness.it("exports individual validators and the canonical name list", function()
		Harness.expect(Validation.validatePlaceUnit({ unitId = "musketeer", nodeId = "n2" }, buildConfigs()).ok).toBeTruthy()
		Harness.expect(contains(Validation.RemoteNames, "PlaceUnit")).toBeTruthy()
		Harness.expect(contains(Validation.RemoteNames, "SetTargetMode")).toBeTruthy()
		Harness.expect(contains(Validation.RemoteNames, "SelectMap")).toBeTruthy()
		Harness.expect(contains(Validation.RemoteNames, "SummonUnit")).toBeTruthy()
		Harness.expect(contains(Validation.RemoteNames, "RestartGame")).toBeTruthy()
		Harness.expect(contains(Validation.RemoteNames, "SkipWave")).toBeTruthy()
		Harness.expect(contains(Validation.RemoteNames, "GetGameState")).toBeTruthy()
		Harness.expect(#Validation.RemoteNames).toBe(15)
	end)
end)
