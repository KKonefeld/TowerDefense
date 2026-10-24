--[[
	RemoteHandlers.luau — connects and validates every remote (server).
	Two-layer validation per the plan:
	  1. pure Validation.luau for payload shape + config membership,
	  2. state predicates here (phase, node occupancy, ownerId == sender,
	     affordability from the server ledger).
	Every invalid request is rejected silently and never mutates state.
	Phase checks (§5 table):
	  SelectFaction / SelectDifficulty / EnterBuilding → Lobby
	  StartWave / PlaceUnit → Building
	  UpgradeUnit → Building | Defending | Intermission
	  SellUnit → Building | Intermission
	  ToggleSpeed → anytime (multiplier in speedMultiplierTiers, layer 1; per-player cooldown in BalanceConfig)
	  RestartGame → Victory | Defeat
	  GetGameState → read-only snapshot (per-player throttle interval in BalanceConfig)
	Join gate: PlaceUnit / StartWave / RestartGame additionally require the
	ledger to exist and ledger.joined == true (set by EnterBuilding, which
	also grants startingManpower). Spectators cannot place, start waves or
	reset the game.
]]

-- Dual-environment require: Roblox (ModuleScript tree) vs Lune (file paths).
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

local RemoteHandlers = {}

local configs
local services
local gameLoop
local playerData
local economyService
local unitService
local waveRunner

-- Per-player server-side rate-limit state (UserId string keys).
local toggleSpeedLastCall = {}
local gameStateLastCall = {}
local gameStateCache = {}

local ALLOWED_PHASES = {
	UpgradeUnit = { Building = true, Defending = true, Intermission = true },
	SellUnit = { Building = true, Intermission = true },
}

local HANDLERS = {}

function RemoteHandlers.init(cfgs, deps)
	configs = cfgs
	services = deps
	gameLoop = deps.gameLoop
	playerData = deps.playerData
	economyService = deps.economyService
	unitService = deps.unitService
	waveRunner = deps.waveRunner
	toggleSpeedLastCall = {}
	gameStateLastCall = {}
	gameStateCache = {}
	RemoteHandlers.connect(deps.remotes)
end

-- ---------- state predicates + handlers ----------

HANDLERS.SelectFaction = function(player, payload)
	if gameLoop.getPhase() ~= "Lobby" then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.factionId ~= nil then
		return -- already chosen; re-selection comes from RestartGame reset
	end
	playerData.setFaction(player, payload.factionId)
end

HANDLERS.SelectDifficulty = function(player, payload)
	if gameLoop.getPhase() ~= "Lobby" then
		return
	end
	playerData.setDifficulty(player, payload.difficulty)
end

HANDLERS.EnterBuilding = function(player)
	if gameLoop.getPhase() ~= "Lobby" then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.factionId == nil then
		return
	end
	if ledger.difficulty == nil then
		ledger.difficulty = configs.balance.defaultDifficultyId
	end
	-- Join gate: joining grants the starting manpower.
	ledger.joined = true
	ledger.manpower = configs.balance.startingManpower
	gameLoop.enterBuilding(player)
end

HANDLERS.StartWave = function(player)
	if gameLoop.getPhase() ~= "Building" then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.joined ~= true then
		return -- spectators cannot start waves
	end
	local difficultyId = ledger.difficulty or configs.balance.defaultDifficultyId
	gameLoop.startWave(difficultyId)
end

HANDLERS.PlaceUnit = function(player, payload)
	if gameLoop.getPhase() ~= "Building" then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.joined ~= true then
		return -- spectators cannot place units
	end
	if unitService.isNodeOccupied(payload.nodeId) then
		return
	end
	local unitConfig = configs.units[payload.unitId] -- existence + unlock checked in layer 1
	local cost = unitConfig.cost
	if not economyService.canAfford(player, cost) then
		return -- forged funds rejected against the server ledger
	end
	if not economyService.spend(player, cost) then
		return
	end
	local unitInstanceId = unitService.place(payload.unitId, payload.nodeId, player)
	if unitInstanceId ~= nil then
		playerData.addUnit(player, unitInstanceId)
	else
		economyService.refund(player, cost) -- defensive guard: never charge for a failed placement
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
		return -- GUID ownership: only the owner may upgrade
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

HANDLERS.SellUnit = function(player, payload)
	if ALLOWED_PHASES.SellUnit[gameLoop.getPhase()] == nil then
		return
	end
	local record = unitService.getUnit(payload.unitInstanceId)
	if record == nil then
		return
	end
	if record.ownerId ~= tostring(player.UserId) then
		return -- unowned (left player / sold) units cannot be sold
	end
	local unitConfig = configs.units[record.unitId]
	local refund = EconomyMath.sellRefund(unitConfig, record.level)
	local nodeId = unitService.sell(payload.unitInstanceId)
	if nodeId ~= nil then
		playerData.removeUnit(player, payload.unitInstanceId)
		if refund > 0 then
			economyService.refund(player, refund)
		end
	end
end

HANDLERS.ToggleSpeed = function(player, payload)
	-- Any phase; tier membership already enforced in layer 1, and
	-- GameLoop.setSpeed re-checks against BalanceConfig tiers. Per-player
	-- cooldown (BalanceConfig) rejects spam before setSpeed runs.
	local userId = tostring(player.UserId)
	local cooldown = configs.balance.toggleSpeedCooldown
	local lastCall = toggleSpeedLastCall[userId]
	if lastCall ~= nil and os.clock() - lastCall < cooldown then
		return
	end
	if gameLoop.setSpeed(payload.multiplier) then
		toggleSpeedLastCall[userId] = os.clock()
	end
end

HANDLERS.RestartGame = function(player)
	local phase = gameLoop.getPhase()
	if phase ~= "Victory" and phase ~= "Defeat" then
		return
	end
	local ledger = playerData.getLedger(player)
	if ledger == nil or ledger.joined ~= true then
		return -- spectators cannot reset the game
	end
	gameLoop.restart()
end

HANDLERS.GetGameState = function(player)
	local userId = tostring(player.UserId)
	local interval = configs.balance.gameStateThrottleInterval
	local lastCall = gameStateLastCall[userId]
	if lastCall ~= nil and os.clock() - lastCall < interval then
		return gameStateCache[userId] -- serve the cached snapshot within the window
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
		units = unitService.getSnapshot(),
		speed = gameLoop.getSpeed(),
	}
	gameStateLastCall[userId] = os.clock()
	gameStateCache[userId] = snapshot
	return snapshot
end

-- GameLoop.restart calls this so the GetGameState throttle never serves a
-- pre-restart snapshot after a reset.
function RemoteHandlers.onGameReset()
	gameStateLastCall = {}
	gameStateCache = {}
end

-- ---------- wiring ----------

-- Layer 1 (pure shape/membership) + layer 2 (state predicates) in one path.
-- Returns the handler result (GetGameState snapshot) or nil when rejected.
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

-- Connects all 19 remotes in the Remotes folder (9 inbound events, the
-- GetGameState function, and 9 broadcast events used by the services).
function RemoteHandlers.connect(remotesFolder)
	-- In Studio (dev), surface handler errors as warnings instead of
	-- swallowing them silently (still never propagates to the client).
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
				local ok, result = pcall(RemoteHandlers.dispatch, remoteName, player, payload or {})
				if ok then
					return result
				end
				if isDev then
					warn("[TowerDefense] RemoteHandlers." .. remoteName .. " error: " .. tostring(result))
				end
				return nil
			end
		elseif remote:IsA("RemoteEvent") then
			remote.OnServerEvent:Connect(function(player, payload)
				local ok, result = pcall(RemoteHandlers.dispatch, remoteName, player, payload)
				if not ok and isDev then
					warn("[TowerDefense] RemoteHandlers." .. remoteName .. " error: " .. tostring(result))
				end
			end)
		end
	end
end

return RemoteHandlers
