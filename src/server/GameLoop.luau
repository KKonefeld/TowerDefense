--[[
	GameLoop.luau — phase state machine + fixed-step sim driver (server).
]]

local GameLoop = {}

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
local speedMultiplier = 1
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
	if services.remoteHandlers ~= nil and services.remoteHandlers.onPhaseChanged ~= nil then
		services.remoteHandlers.onPhaseChanged(phase)
	end
	remotes.PhaseChanged:FireAllClients({ phase = phase })
	return true
end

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

function GameLoop.skipWave(difficultyId)
	if difficultyId == nil then
		difficultyId = configs.balance.defaultDifficultyId
	end
	if phase == "Intermission" then
		if services.waveRunner.canCallNextWave ~= nil and not services.waveRunner.canCallNextWave(difficultyId) then
			return false
		end
		if not GameLoop.setPhase("Building") then
			return false
		end
		return GameLoop.startWave(difficultyId)
	elseif phase == "Defending" then
		if services.waveRunner.callNextWave ~= nil then
			return services.waveRunner.callNextWave(difficultyId)
		end
	end
	return false
end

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

function GameLoop.applyMap(mapId)
	local map = configs.maps[mapId]
	if map == nil then
		return false
	end
	lives = map.startLives
	remotes.LivesChanged:FireAllClients({ lives = lives })
	return true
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

function GameLoop.restart()
	for _, unit in ipairs(services.unitService.getSnapshot()) do
		remotes.UnitSold:FireAllClients({
			unitInstanceId = unit.id,
			nodeId = unit.nodeId,
		})
	end

	if services.waveRunner.resetToDefaults ~= nil then
		services.waveRunner.resetToDefaults()
	else
		services.waveRunner.restart()
	end
	services.enemyService.clearAll()
	services.unitService.clearAll()
	services.playerData.resetAll()
	if services.mapLoader.reset ~= nil then
		services.mapLoader.reset()
	elseif services.mapLoader.rebuild ~= nil then
		services.mapLoader.rebuild()
	end

	lives = configs.maps[configs.defaultMapId].startLives
	speedMultiplier = 1
	intermissionTimer = 0
	accumulator = 0
	phase = "Lobby"

	for _, ledger in ipairs(services.playerData.getAllLedgers()) do
		services.economyService.broadcastManpower(ledger)
	end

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
			accumulator = 0
		end
	end)
end

function GameLoop.stop()
	if heartbeatConnection ~= nil then
		heartbeatConnection:Disconnect()
		heartbeatConnection = nil
	end
end

return GameLoop
