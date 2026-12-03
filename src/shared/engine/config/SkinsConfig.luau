--[[
	SkinsConfig.luau — skin display metadata for all 7 Commonwealth units.
	Synced between src/ and ReplicatedStorage.Shared.engine.config.
]]

local Skins = {
	musketeer = {
		unitId = "musketeer",
		displayName = "Royal Musketeer",
		color = { r = 0.55, g = 0.15, b = 0.2 },
		size = { x = 1.1, y = 2.7, z = 1.1 },
	},

	pikeman = {
		unitId = "pikeman",
		displayName = "Sarmatian Pikeman",
		color = { r = 0.5, g = 0.5, b = 0.55 },
		size = { x = 1.0, y = 2.4, z = 1.0 },
	},

	cannoneer = {
		unitId = "cannoneer",
		displayName = "Gunner of the Rzeczpospolita",
		color = { r = 0.25, g = 0.3, b = 0.3 },
		size = { x = 1.65, y = 1.95, z = 1.65 },
	},

	winged_hussar = {
		unitId = "winged_hussar",
		displayName = "Winged Hussar",
		color = { r = 0.85, g = 0.1, b = 0.1 },
		size = { x = 1.3, y = 2.55, z = 1.3 },
	},

	arbalestier = {
		unitId = "arbalestier",
		displayName = "Steppe Arbalestier",
		color = { r = 0.35, g = 0.4, b = 0.15 },
		size = { x = 1.1, y = 2.4, z = 1.1 },
	},

	hajduk = {
		unitId = "hajduk",
		displayName = "Hajduk of the Dniester",
		color = { r = 0.6, g = 0.25, b = 0.3 },
		size = { x = 1.0, y = 2.4, z = 1.0 },
	},

	lisowczyk = {
		unitId = "lisowczyk",
		displayName = "Lisowczyk Rider",
		color = { r = 0.8, g = 0.65, b = 0.15 },
		size = { x = 1.3, y = 2.25, z = 1.3 },
	},
}

return { Skins = Skins }
