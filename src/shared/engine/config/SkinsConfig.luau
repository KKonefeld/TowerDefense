--[[
	SkinsConfig.luau — placeholder skins keyed by unitId (displayName, color,
	size). Placeholder-first visuals: colored Parts only (Asset & Toolbox
	Policy) — skin swaps are config-only edits.
]]

local Skins = {
	musketeer = {
		unitId = "musketeer",
		displayName = "Royal Musketeer",
		color = { r = 0.55, g = 0.15, b = 0.2 },
		size = { x = 2, y = 4, z = 2 },
	},

	pikeman = {
		unitId = "pikeman",
		displayName = "Sarmatian Pikeman",
		color = { r = 0.5, g = 0.5, b = 0.55 },
		size = { x = 1.5, y = 3, z = 1.5 },
	},

	cannoneer = {
		unitId = "cannoneer",
		displayName = "Gunner of the Rzeczpospolita",
		color = { r = 0.25, g = 0.3, b = 0.3 },
		size = { x = 3, y = 2.5, z = 3 },
	},

	winged_hussar = {
		unitId = "winged_hussar",
		displayName = "Winged Hussar",
		color = { r = 0.85, g = 0.1, b = 0.1 },
		size = { x = 2, y = 3, z = 2 },
	},
}

return { Skins = Skins }
