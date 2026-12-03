--[[
	EnemiesConfig.luau — enemy catalog (id-keyed map of EnemyConfig).
	Content-authoring surface. Plain numbers only; colors are {r,g,b} 0..1.
]]

local Enemies = {
	raider = {
		id = "raider",
		displayName = "Reiter Musketman",
		maxHp = 60,
		speed = 6,
		reward = 10,
		damage = 1,
		size = { x = 2, y = 2, z = 2 },
		color = { r = 0.75, g = 0.3, b = 0.25 },
	},

	skirmisher = {
		id = "skirmisher",
		displayName = "Skirmisher",
		maxHp = 40,
		speed = 9,
		reward = 14,
		damage = 1,
		size = { x = 1.5, y = 2, z = 1.5 },
		color = { r = 0.9, g = 0.7, b = 0.2 },
		abilities = {
			{ kind = "speedBoost", multiplier = 1.5 },
		},
	},

	cossack_raider = {
		id = "cossack_raider",
		displayName = "Steppe Raider",
		maxHp = 35,
		speed = 11,
		reward = 12,
		damage = 1,
		size = { x = 1.5, y = 2, z = 1.5 },
		color = { r = 0.2, g = 0.45, b = 0.6 },
	},

	swedish_pikeman = {
		id = "swedish_pikeman",
		displayName = "Swedish Pikeman",
		maxHp = 180,
		speed = 4.5,
		reward = 22,
		damage = 2,
		size = { x = 2, y = 2.5, z = 2 },
		color = { r = 0.55, g = 0.5, b = 0.2 },
		abilities = {
			{ kind = "armor", flatReduction = 3 },
		},
	},

	heavy = {
		id = "heavy",
		displayName = "Armored Cuirassier",
		maxHp = 400,
		speed = 3.5,
		reward = 30,
		damage = 3,
		size = { x = 3, y = 3, z = 3 },
		color = { r = 0.35, g = 0.35, b = 0.4 },
		abilities = {
			{ kind = "armor", flatReduction = 5 },
		},
	},

	boss = {
		id = "boss",
		displayName = "Field Commander",
		maxHp = 3000,
		speed = 3,
		reward = 150,
		damage = 10,
		size = { x = 5, y = 6, z = 5 },
		color = { r = 0.5, g = 0.05, b = 0.05 },
		abilities = {
			{ kind = "regen", hpPerSec = 20 },
		},
	},
}

return { Enemies = Enemies }
