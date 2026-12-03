--[[
	WaveRunner.luau — wave scheduling + clear detection (server).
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

local DEFAULT_MODE = "story"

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
local mode = DEFAULT_MODE

local waveNumber = 0
local activeWaves = {}

function WaveRunner.init(cfgs, deps)
	configs = cfgs
	services = deps
	enemyService = deps.enemyService
	economyService = deps.economyService
	gameLoop = deps.gameLoop
	remotes = deps.remotes

	mode = DEFAULT_MODE
	WaveRunner.setCurrentMap(cfgs.defaultMapId)
end

function WaveRunner.setCurrentMap(mapId)
	local mapWavesFor = configs.waves[mapId]
	if mapWavesFor == nil then
		mapWavesFor = configs.waves[configs.defaultMapId]
	end
	mapWaves = mapWavesFor
	storyWaves = mapWaves.waves
	endless = mapWaves.endless
	difficulties = mapWaves.difficulties
	WaveRunner.resetState()
end

function WaveRunner.setMode(modeId)
	if modeId ~= "story" and modeId ~= "endless" then
		return false
	end
	mode = modeId
	return true
end

function WaveRunner.getMode()
	return mode
end

function WaveRunner.resetState()
	waveNumber = 0
	activeWaves = {}
end

function WaveRunner.restart()
	WaveRunner.resetState()
end

function WaveRunner.resetToDefaults()
	mode = DEFAULT_MODE
	WaveRunner.setCurrentMap(configs.defaultMapId)
end

function WaveRunner.getWaveNumber()
	return waveNumber
end

function WaveRunner.getTotalWaves()
	return #storyWaves
end

function WaveRunner.isEndlessWaveNumber(number)
	return mode == "endless" or number > #storyWaves
end

function WaveRunner.getIsEndless()
	return WaveRunner.isEndlessWaveNumber(waveNumber)
end

function WaveRunner.getPendingSpawnCount()
	local pending = 0
	for _, entry in ipairs(activeWaves) do
		for _, scheduler in ipairs(entry.spawns) do
			pending += scheduler.remaining
		end
	end
	return pending
end

local function hasNextWaveAvailable(difficultyId)
	local selected = difficulties[difficultyId] or difficulties[configs.balance.defaultDifficultyId]
	if selected == nil then
		return false
	end
	if mode == "endless" then
		return true
	end
	local nextWave = waveNumber + 1
	return nextWave <= #storyWaves or endless.enabled
end

function WaveRunner.canStartWave(difficultyId)
	if #activeWaves > 0 or gameLoop.getPhase() ~= "Building" then
		return false
	end
	return hasNextWaveAvailable(difficultyId)
end

function WaveRunner.canCallNextWave(difficultyId)
	local phase = gameLoop.getPhase()
	if phase ~= "Building" and phase ~= "Intermission" and phase ~= "Defending" then
		return false
	end
	return hasNextWaveAvailable(difficultyId)
end

local function towerScalingEndless()
	if endless.startWave == 1 then
		return endless
	end
	local adjusted = {}
	for key, value in pairs(endless) do
		adjusted[key] = value
	end
	adjusted.startWave = 1
	return adjusted
end

local function enqueueWave(difficultyId)
	local selected = difficulties[difficultyId] or difficulties[configs.balance.defaultDifficultyId]
	if selected == nil then
		return false
	end

	waveNumber += 1
	local waveConfig
	local isEndlessWave = false
	local waveEndlessView = endless
	if mode == "endless" then
		waveConfig = WaveMath.generateTowerWave(storyWaves[1], waveNumber, endless)
		isEndlessWave = true
		waveEndlessView = towerScalingEndless()
	elseif waveNumber <= #storyWaves then
		waveConfig = storyWaves[waveNumber]
	elseif endless.enabled then
		waveConfig = WaveMath.generateEndlessWave(storyWaves[#storyWaves], waveNumber, endless)
		isEndlessWave = true
	else
		waveNumber -= 1
		return false
	end

	local spawns = {}
	local expected = 0
	for _, spawnConfig in ipairs(waveConfig.spawns) do
		table.insert(spawns, {
			enemyId = spawnConfig.enemyId,
			interval = spawnConfig.interval,
			remaining = spawnConfig.count,
			timer = spawnConfig.delay or 0,
		})
		expected += spawnConfig.count
	end

	table.insert(activeWaves, {
		waveNumber = waveNumber,
		waveConfig = waveConfig,
		difficulty = selected,
		endlessView = waveEndlessView,
		spawns = spawns,
		spawned = 0,
		expected = expected,
		removed = 0,
		cleared = false,
	})

	remotes.WaveChanged:FireAllClients({
		waveNumber = waveNumber,
		totalWaves = #storyWaves,
		isEndless = isEndlessWave,
	})
	return true
end

function WaveRunner.startWave(difficultyId)
	if #activeWaves > 0 or gameLoop.getPhase() ~= "Defending" then
		return false
	end
	return enqueueWave(difficultyId)
end

function WaveRunner.callNextWave(difficultyId)
	if gameLoop.getPhase() ~= "Defending" then
		return false
	end
	return enqueueWave(difficultyId)
end

function WaveRunner.onEnemyRemoved(enemy, _reason)
	if #activeWaves == 0 then
		return
	end
	for _, entry in ipairs(activeWaves) do
		if entry.waveNumber == enemy.waveNumber then
			entry.removed += 1
			break
		end
	end
end

function WaveRunner.update(dt)
	if #activeWaves == 0 or gameLoop.getPhase() ~= "Defending" then
		return
	end

	local maxEnemiesAlive = configs.balance.maxEnemiesAlive
	for _, entry in ipairs(activeWaves) do
		for _, scheduler in ipairs(entry.spawns) do
			scheduler.timer -= dt
			while scheduler.timer <= 0 and scheduler.remaining > 0 do
				if enemyService.getAliveCount() >= maxEnemiesAlive then
					break
				end
				enemyService.spawnEnemy(scheduler.enemyId, entry.difficulty, entry.waveNumber, entry.endlessView)
				scheduler.remaining -= 1
				entry.spawned += 1
				scheduler.timer += scheduler.interval
			end
		end
	end

	local clearedAny = false
	for index = #activeWaves, 1, -1 do
		local entry = activeWaves[index]
		if not entry.cleared and entry.spawned >= entry.expected and entry.removed >= entry.spawned then
			entry.cleared = true
			clearedAny = true
			local bonus = EconomyMath.waveClearBonus(entry.waveConfig, entry.waveNumber, endless)
			if bonus > 0 then
				economyService.creditWaveClearBonus(bonus)
			end
			table.remove(activeWaves, index)
		end
	end

	if clearedAny and #activeWaves == 0 then
		if services.unitService ~= nil and services.unitService.onWaveCleared ~= nil then
			services.unitService.onWaveCleared()
		end
		local isFinal = false
		if mode ~= "endless" then
			isFinal = waveNumber >= #storyWaves and endless.enabled == false
		end
		gameLoop.onWaveCleared(isFinal)
	end
end

return WaveRunner
