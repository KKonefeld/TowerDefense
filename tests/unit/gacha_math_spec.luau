--[[
	gacha_math_spec.luau — unit specs for GachaMath Summon Gate logic.
]]

local Harness = require("../harness")
local GachaMath = require("../../src/shared/engine/GachaMath")
local UnitsConfig = require("../../src/shared/engine/config/UnitsConfig")
local BalanceConfig = require("../../src/shared/engine/config/BalanceConfig")

Harness.describe("GachaMath", function()
	Harness.it("rolls weighted rarity buckets deterministically", function()
		local r1 = GachaMath.rollRarity(BalanceConfig.summonRarityWeights, function() return 0.1 end)
		local r2 = GachaMath.rollRarity(BalanceConfig.summonRarityWeights, function() return 0.65 end)
		local r3 = GachaMath.rollRarity(BalanceConfig.summonRarityWeights, function() return 0.99 end)
		Harness.expect(r1).toBe("common")
		Harness.expect(r2).toBe("epic")
		Harness.expect(r3).toBe("rare")
	end)

	Harness.it("picks gacha-only units matching rarity and computes duplicate refund", function()
		local uCommon = GachaMath.pickUnit(UnitsConfig.Units, "common", function() return 0.5 end)
		local uRare = GachaMath.pickUnit(UnitsConfig.Units, "rare", function() return 0.5 end)
		local uEpic = GachaMath.pickUnit(UnitsConfig.Units, "epic", function() return 0.5 end)
		Harness.expect(uCommon).toBe("arbalestier")
		Harness.expect(uRare).toBe("hajduk")
		Harness.expect(uEpic).toBe("lisowczyk")
		Harness.expect(GachaMath.duplicateRefund(100, 0.5)).toBe(50)
	end)
end)
