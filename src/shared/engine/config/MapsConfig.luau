--[[
	MapsConfig.luau — map catalog (id-keyed) + defaultMapId.
	Content-authoring surface. Plain {x,y,z} triples only. The path is an
	S-curve about 280 studs long inside a 200x200 area, with 14 build nodes
	spread beside it. v1 ships one map; current-map selection = defaultMapId.
]]

local Maps = {
	kircholm1605 = {
		id = "kircholm1605",
		displayName = "Kircholm 1605",

		-- Primary enemy path: entrance (west) → exit (east).
		-- Segment lengths: 60 + 60 + 60 + 40 + 60 = 280 studs.
		waypoints = {
			{ x = -90, y = 0, z = -40 },
			{ x = -30, y = 0, z = -40 },
			{ x = -30, y = 0, z = 20 },
			{ x = 30, y = 0, z = 20 },
			{ x = 30, y = 0, z = -20 },
			{ x = 90, y = 0, z = -20 },
		},

		buildNodes = {
			{ id = "n1", position = { x = -60, y = 0, z = -52 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n2", position = { x = -60, y = 0, z = -28 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n3", position = { x = -42, y = 0, z = -20 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n4", position = { x = -18, y = 0, z = -20 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n5", position = { x = -42, y = 0, z = 10 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n6", position = { x = -18, y = 0, z = 10 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n7", position = { x = -10, y = 0, z = 8 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n8", position = { x = -10, y = 0, z = 32 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n9", position = { x = 20, y = 0, z = 8 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n10", position = { x = 20, y = 0, z = 32 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n11", position = { x = 18, y = 0, z = 0 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n12", position = { x = 42, y = 0, z = 0 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n13", position = { x = 60, y = 0, z = -32 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n14", position = { x = 60, y = 0, z = -8 }, size = { x = 4, y = 1, z = 4 } },
		},

		startLives = 20,

		groundColor = { r = 0.25, g = 0.4, b = 0.2 },
		pathColor = { r = 0.55, g = 0.45, b = 0.3 },
		nodeColor = { r = 0.7, g = 0.7, b = 0.7 },

		camera = {
			position = { x = 0, y = 130, z = -120 },
			lookAt = { x = 0, y = 0, z = 0 },
		},

		factionRestriction = "plc",
	},
}

local defaultMapId = "kircholm1605"

return { Maps = Maps, defaultMapId = defaultMapId }
