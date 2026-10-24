--[[
	FactionsConfig.luau — faction catalog (id-keyed map of FactionConfig).
	v1: plc is the only playable faction; sweden / muscovy / ottomans are
	reserved as attackers (playable = false) for later content.
]]

local Factions = {
	plc = {
		id = "plc",
		displayName = "Rzeczpospolita",
		color = { r = 0.72, g = 0.06, b = 0.16 },
		description = "Polish-Lithuanian Commonwealth — the defending side in v1.",
		playable = true,
	},

	sweden = {
		id = "sweden",
		displayName = "Sweden",
		color = { r = 0.2, g = 0.4, b = 0.8 },
		description = "Reserved attacker faction (not playable in v1).",
		playable = false,
	},

	muscovy = {
		id = "muscovy",
		displayName = "Muscovy",
		color = { r = 0.8, g = 0.1, b = 0.1 },
		description = "Reserved attacker faction (not playable in v1).",
		playable = false,
	},

	ottomans = {
		id = "ottomans",
		displayName = "Ottoman Empire",
		color = { r = 0.05, g = 0.6, b = 0.35 },
		description = "Reserved attacker faction (not playable in v1).",
		playable = false,
	},
}

return { Factions = Factions }
