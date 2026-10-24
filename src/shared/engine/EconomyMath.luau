--[[
	EconomyMath.luau — pure economy formulas (no Roblox namespace).
	kill reward = floor(enemy.reward * difficulty.rewardMult)
	story wave clear bonus = wave.rewardBonus (default 0)
	endless wave clear bonus = floor(startReward * rewardGrowth^(waveNumber - startWave))
	upgradeCost = authoritative costs table when present,
	              else floor(cost * defaultUpgradeCostFactor^(level - 1))
	sellRefund = floor((baseCost + sum of paid upgrade costs) * refundRatio)
]]

-- Dual-environment require: Roblox (ModuleScript tree) vs Lune (file paths).
local WaveMath
local BalanceConfig
if script ~= nil then
	WaveMath = require(script.Parent.WaveMath)
	BalanceConfig = require(script.Parent.config.BalanceConfig)
else
	WaveMath = require("./WaveMath")
	BalanceConfig = require("./config/BalanceConfig")
end

local EconomyMath = {}

-- Guard for binary representation noise around integer boundaries.
local FLOOR_EPSILON = 1e-9

function EconomyMath.killReward(enemy, difficulty)
	return math.floor(enemy.reward * difficulty.rewardMult + FLOOR_EPSILON)
end

function EconomyMath.waveClearBonus(wave, waveNumber, endless)
	if endless ~= nil and endless.enabled and waveNumber ~= nil and waveNumber >= endless.startWave then
		return WaveMath.endlessRewardBonus(waveNumber, endless)
	end
	return wave.rewardBonus or 0
end

-- level = target level. Authoritative costs table wins; otherwise the fallback
-- formula with BalanceConfig.defaultUpgradeCostFactor (override param optional).
function EconomyMath.upgradeCost(unit, level, upgradeCostFactor)
	local upgrade = unit.upgrade
	if upgrade ~= nil and upgrade.costs ~= nil and upgrade.costs[level] ~= nil then
		return upgrade.costs[level]
	end
	local factor = upgradeCostFactor
	if factor == nil then
		factor = BalanceConfig.defaultUpgradeCostFactor
	end
	return math.floor(unit.cost * factor ^ (level - 1) + FLOOR_EPSILON)
end

-- baseCost + every upgrade cost paid to reach `level` (levels 2..level).
function EconomyMath.totalInvested(unit, level, upgradeCostFactor)
	local total = unit.cost
	for currentLevel = 2, level do
		total = total + EconomyMath.upgradeCost(unit, currentLevel, upgradeCostFactor)
	end
	return total
end

-- floor((baseCost + paid upgrade costs) * refundRatio). Ratio resolution:
-- explicit param > unit.sellRefundRatio > BalanceConfig.defaultSellRefundRatio.
function EconomyMath.sellRefund(unit, level, refundRatio)
	local ratio = refundRatio
	if ratio == nil then
		ratio = unit.sellRefundRatio
		if ratio == nil then
			ratio = BalanceConfig.defaultSellRefundRatio
		end
	end
	return math.floor(EconomyMath.totalInvested(unit, level) * ratio + FLOOR_EPSILON)
end

return EconomyMath
