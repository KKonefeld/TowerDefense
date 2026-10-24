--[[
	economy_math_spec.luau — kill reward, wave clear bonus (story + endless),
	upgrade costs (authoritative table + fallback formula), sell refund
	rounding and ratio resolution.
]]

local Harness = require("../harness")
local EconomyMath = require("../../src/shared/engine/EconomyMath")
local UnitsConfig = require("../../src/shared/engine/config/UnitsConfig")
local BalanceConfig = require("../../src/shared/engine/config/BalanceConfig")
local WavesConfig = require("../../src/shared/engine/config/WavesConfig")

local HARD = WavesConfig.Maps.kircholm1605.difficulties.hard
local NIGHTMARE = WavesConfig.Maps.kircholm1605.difficulties.nightmare
local ENDLESS_DISABLED = WavesConfig.Maps.kircholm1605.endless -- enabled == false

local ENDLESS = {
	enabled = true,
	startWave = 11,
	startReward = 100,
	hpGrowth = 1.5,
	speedGrowth = 1.2,
	speedCap = 1.5,
	countGrowth = 2,
	rewardGrowth = 1.5,
}

local MUSKETEER = UnitsConfig.Units.musketeer -- cost 50, costs {[2]=40,[3]=80}

local FALLBACK_UNIT = {
	id = "test",
	cost = 100,
	upgrade = { maxLevel = 3, costs = nil, attacks = {} },
}

local REFUND_UNIT = {
	id = "test",
	cost = 75,
	upgrade = { maxLevel = 3, costs = { [2] = 60, [3] = 90 } },
	sellRefundRatio = nil,
}

local CUSTOM_RATIO_UNIT = {
	id = "test",
	cost = 75,
	upgrade = { maxLevel = 3, costs = { [2] = 60, [3] = 90 } },
	sellRefundRatio = 0.5,
}

Harness.describe("EconomyMath.killReward", function()
	Harness.it("floors enemy reward times difficulty reward multiplier", function()
		Harness.expect(EconomyMath.killReward({ reward = 10 }, HARD)).toBe(12) -- 10 * 1.25
		Harness.expect(EconomyMath.killReward({ reward = 14 }, NIGHTMARE)).toBe(21) -- 14 * 1.5
		Harness.expect(EconomyMath.killReward({ reward = 7 }, HARD)).toBe(8) -- floor(8.75)
	end)
end)

Harness.describe("EconomyMath.waveClearBonus", function()
	Harness.it("pays the story wave rewardBonus", function()
		Harness.expect(EconomyMath.waveClearBonus({ waveNumber = 3, rewardBonus = 25 }, 3, ENDLESS_DISABLED)).toBe(25)
	end)

	Harness.it("defaults to 0 when a story wave has no rewardBonus", function()
		Harness.expect(EconomyMath.waveClearBonus({ waveNumber = 4 }, 4, ENDLESS_DISABLED)).toBe(0)
	end)

	Harness.it("pays the endless formula after startWave when endless is enabled", function()
		Harness.expect(EconomyMath.waveClearBonus({ waveNumber = 12, rewardBonus = 0 }, 12, ENDLESS)).toBe(150)
		Harness.expect(EconomyMath.waveClearBonus({ waveNumber = 13, rewardBonus = 0 }, 13, ENDLESS)).toBe(225)
	end)

	Harness.it("still pays story bonus for waves before startWave when endless is enabled", function()
		Harness.expect(EconomyMath.waveClearBonus({ waveNumber = 3, rewardBonus = 25 }, 3, ENDLESS)).toBe(25)
	end)
end)

Harness.describe("EconomyMath.upgradeCost", function()
	Harness.it("uses the authoritative costs table when present", function()
		Harness.expect(EconomyMath.upgradeCost(MUSKETEER, 2)).toBe(40)
		Harness.expect(EconomyMath.upgradeCost(MUSKETEER, 3)).toBe(80)
	end)

	Harness.it("falls back to floor(cost * factor^(level - 1))", function()
		-- Musketeer level 1 has no cost entry: floor(50 * 1.5^0) = 50.
		Harness.expect(EconomyMath.upgradeCost(MUSKETEER, 1)).toBe(50)
		-- floor(100 * 1.5^2) = 225 (factor defaults to BalanceConfig).
		Harness.expect(EconomyMath.upgradeCost(FALLBACK_UNIT, 3)).toBe(225)
		-- Explicit factor override: floor(100 * 2^2) = 400.
		Harness.expect(EconomyMath.upgradeCost(FALLBACK_UNIT, 3, 2)).toBe(400)
	end)
end)

Harness.describe("EconomyMath.sellRefund", function()
	Harness.it("refunds floor((baseCost + paid upgrades) * refundRatio)", function()
		-- 75 + 60 + 90 = 225; 225 * 0.7 = 157.5 → floor 157.
		Harness.expect(EconomyMath.sellRefund(REFUND_UNIT, 3, 0.7)).toBe(157)
		-- Level 1: floor(75 * 0.7) = floor(52.5) = 52.
		Harness.expect(EconomyMath.sellRefund(REFUND_UNIT, 1, 0.7)).toBe(52)
	end)

	Harness.it("uses unit.sellRefundRatio before the balance default", function()
		Harness.expect(EconomyMath.sellRefund(CUSTOM_RATIO_UNIT, 3)).toBe(112) -- floor(225 * 0.5)
	end)

	Harness.it("defaults the ratio to BalanceConfig.defaultSellRefundRatio", function()
		Harness.expect(BalanceConfig.defaultSellRefundRatio).toBe(0.7)
		-- (50 + 40 + 80) * 0.7 = 119 exactly (epsilon guards FP noise).
		Harness.expect(EconomyMath.sellRefund(MUSKETEER, 3)).toBe(119)
	end)
end)

Harness.describe("EconomyMath.totalInvested", function()
	Harness.it("sums base cost and every paid upgrade level", function()
		Harness.expect(EconomyMath.totalInvested(REFUND_UNIT, 3)).toBe(225)
		Harness.expect(EconomyMath.totalInvested(REFUND_UNIT, 1)).toBe(75)
	end)
end)
