--[[
	UnitsConfig.luau — unit catalog (id-keyed map of UnitConfig).
	Content-authoring surface: add/remove/rebalance units here only.
	All 7 Commonwealth units carry approved rbxassetid:// portrait thumbnails
	for the bottom dock & unit inspection panel, and 1/2 player scale bounds.
]]

local Units = {
	pikeman = {
		id = "pikeman",
		displayName = "Pikeman",
		description = "Frontline pike wall. Short-range strikes stun advancing foes.",
		thumbnail = "rbxassetid://105624155008682",
		factionId = "plc",
		cost = 25,
		size = { x = 1.0, y = 2.4, z = 1.0 },
		targetMode = "closest",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 20, [3] = 45 },
			attacks = {
				[1] = {
					delivery = "hitscan",
					damage = 30,
					range = 10,
					fireRate = 1.0,
					targetMode = "closest",
					ability = { kind = "stun", duration = 0.5 },
				},
				[2] = {
					delivery = "hitscan",
					damage = 48,
					range = 12,
					fireRate = 1.2,
					targetMode = "closest",
					ability = { kind = "stun", duration = 0.75 },
				},
				[3] = {
					delivery = "hitscan",
					damage = 75,
					range = 14,
					fireRate = 1.5,
					targetMode = "closest",
					ability = { kind = "stun", duration = 1.0 },
				},
			},
		},
		unlock = { source = "catalog", rarity = "common", unlockedByDefault = true },
	},

	musketeer = {
		id = "musketeer",
		displayName = "Musketeer",
		description = "Crown matchlock marksman. Black-powder volleys slow enemies on hit.",
		thumbnail = "rbxassetid://112101542648692",
		factionId = "plc",
		cost = 50,
		size = { x = 1.1, y = 2.7, z = 1.1 },
		targetMode = "first",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 40, [3] = 80 },
			attacks = {
				[1] = {
					delivery = "hitscan",
					damage = 24,
					range = 26,
					fireRate = 1.0,
					targetMode = "first",
					ability = { kind = "slow", multiplier = 0.8, duration = 1.5 },
				},
				[2] = {
					delivery = "hitscan",
					damage = 38,
					range = 30,
					fireRate = 1.2,
					targetMode = "first",
					ability = { kind = "slow", multiplier = 0.6, duration = 2.0 },
				},
				[3] = {
					delivery = "hitscan",
					damage = 60,
					range = 34,
					fireRate = 1.5,
					targetMode = "first",
					ability = { kind = "slow", multiplier = 0.45, duration = 3.0 },
				},
			},
		},
		unlock = { source = "catalog", rarity = "common", unlockedByDefault = true },
	},

	winged_hussar = {
		id = "winged_hussar",
		displayName = "Winged Hussar",
		description = "Shock lancer in winged armor. Consecutive strikes surge in power.",
		thumbnail = "rbxassetid://115206554412875",
		factionId = "plc",
		cost = 90,
		size = { x = 1.3, y = 2.55, z = 1.3 },
		targetMode = "last",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 70, [3] = 150 },
			attacks = {
				[1] = {
					delivery = "hitscan",
					damage = 28,
					range = 18,
					fireRate = 1.0,
					targetMode = "last",
					ability = { kind = "damageBoost", multiplier = 1.1 },
				},
				[2] = {
					delivery = "hitscan",
					damage = 45,
					range = 20,
					fireRate = 1.25,
					targetMode = "last",
					ability = { kind = "damageBoost", multiplier = 1.25 },
				},
				[3] = {
					delivery = "hitscan",
					damage = 72,
					range = 22,
					fireRate = 1.5,
					targetMode = "last",
					ability = { kind = "damageBoost", multiplier = 1.5 },
				},
			},
		},
		unlock = { source = "catalog", rarity = "rare", unlockedByDefault = true },
	},

	cannoneer = {
		id = "cannoneer",
		displayName = "Cannoneer",
		description = "Crown siege gunner. Heavy bronze cannonballs shatter formations.",
		thumbnail = "rbxassetid://135902075295972",
		factionId = "plc",
		cost = 140,
		size = { x = 1.65, y = 1.95, z = 1.65 },
		targetMode = "strong",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 110, [3] = 220 },
			attacks = {
				[1] = {
					delivery = "projectile",
					damage = 55,
					range = 32,
					fireRate = 0.45,
					projectileSpeed = 42,
					splashRadius = 7,
					targetMode = "strong",
				},
				[2] = {
					delivery = "projectile",
					damage = 88,
					range = 36,
					fireRate = 0.5,
					projectileSpeed = 48,
					splashRadius = 8.5,
					targetMode = "strong",
				},
				[3] = {
					delivery = "projectile",
					damage = 140,
					range = 40,
					fireRate = 0.55,
					projectileSpeed = 54,
					splashRadius = 10,
					targetMode = "strong",
				},
			},
		},
		unlock = { source = "catalog", rarity = "epic", unlockedByDefault = true },
	},

	-- -------- Summon Gate (gacha) exclusives — unlocked per-player, session-only --------

	arbalestier = {
		id = "arbalestier",
		displayName = "Arbalestier",
		description = "Heavy steel crossbowman with extreme range over river approaches.",
		thumbnail = "rbxassetid://81268035316105",
		factionId = "plc",
		cost = 70,
		size = { x = 1.1, y = 2.4, z = 1.1 },
		targetMode = "first",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 55, [3] = 110 },
			attacks = {
				[1] = {
					delivery = "hitscan",
					damage = 42,
					range = 40,
					fireRate = 0.85,
					targetMode = "first",
				},
				[2] = {
					delivery = "hitscan",
					damage = 64,
					range = 44,
					fireRate = 0.95,
					targetMode = "first",
				},
				[3] = {
					delivery = "hitscan",
					damage = 98,
					range = 48,
					fireRate = 1.1,
					targetMode = "first",
				},
			},
		},
		unlock = { source = "gacha", rarity = "common", unlockedByDefault = false },
	},

	hajduk = {
		id = "hajduk",
		displayName = "Hajduk",
		description = "Crown sabre & carbine skirmisher with escalating strike damage.",
		thumbnail = "rbxassetid://81744545225270",
		factionId = "plc",
		cost = 60,
		size = { x = 1.0, y = 2.4, z = 1.0 },
		targetMode = "closest",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 50, [3] = 100 },
			attacks = {
				[1] = {
					delivery = "hitscan",
					damage = 28,
					range = 12,
					fireRate = 1.1,
					targetMode = "closest",
					ability = { kind = "damageBoost", multiplier = 1.1 },
				},
				[2] = {
					delivery = "hitscan",
					damage = 45,
					range = 14,
					fireRate = 1.3,
					targetMode = "closest",
					ability = { kind = "damageBoost", multiplier = 1.25 },
				},
				[3] = {
					delivery = "hitscan",
					damage = 70,
					range = 16,
					fireRate = 1.5,
					targetMode = "closest",
					ability = { kind = "damageBoost", multiplier = 1.5 },
				},
			},
		},
		unlock = { source = "gacha", rarity = "rare", unlockedByDefault = false },
	},

	lisowczyk = {
		id = "lisowczyk",
		displayName = "Lisowczyk",
		description = "Borderlands carbine rider firing high-velocity explosive shot.",
		thumbnail = "rbxassetid://79778816549056",
		factionId = "plc",
		cost = 120,
		size = { x = 1.3, y = 2.25, z = 1.3 },
		targetMode = "strong",
		upgrade = {
			maxLevel = 3,
			costs = { [2] = 95, [3] = 190 },
			attacks = {
				[1] = {
					delivery = "projectile",
					damage = 34,
					range = 28,
					fireRate = 0.95,
					projectileSpeed = 72,
					splashRadius = 3.5,
					targetMode = "strong",
				},
				[2] = {
					delivery = "projectile",
					damage = 54,
					range = 32,
					fireRate = 1.1,
					projectileSpeed = 82,
					splashRadius = 4,
					targetMode = "strong",
				},
				[3] = {
					delivery = "projectile",
					damage = 84,
					range = 36,
					fireRate = 1.3,
					projectileSpeed = 92,
					splashRadius = 4.5,
					targetMode = "strong",
				},
			},
		},
		unlock = { source = "gacha", rarity = "epic", unlockedByDefault = false },
	},
}

return { Units = Units }
