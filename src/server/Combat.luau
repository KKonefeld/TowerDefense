--[[
	Combat.luau — server damage application + ability dispatch hooks.
	damageEnemy: floors the incoming damage, applies enemy armor
	flat-reduction via AbilityEffects, dispatches slow/stun unit-ability
	hooks, credits the last-hit kill reward exactly once, and removes dead
	enemies on the same tick. splash() damages every enemy within a radius
	of a projectile impact (no falloff in v1).

	computeDamage is pure (probe/test friendly): base = floor(rawDamage),
	then AbilityEffects.damageWithArmor(base, armor).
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
			error("Combat: unexpected require path '" .. relative .. "'", 2)
		end
		for part in string.gmatch(relative, "[^/]+") do
			node = node:FindFirstChild(part)
			if node == nil then
				error("Combat: missing require path segment '" .. part .. "'", 2)
			end
		end
		return require(node)
	end
	return require("../" .. relative)
end

local AbilityEffects = requirePath("shared/engine/AbilityEffects")

local Combat = {}

local enemyService
local economyService
local gameLoop

-- Pure damage math: floors the raw hit, applies armor flat-reduction, never
-- below 0. Result is always an integer.
function Combat.computeDamage(rawDamage, armor)
	local base = math.floor(rawDamage)
	return AbilityEffects.damageWithArmor(base, armor or 0)
end

function Combat.init(configs, deps)
	enemyService = deps.enemyService
	economyService = deps.economyService
	gameLoop = deps.gameLoop
end

-- Applies damage to an enemy. Returns true when the hit killed it, false
-- otherwise. Kill reward is credited exactly once; the enemy is removed on
-- the same tick.
function Combat.damageEnemy(enemyId, rawDamage, ownerId, ability)
	local enemy = enemyService.getEnemy(enemyId)
	if enemy == nil or enemy.dead or enemy.leaked or enemy.removed then
		return false
	end

	local damage = Combat.computeDamage(rawDamage, enemy.armor)

	-- Ability hooks fire even on armor-negated hits (crowd control).
	if ability ~= nil then
		if ability.kind == "slow" then
			enemyService.applySlow(enemy, ability.multiplier, ability.duration)
		elseif ability.kind == "stun" then
			enemyService.applyStun(enemy, ability.duration)
		end
	end

	if damage > 0 then
		enemy.lastHitOwnerId = ownerId
		local newHp = enemyService.setEnemyHp(enemy, enemy.hp - damage)
		if newHp <= 0 then
			enemy.dead = true
			economyService.creditKill(enemy.lastHitOwnerId, enemy.enemyConfig, enemy.difficulty)
			enemyService.removeEnemy(enemy, "death")
			gameLoop.onEnemyKilled()
			return true
		end
	end
	return false
end

-- Splash damage on projectile impact: every enemy within radius (no falloff).
-- The directly-hit enemy is excluded so it is not damaged twice.
function Combat.splash(position, radius, damage, ownerId, excludeEnemyId)
	for _, enemy in ipairs(enemyService.getEnemiesInRadius(position, radius)) do
		if enemy.id ~= excludeEnemyId then
			Combat.damageEnemy(enemy.id, damage, ownerId, nil)
		end
	end
end

return Combat
