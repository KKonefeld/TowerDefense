--[[
	combat_spec.luau — Combat damage application with injected enemy/economy/
	gameLoop doubles (headless). Covers: armor math, exactly-once kill
	credits with last-hit attribution, dead/leaked enemy guards, ability
	hooks firing on armor-negated hits, and splash radius behavior.
]]

local Harness = require("../harness")
local Combat = require("../../src/server/Combat")

local function newWorld()
	local world = {
		enemies = {},
		byId = {},
		nextId = 0,
		credits = {},
		killedHooks = 0,
		removed = {},
	}

	local enemyService = {
		getEnemy = function(enemyId)
			return world.byId[enemyId]
		end,
		setEnemyHp = function(enemy, hp)
			local clamped = hp
			if clamped < 0 then
				clamped = 0
			end
			if clamped > enemy.maxHp then
				clamped = enemy.maxHp
			end
			enemy.hp = clamped
			return clamped
		end,
		removeEnemy = function(enemy, reason)
			enemy.removed = true
			table.insert(world.removed, { id = enemy.id, reason = reason })
		end,
		applySlow = function(enemy, multiplier, duration)
			enemy.slowApplied = { multiplier = multiplier, duration = duration }
		end,
		applyStun = function(enemy, duration)
			enemy.stunApplied = duration
		end,
		getEnemiesInRadius = function(position, radius)
			local result = {}
			for _, enemy in ipairs(world.enemies) do
				if not enemy.removed and not enemy.dead and not enemy.leaked then
					local dx = enemy.position.x - position.x
					local dy = enemy.position.y - position.y
					local dz = enemy.position.z - position.z
					if math.sqrt(dx * dx + dy * dy + dz * dz) <= radius then
						table.insert(result, enemy)
					end
				end
			end
			return result
		end,
	}
	local economyService = {
		creditKill = function(ownerId, enemyConfig, difficulty)
			table.insert(world.credits, { ownerId = ownerId, config = enemyConfig, difficulty = difficulty })
		end,
	}
	local gameLoop = {
		onEnemyKilled = function()
			world.killedHooks += 1
		end,
	}
	Combat.init(nil, {
		enemyService = enemyService,
		economyService = economyService,
		gameLoop = gameLoop,
	})
	world.enemyService = enemyService
	return world
end

local function newEnemy(world, overrides)
	overrides = overrides or {}
	world.nextId += 1
	local enemy = {
		id = overrides.id or ("e" .. tostring(world.nextId)),
		hp = overrides.hp or 100,
		maxHp = overrides.maxHp or overrides.hp or 100,
		armor = overrides.armor or 0,
		dead = overrides.dead or false,
		leaked = overrides.leaked or false,
		removed = false,
		enemyConfig = overrides.enemyConfig or { id = "raider", reward = 10 },
		difficulty = overrides.difficulty or { id = "normal", rewardMult = 1 },
		lastHitOwnerId = nil,
		position = overrides.position or { x = 0, y = 0, z = 0 },
		slowApplied = nil,
		stunApplied = nil,
	}
	table.insert(world.enemies, enemy)
	world.byId[enemy.id] = enemy
	return enemy
end

Harness.describe("Combat.computeDamage", function()
	Harness.it("floors the raw hit and applies armor flat reduction", function()
		Harness.expect(Combat.computeDamage(25.9, 0)).toBe(25)
		Harness.expect(Combat.computeDamage(25, 4.7)).toBe(21)
	end)

	Harness.it("never returns a negative value", function()
		Harness.expect(Combat.computeDamage(3, 10)).toBe(0)
	end)
end)

Harness.describe("Combat.damageEnemy", function()
	Harness.it("credits the last-hit owner exactly once and removes the enemy on the same tick", function()
		local world = newWorld()
		local enemy = newEnemy(world, { hp = 100, maxHp = 100 })
		Harness.expect(Combat.damageEnemy(enemy.id, 30, "ownerA")).toBeFalsey()
		Harness.expect(enemy.hp).toBe(70)
		Harness.expect(Combat.damageEnemy(enemy.id, 999, "ownerB")).toBeTruthy()
		Harness.expect(#world.credits).toBe(1)
		Harness.expect(world.credits[1].ownerId).toBe("ownerB")
		Harness.expect(enemy.removed).toBeTruthy()
		Harness.expect(#world.removed).toBe(1)
		Harness.expect(world.removed[1].reason).toBe("death")
		Harness.expect(world.killedHooks).toBe(1)
	end)

	Harness.it("does not credit or re-remove an already dead enemy", function()
		local world = newWorld()
		local enemy = newEnemy(world, { hp = 10, maxHp = 10 })
		Combat.damageEnemy(enemy.id, 10, "ownerA")
		Harness.expect(Combat.damageEnemy(enemy.id, 999, "ownerB")).toBeFalsey()
		Harness.expect(#world.credits).toBe(1)
		Harness.expect(#world.removed).toBe(1)
	end)

	Harness.it("ignores leaked enemies", function()
		local world = newWorld()
		local enemy = newEnemy(world, { hp = 100, leaked = true })
		Harness.expect(Combat.damageEnemy(enemy.id, 999, "ownerA")).toBeFalsey()
		Harness.expect(#world.credits).toBe(0)
		Harness.expect(#world.removed).toBe(0)
	end)

	Harness.it("a non-lethal hit reduces hp without crediting a kill", function()
		local world = newWorld()
		local enemy = newEnemy(world, { hp = 100, maxHp = 100 })
		Harness.expect(Combat.damageEnemy(enemy.id, 40, "ownerA")).toBeFalsey()
		Harness.expect(enemy.hp).toBe(60)
		Harness.expect(#world.credits).toBe(0)
	end)

	Harness.it("an armor-negated hit still applies the slow ability", function()
		local world = newWorld()
		local enemy = newEnemy(world, { hp = 100, maxHp = 100, armor = 10 })
		local ability = { kind = "slow", multiplier = 0.5, duration = 2 }
		Harness.expect(Combat.damageEnemy(enemy.id, 5, "ownerA", ability)).toBeFalsey()
		Harness.expect(enemy.hp).toBe(100)
		Harness.expect(enemy.slowApplied.multiplier).toBe(0.5)
		Harness.expect(enemy.slowApplied.duration).toBe(2)
		Harness.expect(#world.credits).toBe(0)
	end)

	Harness.it("an armor-negated hit still applies the stun ability", function()
		local world = newWorld()
		local enemy = newEnemy(world, { hp = 100, maxHp = 100, armor = 10 })
		local ability = { kind = "stun", duration = 1.25 }
		Harness.expect(Combat.damageEnemy(enemy.id, 5, "ownerA", ability)).toBeFalsey()
		Harness.expect(enemy.stunApplied).toBe(1.25)
		Harness.expect(enemy.hp).toBe(100)
	end)
end)

Harness.describe("Combat.splash", function()
	Harness.it("damages every enemy in radius except the direct hit target", function()
		local world = newWorld()
		local direct = newEnemy(world, { id = "direct", hp = 100, position = { x = 0, y = 0, z = 0 } })
		local close = newEnemy(world, { id = "close", hp = 100, position = { x = 3, y = 0, z = 0 } })
		local far = newEnemy(world, { id = "far", hp = 100, position = { x = 10, y = 0, z = 0 } })
		Combat.splash({ x = 0, y = 0, z = 0 }, 5, 20, "ownerA", direct.id)
		Harness.expect(direct.hp).toBe(100)
		Harness.expect(close.hp).toBe(80)
		Harness.expect(far.hp).toBe(100)
	end)

	Harness.it("applies the same damage to every enemy in radius (no falloff)", function()
		local world = newWorld()
		local first = newEnemy(world, { id = "first", hp = 100, position = { x = 1, y = 0, z = 0 } })
		local second = newEnemy(world, { id = "second", hp = 100, position = { x = 4, y = 0, z = 0 } })
		Combat.splash({ x = 0, y = 0, z = 0 }, 5, 20, "ownerA", "nobody")
		Harness.expect(first.hp).toBe(80)
		Harness.expect(second.hp).toBe(80)
	end)
end)
