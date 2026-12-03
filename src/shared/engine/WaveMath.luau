--[[
	WaveMath.luau — pure wave / difficulty / endless math (no Roblox namespace).
	Difficulty multiplies enemy stats; endless waves scale beyond the story
	waves with hp = base * hpGrowth^(n - startWave), additive count growth,
	reward = floor(startReward * rewardGrowth^(n - startWave)), and speed
	growth capped at speedCap. All growth is monotonic non-decreasing.
]]

local WaveMath = {}

local FLOOR_EPSILON = 1e-9

function WaveMath.scaleEnemyStats(enemy, difficulty)
	return {
		maxHp = enemy.maxHp * difficulty.hpMult,
		speed = enemy.speed * difficulty.speedMult,
		reward = enemy.reward * difficulty.rewardMult,
	}
end

function WaveMath.endlessHpMult(waveNumber, endless)
	if waveNumber < endless.startWave then
		return 1
	end
	return endless.hpGrowth ^ (waveNumber - endless.startWave)
end

function WaveMath.endlessSpeedMult(waveNumber, endless)
	if waveNumber < endless.startWave then
		return 1
	end
	return math.min(endless.speedGrowth ^ (waveNumber - endless.startWave), endless.speedCap)
end

function WaveMath.endlessCountBonus(waveNumber, endless)
	if waveNumber < endless.startWave then
		return 0
	end
	return endless.countGrowth * (waveNumber - endless.startWave)
end

function WaveMath.endlessRewardBonus(waveNumber, endless)
	if waveNumber < endless.startWave then
		return nil
	end
	return math.floor(endless.startReward * endless.rewardGrowth ^ (waveNumber - endless.startWave) + FLOOR_EPSILON)
end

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

-- -------- v2 endless "tower" mode --------

function WaveMath.towerRewardBonus(waveNumber, endless)
	if waveNumber < 1 then
		return 0
	end
	return math.floor(endless.startReward * endless.rewardGrowth ^ (waveNumber - 1) + FLOOR_EPSILON)
end

function WaveMath.generateTowerWave(baseWave, waveNumber, endless)
	local countBonus = endless.countGrowth * (waveNumber - 1)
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
		rewardBonus = WaveMath.towerRewardBonus(waveNumber, endless),
	}
end

return WaveMath
