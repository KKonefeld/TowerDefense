--[[
	wave_math_spec.luau — difficulty scaling, endless formula values,
	monotonicity, speed cap, startWave semantics, generated waves.
]]

local Harness = require("../harness")
local WaveMath = require("../../src/shared/engine/WaveMath")
local WavesConfig = require("../../src/shared/engine/config/WavesConfig")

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

local BASE_ENEMY = { maxHp = 100, speed = 10, reward = 20 }
local NORMAL = { id = "normal", displayName = "Normal", hpMult = 1, speedMult = 1, rewardMult = 1 }
local NIGHTMARE = { id = "nightmare", displayName = "Nightmare", hpMult = 2.2, speedMult = 1.3, rewardMult = 1.5 }

local BASE_WAVE = {
	waveNumber = 10,
	rewardBonus = 200,
	spawns = {
		{ enemyId = "boss", count = 2, interval = 2.0, delay = 0 },
		{ enemyId = "heavy", count = 8, interval = 0.8, delay = 3 },
	},
}

Harness.describe("WaveMath difficulty scaling", function()
	Harness.it("applies hp/speed/reward multipliers", function()
		local scaled = WaveMath.scaleEnemyStats(BASE_ENEMY, NIGHTMARE)
		Harness.expect(scaled.maxHp).toBeNear(220)
		Harness.expect(scaled.speed).toBeNear(13)
		Harness.expect(scaled.reward).toBe(30)
	end)

	Harness.it("normal difficulty is identity", function()
		local scaled = WaveMath.scaleEnemyStats(BASE_ENEMY, NORMAL)
		Harness.expect(scaled.maxHp).toBe(100)
		Harness.expect(scaled.speed).toBe(10)
		Harness.expect(scaled.reward).toBe(20)
	end)
end)

Harness.describe("WaveMath endless scaling", function()
	Harness.it("uses identity before startWave", function()
		Harness.expect(WaveMath.endlessHpMult(5, ENDLESS)).toBe(1)
		Harness.expect(WaveMath.endlessSpeedMult(5, ENDLESS)).toBe(1)
		Harness.expect(WaveMath.endlessCountBonus(5, ENDLESS)).toBe(0)
		Harness.expect(WaveMath.endlessRewardBonus(5, ENDLESS)).toBeNil()
	end)

	Harness.it("hp grows as hpGrowth^(n - startWave)", function()
		Harness.expect(WaveMath.endlessHpMult(11, ENDLESS)).toBeNear(1)
		Harness.expect(WaveMath.endlessHpMult(13, ENDLESS)).toBeNear(2.25)
	end)

	Harness.it("speed grows and is capped at speedCap", function()
		Harness.expect(WaveMath.endlessSpeedMult(11, ENDLESS)).toBeNear(1)
		Harness.expect(WaveMath.endlessSpeedMult(12, ENDLESS)).toBeNear(1.2)
		-- 1.2^3 = 1.728 would exceed speedCap 1.5 → capped.
		Harness.expect(WaveMath.endlessSpeedMult(14, ENDLESS)).toBeNear(1.5)
	end)

	Harness.it("count growth is additive per wave", function()
		Harness.expect(WaveMath.endlessCountBonus(11, ENDLESS)).toBe(0)
		Harness.expect(WaveMath.endlessCountBonus(13, ENDLESS)).toBe(4)
		Harness.expect(WaveMath.endlessCountBonus(15, ENDLESS)).toBe(8)
	end)

	Harness.it("reward is floor(startReward * rewardGrowth^(n - startWave))", function()
		Harness.expect(WaveMath.endlessRewardBonus(11, ENDLESS)).toBe(100)
		Harness.expect(WaveMath.endlessRewardBonus(12, ENDLESS)).toBe(150)
		Harness.expect(WaveMath.endlessRewardBonus(13, ENDLESS)).toBe(225)
	end)

	Harness.it("scaling is monotonic non-decreasing and speed never exceeds cap", function()
		local previousHp = nil
		local previousSpeed = nil
		local previousCount = nil
		local previousReward = nil
		for waveNumber = 11, 30 do
			local hpMult = WaveMath.endlessHpMult(waveNumber, ENDLESS)
			local speedMult = WaveMath.endlessSpeedMult(waveNumber, ENDLESS)
			local countBonus = WaveMath.endlessCountBonus(waveNumber, ENDLESS)
			local reward = WaveMath.endlessRewardBonus(waveNumber, ENDLESS)
			Harness.expect(speedMult <= ENDLESS.speedCap + 1e-6).toBeTruthy()
			if previousHp ~= nil then
				Harness.expect(hpMult >= previousHp - 1e-6).toBeTruthy()
				Harness.expect(speedMult >= previousSpeed - 1e-6).toBeTruthy()
				Harness.expect(countBonus >= previousCount).toBeTruthy()
				Harness.expect(reward >= previousReward).toBeTruthy()
			end
			previousHp = hpMult
			previousSpeed = speedMult
			previousCount = countBonus
			previousReward = reward
		end
	end)

	Harness.it("generates endless waves from the last story wave", function()
		local wave11 = WaveMath.generateEndlessWave(BASE_WAVE, 11, ENDLESS)
		Harness.expect(wave11.waveNumber).toBe(11)
		Harness.expect(wave11.spawns[1].count).toBe(2)
		Harness.expect(wave11.spawns[2].count).toBe(8)
		Harness.expect(wave11.rewardBonus).toBe(100)

		local wave13 = WaveMath.generateEndlessWave(BASE_WAVE, 13, ENDLESS)
		Harness.expect(wave13.spawns[1].count).toBe(6)
		Harness.expect(wave13.spawns[2].count).toBe(12)
		Harness.expect(wave13.rewardBonus).toBe(225)
	end)

	Harness.it("returns the base story wave unchanged before startWave", function()
		local story = WaveMath.generateEndlessWave(BASE_WAVE, 10, ENDLESS)
		Harness.expect(story).toEqual(BASE_WAVE)
	end)

	Harness.it("combines difficulty and endless scaling", function()
		local scaled = WaveMath.applyScaling(BASE_ENEMY, NIGHTMARE, 13, ENDLESS)
		Harness.expect(scaled.maxHp).toBeNear(100 * 2.2 * 2.25)
		Harness.expect(scaled.speed).toBeNear(10 * 1.3 * 1.44)
		Harness.expect(scaled.reward).toBe(30)
	end)

	Harness.it("applyScaling uses difficulty multipliers only when endless is absent", function()
		local scaled = WaveMath.applyScaling(BASE_ENEMY, NIGHTMARE, 13, nil)
		Harness.expect(scaled.maxHp).toBeNear(220)
		Harness.expect(scaled.speed).toBeNear(13)
		Harness.expect(scaled.reward).toBe(30)
	end)

	Harness.it("endless scaling is identity exactly one wave before startWave", function()
		Harness.expect(WaveMath.endlessHpMult(10, ENDLESS)).toBe(1)
		Harness.expect(WaveMath.endlessSpeedMult(10, ENDLESS)).toBe(1)
		Harness.expect(WaveMath.endlessCountBonus(10, ENDLESS)).toBe(0)
		Harness.expect(WaveMath.endlessRewardBonus(10, ENDLESS)).toBeNil()
		Harness.expect(WaveMath.endlessHpMult(11, ENDLESS)).toBe(1)
		Harness.expect(WaveMath.endlessRewardBonus(11, ENDLESS)).toBe(100)
	end)

	Harness.it("keeps combined hp and speed monotonic through wave 30 with the speed cap", function()
		local previousHp = nil
		local previousSpeed = nil
		for waveNumber = 11, 30 do
			local scaled = WaveMath.applyScaling(BASE_ENEMY, NIGHTMARE, waveNumber, ENDLESS)
			if previousHp ~= nil then
				Harness.expect(scaled.maxHp >= previousHp - 1e-6).toBeTruthy()
				Harness.expect(scaled.speed >= previousSpeed - 1e-6).toBeTruthy()
			end
			Harness.expect(scaled.speed <= 10 * 1.3 * ENDLESS.speedCap + 1e-6).toBeTruthy()
			previousHp = scaled.maxHp
			previousSpeed = scaled.speed
		end
	end)
end)

Harness.describe("WavesConfig content", function()
	Harness.it("kircholm1605 ships 10 story waves with startWave = 11", function()
		local mapWaves = WavesConfig.Maps.kircholm1605
		Harness.expect(#mapWaves.waves).toBe(10)
		Harness.expect(mapWaves.endless.enabled).toBeFalsey()
		Harness.expect(mapWaves.endless.startWave).toBe(#mapWaves.waves + 1)
		Harness.expect(mapWaves.difficulties.normal).toBeTruthy()
		Harness.expect(mapWaves.difficulties.hard).toBeTruthy()
		Harness.expect(mapWaves.difficulties.nightmare).toBeTruthy()
		Harness.expect(mapWaves.difficulties.normal.id).toBe("normal")
		Harness.expect(mapWaves.difficulties.hard.id).toBe("hard")
		Harness.expect(mapWaves.difficulties.nightmare.id).toBe("nightmare")
	end)
end)
