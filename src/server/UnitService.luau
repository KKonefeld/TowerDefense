--[[
	UnitService.luau — single registry of placed units + firing (server).
	Supports BOTH legacy build nodes AND freeform map placement anywhere on
	valid ground, clones 3D rigs from ReplicatedStorage.UnitModels (falling
	back to Parts in Lune), tracks per-unit TargetMode, rotates units toward
	targets when firing, and broadcasts UnitFired for musket smoke / tracers /
	animations / audio on clients.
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
			error("UnitService: unexpected require path '" .. relative .. "'", 2)
		end
		for part in string.gmatch(relative, "[^/]+") do
			node = node:FindFirstChild(part)
			if node == nil then
				error("UnitService: missing require path segment '" .. part .. "'", 2)
			end
		end
		return require(node)
	end
	return require("../" .. relative)
end

local Targeting = requirePath("shared/engine/Targeting")
local AbilityEffects = requirePath("shared/engine/AbilityEffects")
local EconomyMath = requirePath("shared/engine/EconomyMath")
local TowerUpgradeService = requirePath("server/TowerUpgradeService")

local UnitService = {}

local PROJECTILE_SIZE = 0.42
local PROJECTILE_VISUAL_HEIGHT = 1.1

local VALID_TARGET_MODES = {
	first = true,
	last = true,
	strong = true,
	closest = true,
}

local configs
local services
local enemyService
local combat
local gameLoop
local mapLoader
local remotes

local units = {}
local byId = {}
local projectiles = {}
local folder = nil
local projectileFolder = nil

function UnitService.init(cfgs, deps)
	configs = cfgs
	services = deps
	enemyService = deps.enemyService
	combat = deps.combat
	gameLoop = deps.gameLoop
	mapLoader = deps.mapLoader
	remotes = deps.remotes
	units = {}
	byId = {}
	projectiles = {}
	folder = nil
	projectileFolder = nil
end

function UnitService.getFolder()
	if folder == nil then
		local workspace = game:GetService("Workspace")
		folder = Instance.new("Folder")
		folder.Name = "Units"
		folder.Parent = workspace
	end
	return folder
end

function UnitService.getProjectileFolder()
	if projectileFolder == nil then
		local workspace = game:GetService("Workspace")
		projectileFolder = Instance.new("Folder")
		projectileFolder.Name = "Projectiles"
		projectileFolder.Parent = workspace
	end
	return projectileFolder
end

function UnitService.isNodeOccupied(nodeId)
	if nodeId == nil then
		return false
	end
	for _, record in ipairs(units) do
		if record.nodeId == nodeId then
			return true
		end
	end
	return false
end

function UnitService.getUnit(unitInstanceId)
	return byId[unitInstanceId]
end

function UnitService.getPlacedPositions()
	local positions = {}
	for _, record in ipairs(units) do
		if record.position ~= nil then
			table.insert(positions, record.position)
		end
	end
	return positions
end

local function findUnitTemplate(unitId, level)
	local ok, template = pcall(function()
		local rs = game:GetService("ReplicatedStorage")
		local models = rs and rs:FindFirstChild("UnitModels")
		if models == nil then
			return nil
		end
		if level ~= nil then
			local lvlModel = models:FindFirstChild(unitId .. "_lvl" .. tostring(level))
			if lvlModel ~= nil then
				return lvlModel
			end
		end
		return models:FindFirstChild(unitId)
	end)
	if ok and template ~= nil then
		return template
	end
	return nil
end

local function nearestWaypointYaw(pos)
	local waypoints = mapLoader ~= nil and mapLoader.getWaypoints() or nil
	if type(waypoints) ~= "table" or #waypoints == 0 then
		return 0
	end
	local best = waypoints[1]
	local bestD2 = math.huge
	for _, wp in ipairs(waypoints) do
		local dx = wp.x - pos.x
		local dz = wp.z - pos.z
		local d2 = dx * dx + dz * dz
		if d2 < bestD2 then
			bestD2 = d2
			best = wp
		end
	end
	local dx = best.x - pos.x
	local dz = best.z - pos.z
	if dx * dx + dz * dz > 1e-4 then
		return math.atan2(-dx, -dz)
	end
	return 0
end

local function createUnitVisual(unitId, unitConfig, unitInstanceId, placePos, ownerId, targetMode, level, yawOverride)
	local unitLevel = level or 1
	local template = findUnitTemplate(unitId, unitLevel)
	local initialYaw = yawOverride or nearestWaypointYaw(placePos)

	if template ~= nil then
		local model = template:Clone()
		model.Name = "Unit_" .. unitId
		local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("RootPart") or model.PrimaryPart
		if root == nil then
			root = model:FindFirstChildWhichIsA("BasePart")
		end
		if root ~= nil then
			model.PrimaryPart = root
			for _, desc in ipairs(model:GetDescendants()) do
				if desc:IsA("BasePart") then
					desc.CanCollide = false
					desc.Anchored = (desc == root)
					desc:SetAttribute("unitInstanceId", unitInstanceId)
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
			local worldPos = Vector3.new(placePos.x, placePos.y + footOffset, placePos.z)
			model:PivotTo(CFrame.new(worldPos) * CFrame.Angles(0, initialYaw, 0))
			model:SetAttribute("unitInstanceId", unitInstanceId)
			model:SetAttribute("unitId", unitId)
			model:SetAttribute("ownerId", ownerId)
			model:SetAttribute("level", unitLevel)
			model:SetAttribute("targetMode", targetMode)
			model.Parent = UnitService.getFolder()
			return model, root, true, footOffset
		end
		model:Destroy()
	end

	-- Fallback anchored Part (Lune tests or unrigged preview)
	local skin = configs.skins and configs.skins[unitId]
	local color = skin and skin.color or configs.factions[unitConfig.factionId].color
	local size = skin and skin.size or unitConfig.size
	local part = Instance.new("Part")
	part.Name = "Unit_" .. unitId
	part.Anchored = true
	part.CanCollide = false
	part.Color = Color3.new(color.r, color.g, color.b)
	part.Size = Vector3.new(size.x, size.y, size.z)
	part.Position = Vector3.new(placePos.x, placePos.y + size.y / 2, placePos.z)
	part:SetAttribute("unitInstanceId", unitInstanceId)
	part:SetAttribute("unitId", unitId)
	part:SetAttribute("level", 1)
	part:SetAttribute("targetMode", targetMode)
	part.Parent = UnitService.getFolder()
	return part, part, false, size.y / 2
end

-- Placement assumes RemoteHandlers validated phase/ownership/unlock/location.
-- Accepts either nodeId (snaps onto stone pad) OR positionOverride (freeform).
function UnitService.place(unitId, nodeId, player, positionOverride)
	local unitConfig = configs.units[unitId]
	if unitConfig == nil then
		return nil
	end
	local placePos
	if nodeId ~= nil then
		if UnitService.isNodeOccupied(nodeId) then
			return nil
		end
		local node = mapLoader.getBuildNode(nodeId)
		if node == nil then
			return nil
		end
		local padTopY = node.position.y + 0.35
		placePos = { x = node.position.x, y = padTopY, z = node.position.z }
	elseif type(positionOverride) == "table" then
		local groundY = positionOverride.y
		if mapLoader.getGroundY ~= nil then
			groundY = mapLoader.getGroundY(positionOverride.x, positionOverride.z, positionOverride.y)
		end
		placePos = { x = positionOverride.x, y = groundY, z = positionOverride.z }
	else
		return nil
	end

	local ownerId = player and tostring(player.UserId) or nil
	local unitInstanceId = game:GetService("HttpService"):GenerateGUID(false)
	local baseAttack = unitConfig.upgrade.attacks[1]
	local defaultMode = baseAttack.targetMode or unitConfig.targetMode or "first"

	local root, part, isModel, footOffset = createUnitVisual(unitId, unitConfig, unitInstanceId, placePos, ownerId, defaultMode)

	local record = {
		unitInstanceId = unitInstanceId,
		unitId = unitId,
		ownerId = ownerId,
		nodeId = nodeId,
		level = 1,
		targetMode = defaultMode,
		attack = baseAttack,
		cooldown = 0,
		root = root,
		part = part,
		isModel = isModel,
		footOffset = footOffset,
		position = { x = placePos.x, y = placePos.y, z = placePos.z },
	}
	table.insert(units, record)
	byId[unitInstanceId] = record

	remotes.UnitPlaced:FireAllClients({
		unitInstanceId = unitInstanceId,
		unitId = unitId,
		nodeId = nodeId,
		position = record.position,
		ownerId = record.ownerId,
		level = record.level,
		targetMode = record.targetMode,
	})
	return unitInstanceId
end

function UnitService.setTargetMode(unitInstanceId, mode)
	if VALID_TARGET_MODES[mode] == nil then
		return false
	end
	local record = byId[unitInstanceId]
	if record == nil then
		return false
	end
	record.targetMode = mode
	if record.root ~= nil then
		record.root:SetAttribute("targetMode", mode)
	end
	if remotes ~= nil and remotes.TargetModeChanged ~= nil and remotes.TargetModeChanged.FireAllClients ~= nil then
		remotes.TargetModeChanged:FireAllClients({
			unitInstanceId = unitInstanceId,
			targetMode = mode,
		})
	end
	return true
end

function UnitService.upgrade(unitInstanceId)
	local record = byId[unitInstanceId]
	if record == nil then
		return nil
	end
	local unitConfig = configs.units[record.unitId]
	if unitConfig == nil then
		return nil
	end
	local result = TowerUpgradeService.applyLevel(unitConfig, record.level)
	if result == nil then
		return nil
	end
	record.level = result.level
	record.attack = result.attack

	local levelTemplate = findUnitTemplate(record.unitId, record.level)
	local baseTemplate = findUnitTemplate(record.unitId)
	if levelTemplate ~= nil and levelTemplate ~= baseTemplate and record.isModel then
		local yaw = nil
		if record.root ~= nil then
			pcall(function()
				local lv = record.root:GetPivot().LookVector
				yaw = math.atan2(-lv.X, -lv.Z)
			end)
			record.root:SetAttribute("unitInstanceId", nil)
			record.root:Destroy()
		end
		local newRoot, newPart, isModel, footOffset = createUnitVisual(
			record.unitId,
			unitConfig,
			unitInstanceId,
			record.position,
			record.ownerId,
			record.targetMode,
			record.level,
			yaw
		)
		record.root = newRoot
		record.part = newPart
		record.isModel = isModel
		record.footOffset = footOffset
	elseif record.root ~= nil then
		record.root:SetAttribute("level", record.level)
	end

	remotes.UnitUpgraded:FireAllClients({
		unitInstanceId = unitInstanceId,
		level = record.level,
	})
	return record.level
end

function UnitService.sell(unitInstanceId)
	local record = byId[unitInstanceId]
	if record == nil then
		return nil
	end
	local nodeId = record.nodeId
	if record.part ~= nil then
		record.part:SetAttribute("unitInstanceId", nil)
	end
	if record.root ~= nil then
		record.root:SetAttribute("unitInstanceId", nil)
		record.root:Destroy()
	end
	byId[unitInstanceId] = nil
	for index = #units, 1, -1 do
		if units[index] == record then
			table.remove(units, index)
			break
		end
	end
	remotes.UnitSold:FireAllClients({
		unitInstanceId = unitInstanceId,
		nodeId = nodeId,
	})
	return nodeId or unitInstanceId
end

function UnitService.releasePlayer(player)
	local ownerId = tostring(player.UserId)
	local owned = {}
	for _, record in ipairs(units) do
		if record.ownerId == ownerId then
			table.insert(owned, record)
		end
	end
	for _, record in ipairs(owned) do
		local unitConfig = configs.units[record.unitId]
		if unitConfig ~= nil and services.economyService ~= nil then
			local refund = EconomyMath.sellRefund(unitConfig, record.level)
			local sold = UnitService.sell(record.unitInstanceId)
			if sold ~= nil then
				if refund > 0 then
					services.economyService.refund(player, refund)
				end
				services.playerData.removeUnit(player, record.unitInstanceId)
			end
		else
			record.ownerId = nil
		end
	end
end

function UnitService.getSnapshot()
	local snapshot = {}
	for _, record in ipairs(units) do
		table.insert(snapshot, {
			id = record.unitInstanceId,
			unitId = record.unitId,
			nodeId = record.nodeId,
			position = record.position,
			ownerId = record.ownerId,
			level = record.level,
			targetMode = record.targetMode,
		})
	end
	return snapshot
end

function UnitService.clearAll()
	for _, record in ipairs(units) do
		if record.part ~= nil then
			record.part:SetAttribute("unitInstanceId", nil)
		end
		if record.root ~= nil then
			record.root:Destroy()
		end
	end
	units = {}
	byId = {}
	for _, projectile in ipairs(projectiles) do
		projectile.part:Destroy()
	end
	projectiles = {}
end

function UnitService.onWaveCleared()
	for _, projectile in ipairs(projectiles) do
		projectile.part:Destroy()
	end
	projectiles = {}
end

local function spawnProjectile(record, target, damage, attack)
	local part = Instance.new("Part")
	part.Name = "Projectile_" .. record.unitId
	part.Shape = Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide = false
	part.Material = Enum.Material.Metal
	part.Color = record.unitId == "cannoneer" and Color3.fromRGB(38, 38, 42) or Color3.fromRGB(255, 195, 80)
	part.Size = Vector3.new(PROJECTILE_SIZE, PROJECTILE_SIZE, PROJECTILE_SIZE)
	part.Position = Vector3.new(record.position.x, record.position.y + PROJECTILE_VISUAL_HEIGHT, record.position.z)
	part.Parent = UnitService.getProjectileFolder()

	table.insert(projectiles, {
		part = part,
		unitId = record.unitId,
		enemyId = target.id,
		damage = damage,
		speed = attack.projectileSpeed,
		splashRadius = attack.splashRadius,
		ownerId = record.ownerId,
		ability = attack.ability,
		position = { x = record.position.x, y = record.position.y, z = record.position.z },
		lastTargetPosition = { x = target.position.x, y = target.position.y, z = target.position.z },
	})
end

function UnitService.updateProjectiles(dt)
	for index = #projectiles, 1, -1 do
		local projectile = projectiles[index]
		local target = enemyService.getEnemy(projectile.enemyId)
		local targetAlive = target ~= nil and not target.dead and not target.leaked and not target.removed
		if targetAlive then
			projectile.lastTargetPosition = {
				x = target.position.x,
				y = target.position.y,
				z = target.position.z,
			}
		end

		local dx = projectile.lastTargetPosition.x - projectile.position.x
		local dy = projectile.lastTargetPosition.y - projectile.position.y
		local dz = projectile.lastTargetPosition.z - projectile.position.z
		local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
		local step = projectile.speed * dt

		if distance <= step then
			projectile.part:Destroy()
			table.remove(projectiles, index)
			if targetAlive then
				combat.damageEnemy(projectile.enemyId, projectile.damage, projectile.ownerId, projectile.ability)
			end
			if projectile.splashRadius ~= nil then
				combat.splash(projectile.lastTargetPosition, projectile.splashRadius, projectile.damage, projectile.ownerId, projectile.enemyId)
			end
			if remotes ~= nil and remotes.UnitFired ~= nil and remotes.UnitFired.FireAllClients ~= nil then
				remotes.UnitFired:FireAllClients({
					phase = "impact",
					unitId = projectile.unitId,
					targetPosition = projectile.lastTargetPosition,
					splashRadius = projectile.splashRadius,
				})
			end
		else
			projectile.position = {
				x = projectile.position.x + dx / distance * step,
				y = projectile.position.y + dy / distance * step,
				z = projectile.position.z + dz / distance * step,
			}
			projectile.part.Position = Vector3.new(
				projectile.position.x,
				projectile.position.y + PROJECTILE_VISUAL_HEIGHT,
				projectile.position.z
			)
		end
	end
end

function UnitService.update(dt)
	if gameLoop.getPhase() ~= "Defending" then
		return
	end

	for _, record in ipairs(units) do
		record.cooldown -= dt
		if record.cooldown > 0 then
			continue
		end
		local attack = record.attack
		if attack == nil then
			continue
		end

		local candidates = enemyService.getEnemiesInRange(record.position, attack.range)
		if #candidates == 0 then
			continue
		end

		local ability = attack.ability
		local shotCount = 1
		if ability ~= nil and ability.kind == "multiShot" then
			shotCount = AbilityEffects.multiShotCount(ability)
		end

		local mode = record.targetMode or attack.targetMode or "first"
		local chosen = {}
		local pool = {}
		for index, enemy in ipairs(candidates) do
			pool[index] = enemy
		end
		for _ = 1, shotCount do
			local best = Targeting.selectTarget(pool, mode, record.position)
			if best == nil then
				break
			end
			table.insert(chosen, best)
			for index = #pool, 1, -1 do
				if pool[index] == best then
					table.remove(pool, index)
					break
				end
			end
		end

		local fired = false
		for _, target in ipairs(chosen) do
			local damage = attack.damage
			if ability ~= nil and ability.kind == "damageBoost" then
				damage = AbilityEffects.applyDamageBoost(damage, ability.multiplier)
			end
			if attack.delivery == "hitscan" then
				combat.damageEnemy(target.id, damage, record.ownerId, attack.ability)
				fired = true
			elseif attack.delivery == "projectile" then
				spawnProjectile(record, target, damage, attack)
				fired = true
			end
		end

		if fired and chosen[1] ~= nil then
			record.cooldown = 1 / attack.fireRate
			local targetPos = chosen[1].position
			if record.isModel and record.root ~= nil then
				local dx = targetPos.x - record.position.x
				local dz = targetPos.z - record.position.z
				if dx * dx + dz * dz > 1e-4 then
					local yaw = math.atan2(-dx, -dz)
					local worldPos = Vector3.new(record.position.x, record.position.y + (record.footOffset or 0), record.position.z)
					record.root:PivotTo(CFrame.new(worldPos) * CFrame.Angles(0, yaw, 0))
				end
			end
			if remotes ~= nil and remotes.UnitFired ~= nil and remotes.UnitFired.FireAllClients ~= nil then
				remotes.UnitFired:FireAllClients({
					phase = "fire",
					unitInstanceId = record.unitInstanceId,
					unitId = record.unitId,
					level = record.level,
					delivery = attack.delivery,
					origin = record.position,
					targetPosition = targetPos,
					splashRadius = attack.splashRadius,
				})
			end
		end
	end

	UnitService.updateProjectiles(dt)
end

return UnitService
