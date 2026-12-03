--[[
	game_loop_spec.luau — GameLoop phase state machine and sim driver with
	injected doubles (headless). Covers: illegal transition rejection, wave
	resolution (Defeat on 0 lives even for a final wave, Victory only on a
	final wave with lives left), leak accounting + clamps, speed tier
	enforcement, intermission timing, and full restart.
]]

local Harness = require("../harness")
local GameLoop = require("../../src/server/GameLoop")
local Config = require("../../src/shared/engine/Config")

local UnitsConfig = require("../../src/shared/engine/config/UnitsConfig")
local EnemiesConfig = require("../../src/shared/engine/config/EnemiesConfig")
local WavesConfig = require("../../src/shared/engine/config/WavesConfig")
local MapsConfig = require("../../src/shared/engine/config/MapsConfig")
local BalanceConfig = require("../../src/shared/engine/config/BalanceConfig")
local FactionsConfig = require("../../src/shared/engine/config/FactionsConfig")
local SkinsConfig = require("../../src/shared/engine/config/SkinsConfig")

local CONFIGS = Config.fromModules(UnitsConfig, EnemiesConfig, WavesConfig, MapsConfig, BalanceConfig, FactionsConfig, SkinsConfig)

local function makeRemote(log)
	return {
		FireAllClients = function(_, payload)
			table.insert(log, payload)
		end,
	}
end

-- Fresh world per test: GameLoop.init + recording doubles.
local function newWorld(overrides)
	overrides = overrides or {}
	local world = {
		broadcasts = {},
		startedWaves = {},
		restartCalls = {},
		runnerUpdates = 0,
		enemyUpdates = 0,
		unitUpdates = 0,
		economyBroadcasts = {},
		ledger = {
			factionId = overrides.factionId or nil,
			difficulty = nil,
			joined = true,
			manpower = 250,
		},
	}
	world.snapshotUnits = overrides.snapshotUnits or {}
	local deps = {
		remotes = {
			PhaseChanged = makeRemote(world.broadcasts),
			GameResult = makeRemote(world.broadcasts),
			LivesChanged = makeRemote(world.broadcasts),
			SpeedChanged = makeRemote(world.broadcasts),
			WaveChanged = makeRemote(world.broadcasts),
			UnitSold = makeRemote(world.broadcasts),
			EconomyChanged = {
				FireClient = function(_, payload)
					table.insert(world.broadcasts, { economy = payload })
				end,
			},
		},
		playerData = {
			getLedger = function()
				return world.ledger
			end,
			resetAll = function()
				-- Mirror the real PlayerData.resetAll contract: zero the ledger.
				world.ledger.factionId = nil
				world.ledger.difficulty = nil
				world.ledger.joined = false
				world.ledger.manpower = 0
				table.insert(world.restartCalls, "playerData.resetAll")
			end,
			getAllLedgers = function()
				return { world.ledger }
			end,
		},
		waveRunner = {
			startWave = function(difficultyId)
				table.insert(world.startedWaves, difficultyId)
				return true
			end,
			canStartWave = function()
				return overrides.canStartWave ~= false
			end,
			restart = function()
				table.insert(world.restartCalls, "waveRunner.restart")
			end,
			getTotalWaves = function()
				return 10
			end,
			update = function()
				world.runnerUpdates += 1
			end,
		},
		enemyService = {
			clearAll = function()
				table.insert(world.restartCalls, "enemyService.clearAll")
			end,
			update = function()
				world.enemyUpdates += 1
			end,
		},
		unitService = {
			getSnapshot = function()
				return world.snapshotUnits
			end,
			clearAll = function()
				-- Marker so tests can prove UnitSold fires before the
				-- registry is cleared.
				table.insert(world.broadcasts, { unitClearAll = true })
				table.insert(world.restartCalls, "unitService.clearAll")
			end,
			update = function()
				world.unitUpdates += 1
			end,
		},
		economyService = {
			broadcastManpower = function(ledger)
				table.insert(world.economyBroadcasts, ledger)
			end,
		},
		mapLoader = {
			rebuild = function()
				table.insert(world.restartCalls, "mapLoader.rebuild")
			end,
		},
	}
	GameLoop.init(CONFIGS, deps)
	world.deps = deps
	return world
end

Harness.describe("GameLoop state machine", function()
	local LEGAL = {
		["Lobby|Building"] = true,
		["Building|Defending"] = true,
		["Defending|Intermission"] = true,
		["Defending|Victory"] = true,
		["Defending|Defeat"] = true,
		["Intermission|Building"] = true,
		["Victory|Lobby"] = true,
		["Defeat|Lobby"] = true,
	}
	local PHASES = { "Lobby", "Building", "Defending", "Intermission", "Victory", "Defeat" }

	Harness.it("canTransition allows exactly the planned phase edges", function()
		for _, from in ipairs(PHASES) do
			for _, to in ipairs(PHASES) do
				local expected = LEGAL[from .. "|" .. to] == true
				Harness.expect(GameLoop.canTransition(from, to)).toBe(expected)
			end
		end
	end)

	Harness.it("setPhase rejects an illegal transition and keeps the current phase", function()
		local world = newWorld()
		Harness.expect(GameLoop.getPhase()).toBe("Lobby")
		Harness.expect(GameLoop.setPhase("Defending")).toBeFalsey()
		Harness.expect(GameLoop.getPhase()).toBe("Lobby")
		Harness.expect(#world.broadcasts).toBe(0)
	end)

	Harness.it("setPhase broadcasts PhaseChanged on a legal transition", function()
		local world = newWorld()
		Harness.expect(GameLoop.setPhase("Building")).toBeTruthy()
		Harness.expect(GameLoop.getPhase()).toBe("Building")
		Harness.expect(#world.broadcasts).toBe(1)
		Harness.expect(world.broadcasts[1].phase).toBe("Building")
	end)
end)

Harness.describe("GameLoop building entry", function()
	Harness.it("enterBuilding is rejected without a chosen faction", function()
		local world = newWorld()
		Harness.expect(GameLoop.enterBuilding({ UserId = 1 })).toBeFalsey()
		Harness.expect(GameLoop.getPhase()).toBe("Lobby")
	end)

	Harness.it("enterBuilding is rejected outside Lobby", function()
		local world = newWorld({ factionId = "plc" })
		GameLoop.setPhase("Building")
		Harness.expect(GameLoop.enterBuilding({ UserId = 1 })).toBeFalsey()
	end)

	Harness.it("enterBuilding moves Lobby to Building when a faction is chosen", function()
		local world = newWorld({ factionId = "plc" })
		Harness.expect(GameLoop.enterBuilding({ UserId = 1 })).toBeTruthy()
		Harness.expect(GameLoop.getPhase()).toBe("Building")
	end)
end)

Harness.describe("GameLoop wave flow", function()
	Harness.it("startWave outside Building returns false without starting the runner", function()
		local world = newWorld()
		Harness.expect(GameLoop.startWave("normal")).toBeFalsey()
		Harness.expect(#world.startedWaves).toBe(0)
	end)

	Harness.it("startWave transitions to Defending and delegates the difficulty", function()
		local world = newWorld()
		GameLoop.setPhase("Building")
		Harness.expect(GameLoop.startWave("nightmare")).toBeTruthy()
		Harness.expect(GameLoop.getPhase()).toBe("Defending")
		Harness.expect(#world.startedWaves).toBe(1)
		Harness.expect(world.startedWaves[1]).toBe("nightmare")
	end)

	Harness.it("onWaveCleared ends in Defeat when lives hit 0 even on the final wave", function()
		local world = newWorld()
		GameLoop.setPhase("Building")
		GameLoop.onEnemyLeaked(20) -- no defeat yet: only checked while Defending
		GameLoop.setPhase("Defending")
		GameLoop.onWaveCleared(true)
		Harness.expect(GameLoop.getPhase()).toBe("Defeat")
	end)

	Harness.it("onWaveCleared ends in Victory when the final wave clears with lives left", function()
		local world = newWorld()
		GameLoop.setPhase("Building")
		GameLoop.setPhase("Defending")
		GameLoop.onWaveCleared(true)
		Harness.expect(GameLoop.getPhase()).toBe("Victory")
	end)

	Harness.it("onWaveCleared moves to Intermission on a non-final wave", function()
		local world = newWorld()
		GameLoop.setPhase("Building")
		GameLoop.setPhase("Defending")
		GameLoop.onWaveCleared(false)
		Harness.expect(GameLoop.getPhase()).toBe("Intermission")
	end)

	Harness.it("onWaveCleared ignores calls outside Defending", function()
		local world = newWorld()
		GameLoop.setPhase("Building")
		GameLoop.setPhase("Defending")
		GameLoop.onWaveCleared(false) -- -> Intermission
		GameLoop.onWaveCleared(false) -- ignored
		Harness.expect(GameLoop.getPhase()).toBe("Intermission")
	end)
end)

Harness.describe("GameLoop lives and defeat", function()
	Harness.it("onEnemyLeaked floors the damage and clamps lives at 0", function()
		local world = newWorld()
		GameLoop.onEnemyLeaked(1.9) -- floor(1.9) = 1
		Harness.expect(GameLoop.getLives()).toBe(19)
		GameLoop.onEnemyLeaked(999)
		Harness.expect(GameLoop.getLives()).toBe(0)
	end)

	Harness.it("onEnemyLeaked ends Defending immediately when lives reach 0", function()
		local world = newWorld()
		GameLoop.setPhase("Building")
		GameLoop.setPhase("Defending")
		GameLoop.onEnemyLeaked(20)
		Harness.expect(GameLoop.getPhase()).toBe("Defeat")
	end)

	Harness.it("onEnemyLeaked broadcasts the updated lives", function()
		local world = newWorld()
		GameLoop.onEnemyLeaked(5)
		Harness.expect(#world.broadcasts).toBe(1)
		Harness.expect(world.broadcasts[1].lives).toBe(15)
	end)

	Harness.it("onEnemyKilled ends Defending when lives are already 0", function()
		local world = newWorld()
		GameLoop.setPhase("Building")
		GameLoop.onEnemyLeaked(20) -- lives 0 while not Defending
		GameLoop.setPhase("Defending")
		GameLoop.onEnemyKilled()
		Harness.expect(GameLoop.getPhase()).toBe("Defeat")
	end)
end)

Harness.describe("GameLoop speed", function()
	Harness.it("setSpeed rejects negative, zero and oversized multipliers", function()
		local world = newWorld()
		Harness.expect(GameLoop.setSpeed(-1)).toBeFalsey()
		Harness.expect(GameLoop.setSpeed(0)).toBeFalsey()
		Harness.expect(GameLoop.setSpeed(1.5)).toBeFalsey()
		Harness.expect(GameLoop.setSpeed(999)).toBeFalsey()
		Harness.expect(GameLoop.getSpeed()).toBe(1)
		Harness.expect(#world.broadcasts).toBe(0)
	end)

	Harness.it("setSpeed accepts a configured tier and broadcasts SpeedChanged", function()
		local world = newWorld()
		Harness.expect(GameLoop.setSpeed(2)).toBeTruthy()
		Harness.expect(GameLoop.getSpeed()).toBe(2)
		Harness.expect(#world.broadcasts).toBe(1)
		Harness.expect(world.broadcasts[1].multiplier).toBe(2)
	end)
end)

Harness.describe("GameLoop simulation", function()
	local function toIntermission(world)
		GameLoop.setPhase("Building")
		GameLoop.setPhase("Defending")
		GameLoop.onWaveCleared(false)
	end

	Harness.it("returns to Building when the intermission timer expires", function()
		local world = newWorld()
		toIntermission(world)
		Harness.expect(GameLoop.getPhase()).toBe("Intermission")
		GameLoop.tick(CONFIGS.balance.intermissionDuration)
		Harness.expect(GameLoop.getPhase()).toBe("Building")
	end)

	Harness.it("update scales sim dt by the speed multiplier so timing matches real time", function()
		local world = newWorld()
		toIntermission(world)
		GameLoop.setSpeed(2)
		GameLoop.update(CONFIGS.balance.intermissionDuration / 2) -- 5s real * 2 = 10s sim
		Harness.expect(GameLoop.getPhase()).toBe("Building")
	end)

	Harness.it("does not advance combat services outside Defending", function()
		local world = newWorld()
		toIntermission(world)
		GameLoop.tick(1)
		Harness.expect(world.runnerUpdates).toBe(0)
		Harness.expect(world.enemyUpdates).toBe(0)
		Harness.expect(world.unitUpdates).toBe(0)
	end)

	Harness.it("restart resets lives, phase and speed and delegates cleanup to every service", function()
		local world = newWorld()
		GameLoop.setPhase("Building")
		GameLoop.setPhase("Defending")
		GameLoop.onEnemyLeaked(7)
		GameLoop.setSpeed(2)
		GameLoop.finish("Defeat")
		GameLoop.restart()
		Harness.expect(GameLoop.getPhase()).toBe("Lobby")
		Harness.expect(GameLoop.getLives()).toBe(20)
		Harness.expect(GameLoop.getSpeed()).toBe(1)
		for _, expected in ipairs({
			"waveRunner.restart",
			"enemyService.clearAll",
			"unitService.clearAll",
			"playerData.resetAll",
			"mapLoader.rebuild",
		}) do
			local found = false
			for _, call in ipairs(world.restartCalls) do
				if call == expected then
					found = true
					break
				end
			end
			Harness.expect(found).toBeTruthy()
		end
	end)

	Harness.it("skipWave skips Intermission via Building to Defending", function()
		local world = newWorld()
		toIntermission(world)
		Harness.expect(GameLoop.getPhase()).toBe("Intermission")
		Harness.expect(GameLoop.skipWave("normal")).toBeTruthy()
		Harness.expect(GameLoop.getPhase()).toBe("Defending")
		Harness.expect(#world.startedWaves).toBe(1)
		Harness.expect(world.startedWaves[1]).toBe("normal")
	end)
end)
