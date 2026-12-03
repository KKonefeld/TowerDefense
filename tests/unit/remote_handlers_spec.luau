--[[
	remote_handlers_spec.luau — Phase 5 exploit/negative coverage for the
	layer-2 state predicates in RemoteHandlers (phase, occupancy, ownership,
	affordability). Layer-1 payload shape/membership checks live in
	validation_spec.luau. Runs headless: collaborators (GameLoop,
	UnitService, EconomyService, PlayerData, WaveRunner) are injected
	doubles honoring the RemoteHandlers contract, so every test verifies
	server-side behavior without any Roblox namespace.
]]

local Harness = require("../harness")
local RemoteHandlers = require("../../src/server/RemoteHandlers")
local Config = require("../../src/shared/engine/Config")

local UnitsConfig = require("../../src/shared/engine/config/UnitsConfig")
local EnemiesConfig = require("../../src/shared/engine/config/EnemiesConfig")
local WavesConfig = require("../../src/shared/engine/config/WavesConfig")
local MapsConfig = require("../../src/shared/engine/config/MapsConfig")
local BalanceConfig = require("../../src/shared/engine/config/BalanceConfig")
local FactionsConfig = require("../../src/shared/engine/config/FactionsConfig")
local SkinsConfig = require("../../src/shared/engine/config/SkinsConfig")

local CONFIGS = Config.fromModules(UnitsConfig, EnemiesConfig, WavesConfig, MapsConfig, BalanceConfig, FactionsConfig, SkinsConfig)

-- Fresh fake service world per test, wired through RemoteHandlers.init.
local function newWorld(overrides)
	overrides = overrides or {}
	local world = {
		phase = overrides.phase or "Lobby",
		lives = overrides.lives or 20,
		speed = 1,
		waveNumber = overrides.waveNumber or 0,
		occupied = {},
		units = {},
		unitList = {},
		nextUnitId = 0,
		spends = {},
		refunds = {},
		places = {},
		upgrades = {},
		sells = {},
		setFactionCalls = 0,
		setDifficultyCalls = 0,
		setSpeedCalls = {},
		enteredBuilding = 0,
		startedWaves = {},
		restartCalls = 0,
		snapshotCalls = 0,
	}

	local owner = overrides.owner or { UserId = 1001 }
	local intruder = overrides.intruder or { UserId = 9999 }
	world.owner = owner
	world.intruder = intruder

	world.ledgers = {
		[owner] = {
			player = owner,
			factionId = overrides.factionId or nil,
			difficulty = overrides.difficulty or nil,
			joined = if overrides.joined == nil then true else overrides.joined,
			manpower = if overrides.manpower == nil then 250 else overrides.manpower,
			units = {},
		},
		[intruder] = {
			player = intruder,
			factionId = "plc",
			difficulty = "normal",
			joined = true,
			manpower = if overrides.intruderManpower == nil then 250 else overrides.intruderManpower,
			units = {},
		},
	}

	local gameLoop = {
		getPhase = function()
			return world.phase
		end,
		getLives = function()
			return world.lives
		end,
		getSpeed = function()
			return world.speed
		end,
		enterBuilding = function()
			world.enteredBuilding += 1
			return true
		end,
		startWave = function(difficultyId)
			table.insert(world.startedWaves, difficultyId)
			return true
		end,
		setSpeed = function(multiplier)
			world.speed = multiplier
			table.insert(world.setSpeedCalls, multiplier)
			return true
		end,
		restart = function()
			world.restartCalls += 1
			world.phase = "Lobby"
		end,
	}

	local playerData = {
		getLedger = function(player)
			return world.ledgers[player]
		end,
		setFaction = function(player, factionId)
			world.setFactionCalls += 1
			world.ledgers[player].factionId = factionId
		end,
		setDifficulty = function(player, difficultyId)
			world.setDifficultyCalls += 1
			world.ledgers[player].difficulty = difficultyId
		end,
		addUnit = function(player, unitInstanceId)
			table.insert(world.ledgers[player].units, unitInstanceId)
		end,
		removeUnit = function(player, unitInstanceId)
			local units = world.ledgers[player].units
			for index = #units, 1, -1 do
				if units[index] == unitInstanceId then
					table.remove(units, index)
					break
				end
			end
		end,
	}

	local economyService = {
		canAfford = function(player, amount)
			local ledger = world.ledgers[player]
			return ledger ~= nil and ledger.manpower >= amount
		end,
		spend = function(player, amount)
			local ledger = world.ledgers[player]
			if ledger == nil or ledger.manpower < amount then
				return false
			end
			ledger.manpower -= amount
			table.insert(world.spends, { player = player, amount = amount })
			return true
		end,
		refund = function(player, amount)
			local ledger = world.ledgers[player]
			if ledger == nil then
				return 0
			end
			local gain = math.floor(amount)
			if gain <= 0 then
				return 0
			end
			ledger.manpower += gain
			table.insert(world.refunds, { player = player, amount = amount })
			return gain
		end,
	}

	local unitService = {
		isNodeOccupied = function(nodeId)
			return world.occupied[nodeId] == true
		end,
		getUnit = function(unitInstanceId)
			return world.units[unitInstanceId]
		end,
		getPlacedPositions = function()
			local list = {}
			for _, rec in ipairs(world.unitList) do
				if rec.position ~= nil then
					table.insert(list, rec.position)
				end
			end
			return list
		end,
		setTargetMode = function(unitInstanceId, mode)
			local rec = world.units[unitInstanceId]
			if rec == nil then
				return false
			end
			rec.targetMode = mode
			return true
		end,
		place = function(unitId, nodeId, player, positionOverride)
			if overrides.placeReturnsNil then
				return nil
			end
			world.nextUnitId += 1
			local unitInstanceId = "unit-" .. tostring(world.nextUnitId)
			if nodeId ~= nil then
				world.occupied[nodeId] = true
			end
			local record = {
				unitInstanceId = unitInstanceId,
				unitId = unitId,
				nodeId = nodeId,
				position = positionOverride,
				ownerId = player and tostring(player.UserId) or nil,
				level = 1,
				targetMode = "first",
			}
			world.units[unitInstanceId] = record
			table.insert(world.unitList, record)
			table.insert(world.places, record)
			return unitInstanceId
		end,
		upgrade = function(unitInstanceId)
			local record = world.units[unitInstanceId]
			if record == nil then
				return nil
			end
			record.level += 1
			table.insert(world.upgrades, unitInstanceId)
			return record.level
		end,
		sell = function(unitInstanceId)
			local record = world.units[unitInstanceId]
			if record == nil then
				return nil
			end
			world.occupied[record.nodeId] = nil
			table.insert(world.sells, unitInstanceId)
			return record.nodeId
		end,
		getSnapshot = function()
			world.snapshotCalls += 1
			return world.unitList
		end,
	}

	local waveRunner = {
		getWaveNumber = function()
			return world.waveNumber
		end,
		getTotalWaves = function()
			return 10
		end,
		getIsEndless = function()
			return false
		end,
	}

	local remotes = {
		FindFirstChild = function()
			return nil -- no remotes wired; dispatch is called directly
		end,
	}

	RemoteHandlers.init(CONFIGS, {
		gameLoop = gameLoop,
		playerData = playerData,
		economyService = economyService,
		unitService = unitService,
		waveRunner = waveRunner,
		remotes = remotes,
	})
	return world
end

-- Registry helper: seed a placed unit owned by the given user id.
local function seedUnit(world, userId, overrides)
	overrides = overrides or {}
	world.nextUnitId += 1
	local unitInstanceId = overrides.unitInstanceId or ("unit-" .. tostring(world.nextUnitId))
	local record = {
		unitInstanceId = unitInstanceId,
		unitId = overrides.unitId or "musketeer",
		nodeId = overrides.nodeId or "n1",
		ownerId = userId,
		level = overrides.level or 1,
	}
	world.units[unitInstanceId] = record
	world.occupied[record.nodeId] = true
	table.insert(world.unitList, record)
	return record
end

Harness.describe("RemoteHandlers phase enforcement", function()
	Harness.it("rejects PlaceUnit in Lobby without spending or placing", function()
		local world = newWorld({ phase = "Lobby" })
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "musketeer", nodeId = "n1" })
		Harness.expect(#world.spends).toBe(0)
		Harness.expect(#world.places).toBe(0)
		Harness.expect(world.occupied["n1"]).toBeNil()
		Harness.expect(world.ledgers[world.owner].manpower).toBe(250)
	end)

	Harness.it("allows freeform PlaceUnit on valid battlefield grass during Defending and rejects road/water overlap", function()
		local world = newWorld({ phase = "Defending" })
		-- On enemy road at (-75, 0, 15): rejected
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "musketeer", position = { x = -75, y = 0, z = 15 } })
		Harness.expect(#world.places).toBe(0)
		-- On open field at (-75, 0, 35): accepted
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "musketeer", position = { x = -75, y = 0, z = 35 } })
		Harness.expect(#world.places).toBe(1)
		-- Stacked right on top (-75, 0, 35): rejected
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "pikeman", position = { x = -75.5, y = 0, z = 35 } })
		Harness.expect(#world.places).toBe(1)
	end)

	Harness.it("allows SetTargetMode for owner and rejects intruder", function()
		local world = newWorld({ phase = "Defending" })
		local record = seedUnit(world, tostring(world.owner.UserId))
		RemoteHandlers.dispatch("SetTargetMode", world.intruder, { unitInstanceId = record.unitInstanceId, targetMode = "strong" })
		Harness.expect(record.targetMode).toBeNil()
		RemoteHandlers.dispatch("SetTargetMode", world.owner, { unitInstanceId = record.unitInstanceId, targetMode = "strong" })
		Harness.expect(record.targetMode).toBe("strong")
	end)

	Harness.it("rejects StartWave while in Lobby", function()
		local world = newWorld({ phase = "Lobby" })
		RemoteHandlers.dispatch("StartWave", world.owner, {})
		Harness.expect(#world.startedWaves).toBe(0)
	end)

	Harness.it("rejects SellUnit while Victory", function()
		local world = newWorld({ phase = "Victory" })
		local record = seedUnit(world, tostring(world.owner.UserId))
		RemoteHandlers.dispatch("SellUnit", world.owner, { unitInstanceId = record.unitInstanceId })
		Harness.expect(#world.refunds).toBe(0)
		Harness.expect(#world.sells).toBe(0)
		Harness.expect(world.occupied[record.nodeId]).toBeTruthy()
	end)

	Harness.it("rejects UpgradeUnit while in Lobby", function()
		local world = newWorld({ phase = "Lobby" })
		local record = seedUnit(world, tostring(world.owner.UserId))
		RemoteHandlers.dispatch("UpgradeUnit", world.owner, { unitInstanceId = record.unitInstanceId })
		Harness.expect(#world.spends).toBe(0)
		Harness.expect(record.level).toBe(1)
	end)

	Harness.it("rejects RestartGame while Defending", function()
		local world = newWorld({ phase = "Defending" })
		RemoteHandlers.dispatch("RestartGame", world.owner, {})
		Harness.expect(world.restartCalls).toBe(0)
	end)

	Harness.it("restarts the game from Victory", function()
		local world = newWorld({ phase = "Victory" })
		RemoteHandlers.dispatch("RestartGame", world.owner, {})
		Harness.expect(world.restartCalls).toBe(1)
	end)

	Harness.it("restarts the game from Defeat", function()
		local world = newWorld({ phase = "Defeat" })
		RemoteHandlers.dispatch("RestartGame", world.owner, {})
		Harness.expect(world.restartCalls).toBe(1)
	end)

	Harness.it("rejects a second SelectFaction after a faction was already chosen", function()
		local world = newWorld({ factionId = "plc" })
		RemoteHandlers.dispatch("SelectFaction", world.owner, { factionId = "plc" })
		Harness.expect(world.setFactionCalls).toBe(0)
		Harness.expect(world.ledgers[world.owner].factionId).toBe("plc")
	end)

	Harness.it("rejects SelectDifficulty outside Lobby", function()
		local world = newWorld({ phase = "Building" })
		RemoteHandlers.dispatch("SelectDifficulty", world.owner, { difficulty = "nightmare" })
		Harness.expect(world.setDifficultyCalls).toBe(0)
		Harness.expect(world.ledgers[world.owner].difficulty).toBeNil()
	end)

	Harness.it("rejects EnterBuilding before a faction was chosen", function()
		local world = newWorld()
		RemoteHandlers.dispatch("EnterBuilding", world.owner, {})
		Harness.expect(world.enteredBuilding).toBe(0)
	end)

	Harness.it("defaults the difficulty to normal when entering building without a selection", function()
		local world = newWorld({ factionId = "plc" })
		RemoteHandlers.dispatch("EnterBuilding", world.owner, {})
		Harness.expect(world.enteredBuilding).toBe(1)
		Harness.expect(world.ledgers[world.owner].difficulty).toBe("normal")
	end)

	Harness.it("EnterBuilding joins the ledger and grants the starting manpower", function()
		local world = newWorld({ factionId = "plc", joined = false, manpower = 0 })
		RemoteHandlers.dispatch("EnterBuilding", world.owner, {})
		Harness.expect(world.enteredBuilding).toBe(1)
		Harness.expect(world.ledgers[world.owner].joined).toBeTruthy()
		Harness.expect(world.ledgers[world.owner].manpower).toBe(CONFIGS.balance.startingManpower)
	end)
end)

Harness.describe("RemoteHandlers join gate", function()
	Harness.it("rejects PlaceUnit before EnterBuilding (spectator ledger)", function()
		local world = newWorld({ phase = "Building", joined = false, manpower = 250 })
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "musketeer", nodeId = "n1" })
		Harness.expect(#world.spends).toBe(0)
		Harness.expect(#world.places).toBe(0)
		Harness.expect(world.occupied["n1"]).toBeNil()
		Harness.expect(world.ledgers[world.owner].manpower).toBe(250)
	end)

	Harness.it("rejects StartWave before EnterBuilding (spectator ledger)", function()
		local world = newWorld({ phase = "Building", joined = false })
		RemoteHandlers.dispatch("StartWave", world.owner, {})
		Harness.expect(#world.startedWaves).toBe(0)
	end)

	Harness.it("rejects RestartGame for a spectator (not joined)", function()
		local world = newWorld({ phase = "Victory", joined = false })
		RemoteHandlers.dispatch("RestartGame", world.owner, {})
		Harness.expect(world.restartCalls).toBe(0)
	end)

	Harness.it("restarts the game from Victory for a joined player", function()
		local world = newWorld({ phase = "Victory", joined = true })
		RemoteHandlers.dispatch("RestartGame", world.owner, {})
		Harness.expect(world.restartCalls).toBe(1)
	end)
end)

Harness.describe("RemoteHandlers economy safety", function()
	Harness.it("rejects PlaceUnit when the server ledger cannot afford the unit", function()
		local world = newWorld({ phase = "Building", manpower = 10 })
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "musketeer", nodeId = "n1" })
		Harness.expect(#world.spends).toBe(0)
		Harness.expect(#world.places).toBe(0)
		Harness.expect(world.occupied["n1"]).toBeNil()
		Harness.expect(world.ledgers[world.owner].manpower).toBe(10)
	end)

	Harness.it("charges the unit cost exactly once when placement succeeds", function()
		local world = newWorld({ phase = "Building" })
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "musketeer", nodeId = "n1" })
		Harness.expect(#world.spends).toBe(1)
		Harness.expect(world.spends[1].amount).toBe(50)
		Harness.expect(world.ledgers[world.owner].manpower).toBe(200)
		Harness.expect(#world.places).toBe(1)
	end)

	Harness.it("rejects PlaceUnit on an already occupied node without spending", function()
		local world = newWorld({ phase = "Building" })
		world.occupied["n1"] = true
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "musketeer", nodeId = "n1" })
		Harness.expect(#world.spends).toBe(0)
		Harness.expect(#world.places).toBe(0)
		Harness.expect(world.ledgers[world.owner].manpower).toBe(250)
	end)

	Harness.it("never reaches state checks when layer-1 validation rejects the payload", function()
		local world = newWorld({ phase = "Building" })
		world.occupied["n1"] = true
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "catapult", nodeId = "n1" })
		Harness.expect(#world.spends).toBe(0)
		Harness.expect(#world.places).toBe(0)
		Harness.expect(world.ledgers[world.owner].manpower).toBe(250)
	end)
end)

Harness.describe("RemoteHandlers unit ownership", function()
	Harness.it("rejects UpgradeUnit for a unit owned by another player", function()
		local world = newWorld({ phase = "Building" })
		local record = seedUnit(world, tostring(world.owner.UserId))
		RemoteHandlers.dispatch("UpgradeUnit", world.intruder, { unitInstanceId = record.unitInstanceId })
		Harness.expect(#world.spends).toBe(0)
		Harness.expect(record.level).toBe(1)
		Harness.expect(world.ledgers[world.intruder].manpower).toBe(250)
	end)

	Harness.it("rejects UpgradeUnit for an unknown unit instance id", function()
		local world = newWorld({ phase = "Building" })
		RemoteHandlers.dispatch("UpgradeUnit", world.owner, { unitInstanceId = "unit-ghost" })
		Harness.expect(#world.spends).toBe(0)
		Harness.expect(#world.upgrades).toBe(0)
	end)

	Harness.it("rejects UpgradeUnit at max level without charging", function()
		local world = newWorld({ phase = "Building" })
		local record = seedUnit(world, tostring(world.owner.UserId), { level = 3 })
		RemoteHandlers.dispatch("UpgradeUnit", world.owner, { unitInstanceId = record.unitInstanceId })
		Harness.expect(#world.spends).toBe(0)
		Harness.expect(record.level).toBe(3)
		Harness.expect(world.ledgers[world.owner].manpower).toBe(250)
	end)

	Harness.it("charges the authoritative upgrade cost and levels up an owned unit", function()
		local world = newWorld({ phase = "Building" })
		local record = seedUnit(world, tostring(world.owner.UserId))
		RemoteHandlers.dispatch("UpgradeUnit", world.owner, { unitInstanceId = record.unitInstanceId })
		Harness.expect(record.level).toBe(2)
		Harness.expect(#world.spends).toBe(1)
		Harness.expect(world.spends[1].amount).toBe(40) -- musketeer costs {[2]=40,[3]=80}
		Harness.expect(world.ledgers[world.owner].manpower).toBe(210)
	end)

	Harness.it("rejects SellUnit for another player's unit without refunding", function()
		local world = newWorld({ phase = "Building" })
		local record = seedUnit(world, tostring(world.owner.UserId))
		RemoteHandlers.dispatch("SellUnit", world.intruder, { unitInstanceId = record.unitInstanceId })
		Harness.expect(#world.refunds).toBe(0)
		Harness.expect(#world.sells).toBe(0)
		Harness.expect(world.occupied[record.nodeId]).toBeTruthy()
		Harness.expect(world.ledgers[world.intruder].manpower).toBe(250)
	end)

	Harness.it("rejects SellUnit for an unknown unit instance id", function()
		local world = newWorld({ phase = "Building" })
		RemoteHandlers.dispatch("SellUnit", world.owner, { unitInstanceId = "unit-ghost" })
		Harness.expect(#world.refunds).toBe(0)
	end)

	Harness.it("refunds an owned sold unit and frees its node", function()
		local world = newWorld({ phase = "Building" })
		local record = seedUnit(world, tostring(world.owner.UserId))
		table.insert(world.ledgers[world.owner].units, record.unitInstanceId)
		RemoteHandlers.dispatch("SellUnit", world.owner, { unitInstanceId = record.unitInstanceId })
		Harness.expect(#world.sells).toBe(1)
		Harness.expect(world.occupied[record.nodeId]).toBeNil()
		Harness.expect(#world.refunds).toBe(1)
		Harness.expect(world.refunds[1].amount).toBe(35) -- floor(50 * 0.7)
		Harness.expect(world.ledgers[world.owner].manpower).toBe(285)
		Harness.expect(#world.ledgers[world.owner].units).toBe(0)
	end)
end)

Harness.describe("RemoteHandlers payload boundaries and snapshot", function()
	Harness.it("dispatches a validated ToggleSpeed tier to GameLoop.setSpeed", function()
		local world = newWorld({ phase = "Building" })
		RemoteHandlers.dispatch("ToggleSpeed", world.owner, { multiplier = 2 })
		Harness.expect(#world.setSpeedCalls).toBe(1)
		Harness.expect(world.setSpeedCalls[1]).toBe(2)
	end)

	Harness.it("rejects a negative speed multiplier before reaching GameLoop", function()
		local world = newWorld({ phase = "Building" })
		RemoteHandlers.dispatch("ToggleSpeed", world.owner, { multiplier = -1 })
		Harness.expect(#world.setSpeedCalls).toBe(0)
	end)

	Harness.it("rejects an oversized speed multiplier before reaching GameLoop", function()
		local world = newWorld({ phase = "Building" })
		RemoteHandlers.dispatch("ToggleSpeed", world.owner, { multiplier = 999 })
		Harness.expect(#world.setSpeedCalls).toBe(0)
	end)

	Harness.it("GetGameState returns server-derived values only", function()
		local world = newWorld({
			phase = "Building",
			factionId = "plc",
			difficulty = "nightmare",
			manpower = 200,
			lives = 15,
			waveNumber = 3,
		})
		seedUnit(world, tostring(world.owner.UserId), { nodeId = "n2" })
		local snapshot = RemoteHandlers.dispatch("GetGameState", world.owner, {})
		Harness.expect(snapshot.phase).toBe("Building")
		Harness.expect(snapshot.manpower).toBe(200)
		Harness.expect(snapshot.lives).toBe(15)
		Harness.expect(snapshot.waveNumber).toBe(3)
		Harness.expect(snapshot.totalWaves).toBe(10)
		Harness.expect(snapshot.difficulty).toBe("nightmare")
		Harness.expect(snapshot.factionId).toBe("plc")
		Harness.expect(snapshot.speed).toBe(1)
		Harness.expect(#snapshot.units).toBe(1)
	end)

	Harness.it("GetGameState throttle serves the cached snapshot within the interval", function()
		local world = newWorld({ phase = "Building" })
		local first = RemoteHandlers.dispatch("GetGameState", world.owner, {})
		local second = RemoteHandlers.dispatch("GetGameState", world.owner, {})
		Harness.expect(world.snapshotCalls).toBe(1) -- snapshot built once
		Harness.expect(second).toBe(first) -- identical cached table
		Harness.expect(second.phase).toBe("Building")
	end)

	Harness.it("ToggleSpeed cooldown rejects a second request within the window", function()
		local world = newWorld({ phase = "Building" })
		RemoteHandlers.dispatch("ToggleSpeed", world.owner, { multiplier = 2 })
		RemoteHandlers.dispatch("ToggleSpeed", world.owner, { multiplier = 1 })
		Harness.expect(#world.setSpeedCalls).toBe(1)
		Harness.expect(world.setSpeedCalls[1]).toBe(2)
	end)
end)

Harness.describe("RemoteHandlers placement refund guard", function()
	Harness.it("refunds the cost when unitService.place returns nil after the spend", function()
		local world = newWorld({ phase = "Building", placeReturnsNil = true })
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "musketeer", nodeId = "n1" })
		Harness.expect(#world.spends).toBe(1)
		Harness.expect(#world.places).toBe(0)
		Harness.expect(#world.refunds).toBe(1)
		Harness.expect(world.refunds[1].amount).toBe(50) -- musketeer cost
		Harness.expect(world.ledgers[world.owner].manpower).toBe(250)
	end)
end)

Harness.describe("RemoteHandlers unit and player caps + multiplayer voting", function()
	Harness.it("enforces maxUnitsPerPlayer (50) server-side before spending", function()
		local world = newWorld({ phase = "Building", manpower = 5000 })
		for index = 1, CONFIGS.balance.maxUnitsPerPlayer do
			table.insert(world.ledgers[world.owner].units, "u-" .. tostring(index))
		end
		RemoteHandlers.dispatch("PlaceUnit", world.owner, { unitId = "musketeer", nodeId = "n1" })
		Harness.expect(#world.spends).toBe(0)
		Harness.expect(#world.places).toBe(0)
		Harness.expect(world.ledgers[world.owner].manpower).toBe(5000)
	end)

	Harness.it("enforces maxPlayers (4) on EnterBuilding", function()
		local world = newWorld({ phase = "Lobby" })
		local active = {}
		for i = 1, 4 do
			local p = { UserId = 2000 + i }
			world.ledgers[p] = { player = p, factionId = "plc", difficulty = "normal", joined = true, manpower = 250, units = {} }
			table.insert(active, world.ledgers[p])
		end
		local extra = { UserId = 3001 }
		world.ledgers[extra] = { player = extra, factionId = "plc", difficulty = "normal", joined = false, manpower = 0, units = {} }
		RemoteHandlers.init(CONFIGS, {
			gameLoop = {
				getPhase = function() return world.phase end,
				enterBuilding = function() world.enteredBuilding += 1 return true end,
			},
			playerData = {
				getLedger = function(p) return world.ledgers[p] end,
				getActiveLedgers = function() return active end,
			},
			economyService = {},
			unitService = {},
			waveRunner = {},
			remotes = { FindFirstChild = function() return nil end },
		})
		RemoteHandlers.dispatch("EnterBuilding", extra, {})
		Harness.expect(world.ledgers[extra].joined).toBeFalsey()
		Harness.expect(world.enteredBuilding).toBe(0)
	end)

	Harness.it("requires majority vote in 4-player mode for ToggleSpeed, StartWave, and SkipWave", function()
		local p1 = { UserId = 101 }
		local p2 = { UserId = 102 }
		local p3 = { UserId = 103 }
		local p4 = { UserId = 104 }
		local players = { p1, p2, p3, p4 }
		local ledgers = {}
		local active = {}
		for _, p in ipairs(players) do
			ledgers[p] = { player = p, factionId = "plc", difficulty = "normal", joined = true, manpower = 250, units = {} }
			table.insert(active, ledgers[p])
		end
		local state = { phase = "Building", speed = 1, started = 0, skipped = 0, votes = {} }
		RemoteHandlers.init(CONFIGS, {
			gameLoop = {
				getPhase = function() return state.phase end,
				setSpeed = function(m) state.speed = m return true end,
				startWave = function() state.started += 1 state.phase = "Defending" return true end,
				skipWave = function() state.skipped += 1 return true end,
			},
			playerData = {
				getLedger = function(p) return ledgers[p] end,
				getLedgerByUserId = function(uid)
					for p, l in pairs(ledgers) do
						if tostring(p.UserId) == uid then return l end
					end
					return nil
				end,
				getActiveLedgers = function() return active end,
			},
			economyService = {},
			unitService = {},
			waveRunner = {
				canStartWave = function() return true end,
				canCallNextWave = function() return true end,
			},
			remotes = {
				FindFirstChild = function() return nil end,
				VoteUpdated = { FireAllClients = function(_, payload) table.insert(state.votes, payload) end },
			},
		})

		-- 4 players: majority = 3/4.
		RemoteHandlers.dispatch("ToggleSpeed", p1, { multiplier = 2 })
		RemoteHandlers.dispatch("ToggleSpeed", p2, { multiplier = 2 })
		Harness.expect(state.speed).toBe(1) -- 2/4 not enough
		RemoteHandlers.dispatch("ToggleSpeed", p3, { multiplier = 2 })
		Harness.expect(state.speed).toBe(2) -- 3/4 passes!

		RemoteHandlers.dispatch("StartWave", p1, {})
		RemoteHandlers.dispatch("StartWave", p2, {})
		Harness.expect(state.started).toBe(0)
		RemoteHandlers.dispatch("StartWave", p3, {})
		Harness.expect(state.started).toBe(1)
		Harness.expect(state.phase).toBe("Defending")

		RemoteHandlers.dispatch("SkipWave", p1, {})
		RemoteHandlers.dispatch("SkipWave", p2, {})
		Harness.expect(state.skipped).toBe(0)
		RemoteHandlers.dispatch("SkipWave", p3, {})
		Harness.expect(state.skipped).toBe(1)
	end)
end)
