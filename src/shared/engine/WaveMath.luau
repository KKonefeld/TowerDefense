--[[
	WaveMath.luau — pure wave / difficulty / endless math (no Roblox namespace).
	Difficulty multiplies enemy stats; endless waves scale beyond the story
	waves with hp = base * hpGrowth^(n - startWave), additive count growth,
	reward = floor(startReward * rewardGrowth^(n - startWave)), and speed
	growth capped at speedCap. All growth is monotonic non-decreasing.
]]

local WaveMath = {}

-- Guard for binary representation noise around integer boundaries:
-- floor(x + epsilon) keeps e.g. 170 * 0.7 = 118.9999... at its intended 119.
local FLOOR_EPSILON = 1e-9

-- Applies difficulty multipliers to an enemy's base stats. reward is the raw
-- product; EconomyMath.killReward floors it.
function WaveMath.scaleEnemyStats(enemy, difficulty)
	return {
		maxHp = enemy.maxHp * difficulty.hpMult,
		speed = enemy.speed * difficulty.speedMult,
		reward = enemy.reward * difficulty.rewardMult,
	}
end

-- hp = base * hpGrowth^(waveNumber - startWave); identity before startWave.
function WaveMath.endlessHpMult(waveNumber, endless)
	if waveNumber < endless.startWave then
		return 1
	end
	return endless.hpGrowth ^ (waveNumber - endless.startWave)
end

-- speed growth capped at speedCap; identity before startWave.
function WaveMath.endlessSpeedMult(waveNumber, endless)
	if waveNumber < endless.startWave then
		return 1
	end
	return math.min(endless.speedGrowth ^ (waveNumber - endless.startWave), endless.speedCap)
end

-- Additive count growth: countGrowth per wave beyond startWave.
function WaveMath.endlessCountBonus(waveNumber, endless)
	if waveNumber < endless.startWave then
		return 0
	end
	return endless.countGrowth * (waveNumber - endless.startWave)
end

-- floor(startReward * rewardGrowth^(waveNumber - startWave)); nil for story waves.
function WaveMath.endlessRewardBonus(waveNumber, endless)
	if waveNumber < endless.startWave then
		return nil
	end
	return math.floor(endless.startReward * endless.rewardGrowth ^ (waveNumber - endless.startWave) + FLOOR_EPSILON)
end

-- Generates wave `waveNumber` from the last story wave when endless is active.
-- Before startWave this returns baseWave unchanged (story waves are authored).
function WaveMath.generateEndlessWave(baseWave, waveNumber, endless)
	if waveNumber < endless.startWave then
		return baseWave
	end
	local countBonus = WaveMath.endlessCountBonus(waveNumber, endless)
	local spawns = {}
	for _, spawn in ipairs(baseWave.spawns) do
		table.insert(spawns, {
			enemyId = spawn.enemyId,
			count = spawn.count + countBonus,
			interval = spawn.interval,
			delay = spawn.delay,
		})
	end
	return {
		waveNumber = waveNumber,
		spawns = spawns,
		rewardBonus = WaveMath.endlessRewardBonus(waveNumber, endless),
	}
end

-- Full spawn-time scaling: difficulty multipliers composed with endless growth.
function WaveMath.applyScaling(enemy, difficulty, waveNumber, endless)
	local hpMult = difficulty.hpMult
	local speedMult = difficulty.speedMult
	if endless ~= nil and waveNumber ~= nil then
		hpMult = hpMult * WaveMath.endlessHpMult(waveNumber, endless)
		speedMult = speedMult * WaveMath.endlessSpeedMult(waveNumber, endless)
	end
	return {
		maxHp = enemy.maxHp * hpMult,
		speed = enemy.speed * speedMult,
		reward = enemy.reward * difficulty.rewardMult,
	}
end

return WaveMath
