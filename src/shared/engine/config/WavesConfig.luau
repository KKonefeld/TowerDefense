--[[
	WavesConfig.luau — per-map wave tables + endless scaling + difficulties.
	Content-authoring surface; every gameplay number for waves lives here.
	Spawn intervals stay within 0.5-2s for readable spawning; rewardBonus
	is explicit per wave (defaults to 0). Enabling endless is a config edit:
	endless.enabled = true makes generated waves continue after the story
	waves (Victory never fires).
]]

local Maps = {
	kircholm1605 = {
		mapId = "kircholm1605",
		waves = {
			{
				waveNumber = 1,
				rewardBonus = 0,
				spawns = {
					{ enemyId = "raider", count = 6, interval = 1.0, delay = 0 },
				},
			},
			{
				waveNumber = 2,
				rewardBonus = 20,
				spawns = {
					{ enemyId = "raider", count = 8, interval = 0.8 },
				},
			},
			{
				waveNumber = 3,
				rewardBonus = 25,
				spawns = {
					{ enemyId = "raider", count = 5, interval = 0.7, delay = 0 },
					{ enemyId = "skirmisher", count = 4, interval = 0.7, delay = 4 },
				},
			},
			{
				waveNumber = 4,
				rewardBonus = 40,
				spawns = {
					{ enemyId = "skirmisher", count = 10, interval = 0.6 },
				},
			},
			{
				waveNumber = 5,
				rewardBonus = 50,
				spawns = {
					{ enemyId = "raider", count = 6, interval = 0.6, delay = 0 },
					{ enemyId = "skirmisher", count = 6, interval = 0.6, delay = 5 },
					{ enemyId = "heavy", count = 2, interval = 1.5, delay = 9 },
				},
			},
			{
				waveNumber = 6,
				rewardBonus = 60,
				spawns = {
					{ enemyId = "heavy", count = 4, interval = 1.5, delay = 0 },
					{ enemyId = "raider", count = 8, interval = 0.5, delay = 5 },
				},
			},
			{
				waveNumber = 7,
				rewardBonus = 75,
				spawns = {
					{ enemyId = "skirmisher", count = 12, interval = 0.5, delay = 0 },
					{ enemyId = "heavy", count = 3, interval = 1.5, delay = 4 },
				},
			},
			{
				waveNumber = 8,
				rewardBonus = 90,
				spawns = {
					{ enemyId = "heavy", count = 6, interval = 1.0, delay = 0 },
					{ enemyId = "skirmisher", count = 8, interval = 0.5, delay = 5 },
				},
			},
			{
				waveNumber = 9,
				rewardBonus = 120,
				spawns = {
					{ enemyId = "boss", count = 1, interval = 2.0, delay = 0 },
					{ enemyId = "skirmisher", count = 10, interval = 0.5, delay = 2 },
					{ enemyId = "heavy", count = 4, interval = 1.0, delay = 6 },
				},
			},
			{
				waveNumber = 10,
				rewardBonus = 200,
				spawns = {
					{ enemyId = "boss", count = 2, interval = 2.0, delay = 0 },
					{ enemyId = "heavy", count = 8, interval = 0.8, delay = 3 },
				},
			},
		},
		endless = {
			enabled = false,
			startWave = 11, -- first generated wave index = story wave count + 1
			startReward = 180,
			hpGrowth = 1.15,
			speedGrowth = 1.04,
			speedCap = 2.0,
			countGrowth = 2,
			rewardGrowth = 1.12,
		},
		difficulties = {
			normal = { id = "normal", displayName = "Normal", hpMult = 1, speedMult = 1, rewardMult = 1 },
			hard = { id = "hard", displayName = "Hard", hpMult = 1.5, speedMult = 1.15, rewardMult = 1.25 },
			nightmare = { id = "nightmare", displayName = "Nightmare", hpMult = 2.2, speedMult = 1.3, rewardMult = 1.5 },
		},
	},
}

-- Prototype wave tables for the 8 additional Rzeczpospolita maps.
local function makeDifficulties()
	return {
		normal = { id = "normal", displayName = "Normal", hpMult = 1, speedMult = 1, rewardMult = 1 },
		hard = { id = "hard", displayName = "Hard", hpMult = 1.5, speedMult = 1.15, rewardMult = 1.25 },
		nightmare = { id = "nightmare", displayName = "Nightmare", hpMult = 2.2, speedMult = 1.3, rewardMult = 1.5 },
	}
end

local function makePrototypeMapWaves(mapId, rushBias, heavyBias)
	local r = rushBias or 0
	local h = heavyBias or 0
	return {
		mapId = mapId,
		waves = {
			{ waveNumber = 1, rewardBonus = 0, spawns = { { enemyId = "raider", count = 6 + r, interval = 1.0, delay = 0 } } },
			{ waveNumber = 2, rewardBonus = 20, spawns = { { enemyId = "raider", count = 8 + r, interval = 0.8 } } },
			{
				waveNumber = 3,
				rewardBonus = 25,
				spawns = {
					{ enemyId = "raider", count = 5 + r, interval = 0.7, delay = 0 },
					{ enemyId = "skirmisher", count = 4 + r, interval = 0.7, delay = 4 },
				},
			},
			{ waveNumber = 4, rewardBonus = 40, spawns = { { enemyId = "skirmisher", count = 10 + r, interval = 0.6 } } },
			{
				waveNumber = 5,
				rewardBonus = 50,
				spawns = {
					{ enemyId = "raider", count = 6 + r, interval = 0.6, delay = 0 },
					{ enemyId = "skirmisher", count = 6 + r, interval = 0.6, delay = 5 },
					{ enemyId = "heavy", count = 2 + h, interval = 1.5, delay = 9 },
				},
			},
			{
				waveNumber = 6,
				rewardBonus = 60,
				spawns = {
					{ enemyId = "heavy", count = 4 + h, interval = 1.4, delay = 0 },
					{ enemyId = "raider", count = 8 + r, interval = 0.5, delay = 5 },
				},
			},
			{
				waveNumber = 7,
				rewardBonus = 75,
				spawns = {
					{ enemyId = "skirmisher", count = 12 + r, interval = 0.5, delay = 0 },
					{ enemyId = "heavy", count = 3 + h, interval = 1.4, delay = 4 },
				},
			},
			{
				waveNumber = 8,
				rewardBonus = 90,
				spawns = {
					{ enemyId = "heavy", count = 6 + h, interval = 1.0, delay = 0 },
					{ enemyId = "skirmisher", count = 8 + r, interval = 0.5, delay = 5 },
				},
			},
			{
				waveNumber = 9,
				rewardBonus = 120,
				spawns = {
					{ enemyId = "boss", count = 1, interval = 2.0, delay = 0 },
					{ enemyId = "skirmisher", count = 10 + r, interval = 0.5, delay = 2 },
					{ enemyId = "heavy", count = 4 + h, interval = 1.0, delay = 6 },
				},
			},
			{
				waveNumber = 10,
				rewardBonus = 200,
				spawns = {
					{ enemyId = "boss", count = 2 + math.floor(h / 2), interval = 2.0, delay = 0 },
					{ enemyId = "heavy", count = 8 + h, interval = 0.8, delay = 3 },
				},
			},
		},
		endless = {
			enabled = false,
			startWave = 11,
			startReward = 180,
			hpGrowth = 1.15,
			speedGrowth = 1.04,
			speedCap = 2.0,
			countGrowth = 2,
			rewardGrowth = 1.12,
		},
		difficulties = makeDifficulties(),
	}
end

Maps.kluszyn1610 = {
	mapId = "kluszyn1610",
	waves = {
		{ waveNumber = 1, rewardBonus = 0, spawns = { { enemyId = "raider", count = 6, interval = 0.9, delay = 0 } } },
		{ waveNumber = 2, rewardBonus = 20, spawns = { { enemyId = "cossack_raider", count = 8, interval = 0.75, delay = 0 } } },
		{ waveNumber = 3, rewardBonus = 30, spawns = {
			{ enemyId = "raider", count = 6, interval = 0.7, delay = 0 },
			{ enemyId = "swedish_pikeman", count = 3, interval = 1.1, delay = 4 },
		} },
		{ waveNumber = 4, rewardBonus = 40, spawns = {
			{ enemyId = "cossack_raider", count = 10, interval = 0.6, delay = 0 },
			{ enemyId = "skirmisher", count = 6, interval = 0.7, delay = 4 },
		} },
		{ waveNumber = 5, rewardBonus = 55, spawns = {
			{ enemyId = "swedish_pikeman", count = 6, interval = 1.0, delay = 0 },
			{ enemyId = "heavy", count = 2, interval = 1.5, delay = 6 },
		} },
		{ waveNumber = 6, rewardBonus = 70, spawns = {
			{ enemyId = "cossack_raider", count = 12, interval = 0.5, delay = 0 },
			{ enemyId = "swedish_pikeman", count = 6, interval = 0.9, delay = 5 },
		} },
		{ waveNumber = 7, rewardBonus = 85, spawns = {
			{ enemyId = "heavy", count = 4, interval = 1.2, delay = 0 },
			{ enemyId = "skirmisher", count = 10, interval = 0.5, delay = 4 },
		} },
		{ waveNumber = 8, rewardBonus = 100, spawns = {
			{ enemyId = "swedish_pikeman", count = 8, interval = 0.8, delay = 0 },
			{ enemyId = "heavy", count = 5, interval = 1.0, delay = 5 },
		} },
		{ waveNumber = 9, rewardBonus = 135, spawns = {
			{ enemyId = "boss", count = 1, interval = 2.0, delay = 0 },
			{ enemyId = "cossack_raider", count = 10, interval = 0.5, delay = 2 },
			{ enemyId = "heavy", count = 4, interval = 1.0, delay = 6 },
		} },
		{ waveNumber = 10, rewardBonus = 220, spawns = {
			{ enemyId = "boss", count = 2, interval = 2.0, delay = 0 },
			{ enemyId = "swedish_pikeman", count = 10, interval = 0.7, delay = 3 },
			{ enemyId = "heavy", count = 6, interval = 0.9, delay = 6 },
		} },
	},
	endless = { enabled = false, startWave = 11, startReward = 190, hpGrowth = 1.15, speedGrowth = 1.04, speedCap = 2.0, countGrowth = 2, rewardGrowth = 1.12 },
	difficulties = makeDifficulties(),
}

Maps.chocim1621 = {
	mapId = "chocim1621",
	waves = {
		{ waveNumber = 1, rewardBonus = 0, spawns = { { enemyId = "cossack_raider", count = 6, interval = 1.0, delay = 0 } } },
		{ waveNumber = 2, rewardBonus = 20, spawns = { { enemyId = "cossack_raider", count = 9, interval = 0.8, delay = 0 } } },
		{ waveNumber = 3, rewardBonus = 25, spawns = {
			{ enemyId = "cossack_raider", count = 5, interval = 0.7, delay = 0 },
			{ enemyId = "swedish_pikeman", count = 3, interval = 1.2, delay = 4 },
		} },
		{ waveNumber = 4, rewardBonus = 40, spawns = {
			{ enemyId = "swedish_pikeman", count = 5, interval = 1.0, delay = 0 },
			{ enemyId = "cossack_raider", count = 6, interval = 0.6, delay = 5 },
		} },
		{ waveNumber = 5, rewardBonus = 50, spawns = {
			{ enemyId = "swedish_pikeman", count = 6, interval = 1.0, delay = 0 },
			{ enemyId = "skirmisher", count = 5, interval = 0.6, delay = 5 },
		} },
		{ waveNumber = 6, rewardBonus = 60, spawns = {
			{ enemyId = "swedish_pikeman", count = 8, interval = 0.9, delay = 0 },
			{ enemyId = "cossack_raider", count = 8, interval = 0.5, delay = 6 },
		} },
		{ waveNumber = 7, rewardBonus = 75, spawns = {
			{ enemyId = "heavy", count = 3, interval = 1.5, delay = 0 },
			{ enemyId = "swedish_pikeman", count = 6, interval = 0.9, delay = 4 },
		} },
		{ waveNumber = 8, rewardBonus = 90, spawns = {
			{ enemyId = "heavy", count = 5, interval = 1.0, delay = 0 },
			{ enemyId = "cossack_raider", count = 10, interval = 0.5, delay = 5 },
		} },
		{ waveNumber = 9, rewardBonus = 120, spawns = {
			{ enemyId = "boss", count = 1, interval = 2.0, delay = 0 },
			{ enemyId = "swedish_pikeman", count = 6, interval = 0.9, delay = 2 },
			{ enemyId = "skirmisher", count = 8, interval = 0.5, delay = 6 },
		} },
		{ waveNumber = 10, rewardBonus = 200, spawns = {
			{ enemyId = "boss", count = 2, interval = 2.0, delay = 0 },
			{ enemyId = "swedish_pikeman", count = 8, interval = 0.8, delay = 3 },
			{ enemyId = "heavy", count = 4, interval = 1.0, delay = 6 },
		} },
	},
	endless = { enabled = false, startWave = 11, startReward = 180, hpGrowth = 1.15, speedGrowth = 1.04, speedCap = 2.0, countGrowth = 2, rewardGrowth = 1.12 },
	difficulties = makeDifficulties(),
}
Maps.oliwa1627 = makePrototypeMapWaves("oliwa1627", 2, 0)
Maps.smolensk1633 = makePrototypeMapWaves("smolensk1633", 0, 2)
Maps.zbaraz1649 = makePrototypeMapWaves("zbaraz1649", 2, 1)
Maps.jasnagora1655 = makePrototypeMapWaves("jasnagora1655", 1, 2)
Maps.kamieniec1672 = makePrototypeMapWaves("kamieniec1672", 1, 2)
Maps.wieden1683 = makePrototypeMapWaves("wieden1683", 3, 2)

return { Maps = Maps }
