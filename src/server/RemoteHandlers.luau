--[[
	RemoteHandlers.luau — connects and validates every remote (server).
	Two-layer validation:
	  1. pure Validation.luau for payload shape + config membership,
	  2. state predicates + PlacementValidator here (phase, node occupancy
	     or freeform terrain clearance, ownership, affordability, unlock).
]]

local function requirePath(relative)
	if script ~= nil then
		local node
		if string.sub(relative, 1, 7) == "shared/" then
			node = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
			relative = string.sub(relative, 8)
		elseif string.sub(relative, 1, 7) == "server/" then
			node = script.Parent
			relative = string.sub(relative, 8)
		else
			error("RemoteHandlers: unexpected require path '" .. relative .. "'", 2)
		end
		for part in string.gmatch(relative, "[^/]+") do
			node = node:FindFirstChild(part)
			if node == nil then
				error("RemoteHandlers: missing require path segment '" .. part .. "'", 2)
			end
		end
		return require(node)
	end
	return require("../" .. relative)
end

local Validation = requirePath("shared/engine/Validation")
local EconomyMath = requirePath("shared/engine/EconomyMath")
local PlacementValidator = requirePath("shared/engine/PlacementValidator")

local RemoteHandlers = {}

local configs
local services
local remotes
local gameLoop
local playerData
local economyService
local unitService
local waveRunner
local mapLoader
local unlockService

local toggleSpeedLastCall = {}
local gameStateLastCall = {}
local gameStateCache = {}

local speedVote = { target = nil, voters = {} }
local startWaveVote = { voters = {} }
local skipWaveVote = { voters = {} }

local ALLOWED_PHASES = {
	PlaceUnit = { Building = true, Defending = true, Intermission = true },
	UpgradeUnit = { Building = true, Defending = true, Intermission = true },
	SellUnit = { Building = true, Defending = true, Intermission = true },
	SetTargetMode = { Building = true, Defending = true, Intermission = true },
}

local HANDLERS = {}

local function getActiveCount()
	if playerData.getActiveLedgers ~= nil then
		return #playerData.getActiveLedgers()
	end
	return 1
end

local function getRequiredVotes()
	local count = math.max(1, getActiveCount())
	if count <= 1 then
		return 1
	end
	local ratio = configs.balance.voteMajorityRatio or 0.5
	return math.min(count, math.floor(count * ratio) + 1)
end

local function countVotes(voters)
	local n = 0
	for userId, voted in pairs(voters) do
		if voted then
			if playerData.getLedgerByUserId ~= nil then
				local l = playerData.getLedgerByUserId(userId)
				if l ~= nil and l.joined == true then
					n += 1
				end
			else
				n += 1
			end
		end
	end
	return n
end

local function broadcastVote(kind, target, count, required)
	if remotes ~= nil and remotes.VoteUpdated ~= nil and remotes.VoteUpdated.FireAllClients ~= nil then
		remotes.VoteUpdated:FireAllClients({
			kind = kind,
			target = target,
			votes = count,
			required = required,
		})
	end
end

local function clearWaveVotes()
	local req = getRequiredVotes()
	if next(startWaveVote.voters) ~= nil then
		startWaveVote = { voters = {} }
		broadcastVote("startWave", nil, 0, req)
	end
	if next(skipWaveVote.voters) ~= nil then
		skipWaveVote = { voters = {} }
		broadcastVote("skipWave", nil, 0, req)
	end
end

local function clearSpeedVote()
	if speedVote.target ~= nil or next(speedVote.voters) ~= nil then
		speedVote = { target = nil, voters = {} }
		broadcastVote("speed", nil, 0, getRequiredVotes())
	end
end

function RemoteHandlers.init(cfgs, deps)
	configs = cfgs
	services = deps
	remotes = deps.remotes
	gameLoop = deps.gameLoop
	playerData = deps.playerData
	economyService = deps.economyService
	unitService = deps.unitService
	waveRunner = deps.waveRunner
	mapLoader = deps.mapLoader
	unlockService = deps.unlockService
	toggleSpeedLastCall = {}
	gameStateLastCall = {}
	gameStateCache = {}
	speedVote = { target = nil, voters = {} }
	startWaveVote = { voters = {} }
	skipWaveVote = { voters = {} }
	RemoteHandlers.connect(deps.remotes)
end

-- ---------- state predicates + handlers ----------

HANDLERS.SelectFaction = function(player, payload)
	if gameLoop.getPhase() ~= "Lobby" then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.factionId ~= nil then
		return
	end
	playerData.setFaction(player, payload.factionId)
end

HANDLERS.SelectDifficulty = function(player, payload)
	if gameLoop.getPhase() ~= "Lobby" then
		return
	end
	playerData.setDifficulty(player, payload.difficulty)
end

HANDLERS.SelectMode = function(player, payload)
	if gameLoop.getPhase() ~= "Lobby" then
		return
	end
	playerData.setMode(player, payload.modeId)
	if waveRunner.setMode ~= nil then
		waveRunner.setMode(payload.modeId)
	end
end

HANDLERS.SelectMap = function(player, payload)
	if gameLoop.getPhase() ~= "Lobby" then
		return
	end
	if mapLoader ~= nil and not mapLoader.selectMap(payload.mapId) then
		return
	end
	if playerData.setMap ~= nil then
		playerData.setMap(player, payload.mapId)
	end
	if waveRunner.setCurrentMap ~= nil then
		waveRunner.setCurrentMap(payload.mapId)
	end
	if gameLoop.applyMap ~= nil then
		gameLoop.applyMap(payload.mapId)
	end
end

HANDLERS.SummonUnit = function(player)
	local phase = gameLoop.getPhase()
	if phase ~= "Lobby" and phase ~= "Intermission" then
		return
	end
	if unlockService == nil then
		return
	end
	local result = unlockService.summon(player)
	if result == nil then
		return
	end
	local broadcastPayload = {
		unitId = result.unitId,
		isDuplicate = result.isDuplicate,
		refund = result.refund,
	}
	if remotes ~= nil and remotes.SummonResult ~= nil and remotes.SummonResult.FireClient ~= nil then
		remotes.SummonResult:FireClient(player, broadcastPayload)
	end
	if not result.isDuplicate and remotes ~= nil and remotes.UnitUnlocked ~= nil and remotes.UnitUnlocked.FireClient ~= nil then
		remotes.UnitUnlocked:FireClient(player, { unitId = result.unitId })
	end
end

HANDLERS.EnterBuilding = function(player)
	if gameLoop.getPhase() ~= "Lobby" then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.factionId == nil then
		return
	end
	if not ledger.joined and playerData.getActiveLedgers ~= nil and configs.balance.maxPlayers ~= nil then
		if #playerData.getActiveLedgers() >= configs.balance.maxPlayers then
			return
		end
	end
	if ledger.difficulty == nil then
		ledger.difficulty = configs.balance.defaultDifficultyId
	end
	ledger.joined = true
	ledger.manpower = configs.balance.startingManpower
	if economyService.broadcastManpower ~= nil then
		economyService.broadcastManpower(ledger)
	end
	gameLoop.enterBuilding(player)
end

HANDLERS.StartWave = function(player)
	if gameLoop.getPhase() ~= "Building" then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.joined ~= true then
		return
	end
	if waveRunner.canStartWave ~= nil and not waveRunner.canStartWave(ledger.difficulty) then
		return
	end
	local userId = tostring(player.UserId)
	startWaveVote.voters[userId] = true
	local count = countVotes(startWaveVote.voters)
	local required = getRequiredVotes()
	if count >= required then
		startWaveVote = { voters = {} }
		broadcastVote("startWave", nil, 0, required)
		local difficultyId = ledger.difficulty or configs.balance.defaultDifficultyId
		gameLoop.startWave(difficultyId)
	else
		broadcastVote("startWave", nil, count, required)
	end
end

HANDLERS.SkipWave = function(player)
	local phase = gameLoop.getPhase()
	if phase ~= "Intermission" and phase ~= "Defending" then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.joined ~= true then
		return
	end
	local difficultyId = ledger.difficulty or configs.balance.defaultDifficultyId
	if waveRunner.canCallNextWave ~= nil and not waveRunner.canCallNextWave(difficultyId) then
		return
	end
	local userId = tostring(player.UserId)
	skipWaveVote.voters[userId] = true
	local count = countVotes(skipWaveVote.voters)
	local required = getRequiredVotes()
	if count >= required then
		skipWaveVote = { voters = {} }
		broadcastVote("skipWave", nil, 0, required)
		if gameLoop.skipWave ~= nil then
			gameLoop.skipWave(difficultyId)
		end
	else
		broadcastVote("skipWave", nil, count, required)
	end
end

HANDLERS.PlaceUnit = function(player, payload)
	if ALLOWED_PHASES.PlaceUnit[gameLoop.getPhase()] == nil then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.joined ~= true then
		return
	end
	local maxUnits = configs.balance.maxUnitsPerPlayer
	if maxUnits ~= nil and ledger.units ~= nil and #ledger.units >= maxUnits then
		return
	end
	local unitConfig = configs.units[payload.unitId]
	if unlockService ~= nil then
		if not unlockService.isUnlocked(player, payload.unitId) then
			return
		end
	elseif unitConfig.unlock == nil or unitConfig.unlock.unlockedByDefault ~= true then
		return
	end

	if payload.nodeId ~= nil then
		if unitService.isNodeOccupied(payload.nodeId) then
			return
		end
	elseif payload.position ~= nil then
		local activeMap = (mapLoader ~= nil and mapLoader.getMapConfig ~= nil and mapLoader.getMapConfig())
			or configs.maps[configs.defaultMapId]
		local placedPositions = unitService.getPlacedPositions ~= nil and unitService.getPlacedPositions() or {}
		local check = PlacementValidator.validatePosition(payload.position, activeMap, placedPositions, configs.balance)
		if not check.ok then
			return
		end
	else
		return
	end

	local cost = unitConfig.cost
	if not economyService.canAfford(player, cost) then
		return
	end
	if not economyService.spend(player, cost) then
		return
	end
	local unitInstanceId = unitService.place(payload.unitId, payload.nodeId, player, payload.position)
	if unitInstanceId ~= nil then
		playerData.addUnit(player, unitInstanceId)
	else
		economyService.refund(player, cost)
	end
end

HANDLERS.UpgradeUnit = function(player, payload)
	if ALLOWED_PHASES.UpgradeUnit[gameLoop.getPhase()] == nil then
		return
	end
	local record = unitService.getUnit(payload.unitInstanceId)
	if record == nil then
		return
	end
	if record.ownerId ~= tostring(player.UserId) then
		return
	end
	local unitConfig = configs.units[record.unitId]
	if unitConfig == nil then
		return
	end
	if record.level >= unitConfig.upgrade.maxLevel then
		return
	end
	local cost = EconomyMath.upgradeCost(unitConfig, record.level + 1)
	if not economyService.canAfford(player, cost) then
		return
	end
	if not economyService.spend(player, cost) then
		return
	end
	unitService.upgrade(payload.unitInstanceId)
end

HANDLERS.SetTargetMode = function(player, payload)
	if ALLOWED_PHASES.SetTargetMode[gameLoop.getPhase()] == nil then
		return
	end
	local record = unitService.getUnit(payload.unitInstanceId)
	if record == nil then
		return
	end
	if record.ownerId ~= tostring(player.UserId) then
		return
	end
	if unitService.setTargetMode ~= nil then
		unitService.setTargetMode(payload.unitInstanceId, payload.targetMode)
	end
end

HANDLERS.SellUnit = function(player, payload)
	if ALLOWED_PHASES.SellUnit[gameLoop.getPhase()] == nil then
		return
	end
	local record = unitService.getUnit(payload.unitInstanceId)
	if record == nil then
		return
	end
	if record.ownerId ~= tostring(player.UserId) then
		return
	end
	local unitConfig = configs.units[record.unitId]
	local refund = EconomyMath.sellRefund(unitConfig, record.level)
	local freed = unitService.sell(payload.unitInstanceId)
	if freed ~= nil then
		playerData.removeUnit(player, payload.unitInstanceId)
		if refund > 0 then
			economyService.refund(player, refund)
		end
	end
end

HANDLERS.ToggleSpeed = function(player, payload)
	local ledger = playerData.getLedger(player)
	if ledger == nil or (playerData.getActiveLedgers ~= nil and ledger.joined ~= true) then
		return
	end
	local userId = tostring(player.UserId)
	local cooldown = configs.balance.toggleSpeedCooldown
	local lastCall = toggleSpeedLastCall[userId]
	if lastCall ~= nil and os.clock() - lastCall < cooldown then
		return
	end
	toggleSpeedLastCall[userId] = os.clock()

	if speedVote.target ~= payload.multiplier then
		speedVote = { target = payload.multiplier, voters = {} }
	end
	speedVote.voters[userId] = true
	local count = countVotes(speedVote.voters)
	local required = getRequiredVotes()
	if count >= required then
		speedVote = { target = nil, voters = {} }
		broadcastVote("speed", nil, 0, required)
		gameLoop.setSpeed(payload.multiplier)
	else
		broadcastVote("speed", payload.multiplier, count, required)
	end
end

HANDLERS.RestartGame = function(player)
	local phase = gameLoop.getPhase()
	if phase ~= "Victory" and phase ~= "Defeat" then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.joined ~= true then
		return
	end
	gameLoop.restart()
end

HANDLERS.GetGameState = function(player)
	local userId = tostring(player.UserId)
	local interval = configs.balance.gameStateThrottleInterval
	local lastCall = gameStateLastCall[userId]
	if lastCall ~= nil and os.clock() - lastCall < interval then
		return gameStateCache[userId]
	end
	local ledger = playerData.getLedger(player)
	local snapshot = {
		phase = gameLoop.getPhase(),
		manpower = ledger.manpower,
		lives = gameLoop.getLives(),
		waveNumber = waveRunner.getWaveNumber(),
		totalWaves = waveRunner.getTotalWaves(),
		isEndless = waveRunner.getIsEndless(),
		difficulty = ledger.difficulty,
		factionId = ledger.factionId,
		mode = waveRunner.getMode ~= nil and waveRunner.getMode() or "story",
		mapId = mapLoader ~= nil and mapLoader.getCurrentMapId ~= nil and mapLoader.getCurrentMapId() or configs.defaultMapId,
		unlockedUnits = unlockService ~= nil and unlockService.getUnlockedUnitIds(player) or {},
		units = unitService.getSnapshot(),
		speed = gameLoop.getSpeed(),
		maxPlayers = configs.balance.maxPlayers,
		maxUnitsPerPlayer = configs.balance.maxUnitsPerPlayer,
		activePlayers = getActiveCount(),
	}
	gameStateLastCall[userId] = os.clock()
	gameStateCache[userId] = snapshot
	return snapshot
end

function RemoteHandlers.onPhaseChanged(_newPhase)
	clearWaveVotes()
end

function RemoteHandlers.onPlayerRemoved(player)
	local userId = tostring(player.UserId)
	startWaveVote.voters[userId] = nil
	skipWaveVote.voters[userId] = nil
	speedVote.voters[userId] = nil

	local req = getRequiredVotes()
	if gameLoop.getPhase() == "Building" and next(startWaveVote.voters) ~= nil then
		local count = countVotes(startWaveVote.voters)
		if count >= req then
			startWaveVote = { voters = {} }
			broadcastVote("startWave", nil, 0, req)
			gameLoop.startWave(configs.balance.defaultDifficultyId)
		else
			broadcastVote("startWave", nil, count, req)
		end
	end
	if (gameLoop.getPhase() == "Intermission" or gameLoop.getPhase() == "Defending") and next(skipWaveVote.voters) ~= nil then
		local count = countVotes(skipWaveVote.voters)
		if count >= req and gameLoop.skipWave ~= nil then
			skipWaveVote = { voters = {} }
			broadcastVote("skipWave", nil, 0, req)
			gameLoop.skipWave(configs.balance.defaultDifficultyId)
		else
			broadcastVote("skipWave", nil, count, req)
		end
	end
	if speedVote.target ~= nil then
		local count = countVotes(speedVote.voters)
		if count >= req then
			local target = speedVote.target
			speedVote = { target = nil, voters = {} }
			broadcastVote("speed", nil, 0, req)
			gameLoop.setSpeed(target)
		else
			broadcastVote("speed", speedVote.target, count, req)
		end
	end
end

function RemoteHandlers.onGameReset()
	gameStateLastCall = {}
	gameStateCache = {}
	clearWaveVotes()
	clearSpeedVote()
end

function RemoteHandlers.dispatch(remoteName, player, payload)
	local validation = Validation.validate(remoteName, payload, configs)
	if not validation.ok then
		return nil
	end
	local handler = HANDLERS[remoteName]
	if handler == nil then
		return nil
	end
	return handler(player, payload)
end

function RemoteHandlers.connect(remotesFolder)
	local isDev = false
	if game ~= nil then
		local runService = game:GetService("RunService")
		isDev = runService:IsStudio()
	end
	for _, remoteName in ipairs(Validation.RemoteNames) do
		local remote = remotesFolder:FindFirstChild(remoteName)
		if remote == nil then
			continue
		end
		if remote:IsA("RemoteFunction") then
			remote.OnServerInvoke = function(player, payload)
				local ok, result = pcall(RemoteHandlers.dispatch, remoteName, player, payload)
				if not ok then
					if isDev then
						warn("[TowerDefense] " .. remoteName .. " handler error: " .. tostring(result))
					end
					return nil
				end
				return result
			end
		elseif remote:IsA("RemoteEvent") then
			remote.OnServerEvent:Connect(function(player, payload)
				local ok, err = pcall(RemoteHandlers.dispatch, remoteName, player, payload)
				if not ok and isDev then
					warn("[TowerDefense] " .. remoteName .. " handler error: " .. tostring(err))
				end
			end)
		end
	end
end

return RemoteHandlers
