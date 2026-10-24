--[[
	EnemyService.luau — server-owned enemy registry + movement (server).
	Each enemy is an anchored Part with attributes `enemyId` (config id) and
	`hpPercent`. hpPercent is written ONLY when its value changes (never per
	tick); path progress stays server-internal.
	Movement follows waypoints at speed * difficulty.multiplier * endless
	growth * speedBoost, with exact stops at each waypoint and leftover dt
	carried into the next segment. Stun freezes movement; slow multiplies it.
	Enemy abilities: armor flatReduction (consumed by Combat), regen per
	tick, speedBoost at spawn.
	Leak at the final waypoint fires exactly once → LivesChanged (via
	GameLoop). Death → reward credited exactly once (last-hit attribution,
	via Combat/EconomyService). Both paths clean up the Part immediately.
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
			error("EnemyService: unexpected require path '" .. relative .. "'", 2)
		end
		for part in string.gmatch(relative, "[^/]+") do
			node = node:FindFirstChild(part)
			if node == nil then
				error("EnemyService: missing require path segment '" .. part .. "'", 2)
			end
		end
		return require(node)
	end
	return require("../" .. relative)
end

local WaveMath = requirePath("shared/engine/WaveMath")
local AbilityEffects = requirePath("shared/engine/AbilityEffects")

local EnemyService = {}

local configs
local services
local mapLoader
local waveRunner
local gameLoop

local folder = nil
local enemies = {}
local byId = {}
local nextId = 0
local time = 0

function EnemyService.init(cfgs, deps)
	configs = cfgs
	services = deps
	mapLoader = deps.mapLoader
	waveRunner = deps.waveRunner
	gameLoop = deps.gameLoop
	folder = nil
	enemies = {}
	byId = {}
	nextId = 0
	time = 0
end

function EnemyService.getFolder()
	if folder == nil then
		local workspace = game:GetService("Workspace")
		folder = Instance.new("Folder")
		folder.Name = "Enemies"
		folder.Parent = workspace
	end
	return folder
end

local function distance3(a, b)
	local dx = a.x - b.x
	local dy = a.y - b.y
	local dz = a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Spawns one enemy with difficulty + endless scaling applied (WaveMath).
-- waveNumber nil = ad-hoc enemy (DevTests) not attributed to any wave.
function EnemyService.spawnEnemy(enemyId, difficulty, waveNumber, endless)
	local enemyConfig = configs.enemies[enemyId]
	if enemyConfig == nil then
		return nil
	end
	local scaled = WaveMath.applyScaling(enemyConfig, difficulty, waveNumber, endless)

	local speed = scaled.speed
	local armor = 0
	local regenPerSec = 0
	for _, ability in ipairs(enemyConfig.abilities or {}) do
		if ability.kind == "speedBoost" then
			speed = AbilityEffects.applySpeedBoost(speed, ability.multiplier)
		elseif ability.kind == "regen" then
			regenPerSec += ability.hpPerSec
		elseif ability.kind == "armor" then
			armor += ability.flatReduction
		end
	end

	nextId += 1
	local part = Instance.new("Part")
	part.Name = "Enemy_" .. tostring(nextId)
	part.Anchored = true
	part.CanCollide = false
	part.Color = Color3.new(enemyConfig.color.r, enemyConfig.color.g, enemyConfig.color.b)
	part.Size = Vector3.new(enemyConfig.size.x, enemyConfig.size.y, enemyConfig.size.z)

	local spawn = mapLoader.getSpawnPosition()
	part.Position = Vector3.new(spawn.x, spawn.y + enemyConfig.size.y / 2, spawn.z)
	part:SetAttribute("enemyId", enemyConfig.id)
	part:SetAttribute("hpPercent", 100)
	part.Parent = EnemyService.getFolder()

	local record = {
		id = nextId,
		part = part,
		enemyConfig = enemyConfig,
		difficulty = difficulty,
		waveNumber = waveNumber,
		maxHp = scaled.maxHp,
		hp = scaled.maxHp,
		speed = speed,
		damage = enemyConfig.damage,
		regenPerSec = regenPerSec,
		armor = armor,
		waypointIndex = 1,
		segmentProgress = 0,
		progress = 0,
		position = { x = spawn.x, y = spawn.y, z = spawn.z },
		lastHitOwnerId = nil,
		slowUntil = 0,
		slowMultiplier = 1,
		stunUntil = 0,
		dead = false,
		leaked = false,
		removed = false,
		lastHpPercent = 100,
	}
	table.insert(enemies, record)
	byId[record.id] = record
	return record
end

function EnemyService.getEnemy(enemyId)
	return byId[enemyId]
end

function EnemyService.getAliveCount()
	local count = 0
	for _, enemy in ipairs(enemies) do
		if not enemy.removed then
			count += 1
		end
	end
	return count
end

function EnemyService.getEnemiesInRange(position, range)
	local result = {}
	for _, enemy in ipairs(enemies) do
		if not enemy.removed and not enemy.dead and not enemy.leaked then
			if distance3(enemy.position, position) <= range then
				table.insert(result, enemy)
			end
		end
	end
	return result
end

function EnemyService.getEnemiesInRadius(position, radius)
	local result = {}
	for _, enemy in ipairs(enemies) do
		if not enemy.removed and not enemy.dead and not enemy.leaked then
			if distance3(enemy.position, position) <= radius then
				table.insert(result, enemy)
			end
		end
	end
	return result
end

-- Single HP write path: clamps to [0, maxHp] and rewrites the hpPercent
-- attribute ONLY when its (floored) value changes.
function EnemyService.setEnemyHp(enemy, hp)
	local clamped = hp
	if clamped < 0 then
		clamped = 0
	end
	if clamped > enemy.maxHp then
		clamped = enemy.maxHp
	end
	enemy.hp = clamped
	local percent = math.floor(clamped / enemy.maxHp * 100)
	if percent ~= enemy.lastHpPercent then
		enemy.lastHpPercent = percent
		enemy.part:SetAttribute("hpPercent", percent)
	end
	return clamped
end

function EnemyService.applySlow(enemy, multiplier, duration)
	enemy.slowUntil = math.max(enemy.slowUntil, time + duration)
	if enemy.slowMultiplier == nil then
		enemy.slowMultiplier = 1
	end
	enemy.slowMultiplier = math.min(enemy.slowMultiplier, multiplier)
end

function EnemyService.applyStun(enemy, duration)
	enemy.stunUntil = math.max(enemy.stunUntil, time + duration)
end

function EnemyService.getTime()
	return time
end

-- Leak exactly once: lives decrement via GameLoop, then cleanup.
function EnemyService.leakEnemy(enemy)
	if enemy.leaked or enemy.removed then
		return
	end
	enemy.leaked = true
	gameLoop.onEnemyLeaked(enemy.damage)
	EnemyService.removeEnemy(enemy, "leak")
end

-- Exactly-once cleanup shared by death and leak.
function EnemyService.removeEnemy(enemy, reason)
	if enemy.removed then
		return
	end
	enemy.removed = true
	waveRunner.onEnemyRemoved(enemy, reason)
	byId[enemy.id] = nil
	for index = #enemies, 1, -1 do
		if enemies[index] == enemy then
			table.remove(enemies, index)
			break
		end
	end
	enemy.part:Destroy()
end

-- One sim tick: regen, slow/stun, waypoint movement with exact stops and
-- leftover dt carried into the next segment.
function EnemyService.update(dt)
	time += dt
	local waypoints = mapLoader.getWaypoints()

	local snapshot = {}
	for _, enemy in ipairs(enemies) do
		table.insert(snapshot, enemy)
	end

	for _, enemy in ipairs(snapshot) do
		if enemy.removed or enemy.dead or enemy.leaked then
			continue
		end

		if enemy.regenPerSec > 0 then
			EnemyService.setEnemyHp(enemy, AbilityEffects.regenTick(enemy.hp, enemy.maxHp, enemy.regenPerSec, dt))
		end

		local effectiveSpeed = enemy.speed
		if time < enemy.stunUntil then
			effectiveSpeed = 0
		elseif time < enemy.slowUntil then
			effectiveSpeed *= enemy.slowMultiplier
		end
		if effectiveSpeed <= 0 then
			continue
		end

		local remainingDt = dt
		while remainingDt > 0 do
			local waypoint = waypoints[enemy.waypointIndex]
			local nextWaypoint = waypoints[enemy.waypointIndex + 1]
			if waypoint == nil or nextWaypoint == nil then
				EnemyService.leakEnemy(enemy)
				break
			end

			local segmentLength = distance3(waypoint, nextWaypoint)
			local remaining = segmentLength - enemy.segmentProgress
			local step = effectiveSpeed * remainingDt
			if step < remaining then
				enemy.segmentProgress += step
				enemy.progress += step
				local t = enemy.segmentProgress / segmentLength
				enemy.position = {
					x = waypoint.x + (nextWaypoint.x - waypoint.x) * t,
					y = waypoint.y + (nextWaypoint.y - waypoint.y) * t,
					z = waypoint.z + (nextWaypoint.z - waypoint.z) * t,
				}
				remainingDt = 0
			else
				-- Exact stop at the waypoint; leftover dt carries over.
				remainingDt -= remaining / effectiveSpeed
				enemy.progress += remaining
				enemy.waypointIndex += 1
				enemy.segmentProgress = 0
				enemy.position = { x = nextWaypoint.x, y = nextWaypoint.y, z = nextWaypoint.z }
				if enemy.waypointIndex >= #waypoints then
					EnemyService.leakEnemy(enemy)
					break
				end
			end
		end

		if not enemy.removed then
			enemy.part.Position = Vector3.new(
				enemy.position.x,
				enemy.position.y + enemy.enemyConfig.size.y / 2,
				enemy.position.z
			)
		end
	end
end

-- RestartGame support: destroy every enemy without wave accounting
-- (WaveRunner restarts first).
function EnemyService.clearAll()
	for _, enemy in ipairs(enemies) do
		enemy.removed = true
		enemy.part:Destroy()
	end
	enemies = {}
	byId = {}
	time = 0
end

return EnemyService
