--[[
	GameLoop.luau — phase state machine + fixed-step sim driver (server).
	Phases: Lobby → Building → Defending → Intermission → (Building | Victory | Defeat).
	- Illegal transitions are impossible (setPhase is guarded by TRANSITIONS).
	- Defeat fires when lives <= 0, evaluated immediately after every leak or
	  kill, regardless of how many enemies are still alive.
	- Victory fires only when the final wave is cleared AND lives > 0 AND
	  endless.enabled == false (WaveRunner passes isFinal).
	- Sim runs on RunService.Heartbeat with a fixed simTickHz accumulator and
	  a simMaxCatchupTicks catch-up cap; the speed multiplier scales sim dt
	  only (math results identical at any speed).
	- restart() resets everything including faction/difficulty selections and
	  zeroes ledgers (re-join required); it broadcasts per-unit UnitSold and
	  per-player EconomyChanged so clients rebuild mirrors.
	Broadcasts: PhaseChanged, SpeedChanged, GameResult, LivesChanged,
	WaveChanged (reset), UnitSold + EconomyChanged (restart resync).
	update(dt) advances exactly one sim tick and is public for DevTests.
	stop() disconnects the heartbeat (DevTests only); start() is idempotent.
	TRANSITIONS / canTransition are pure (probe/test friendly).
]]

local GameLoop = {}

-- Lobby → Building → Defending → Intermission → (Building | Victory | Defeat).
-- Victory/Defeat only go back to Lobby via RestartGame.
GameLoop.TRANSITIONS = {
	Lobby = { Building = true },
	Building = { Defending = true },
	Defending = { Intermission = true, Victory = true, Defeat = true },
	Intermission = { Building = true },
	Victory = { Lobby = true },
	Defeat = { Lobby = true },
}

function GameLoop.canTransition(from, to)
	local allowed = GameLoop.TRANSITIONS[from]
	return allowed ~= nil and allowed[to] == true
end

local configs
local services
local remotes

local phase = "Lobby"
local lives = 0
local speedMultiplier = 1 -- identity tier; BalanceConfig tiers always include it (validated)
local accumulator = 0
local intermissionTimer = 0
local heartbeatConnection = nil

function GameLoop.init(cfgs, deps)
	configs = cfgs
	services = deps
	remotes = deps.remotes
	phase = "Lobby"
	lives = cfgs.maps[cfgs.defaultMapId].startLives
	speedMultiplier = 1
	accumulator = 0
	intermissionTimer = 0
end

function GameLoop.getPhase()
	return phase
end

-- DevTests readiness: true once init() has wired the services.
function GameLoop.isReady()
	return services ~= nil and remotes ~= nil
end

function GameLoop.getLives()
	return lives
end

function GameLoop.getSpeed()
	return speedMultiplier
end

function GameLoop.isSpeedMultiplierAllowed(multiplier)
	for _, tier in ipairs(configs.balance.speedMultiplierTiers) do
		if tier == multiplier then
			return true
		end
	end
	return false
end

-- Guarded transition; broadcasts PhaseChanged. Returns false on illegal
-- transitions (nothing changes).
function GameLoop.setPhase(newPhase)
	if phase == newPhase then
		return true
	end
	if not GameLoop.canTransition(phase, newPhase) then
		return false
	end
	phase = newPhase
	if phase == "Intermission" then
		intermissionTimer = configs.balance.intermissionDuration
	end
	remotes.PhaseChanged:FireAllClients({ phase = phase })
	return true
end

-- EnterBuilding: only from Lobby and only when the requesting player has
-- chosen a faction (RemoteHandlers also sets the default difficulty).
function GameLoop.enterBuilding(player)
	if phase ~= "Lobby" then
		return false
	end
	local ledger = services.playerData.getLedger(player)
	if ledger == nil or ledger.factionId == nil then
		return false
	end
	return GameLoop.setPhase("Building")
end

-- StartWave: Building → Defending, then WaveRunner takes over. A
-- pre-flight canStartWave check (difficulty + next-wave availability)
-- runs BEFORE setPhase so a failed start never soft-locks the phase.
function GameLoop.startWave(difficultyId)
	if phase ~= "Building" then
		return false
	end
	if difficultyId == nil then
		difficultyId = configs.balance.defaultDifficultyId
	end
	if not services.waveRunner.canStartWave(difficultyId) then
		return false
	end
	if not GameLoop.setPhase("Defending") then
		return false
	end
	return services.waveRunner.startWave(difficultyId)
end

-- Called by WaveRunner when the wave is cleared. isFinal = last story wave
-- cleared with endless disabled.
function GameLoop.onWaveCleared(isFinal)
	if phase ~= "Defending" then
		return
	end
	if lives <= 0 then
		GameLoop.finish("Defeat")
	elseif isFinal then
		GameLoop.finish("Victory")
	else
		GameLoop.setPhase("Intermission")
	end
end

function GameLoop.finish(result)
	if GameLoop.setPhase(result) then
		remotes.GameResult:FireAllClients({ result = result })
	end
end

-- Defeat is evaluated immediately after every leak or kill, regardless of
-- how many enemies are still alive.
function GameLoop.checkDefeat()
	if phase == "Defending" and lives <= 0 then
		GameLoop.finish("Defeat")
	end
end

function GameLoop.onEnemyLeaked(damage)
	lives -= math.floor(damage)
	if lives < 0 then
		lives = 0
	end
	remotes.LivesChanged:FireAllClients({ lives = lives })
	GameLoop.checkDefeat()
end

function GameLoop.onEnemyKilled()
	GameLoop.checkDefeat()
end

function GameLoop.setSpeed(multiplier)
	if not GameLoop.isSpeedMultiplierAllowed(multiplier) then
		return false
	end
	if speedMultiplier == multiplier then
		return true
	end
	speedMultiplier = multiplier
	remotes.SpeedChanged:FireAllClients({ multiplier = speedMultiplier })
	return true
end

-- Full reset (RestartGame / DevTests): waves, enemies, units, ledgers
-- (faction + difficulty selections included), map, lives, speed, phase.
-- Broadcasts per-unit UnitSold BEFORE clearing the registry and per-player
-- EconomyChanged (manpower 0) after ledgers are zeroed, so clients can
-- rebuild their mirrors from the authoritative state.
function GameLoop.restart()
	-- Resync: tell every client about each removed unit before the
	-- registry is cleared.
	for _, unit in ipairs(services.unitService.getSnapshot()) do
		remotes.UnitSold:FireAllClients({
			unitInstanceId = unit.id,
			nodeId = unit.nodeId,
		})
	end

	services.waveRunner.restart()
	services.enemyService.clearAll()
	services.unitService.clearAll()
	services.playerData.resetAll()
	services.mapLoader.rebuild()

	lives = configs.maps[configs.defaultMapId].startLives
	speedMultiplier = 1
	intermissionTimer = 0
	accumulator = 0
	phase = "Lobby"

	-- Resync: every ledger is now 0; push the authoritative value.
	for _, ledger in ipairs(services.playerData.getAllLedgers()) do
		services.economyService.broadcastManpower(ledger)
	end

	-- Restart invalidates the GetGameState throttle cache so the next
	-- snapshot is always rebuilt post-reset.
	if services.remoteHandlers ~= nil then
		services.remoteHandlers.onGameReset()
	end

	remotes.PhaseChanged:FireAllClients({ phase = phase })
	remotes.LivesChanged:FireAllClients({ lives = lives })
	remotes.SpeedChanged:FireAllClients({ multiplier = speedMultiplier })
	remotes.WaveChanged:FireAllClients({
		waveNumber = 0,
		totalWaves = services.waveRunner.getTotalWaves(),
		isEndless = false,
	})
end

-- One sim tick with speed-scaled dt. Public so DevTests can drive the loop
-- deterministically (same code path as Heartbeat).
function GameLoop.update(dt)
	GameLoop.tick(dt * speedMultiplier)
end

function GameLoop.tick(simDt)
	if phase == "Defending" then
		services.waveRunner.update(simDt)
	end
	if phase == "Defending" then
		services.enemyService.update(simDt)
	end
	if phase == "Defending" then
		services.unitService.update(simDt)
	end
	if phase == "Intermission" then
		intermissionTimer -= simDt
		if intermissionTimer <= 0 then
			GameLoop.setPhase("Building")
		end
	end
end

-- Heartbeat-driven fixed-step accumulator with a catch-up cap.
function GameLoop.start()
	if heartbeatConnection ~= nil then
		return
	end
	local simDt = 1 / configs.balance.simTickHz
	local maxCatchupTicks = configs.balance.simMaxCatchupTicks
	local runService = game:GetService("RunService")
	heartbeatConnection = runService.Heartbeat:Connect(function(rawDt)
		accumulator += rawDt
		local processed = 0
		while accumulator >= simDt and processed < maxCatchupTicks do
			GameLoop.update(simDt)
			accumulator -= simDt
			processed += 1
		end
		if accumulator >= simDt then
			accumulator = 0 -- drop excess dt beyond the catch-up cap
		end
	end)
end

-- Disconnects the heartbeat driver. Used only by DevTests (smoke) so they
-- can drive GameLoop.update deterministically without racing the live
-- loop. Idempotent.
function GameLoop.stop()
	if heartbeatConnection ~= nil then
		heartbeatConnection:Disconnect()
		heartbeatConnection = nil
	end
end

return GameLoop
