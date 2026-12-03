--[[
	wave_runner_spec.luau — WaveRunner scheduling + clear detection with
	injected enemy/economy/gameLoop doubles (headless). Covers: exact wave
	1 spawn table, interval/delay timing, maxEnemiesAlive cap, clear
	detection (all spawned AND all removed), story bonuses, final-wave
	flag, no wave past the story when endless is off, and generated endless
	waves when enabled.
]]

local Harness = require("../harness")
local WaveRunner = require("../../src/server/WaveRunner")
local Config = require("../../src/shared/engine/Config")

local UnitsConfig = require("../../src/shared/engine/config/UnitsConfig")
local EnemiesConfig = require("../../src/shared/engine/config/EnemiesConfig")
local WavesConfig = require("../../src/shared/engine/config/WavesConfig")
local MapsConfig = require("../../src/shared/engine/config/MapsConfig")
local BalanceConfig = require("../../src/shared/engine/config/BalanceConfig")
local FactionsConfig = require("../../src/shared/engine/config/FactionsConfig")
local SkinsConfig = require("../../src/shared/engine/config/SkinsConfig")

local BASE_CONFIGS = Config.fromModules(UnitsConfig, EnemiesConfig, WavesConfig, MapsConfig, BalanceConfig, FactionsConfig, SkinsConfig)

local function newWorld(overrides)
	overrides = overrides or {}
	local world = {
		phase = overrides.phase or "Defending",
		alive = 0,
		spawns = {},
		bonuses = {},
		clears = {},
		waveChanged = {},
	}
	local enemyService = {
		getAliveCount = function()
			return world.alive
		end,
		spawnEnemy = function(enemyId, difficulty, waveNumber, endless)
			world.alive += 1
			local record = {
				enemyId = enemyId,
				difficulty = difficulty,
				waveNumber = waveNumber,
				endless = endless,
			}
			table.insert(world.spawns, record)
			return record
		end,
	}
	local economyService = {
		creditWaveClearBonus = function(amount)
			table.insert(world.bonuses, amount)
		end,
	}
	local gameLoop = {
		getPhase = function()
			return world.phase
		end,
		onWaveCleared = function(isFinal)
			table.insert(world.clears, isFinal)
		end,
	}
	local remotes = {
		WaveChanged = {
			FireAllClients = function(_, payload)
				table.insert(world.waveChanged, payload)
			end,
		},
	}
	local configs = Harness.deepCopy(BASE_CONFIGS)
	if overrides.endlessEnabled ~= nil then
		configs.waves[configs.defaultMapId].endless.enabled = overrides.endlessEnabled
	end
	if overrides.maxEnemiesAlive ~= nil then
		configs.balance.maxEnemiesAlive = overrides.maxEnemiesAlive
	end
	WaveRunner.init(configs, {
		enemyService = enemyService,
		economyService = economyService,
		gameLoop = gameLoop,
		remotes = remotes,
	})
	world.enemyService = enemyService
	return world
end

-- Starts the next wave, spawns everything in one big tick, removes every
-- enemy of that wave, and lets clear detection run.
local function startAndClear(world)
	if not WaveRunner.startWave("normal") then
		return false
	end
	local waveNumber = WaveRunner.getWaveNumber()
	WaveRunner.update(1e9)
	for _, record in ipairs(world.spawns) do
		if record.waveNumber == waveNumber then
			world.alive = math.max(0, world.alive - 1)
			WaveRunner.onEnemyRemoved(record, "death")
		end
	end
	WaveRunner.update(0)
	return true
end

Harness.describe("WaveRunner startWave", function()
	Harness.it("requires the Defending phase", function()
		local world = newWorld({ phase = "Building" })
		Harness.expect(WaveRunner.startWave("normal")).toBeFalsey()
		Harness.expect(WaveRunner.getWaveNumber()).toBe(0)
	end)

	Harness.it("starts wave 1 from the exact configured spawn table", function()
		local world = newWorld()
		Harness.expect(WaveRunner.startWave("normal")).toBeTruthy()
		Harness.expect(WaveRunner.getWaveNumber()).toBe(1)
		Harness.expect(WaveRunner.getPendingSpawnCount()).toBe(6)
		Harness.expect(#world.waveChanged).toBe(1)
		Harness.expect(world.waveChanged[1].waveNumber).toBe(1)
		Harness.expect(world.waveChanged[1].totalWaves).toBe(10)
		Harness.expect(world.waveChanged[1].isEndless).toBeFalsey()
	end)

	Harness.it("falls back to the normal difficulty for an unknown difficulty id", function()
		local world = newWorld()
		Harness.expect(WaveRunner.startWave("hell")).toBeTruthy()
		WaveRunner.update(0)
		Harness.expect(world.spawns[1].difficulty.id).toBe("normal")
	end)

	Harness.it("rejects starting a second wave while one is active", function()
		local world = newWorld()
		WaveRunner.startWave("normal")
		Harness.expect(WaveRunner.startWave("normal")).toBeFalsey()
		Harness.expect(WaveRunner.getWaveNumber()).toBe(1)
	end)

	Harness.it("spawns respecting interval timing", function()
		local world = newWorld()
		WaveRunner.startWave("normal") -- 6 raiders, interval 1.0, delay 0
		WaveRunner.update(0) -- first spawn fires immediately (delay 0)
		Harness.expect(#world.spawns).toBe(1)
		WaveRunner.update(0.9)
		Harness.expect(#world.spawns).toBe(1)
		WaveRunner.update(0.1)
		Harness.expect(#world.spawns).toBe(2)
	end)

	Harness.it("respects the maxEnemiesAlive cap and resumes spawning as enemies die", function()
		local world = newWorld({ maxEnemiesAlive = 2 })
		WaveRunner.startWave("normal")
		WaveRunner.update(10)
		Harness.expect(#world.spawns).toBe(2)
		Harness.expect(WaveRunner.getPendingSpawnCount()).toBe(4)
		-- One enemy dies; the scheduler resumes on the next tick.
		world.alive -= 1
		WaveRunner.onEnemyRemoved(world.spawns[1], "death")
		WaveRunner.update(0)
		Harness.expect(#world.spawns).toBe(3)
		Harness.expect(WaveRunner.getPendingSpawnCount()).toBe(3)
	end)
end)

Harness.describe("WaveRunner clear detection", function()
	Harness.it("clears a wave only after every enemy spawned and was removed", function()
		local world = newWorld()
		WaveRunner.startWave("normal")
		WaveRunner.update(1e9) -- all 6 spawned
		Harness.expect(#world.clears).toBe(0)
		for index = 1, 5 do
			world.alive -= 1
			WaveRunner.onEnemyRemoved(world.spawns[index], "death")
		end
		WaveRunner.update(0)
		Harness.expect(#world.clears).toBe(0) -- one enemy still alive
		world.alive -= 1
		WaveRunner.onEnemyRemoved(world.spawns[6], "death")
		WaveRunner.update(0)
		Harness.expect(#world.clears).toBe(1)
		Harness.expect(world.clears[1]).toBeFalsey() -- wave 1 is not final
	end)

	Harness.it("ignores enemies removed from other waves", function()
		local world = newWorld()
		WaveRunner.startWave("normal")
		WaveRunner.update(1e9)
		for _, record in ipairs(world.spawns) do
			world.alive -= 1
			WaveRunner.onEnemyRemoved({ waveNumber = 0 }, "death") -- foreign enemy
		end
		WaveRunner.update(0)
		Harness.expect(#world.clears).toBe(0)
	end)

	Harness.it("credits the exact story bonuses and clears all 10 story waves", function()
		local world = newWorld()
		local bonuses = {}
		for waveNumber = 1, 10 do
			Harness.expect(startAndClear(world)).toBeTruthy()
			table.insert(bonuses, WavesConfig.Maps.kircholm1605.waves[waveNumber].rewardBonus)
		end
		Harness.expect(WaveRunner.getWaveNumber()).toBe(10)
		Harness.expect(#world.clears).toBe(10)
		Harness.expect(world.clears[10]).toBeTruthy() -- final story wave
		for index = 2, 9 do
			Harness.expect(world.clears[index]).toBeFalsey()
		end
		-- Wave 1 has bonus 0 (not credited); the rest match the config table.
		Harness.expect(#world.bonuses).toBe(9)
		local bonusIndex = 1
		for waveNumber = 2, 10 do
			Harness.expect(world.bonuses[bonusIndex]).toBe(bonuses[waveNumber])
			bonusIndex += 1
		end
	end)

	Harness.it("never starts a wave past the story waves when endless is disabled", function()
		local world = newWorld()
		for _ = 1, 10 do
			startAndClear(world)
		end
		Harness.expect(WaveRunner.startWave("normal")).toBeFalsey()
		Harness.expect(WaveRunner.getWaveNumber()).toBe(10)
		Harness.expect(WaveRunner.getIsEndless()).toBeFalsey()
	end)
end)

Harness.describe("WaveRunner endless mode", function()
	Harness.it("generates endless waves from the last story wave when enabled", function()
		local world = newWorld({ endlessEnabled = true })
		for _ = 1, 10 do
			startAndClear(world)
		end
		-- With endless on, wave 10 is not final.
		Harness.expect(world.clears[10]).toBeFalsey()

		Harness.expect(WaveRunner.startWave("normal")).toBeTruthy()
		Harness.expect(WaveRunner.getWaveNumber()).toBe(11)
		Harness.expect(WaveRunner.getIsEndless()).toBeTruthy()
		WaveRunner.update(1e9)

		local wave11Spawns = {}
		for _, record in ipairs(world.spawns) do
			if record.waveNumber == 11 then
				table.insert(wave11Spawns, record)
			end
		end
		-- Base wave 10 (boss 2, heavy 8) + countGrowth 0 on the first generated wave.
		Harness.expect(#wave11Spawns).toBe(10)
		Harness.expect(wave11Spawns[1].endless).toBeTruthy()

		-- Clear wave 11: endless reward = floor(180 * 1.12^0) = 180.
		for _, record in ipairs(wave11Spawns) do
			world.alive -= 1
			WaveRunner.onEnemyRemoved(record, "death")
		end
		WaveRunner.update(0)
		Harness.expect(world.bonuses[#world.bonuses]).toBe(180)

		-- Wave 12 adds countGrowth 2 to every spawn group.
		WaveRunner.startWave("normal")
		Harness.expect(WaveRunner.getPendingSpawnCount()).toBe(14) -- (2+2) + (8+2)
	end)

	Harness.it("generated wave spawn counts grow monotonically", function()
		local world = newWorld({ endlessEnabled = true })
		for _ = 1, 10 do
			startAndClear(world)
		end
		WaveRunner.startWave("normal") -- wave 11
		WaveRunner.update(1e9)
		local wave11Count = 0
		for _, record in ipairs(world.spawns) do
			if record.waveNumber == 11 then
				wave11Count += 1
			end
		end
		for _, record in ipairs(world.spawns) do
			if record.waveNumber == 11 then
				world.alive -= 1
				WaveRunner.onEnemyRemoved(record, "death")
			end
		end
		WaveRunner.update(0)
		WaveRunner.startWave("normal") -- wave 12
		Harness.expect(WaveRunner.getPendingSpawnCount() > wave11Count).toBeTruthy()
	end)
end)

Harness.describe("WaveRunner overlapping waves (callNextWave)", function()
	Harness.it("allows calling wave 2 while wave 1 is active and clears only after both finish", function()
		local world = newWorld()
		WaveRunner.startWave("normal")
		WaveRunner.update(1e9) -- spawn all 6 wave 1 raiders
		Harness.expect(WaveRunner.callNextWave("normal")).toBeTruthy()
		Harness.expect(WaveRunner.getWaveNumber()).toBe(2)
		WaveRunner.update(1e9) -- spawn all 8 wave 2 raiders

		-- Remove wave 1 enemies first: wave 2 is still alive so phase does not clear yet.
		for _, record in ipairs(world.spawns) do
			if record.waveNumber == 1 then
				world.alive -= 1
				WaveRunner.onEnemyRemoved(record, "death")
			end
		end
		WaveRunner.update(0)
		Harness.expect(#world.clears).toBe(0)

		-- Remove wave 2 enemies: wave 2 bonus pays and onWaveCleared fires once.
		for _, record in ipairs(world.spawns) do
			if record.waveNumber == 2 then
				world.alive -= 1
				WaveRunner.onEnemyRemoved(record, "death")
			end
		end
		WaveRunner.update(0)
		Harness.expect(#world.clears).toBe(1)
		Harness.expect(world.bonuses[#world.bonuses]).toBe(20)
	end)
end)
