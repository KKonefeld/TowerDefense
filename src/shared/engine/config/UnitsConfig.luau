--[[
	UnitsConfig.luau — unit catalog (id-keyed map of UnitConfig).
	Content-authoring surface: add/remove/rebalance units here only.
	upgrade.attacks entries are full AttackBlock overrides per level (not
	just stats) — TowerUpgradeService swaps the whole block. sellRefundRatio
	is omitted here so EconomyMath falls back to BalanceConfig.defaultSellRefundRatio.
]]

local Units = {
	musketeer = {
		id = "musketeer",
		displayName = "Musketeer",
		description = "Ranged marksman. Hitscan shots slow enemies on hit.",
		factionId = "plc",
		cost = 50,
		size = { x = 2, y = 4, z = 2 },
		targetMode = "first",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 40, [3] = 80 },
			attacks = {
				[1] = {
					delivery = "hitscan",
					damage = 22,
					range = 24,
					fireRate = 1.0,
					targetMode = "first",
					ability = { kind = "slow", multiplier = 0.8, duration = 1.5 },
				},
				[2] = {
					delivery = "hitscan",
					damage = 36,
					range = 28,
					fireRate = 1.2,
					targetMode = "first",
					ability = { kind = "slow", multiplier = 0.6, duration = 2.0 },
				},
				[3] = {
					delivery = "hitscan",
					damage = 58,
					range = 32,
					fireRate = 1.5,
					targetMode = "first",
					ability = { kind = "slow", multiplier = 0.45, duration = 3.0 },
				},
			},
		},
		unlock = { source = "catalog", rarity = "common", unlockedByDefault = true },
	},

	pikeman = {
		id = "pikeman",
		displayName = "Pikeman",
		description = "Short-range melee. Strikes stun enemies in reach.",
		factionId = "plc",
		cost = 25,
		size = { x = 1.5, y = 3, z = 1.5 },
		targetMode = "closest",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 20, [3] = 45 },
			attacks = {
				[1] = {
					delivery = "hitscan",
					damage = 30,
					range = 8,
					fireRate = 1.0,
					targetMode = "closest",
					ability = { kind = "stun", duration = 0.5 },
				},
				[2] = {
					delivery = "hitscan",
					damage = 48,
					range = 10,
					fireRate = 1.2,
					targetMode = "closest",
					ability = { kind = "stun", duration = 0.75 },
				},
				[3] = {
					delivery = "hitscan",
					damage = 75,
					range = 12,
					fireRate = 1.5,
					targetMode = "closest",
					ability = { kind = "stun", duration = 1.0 },
				},
			},
		},
		unlock = { source = "catalog", rarity = "common", unlockedByDefault = true },
	},

	cannoneer = {
		id = "cannoneer",
		displayName = "Cannoneer",
		description = "Siege gunner. Lobbed cannonballs splash over an area.",
		factionId = "plc",
		cost = 140,
		size = { x = 3, y = 2.5, z = 3 },
		targetMode = "strong",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 110, [3] = 220 },
			attacks = {
				[1] = {
					delivery = "projectile",
					damage = 50,
					range = 30,
					fireRate = 0.4,
					projectileSpeed = 40,
					splashRadius = 6,
					targetMode = "strong",
				},
				[2] = {
					delivery = "projectile",
					damage = 80,
					range = 34,
					fireRate = 0.45,
					projectileSpeed = 45,
					splashRadius = 7.5,
					targetMode = "strong",
				},
				[3] = {
					delivery = "projectile",
					damage = 130,
					range = 38,
					fireRate = 0.5,
					projectileSpeed = 50,
					splashRadius = 9,
					targetMode = "strong",
				},
			},
		},
		unlock = { source = "catalog", rarity = "common", unlockedByDefault = true },
	},

	winged_hussar = {
		id = "winged_hussar",
		displayName = "Winged Hussar",
		description = "Shock cavalry. Each hit empowers the next strike.",
		factionId = "plc",
		cost = 90,
		size = { x = 2, y = 3, z = 2 },
		targetMode = "last",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 70, [3] = 150 },
			attacks = {
				[1] = {
					delivery = "hitscan",
					damage = 26,
					range = 18,
					fireRate = 1.0,
					targetMode = "last",
					ability = { kind = "damageBoost", multiplier = 1.1 },
				},
				[2] = {
					delivery = "hitscan",
					damage = 42,
					range = 20,
					fireRate = 1.25,
					targetMode = "last",
					ability = { kind = "damageBoost", multiplier = 1.25 },
				},
				[3] = {
					delivery = "hitscan",
					damage = 68,
					range = 22,
					fireRate = 1.5,
					targetMode = "last",
					ability = { kind = "damageBoost", multiplier = 1.5 },
				},
			},
		},
		unlock = { source = "catalog", rarity = "common", unlockedByDefault = true },
	},
}

return { Units = Units }
