--[[
	WaveRunner.luau — wave scheduling + clear detection (server).
	Story waves come from WavesConfig.Maps[mapId].waves with exact
	spawns (enemyId/count/interval/delay); difficulty stat scaling happens
	at spawn time via WaveMath.applyScaling. When endless.enabled is true,
	waves past the story list are generated with WaveMath.generateEndlessWave.
	Clear detection: every scheduled spawn has spawned AND every wave enemy
	is dead/leaked. On clear the wave bonus is credited equally to all
	players (story: wave.rewardBonus; endless: WaveMath formula) and
	GameLoop.onWaveCleared(isFinal) decides Intermission/Victory.
	Spawns respect BalanceConfig.maxEnemiesAlive. Broadcasts WaveChanged
	{waveNumber, totalWaves, isEndless} when a wave starts.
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
			error("WaveRunner: unexpected require path '" .. relative .. "'", 2)
		end
		for part in string.gmatch(relative, "[^/]+") do
			node = node:FindFirstChild(part)
			if node == nil then
				error("WaveRunner: missing require path segment '" .. part .. "'", 2)
			end
		end
		return require(node)
	end
	return require("../" .. relative)
end

local WaveMath = requirePath("shared/engine/WaveMath")
local EconomyMath = requirePath("shared/engine/EconomyMath")

local WaveRunner = {}

local configs
local services
local enemyService
local economyService
local gameLoop
local remotes

local mapWaves
local storyWaves
local endless
local difficulties

local waveNumber = 0
local currentWave = nil
local difficulty = nil
local active = false
local cleared = false
local spawns = {}
local spawnedThisWave = 0
local expectedThisWave = 0
local removedThisWave = 0

function WaveRunner.init(cfgs, deps)
	configs = cfgs
	services = deps
	enemyService = deps.enemyService
	economyService = deps.economyService
	gameLoop = deps.gameLoop
	remotes = deps.remotes

	mapWaves = cfgs.waves[cfgs.defaultMapId]
	storyWaves = mapWaves.waves
	endless = mapWaves.endless
	difficulties = mapWaves.difficulties
	WaveRunner.resetState()
end

function WaveRunner.resetState()
	waveNumber = 0
	currentWave = nil
	difficulty = nil
	active = false
	cleared = false
	spawns = {}
	spawnedThisWave = 0
	expectedThisWave = 0
	removedThisWave = 0
end

function WaveRunner.restart()
	WaveRunner.resetState()
end

function WaveRunner.getWaveNumber()
	return waveNumber
end

function WaveRunner.getTotalWaves()
	return #storyWaves
end

function WaveRunner.isEndlessWaveNumber(number)
	return number > #storyWaves
end

function WaveRunner.getIsEndless()
	return WaveRunner.isEndlessWaveNumber(waveNumber)
end

-- Number of enemies still queued by the active wave's schedulers (DevTests /
-- diagnostics).
function WaveRunner.getPendingSpawnCount()
	local pending = 0
	for _, scheduler in ipairs(spawns) do
		pending += scheduler.remaining
	end
	return pending
end

-- Pure pre-flight for GameLoop.startWave: would startWave succeed right
-- now? Checks the phase the caller is in (Building), the active flag,
-- difficulty resolution (requested id or BalanceConfig.defaultDifficultyId)
-- and next-wave availability (story or endless). Does not mutate state.
function WaveRunner.canStartWave(difficultyId)
	if active or gameLoop.getPhase() ~= "Building" then
		return false
	end
	local selected = difficulties[difficultyId] or difficulties[configs.balance.defaultDifficultyId]
	if selected == nil then
		return false
	end
	local nextWave = waveNumber + 1
	return nextWave <= #storyWaves or endless.enabled
end

-- Starts the next wave. Caller (GameLoop) has already moved the phase to
-- Defending. difficultyId resolves against the default map's difficulties;
-- unknown ids fall back to BalanceConfig.defaultDifficultyId (warn on
-- misconfig when even that entry is missing).
function WaveRunner.startWave(difficultyId)
	if active or gameLoop.getPhase() ~= "Defending" then
		return false
	end

	local selected = difficulties[difficultyId] or difficulties[configs.balance.defaultDifficultyId]
	if selected == nil then
		warn("[TowerDefense] WaveRunner: difficulty misconfig — '" .. tostring(difficultyId)
			.. "' and default '" .. tostring(configs.balance.defaultDifficultyId)
			.. "' are both missing from the map's difficulties")
		return false
	end

	waveNumber += 1
	local isEndlessWave = false
	if waveNumber <= #storyWaves then
		currentWave = storyWaves[waveNumber]
	elseif endless.enabled then
		currentWave = WaveMath.generateEndlessWave(storyWaves[#storyWaves], waveNumber, endless)
		isEndlessWave = true
	else
		waveNumber -= 1
		return false
	end

	difficulty = selected
	active = true
	cleared = false
	spawns = {}
	spawnedThisWave = 0
	expectedThisWave = 0
	removedThisWave = 0

	for _, spawnConfig in ipairs(currentWave.spawns) do
		table.insert(spawns, {
			enemyId = spawnConfig.enemyId,
			interval = spawnConfig.interval,
			remaining = spawnConfig.count,
			timer = spawnConfig.delay or 0,
		})
		expectedThisWave += spawnConfig.count
	end

	remotes.WaveChanged:FireAllClients({
		waveNumber = waveNumber,
		totalWaves = #storyWaves,
		isEndless = isEndlessWave,
	})
	return true
end

-- EnemyService notification: only wave-attributed enemies count toward
-- clear detection (ad-hoc DevTests enemies do not).
function WaveRunner.onEnemyRemoved(enemy, reason)
	if not active then
		return
	end
	if enemy.waveNumber == waveNumber then
		removedThisWave += 1
	end
end

function WaveRunner.update(dt)
	if not active or gameLoop.getPhase() ~= "Defending" then
		return
	end

	local maxEnemiesAlive = configs.balance.maxEnemiesAlive
	for _, scheduler in ipairs(spawns) do
		scheduler.timer -= dt
		while scheduler.timer <= 0 and scheduler.remaining > 0 do
			if enemyService.getAliveCount() >= maxEnemiesAlive then
				break -- cap respected: retry on a later tick
			end
			enemyService.spawnEnemy(scheduler.enemyId, difficulty, waveNumber, endless)
			scheduler.remaining -= 1
			spawnedThisWave += 1
			scheduler.timer += scheduler.interval
		end
	end

	if cleared then
		return
	end
	local allSpawned = spawnedThisWave >= expectedThisWave
	local allGone = removedThisWave >= spawnedThisWave
	if allSpawned and allGone then
		cleared = true
		active = false

		-- Drop in-flight projectiles: every wave-attributed target is gone.
		if services.unitService ~= nil and services.unitService.onWaveCleared ~= nil then
			services.unitService.onWaveCleared()
		end

		local bonus = EconomyMath.waveClearBonus(currentWave, waveNumber, endless)
		if bonus > 0 then
			economyService.creditWaveClearBonus(bonus)
		end

		local isFinal = waveNumber >= #storyWaves and endless.enabled == false
		gameLoop.onWaveCleared(isFinal)
	end
end

return WaveRunner
