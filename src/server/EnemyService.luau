--[[
	EnemyService.luau — server-owned enemy registry + movement (server).
	Clones authentic R15+Blender rigs from ReplicatedStorage.EnemyModels when
	present (falling back cleanly to anchored Parts in headless Lune tests).
	Supports multi-branch map waypoints (Kluszyn 1610 twin lanes), slows, stuns,
	armor, regen, smooth orientation along road direction, and hpPercent/status
	attributes consumed by client overhead health bars & VFX.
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

local ROAD_TOP_OFFSET = 0.14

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

local function pickBranchWaypoints()
	if mapLoader.getPaths ~= nil then
		local paths = mapLoader.getPaths()
		if type(paths) == "table" and #paths > 0 then
			if #paths == 1 then
				return paths[1].waypoints
			end
			local total = 0
			for _, branch in ipairs(paths) do
				total += (branch.weight or 1)
			end
			local roll = math.random() * total
			local cum = 0
			for _, branch in ipairs(paths) do
				cum += (branch.weight or 1)
				if roll <= cum then
					return branch.waypoints
				end
			end
			return paths[1].waypoints
		end
	end
	return mapLoader.getWaypoints()
end

local function findEnemyTemplate(enemyId)
	local ok, template = pcall(function()
		local rs = game:GetService("ReplicatedStorage")
		local models = rs and rs:FindFirstChild("EnemyModels")
		return models and models:FindFirstChild(enemyId) or nil
	end)
	if ok and template ~= nil then
		return template
	end
	return nil
end

local function prepareEnemyVisual(enemyConfig, spawnPos, nextPos)
	local template = findEnemyTemplate(enemyConfig.id)
	if template ~= nil then
		local model = template:Clone()
		model.Name = "Enemy_" .. tostring(nextId)
		local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("RootPart") or model.PrimaryPart
		if root == nil then
			root = model:FindFirstChildWhichIsA("BasePart")
		end
		if root ~= nil then
			model.PrimaryPart = root
			for _, desc in ipairs(model:GetDescendants()) do
				if desc:IsA("BasePart") then
					desc.CanCollide = false
					desc.CanQuery = false
					desc.Anchored = (desc == root)
				end
			end
			local footOffset = 0
			local rootPos = model:GetPivot().Position
			local minPartY = math.huge
			for _, p in ipairs(model:GetDescendants()) do
				if p:IsA("BasePart") and p ~= root then
					local half = p.Size / 2
					for _, corner in ipairs({
						Vector3.new(half.X, half.Y, half.Z),
						Vector3.new(-half.X, half.Y, half.Z),
						Vector3.new(half.X, -half.Y, half.Z),
						Vector3.new(half.X, half.Y, -half.Z),
						Vector3.new(-half.X, -half.Y, half.Z),
						Vector3.new(-half.X, half.Y, -half.Z),
						Vector3.new(half.X, -half.Y, -half.Z),
						Vector3.new(-half.X, -half.Y, -half.Z),
					}) do
						minPartY = math.min(minPartY, p.CFrame:PointToWorldSpace(corner).Y)
					end
				end
			end
			if minPartY < math.huge then
				footOffset = rootPos.Y - minPartY
			end

			local yaw = 0
			if nextPos ~= nil then
				local dx = nextPos.x - spawnPos.x
				local dz = nextPos.z - spawnPos.z
				if dx * dx + dz * dz > 1e-4 then
					yaw = math.atan2(-dx, -dz)
				end
			end
			local worldPos = Vector3.new(spawnPos.x, spawnPos.y + ROAD_TOP_OFFSET + footOffset, spawnPos.z)
			model:PivotTo(CFrame.new(worldPos) * CFrame.Angles(0, yaw, 0))
			model:SetAttribute("enemyId", enemyConfig.id)
			model:SetAttribute("hpPercent", 100)
			model:SetAttribute("slowed", false)
			model:SetAttribute("stunned", false)
			root:SetAttribute("enemyId", enemyConfig.id)
			root:SetAttribute("hpPercent", 100)
			model.Parent = EnemyService.getFolder()
			return model, root, true, footOffset
		end
		model:Destroy()
	end

	-- Headless Lune fallback Part
	local part = Instance.new("Part")
	part.Name = "Enemy_" .. tostring(nextId)
	part.Anchored = true
	part.CanCollide = false
	part.Color = Color3.new(enemyConfig.color.r, enemyConfig.color.g, enemyConfig.color.b)
	part.Size = Vector3.new(enemyConfig.size.x, enemyConfig.size.y, enemyConfig.size.z)
	part.Position = Vector3.new(spawnPos.x, spawnPos.y + enemyConfig.size.y / 2, spawnPos.z)
	part:SetAttribute("enemyId", enemyConfig.id)
	part:SetAttribute("hpPercent", 100)
	part.Parent = EnemyService.getFolder()
	return part, part, false, enemyConfig.size.y / 2
end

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
	local waypoints = pickBranchWaypoints()
	local spawn = waypoints[1] or mapLoader.getSpawnPosition()
	local root, part, isModel, footOffset = prepareEnemyVisual(enemyConfig, spawn, waypoints[2])

	local record = {
		id = nextId,
		root = root,
		part = part,
		isModel = isModel,
		footOffset = footOffset,
		waypoints = waypoints,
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
		lastSlowed = false,
		lastStunned = false,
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
		if enemy.root ~= nil and enemy.root ~= enemy.part then
			enemy.root:SetAttribute("hpPercent", percent)
		end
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

function EnemyService.leakEnemy(enemy)
	if enemy.leaked or enemy.removed then
		return
	end
	enemy.leaked = true
	gameLoop.onEnemyLeaked(enemy.damage)
	EnemyService.removeEnemy(enemy, "leak")
end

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
	if enemy.root ~= nil then
		enemy.root:Destroy()
	end
end

function EnemyService.update(dt)
	time += dt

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

		local isStunned = time < enemy.stunUntil
		local isSlowed = (not isStunned) and (time < enemy.slowUntil)
		if isStunned ~= enemy.lastStunned then
			enemy.lastStunned = isStunned
			if enemy.isModel and enemy.root ~= nil then
				enemy.root:SetAttribute("stunned", isStunned)
			end
		end
		if isSlowed ~= enemy.lastSlowed then
			enemy.lastSlowed = isSlowed
			if enemy.isModel and enemy.root ~= nil then
				enemy.root:SetAttribute("slowed", isSlowed)
			end
		end

		local effectiveSpeed = enemy.speed
		if isStunned then
			effectiveSpeed = 0
		elseif isSlowed then
			effectiveSpeed *= enemy.slowMultiplier
		end
		if effectiveSpeed <= 0 then
			continue
		end

		local waypoints = enemy.waypoints or mapLoader.getWaypoints()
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
			if enemy.isModel and enemy.root ~= nil then
				local cur = waypoints[enemy.waypointIndex]
				local nxt = waypoints[enemy.waypointIndex + 1] or cur
				local dx = nxt.x - enemy.position.x
				local dz = nxt.z - enemy.position.z
				local yaw = (dx * dx + dz * dz > 1e-4) and math.atan2(-dx, -dz) or 0
				local worldPos = Vector3.new(
					enemy.position.x,
					enemy.position.y + ROAD_TOP_OFFSET + (enemy.footOffset or 0),
					enemy.position.z
				)
				enemy.root:PivotTo(CFrame.new(worldPos) * CFrame.Angles(0, yaw, 0))
			else
				enemy.part.Position = Vector3.new(
					enemy.position.x,
					enemy.position.y + enemy.enemyConfig.size.y / 2,
					enemy.position.z
				)
			end
		end
	end
end

function EnemyService.clearAll()
	for _, enemy in ipairs(enemies) do
		enemy.removed = true
		if enemy.root ~= nil then
			enemy.root:Destroy()
		end
	end
	enemies = {}
	byId = {}
	time = 0
end

return EnemyService
