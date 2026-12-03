--[[
	MapsConfig.luau — map catalog (id-keyed) + defaultMapId.
	Content-authoring surface. Plain {x,y,z} triples only.
	defaultMapId stays kircholm1605 for v1 baseline stability; 8 historical
	Rzeczpospolita campaign prototypes are included for testing/preview.
]]

local Maps = {
	kircholm1605 = {
		id = "kircholm1605",
		displayName = "Kircholm 1605",

		-- Primary enemy path: Enlarged West → East S/U-curve (~380 studs) across stream bridge & hugging Central Bastion.
		waypoints = {
			{ x = -145, y = 0, z = 15 },
			{ x = -68, y = 0, z = 15 },
			{ x = -36, y = 0, z = -38 },
			{ x = 44, y = 0, z = -38 },
			{ x = 68, y = 0, z = -8 },
			{ x = 58, y = 0, z = 30 },
			{ x = 145, y = 0, z = 10 },
		},

		buildNodes = {
			{ id = "n1", position = { x = -102, y = 0, z = 4 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n2", position = { x = -102, y = 0, z = 26 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n3", position = { x = -64, y = 0, z = 4 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n4", position = { x = -40, y = 0, z = -26 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n5", position = { x = 4, y = 0, z = -50 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n6", position = { x = 40, y = 0, z = -26 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n7", position = { x = 58, y = 0, z = 42 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n8", position = { x = 102, y = 0, z = 4 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n9", position = { x = 108, y = 0, z = 28 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n10", position = { x = -12, y = 4, z = -10 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n11", position = { x = 20, y = 4, z = -10 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n12", position = { x = -46, y = 0, z = 34 }, size = { x = 5, y = 1, z = 5 } },
		},

		startLives = 20,

		waterZones = {
			{ x = -126, z = -42, width = 14, depth = 94 },
			{ x = -126, z = 40, width = 14, depth = 40 },
			{ x = 0, z = 115, width = 480, depth = 110 },
		},

		groundColor = { r = 0.44, g = 0.52, b = 0.19 },
		pathColor = { r = 0.46, g = 0.34, b = 0.22 },
		nodeColor = { r = 0.72, g = 0.70, b = 0.64 },

		camera = {
			position = { x = 0, y = 122, z = 148 },
			lookAt = { x = 0, y = 0, z = -4 },
		},

		factionRestriction = "plc",
	},

	-- Prototype 2: Kłuszyn 1610 (vs. Muscovy) — Twin-lane split through village fences.
	kluszyn1610 = {
		id = "kluszyn1610",
		displayName = "Kłuszyn 1610",

		waypoints = {
			{ x = -95, y = 0, z = 20 },
			{ x = -40, y = 0, z = 20 },
			{ x = -15, y = 0, z = 8 },
			{ x = 30, y = 0, z = 8 },
			{ x = 55, y = 0, z = 0 },
			{ x = 95, y = 0, z = 0 },
		},

		branches = {
			{
				weight = 0.5,
				waypoints = {
					{ x = -95, y = 0, z = 20 },
					{ x = -40, y = 0, z = 20 },
					{ x = -15, y = 0, z = 8 },
					{ x = 30, y = 0, z = 8 },
					{ x = 55, y = 0, z = 0 },
					{ x = 95, y = 0, z = 0 },
				},
			},
			{
				weight = 0.5,
				waypoints = {
					{ x = -95, y = 0, z = -20 },
					{ x = -40, y = 0, z = -20 },
					{ x = -15, y = 0, z = -8 },
					{ x = 30, y = 0, z = -8 },
					{ x = 55, y = 0, z = 0 },
					{ x = 95, y = 0, z = 0 },
				},
			},
		},

		buildNodes = {
			{ id = "n1", position = { x = -65, y = 0, z = 12 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n2", position = { x = -65, y = 0, z = -12 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n3", position = { x = -28, y = 0, z = 0 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n4", position = { x = 8, y = 0, z = 0 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n5", position = { x = 30, y = 0, z = 0 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n6", position = { x = -5, y = 0, z = 16 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n7", position = { x = -5, y = 0, z = -16 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n8", position = { x = 55, y = 0, z = 9 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n9", position = { x = 55, y = 0, z = -9 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n10", position = { x = 75, y = 0, z = 7 }, size = { x = 5, y = 1, z = 5 } },
		},

		startLives = 20,

		waterZones = {
			{ x = -85, z = -42, width = 22, depth = 22 },
		},

		groundColor = { r = 0.28, g = 0.50, b = 0.22 },
		pathColor = { r = 0.56, g = 0.45, b = 0.30 },
		nodeColor = { r = 0.68, g = 0.62, b = 0.52 },

		camera = {
			position = { x = 0, y = 90, z = 105 },
			lookAt = { x = 0, y = 0, z = 0 },
		},

		factionRestriction = "plc",
	},

	-- Prototype 3: Chocim 1621 (vs. Ottoman Empire) — Rolling SW hills descending into Dniester camp bluff.
	chocim1621 = {
		id = "chocim1621",
		displayName = "Chocim 1621",

		waypoints = {
			{ x = 80, y = 0, z = -40 },
			{ x = 40, y = 0, z = -40 },
			{ x = 0, y = 0, z = -40 },
			{ x = -40, y = 0, z = -40 },
			{ x = -60, y = 0, z = 0 },
			{ x = -60, y = 0, z = 40 },
			{ x = -20, y = 0, z = 40 },
			{ x = 20, y = 0, z = 20 },
			{ x = 60, y = 0, z = 40 },
			{ x = 100, y = 0, z = 0 },
		},

		buildNodes = {
			{ id = "n1", position = { x = 60, y = 0, z = -52 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n2", position = { x = 20, y = 0, z = -52 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n3", position = { x = -20, y = 0, z = -52 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n4", position = { x = -20, y = 0, z = -28 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n5", position = { x = 20, y = 0, z = -28 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n6", position = { x = 60, y = 0, z = -28 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n7", position = { x = -72, y = 0, z = 8 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n8", position = { x = -72, y = 0, z = 32 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n9", position = { x = -48, y = 0, z = 52 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n10", position = { x = -8, y = 0, z = 52 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n11", position = { x = 8, y = 0, z = 30 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n12", position = { x = 32, y = 0, z = 28 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n13", position = { x = 48, y = 0, z = 52 }, size = { x = 4, y = 1, z = 4 } },
			{ id = "n14", position = { x = 88, y = 0, z = 12 }, size = { x = 4, y = 1, z = 4 } },
		},

		startLives = 20,

		waterZones = {
			{ x = 122, z = 0, width = 28, depth = 190 },
		},

		groundColor = { r = 0.55, g = 0.50, b = 0.30 },
		pathColor = { r = 0.30, g = 0.28, b = 0.22 },
		nodeColor = { r = 0.60, g = 0.75, b = 0.70 },

		camera = {
			position = { x = 0, y = 140, z = -160 },
			lookAt = { x = 0, y = 2, z = 0 },
		},

		factionRestriction = "plc",
	},

	-- Prototype 4: Oliwa 1627 (vs. Sweden) — Baltic sea-level piers + eastern dune battery.
	oliwa1627 = {
		id = "oliwa1627",
		displayName = "Oliwa 1627",

		waypoints = {
			{ x = -95, y = 0, z = 0 },
			{ x = -50, y = 0, z = 0 },
			{ x = -50, y = 0, z = -24 },
			{ x = 0, y = 0, z = -24 },
			{ x = 0, y = 0, z = 24 },
			{ x = 50, y = 0, z = 24 },
			{ x = 50, y = 0, z = 0 },
			{ x = 95, y = 1, z = 0 },
		},

		buildNodes = {
			{ id = "n1", position = { x = -70, y = 0, z = -8 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n2", position = { x = -42, y = 0, z = -12 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n3", position = { x = -25, y = 0, z = -16 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n4", position = { x = -8, y = 0, z = -8 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n5", position = { x = 8, y = 0, z = 8 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n6", position = { x = 25, y = 0, z = 16 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n7", position = { x = 42, y = 0, z = 12 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n8", position = { x = 70, y = 2, z = -8 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n9", position = { x = 70, y = 2, z = 8 }, size = { x = 5, y = 1, z = 5 } },
		},

		startLives = 20,

		groundColor = { r = 0.16, g = 0.36, b = 0.48 },
		pathColor = { r = 0.46, g = 0.34, b = 0.22 },
		nodeColor = { r = 0.66, g = 0.64, b = 0.56 },

		camera = {
			position = { x = 0, y = 95, z = 110 },
			lookAt = { x = 0, y = 0, z = 0 },
		},

		factionRestriction = "plc",
	},

	-- Prototype 5: Smoleńsk 1633 (vs. Muscovy) — Ravine trenches climbing to fortress slope.
	smolensk1633 = {
		id = "smolensk1633",
		displayName = "Smoleńsk 1633",

		waypoints = {
			{ x = -90, y = 0, z = -35 },
			{ x = 40, y = 0, z = -35 },
			{ x = 40, y = 1, z = -10 },
			{ x = -55, y = 1, z = -10 },
			{ x = -55, y = 2, z = 15 },
			{ x = 50, y = 2, z = 15 },
			{ x = 50, y = 3, z = 38 },
			{ x = 95, y = 3.5, z = 38 },
		},

		buildNodes = {
			{ id = "n1", position = { x = -50, y = 1.5, z = -23 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n2", position = { x = 0, y = 2, z = -23 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n3", position = { x = 28, y = 1.5, z = -23 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n4", position = { x = -35, y = 2.5, z = 2 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n5", position = { x = 5, y = 3, z = 2 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n6", position = { x = 35, y = 2.5, z = 2 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n7", position = { x = -20, y = 3.5, z = 27 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n8", position = { x = 20, y = 3.5, z = 27 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n9", position = { x = 70, y = 4, z = 30 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n10", position = { x = 0, y = 4.5, z = -46 }, size = { x = 5, y = 1, z = 5 } },
		},

		startLives = 20,

		groundColor = { r = 0.36, g = 0.34, b = 0.24 },
		pathColor = { r = 0.26, g = 0.21, b = 0.16 },
		nodeColor = { r = 0.64, g = 0.56, b = 0.42 },

		camera = {
			position = { x = 0, y = 110, z = 120 },
			lookAt = { x = 0, y = 2, z = 0 },
		},

		factionRestriction = "plc",
	},

	-- Prototype 6: Zbaraż 1649 (vs. Ottoman/Cossack-Tatar Siege) — Low valley rim climbing to central star-rampart mound.
	zbaraz1649 = {
		id = "zbaraz1649",
		displayName = "Zbaraż 1649",

		waypoints = {
			{ x = -90, y = 2, z = 0 },
			{ x = -65, y = 1, z = -40 },
			{ x = 35, y = 1, z = -40 },
			{ x = 65, y = 0, z = 0 },
			{ x = 35, y = 1, z = 40 },
			{ x = -35, y = 1, z = 40 },
			{ x = -35, y = 2.5, z = 12 },
			{ x = 15, y = 3.5, z = 12 },
		},

		branches = {
			{
				weight = 0.7,
				waypoints = {
					{ x = -90, y = 2, z = 0 },
					{ x = -65, y = 1, z = -40 },
					{ x = 35, y = 1, z = -40 },
					{ x = 65, y = 0, z = 0 },
					{ x = 35, y = 1, z = 40 },
					{ x = -35, y = 1, z = 40 },
					{ x = -35, y = 2.5, z = 12 },
					{ x = 15, y = 3.5, z = 12 },
				},
			},
			{
				weight = 0.3,
				waypoints = {
					{ x = -90, y = 2, z = 0 },
					{ x = -45, y = 1.5, z = 0 },
					{ x = -35, y = 2.5, z = 12 },
					{ x = 15, y = 3.5, z = 12 },
				},
			},
		},

		buildNodes = {
			{ id = "n1", position = { x = -50, y = 2, z = -28 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n2", position = { x = 0, y = 2, z = -28 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n3", position = { x = 48, y = 1.5, z = -18 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n4", position = { x = 48, y = 1.5, z = 18 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n5", position = { x = 0, y = 2, z = 28 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n6", position = { x = -25, y = 3, z = 25 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n7", position = { x = -12, y = 4.5, z = 0 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n8", position = { x = 14, y = 4.5, z = 0 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n9", position = { x = -55, y = 2, z = 12 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n10", position = { x = 0, y = 2.5, z = -48 }, size = { x = 5, y = 1, z = 5 } },
		},

		startLives = 20,

		groundColor = { r = 0.42, g = 0.48, b = 0.24 },
		pathColor = { r = 0.50, g = 0.39, b = 0.26 },
		nodeColor = { r = 0.68, g = 0.55, b = 0.38 },

		camera = {
			position = { x = 0, y = 115, z = 125 },
			lookAt = { x = 0, y = 2, z = 0 },
		},

		factionRestriction = "plc",
	},

	-- Prototype 7: Jasna Góra 1655 (vs. Sweden) — Prominent limestone hill spiral up to y+9 bastion plateau.
	jasnagora1655 = {
		id = "jasnagora1655",
		displayName = "Jasna Góra 1655",

		waypoints = {
			{ x = -90, y = 0, z = 35 },
			{ x = 60, y = 1.5, z = 35 },
			{ x = 60, y = 3, z = -35 },
			{ x = -55, y = 4.5, z = -35 },
			{ x = -55, y = 6, z = 15 },
			{ x = 25, y = 7.5, z = 15 },
			{ x = 25, y = 9, z = -12 },
			{ x = 0, y = 9, z = -12 },
		},

		buildNodes = {
			{ id = "n1", position = { x = -40, y = 0.5, z = 27 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n2", position = { x = 20, y = 1.5, z = 27 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n3", position = { x = 52, y = 3, z = 0 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n4", position = { x = 20, y = 4, z = -27 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n5", position = { x = -25, y = 5, z = -27 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n6", position = { x = -47, y = 6, z = -10 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n7", position = { x = -20, y = 7.5, z = 22 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n8", position = { x = -8, y = 9, z = 0 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n9", position = { x = 12, y = 9, z = 0 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n10", position = { x = 0, y = 9, z = -20 }, size = { x = 5, y = 1, z = 5 } },
		},

		startLives = 20,

		groundColor = { r = 0.50, g = 0.54, b = 0.44 },
		pathColor = { r = 0.45, g = 0.44, b = 0.42 },
		nodeColor = { r = 0.84, g = 0.80, b = 0.72 },

		camera = {
			position = { x = 0, y = 120, z = 125 },
			lookAt = { x = 0, y = 5, z = 0 },
		},

		factionRestriction = "plc",
	},

	-- Prototype 8: Kamieniec Podolski 1672 (vs. Ottoman Empire) — High y+12 limestone plateau & bridge over y-4 Smotrycz canyon.
	kamieniec1672 = {
		id = "kamieniec1672",
		displayName = "Kamieniec Podolski 1672",

		waypoints = {
			{ x = -95, y = 10, z = -35 },
			{ x = -20, y = 11, z = -35 },
			{ x = -20, y = 11, z = 35 },
			{ x = 15, y = 12, z = 35 },
			{ x = 15, y = 12, z = 0 },
			{ x = 65, y = 12, z = 0 },
			{ x = 95, y = 13, z = 0 },
		},

		buildNodes = {
			{ id = "n1", position = { x = -60, y = 11, z = -27 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n2", position = { x = -28, y = 11, z = -15 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n3", position = { x = -12, y = 11.5, z = -15 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n4", position = { x = -12, y = 12, z = 15 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n5", position = { x = -28, y = 11.5, z = 15 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n6", position = { x = 0, y = 12, z = 27 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n7", position = { x = 23, y = 12, z = 18 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n8", position = { x = 23, y = 12, z = -8 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n9", position = { x = 55, y = 13.5, z = -10 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n10", position = { x = 55, y = 13.5, z = 10 }, size = { x = 5, y = 1, z = 5 } },
		},

		startLives = 20,

		groundColor = { r = 0.52, g = 0.50, b = 0.36 },
		pathColor = { r = 0.42, g = 0.40, b = 0.38 },
		nodeColor = { r = 0.76, g = 0.72, b = 0.64 },

		camera = {
			position = { x = 0, y = 125, z = 125 },
			lookAt = { x = 0, y = 11, z = 0 },
		},

		factionRestriction = "plc",
	},

	-- Prototype 9: Wiedeń 1683 (vs. Ottoman Empire) — Continuous Kahlenberg mountain descent (+12 → 0) into siege plain & Vienna wall (+2).
	wieden1683 = {
		id = "wieden1683",
		displayName = "Wiedeń 1683",

		waypoints = {
			{ x = -95, y = 12, z = -20 },
			{ x = -50, y = 9, z = -20 },
			{ x = -30, y = 6, z = 25 },
			{ x = 10, y = 3, z = 25 },
			{ x = 25, y = 1, z = -30 },
			{ x = 60, y = 0, z = -30 },
			{ x = 60, y = 1, z = 10 },
			{ x = 95, y = 2, z = 10 },
		},

		buildNodes = {
			{ id = "n1", position = { x = -72, y = 11, z = -12 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n2", position = { x = -52, y = 9, z = 0 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n3", position = { x = -38, y = 7, z = 12 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n4", position = { x = -10, y = 4.5, z = 17 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n5", position = { x = -10, y = 4.5, z = 33 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n6", position = { x = 17, y = 2, z = 0 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n7", position = { x = 42, y = 0.5, z = -22 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n8", position = { x = 42, y = 0.5, z = -38 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n9", position = { x = 68, y = 0.5, z = -10 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n10", position = { x = 76, y = 1.5, z = 2 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n11", position = { x = 76, y = 1.5, z = 18 }, size = { x = 5, y = 1, z = 5 } },
			{ id = "n12", position = { x = 5, y = 4, z = -10 }, size = { x = 5, y = 1, z = 5 } },
		},

		startLives = 20,

		groundColor = { r = 0.34, g = 0.49, b = 0.25 },
		pathColor = { r = 0.48, g = 0.38, b = 0.28 },
		nodeColor = { r = 0.78, g = 0.75, b = 0.68 },

		camera = {
			position = { x = 0, y = 120, z = 125 },
			lookAt = { x = 0, y = 4, z = 0 },
		},

		factionRestriction = "plc",
	},
}

local defaultMapId = "kircholm1605"

return { Maps = Maps, defaultMapId = defaultMapId }
