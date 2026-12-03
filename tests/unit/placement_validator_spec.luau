--[[
	placement_validator_spec.luau — unit specs for freeform PlacementValidator.
]]

local Harness = require("../harness")
local PlacementValidator = require("../../src/shared/engine/PlacementValidator")
local MapsConfig = require("../../src/shared/engine/config/MapsConfig")
local BalanceConfig = require("../../src/shared/engine/config/BalanceConfig")

local kircholm = MapsConfig.Maps.kircholm1605
local kluszyn = MapsConfig.Maps.kluszyn1610

Harness.describe("PlacementValidator", function()
	Harness.it("accepts valid grass field placement clear of path, water, and units", function()
		local res = PlacementValidator.validatePosition({ x = 0, y = 0, z = 40 }, kircholm, {}, BalanceConfig)
		Harness.expect(res.ok).toBeTruthy()
	end)

	Harness.it("rejects positions overlapping the enemy road centerline", function()
		local res = PlacementValidator.validatePosition({ x = -70, y = 0, z = 15 }, kircholm, {}, BalanceConfig)
		Harness.expect(res.ok).toBeFalsey()
		Harness.expect(res.reason).toBe("on_path")
	end)

	Harness.it("rejects positions on multi-lane branch roads (Kluszyn 1610)", function()
		local branchHit = PlacementValidator.validatePosition({ x = -65, y = 0, z = -20 }, kluszyn, {}, BalanceConfig)
		Harness.expect(branchHit.ok).toBeFalsey()
		Harness.expect(branchHit.reason).toBe("on_path")
	end)

	Harness.it("rejects positions inside waterZones", function()
		local waterHit = PlacementValidator.validatePosition({ x = -126, y = 0, z = -30 }, kircholm, {}, BalanceConfig)
		Harness.expect(waterHit.ok).toBeFalsey()
		Harness.expect(waterHit.reason).toBe("in_water")
	end)

	Harness.it("rejects positions out of bounds or overlapping existing towers", function()
		local oob = PlacementValidator.validatePosition({ x = 300, y = 0, z = 0 }, kircholm, {}, BalanceConfig)
		Harness.expect(oob.ok).toBeFalsey()
		Harness.expect(oob.reason).toBe("out_of_bounds")

		local existing = { { x = 10, y = 0, z = 35 } }
		local overlap = PlacementValidator.validatePosition({ x = 11.5, y = 0, z = 35.5 }, kircholm, existing, BalanceConfig)
		Harness.expect(overlap.ok).toBeFalsey()
		Harness.expect(overlap.reason).toBe("too_close_to_unit")

		local clear = PlacementValidator.validatePosition({ x = 14, y = 0, z = 35 }, kircholm, existing, BalanceConfig)
		Harness.expect(clear.ok).toBeTruthy()
	end)
end)
