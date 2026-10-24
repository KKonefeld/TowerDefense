--[[
	EnemiesConfig.luau — enemy catalog (id-keyed map of EnemyConfig).
	Content-authoring surface. Plain numbers only; colors are {r,g,b} 0..1.
]]

local Enemies = {
	raider = {
		id = "raider",
		displayName = "Raider",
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

	heavy = {
		id = "heavy",
		displayName = "Heavy",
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
		displayName = "Boss",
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
