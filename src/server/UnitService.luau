--[[
	UnitService.luau — single registry of placed units + firing (server).
	Registry entry: {
		unitInstanceId (HttpService GUID, server-issued),
		unitId, ownerId (userId string?, nil = unowned), nodeId, level,
		attack (current AttackBlock — per-level override after upgrade),
		cooldown, part, position (plain Vec3).
	}
	Placement assumes RemoteHandlers already validated phase, node freedom,
	affordability and unlock state. Targeting goes through the pure shared
	Targeting module (first/last/strong/closest, distance for closest).
	Fire cadence comes from the current attack block's fireRate. Hitscan is
	instant damage; projectile delivery spawns server-owned projectile Parts
	that home toward the target and explode on impact (+ splash when
	splashRadius is set). Unit attack abilities (slow/stun/damageBoost/
	multiShot) are dispatched through Combat / AbilityEffects.
	Broadcasts UnitPlaced / UnitUpgraded / UnitSold.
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

-- Visual-only projectile placeholder size (non-gameplay; balance lives in
-- UnitsConfig attack blocks).
local PROJECTILE_SIZE = 1
local PROJECTILE_VISUAL_HEIGHT = 0.5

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

-- Placement assumes pre-validation (phase/node/affordability/unlock) by
-- RemoteHandlers. Returns the new unitInstanceId.
function UnitService.place(unitId, nodeId, player)
	local unitConfig = configs.units[unitId]
	if unitConfig == nil or UnitService.isNodeOccupied(nodeId) then
		return nil
	end
	local node = mapLoader.getBuildNode(nodeId)
	if node == nil then
		return nil
	end

	local skin = configs.skins and configs.skins[unitId]
	local color = skin and skin.color or configs.factions[unitConfig.factionId].color
	local size = skin and skin.size or unitConfig.size

	local unitInstanceId = game:GetService("HttpService"):GenerateGUID(false)
	local part = Instance.new("Part")
	part.Name = "Unit_" .. unitId
	part.Anchored = true
	part.CanCollide = false
	part.Color = Color3.new(color.r, color.g, color.b)
	part.Size = Vector3.new(size.x, size.y, size.z)
	part.Position = Vector3.new(node.position.x, node.position.y + size.y / 2, node.position.z)
	part:SetAttribute("unitInstanceId", unitInstanceId)
	part.Parent = UnitService.getFolder()

	local record = {
		unitInstanceId = unitInstanceId,
		unitId = unitId,
		ownerId = player and tostring(player.UserId) or nil,
		nodeId = nodeId,
		level = 1,
		attack = unitConfig.upgrade.attacks[1],
		cooldown = 0,
		part = part,
		position = { x = node.position.x, y = node.position.y, z = node.position.z },
	}
	table.insert(units, record)
	byId[unitInstanceId] = record

	remotes.UnitPlaced:FireAllClients({
		unitInstanceId = unitInstanceId,
		unitId = unitId,
		nodeId = nodeId,
		level = record.level,
	})
	return unitInstanceId
end

-- Swaps the full attack block for the next level via TowerUpgradeService.
-- Returns the new level or nil when capped / unknown.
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
	remotes.UnitUpgraded:FireAllClients({
		unitInstanceId = unitInstanceId,
		level = record.level,
	})
	return record.level
end

-- Removes the unit and frees its node. Returns the freed nodeId.
function UnitService.sell(unitInstanceId)
	local record = byId[unitInstanceId]
	if record == nil then
		return nil
	end
	local nodeId = record.nodeId
	record.part:SetAttribute("unitInstanceId", nil)
	record.part:Destroy()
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
	return nodeId
end

-- PlayerRemoving: auto-sell the player's units (refund =
-- EconomyMath.sellRefund, nodes freed, UnitSold broadcast) instead of
-- orphaning them. Only units that cannot be resolved to a config keep
-- ownerId=nil and simulate on.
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
			local nodeId = UnitService.sell(record.unitInstanceId)
			if nodeId ~= nil then
				if refund > 0 then
					services.economyService.refund(player, refund)
				end
				services.playerData.removeUnit(player, record.unitInstanceId)
			end
		else
			record.ownerId = nil -- orphaned: cannot be sold without config
		end
	end
end

-- GetGameState snapshot: plain tables only.
function UnitService.getSnapshot()
	local snapshot = {}
	for _, record in ipairs(units) do
		table.insert(snapshot, {
			id = record.unitInstanceId,
			unitId = record.unitId,
			nodeId = record.nodeId,
			level = record.level,
		})
	end
	return snapshot
end

function UnitService.clearAll()
	for _, record in ipairs(units) do
		record.part:SetAttribute("unitInstanceId", nil)
		record.part:Destroy()
	end
	units = {}
	byId = {}
	for _, projectile in ipairs(projectiles) do
		projectile.part:Destroy()
	end
	projectiles = {}
end

-- Wave cleared: drop all in-flight projectiles (their targets are already
-- dead/leaked/removed).
function UnitService.onWaveCleared()
	for _, projectile in ipairs(projectiles) do
		projectile.part:Destroy()
	end
	projectiles = {}
end

-- -------- firing --------

local function spawnProjectile(record, target, damage, attack)
	local part = Instance.new("Part")
	part.Name = "Projectile_" .. record.unitId
	part.Anchored = true
	part.CanCollide = false
	part.Color = record.part.Color
	part.Size = Vector3.new(PROJECTILE_SIZE, PROJECTILE_SIZE, PROJECTILE_SIZE)
	part.Position = Vector3.new(record.position.x, PROJECTILE_VISUAL_HEIGHT, record.position.z)
	part.Parent = UnitService.getProjectileFolder()

	table.insert(projectiles, {
		part = part,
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
			-- Impact: direct hit on the target plus splash when configured.
			projectile.part:Destroy()
			table.remove(projectiles, index)
			if targetAlive then
				combat.damageEnemy(projectile.enemyId, projectile.damage, projectile.ownerId, projectile.ability)
			end
			if projectile.splashRadius ~= nil then
				combat.splash(projectile.lastTargetPosition, projectile.splashRadius, projectile.damage, projectile.ownerId, projectile.enemyId)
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

		-- Pick up to shotCount distinct targets through the shared pure
		-- Targeting module (closest uses distance to the unit).
		local chosen = {}
		local pool = {}
		for index, enemy in ipairs(candidates) do
			pool[index] = enemy
		end
		for shot = 1, shotCount do
			local best = Targeting.selectTarget(pool, attack.targetMode, record.position)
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
		if fired then
			record.cooldown = 1 / attack.fireRate
		end
	end

	UnitService.updateProjectiles(dt)
end

return UnitService
