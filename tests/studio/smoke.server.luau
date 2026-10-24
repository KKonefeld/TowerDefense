--[[
	smoke.server.luau — in-Studio server smoke test.
	Built into ServerScriptService/DevTests by default.project.json; it is
	a Script, so it auto-runs on Play. Gated by RunService:IsStudio() so it
	never runs in a production server.

	Runs the same pure-math assertions as the headless suite against the
	real shared modules, then the integration driver against the real
	server services (Phases 2-3): simulated player → Building → place unit
	→ wave 1 → kill + reward → leak + lives → wave clear → Intermission →
	Building → restart. Everything this script creates is destroyed before
	the summary prints.
]]

local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local passed = 0
local failed = 0

local function check(name, condition, detail)
	if condition then
		passed += 1
		print("[SMOKE][PASS] " .. name)
	else
		failed += 1
		print("[SMOKE][FAIL] " .. name .. (detail ~= nil and (" — " .. tostring(detail)) or ""))
	end
end

local function checkNear(name, actual, expected, epsilon)
	epsilon = epsilon or 1e-6
	check(name, type(actual) == "number" and type(expected) == "number" and math.abs(actual - expected) <= epsilon,
		"expected " .. tostring(expected) .. " (±" .. tostring(epsilon) .. "), got " .. tostring(actual))
end

-- Shared modules under test (same modules the headless suite exercises).
local WaveMath = require(ReplicatedStorage.Shared.engine.WaveMath)
local EconomyMath = require(ReplicatedStorage.Shared.engine.EconomyMath)
local Targeting = require(ReplicatedStorage.Shared.engine.Targeting)
local AbilityEffects = require(ReplicatedStorage.Shared.engine.AbilityEffects)
local Validation = require(ReplicatedStorage.Shared.engine.Validation)
local Config = require(ReplicatedStorage.Shared.engine.Config)
local UnitsConfig = require(ReplicatedStorage.Shared.engine.config.UnitsConfig)
local EnemiesConfig = require(ReplicatedStorage.Shared.engine.config.EnemiesConfig)
local WavesConfig = require(ReplicatedStorage.Shared.engine.config.WavesConfig)
local MapsConfig = require(ReplicatedStorage.Shared.engine.config.MapsConfig)
local BalanceConfig = require(ReplicatedStorage.Shared.engine.config.BalanceConfig)
local FactionsConfig = require(ReplicatedStorage.Shared.engine.config.FactionsConfig)
local SkinsConfig = require(ReplicatedStorage.Shared.engine.config.SkinsConfig)

local configs = Config.fromModules(UnitsConfig, EnemiesConfig, WavesConfig, MapsConfig, BalanceConfig, FactionsConfig, SkinsConfig)

-- 1. Config schema passes against the shipped content.
local schemaResult = Config.validateAll(configs)
check("configs validate", schemaResult.ok, table.concat(schemaResult.errors, "; "))

-- 2. Same unit assertions as the headless suite (condensed).
local kircholm = WavesConfig.Maps.kircholm1605
local endless = kircholm.endless
check("story wave count is 10", #kircholm.waves == 10)
check("endless startWave follows story waves", endless.startWave == #kircholm.waves + 1)
check("endless disabled by default", endless.enabled == false)

local nightmare = kircholm.difficulties.nightmare
local raider = EnemiesConfig.Enemies.raider
local scaled = WaveMath.scaleEnemyStats(raider, nightmare)
checkNear("nightmare hp scaling", scaled.maxHp, 60 * 2.2)
checkNear("nightmare speed scaling", scaled.speed, 6 * 1.3)
checkNear("nightmare reward scaling", scaled.reward, 10 * 1.5)

local ENDLESS_FIXTURE = { enabled = true, startWave = 11, startReward = 100, hpGrowth = 1.5, speedGrowth = 1.2, speedCap = 1.5, countGrowth = 2, rewardGrowth = 1.5 }
checkNear("endless hp growth", WaveMath.endlessHpMult(13, ENDLESS_FIXTURE), 2.25)
checkNear("endless speed cap", WaveMath.endlessSpeedMult(14, ENDLESS_FIXTURE), 1.5)
check("endless reward formula", WaveMath.endlessRewardBonus(13, ENDLESS_FIXTURE) == 225)
checkNear("endless count growth", WaveMath.endlessCountBonus(13, ENDLESS_FIXTURE), 4)

local hard = kircholm.difficulties.hard
check("kill reward floors", EconomyMath.killReward({ reward = 7 }, hard) == 8)
check("wave clear story bonus", EconomyMath.waveClearBonus({ waveNumber = 3, rewardBonus = 25 }, 3, endless) == 25)
check("wave clear endless bonus", EconomyMath.waveClearBonus({ waveNumber = 13 }, 13, ENDLESS_FIXTURE) == 225)
check("upgrade cost authoritative table", EconomyMath.upgradeCost(UnitsConfig.Units.musketeer, 2) == 40)
check("upgrade cost fallback formula", EconomyMath.upgradeCost({ id = "test", cost = 100, upgrade = { maxLevel = 3, costs = nil, attacks = {} } }, 3) == 225)
check("sell refund floors", EconomyMath.sellRefund({ id = "test", cost = 75, upgrade = { costs = { [2] = 60, [3] = 90 } } }, 3, 0.7) == 157)
check("sell refund default ratio", EconomyMath.sellRefund(UnitsConfig.Units.musketeer, 3) == 119)

local enemies = {
	{ id = "a", progress = 0.2, hp = 100, position = { x = 0, y = 0, z = 10 } },
	{ id = "b", progress = 0.8, hp = 40, position = { x = 3, y = 0, z = 3 } },
	{ id = "c", progress = 0.5, hp = 250, position = { x = -10, y = 0, z = -10 } },
	{ id = "d", progress = 0.8, hp = 60, position = { x = 1, y = 0, z = 1 } },
}
check("targeting first", Targeting.selectTarget(enemies, "first").id == "b")
check("targeting last", Targeting.selectTarget(enemies, "last").id == "a")
check("targeting strong", Targeting.selectTarget(enemies, "strong").id == "c")
check("targeting closest", Targeting.selectTarget(enemies, "closest", { x = 0, y = 0, z = 0 }).id == "d")

checkNear("slow math", AbilityEffects.applySlow(10, { kind = "slow", multiplier = 0.5, duration = 2 }), 5)
checkNear("stun duration", AbilityEffects.applyStun({ kind = "stun", duration = 1.25 }), 1.25)
check("armor floors reduction", AbilityEffects.damageWithArmor(25, 4.7) == 21)
check("armor never negative", AbilityEffects.damageWithArmor(3, 10) == 0)
checkNear("regen tick", AbilityEffects.regenTick(50, 100, 10, 2), 70)
checkNear("speed boost", AbilityEffects.applySpeedBoost(6, 1.5), 9)
checkNear("damage boost", AbilityEffects.applyDamageBoost(20, 1.25), 25)
check("multi shot count", AbilityEffects.multiShotCount({ kind = "multiShot", count = 3 }) == 3)

check("PlaceUnit valid", Validation.validate("PlaceUnit", { unitId = "musketeer", nodeId = "n1" }, configs).ok)
check("PlaceUnit rejects unknown unit", not Validation.validate("PlaceUnit", { unitId = "catapult", nodeId = "n1" }, configs).ok)
check("PlaceUnit rejects unknown node", not Validation.validate("PlaceUnit", { unitId = "musketeer", nodeId = "n99" }, configs).ok)
check("UpgradeUnit valid", Validation.validate("UpgradeUnit", { unitInstanceId = "u-abc-1" }, configs).ok)
check("SellUnit rejects empty id", not Validation.validate("SellUnit", { unitInstanceId = "" }, configs).ok)
check("ToggleSpeed tier 2 valid", Validation.validate("ToggleSpeed", { multiplier = 2 }, configs).ok)
check("ToggleSpeed rejects 1.5", not Validation.validate("ToggleSpeed", { multiplier = 1.5 }, configs).ok)
check("SelectFaction plc playable", Validation.validate("SelectFaction", { factionId = "plc" }, configs).ok)
check("SelectFaction rejects sweden", not Validation.validate("SelectFaction", { factionId = "sweden" }, configs).ok)
check("SelectDifficulty nightmare", Validation.validate("SelectDifficulty", { difficulty = "nightmare" }, configs).ok)
check("SelectDifficulty rejects unknown", not Validation.validate("SelectDifficulty", { difficulty = "hell" }, configs).ok)
check("StartWave empty payload", Validation.validate("StartWave", {}, configs).ok)
check("EnterBuilding empty payload", Validation.validate("EnterBuilding", {}, configs).ok)
check("RestartGame empty payload", Validation.validate("RestartGame", {}, configs).ok)
check("GetGameState empty payload", Validation.validate("GetGameState", {}, configs).ok)

-- 3. Integration driver (Lane B, Phases 2-3).
-- Contained server-side flow against the REAL services booted by
-- ServerScriptService/Server: simulated player → EnterBuilding → place
-- unit → start wave 1 → first kill (reward credited exactly once) →
-- forced leak (lives drop) → wave cleared → Intermission → Building.
-- Uses a simulated (non-Instance) player; services skip FireClient for it.
-- Everything created is destroyed before the summary prints.
local ServerScriptService = game:GetService("ServerScriptService")
local Server = ServerScriptService:FindFirstChild("Server")
if Server == nil then
	check("integration driver: server services found", false, "ServerScriptService/Server missing")
else
	local PlayerData = require(Server.PlayerData)
	local GameLoop = require(Server.GameLoop)
	local MapLoader = require(Server.MapLoader)
	local EnemyService = require(Server.EnemyService)
	local WaveRunner = require(Server.WaveRunner)
	local UnitService = require(Server.UnitService)
	local RemoteHandlers = require(Server.RemoteHandlers)

	-- init.server.luau boots in parallel with this script; wait for it.
	local bootDeadline = os.clock() + 30
	while not GameLoop.isReady() and os.clock() < bootDeadline do
		task.wait(0.1)
	end
	check("driver: server services booted", GameLoop.isReady())
	if not GameLoop.isReady() then
		warn("[SMOKE] integration driver aborted: server boot did not complete")
	else

	-- DevTests only: pause the live heartbeat loop so the manual
	-- GameLoop.update() drives below are deterministic (no race with the
	-- real accumulator). Restarted after cleanup below.
	GameLoop.stop()

	local difficultyNormal = kircholm.difficulties.normal
	local fakePlayer = { UserId = 991001, Name = "SmokeDriver" }
	local ledger = PlayerData.getLedger(fakePlayer)
	local startingManpower = configs.balance.startingManpower
	local musketeerCost = UnitsConfig.Units.musketeer.cost
	local killReward = EconomyMath.killReward(EnemiesConfig.Enemies.raider, difficultyNormal)
	local simDt = 1 / configs.balance.simTickHz

	-- Simulated player through the REAL remote dispatch path (layer 1 +
	-- layer 2 validation included).
	RemoteHandlers.dispatch("SelectFaction", fakePlayer, { factionId = "plc" })
	check("driver: faction selected", ledger.factionId == "plc", tostring(ledger.factionId))
	RemoteHandlers.dispatch("SelectDifficulty", fakePlayer, { difficulty = "normal" })
	RemoteHandlers.dispatch("EnterBuilding", fakePlayer, {})
	check("driver: phase Building", GameLoop.getPhase() == "Building", GameLoop.getPhase())

	local state = RemoteHandlers.dispatch("GetGameState", fakePlayer, {})
	check("driver: GetGameState snapshot", state ~= nil
		and state.phase == "Building"
		and state.manpower == startingManpower
		and state.lives == MapsConfig.Maps.kircholm1605.startLives
		and state.waveNumber == 0
		and state.totalWaves == 10
		and state.difficulty == "normal"
		and state.factionId == "plc",
		state and string.format("phase=%s manpower=%s wave=%s/%s", tostring(state.phase), tostring(state.manpower), tostring(state.waveNumber), tostring(state.totalWaves)) or "nil")

	RemoteHandlers.dispatch("PlaceUnit", fakePlayer, { unitId = "musketeer", nodeId = "n1" })
	check("driver: unit placed on n1", UnitService.isNodeOccupied("n1"))
	check("driver: placement charged", ledger.manpower == startingManpower - musketeerCost,
		tostring(ledger.manpower))

	-- Occupied node must be rejected and must not mutate state.
	RemoteHandlers.dispatch("PlaceUnit", fakePlayer, { unitId = "pikeman", nodeId = "n1" })
	check("driver: occupied node rejected", ledger.manpower == startingManpower - musketeerCost
		and UnitService.getSnapshot()[1].unitId == "musketeer")

	-- Start wave 1 and simulate until the first kill.
	RemoteHandlers.dispatch("StartWave", fakePlayer, {})
	check("driver: phase Defending", GameLoop.getPhase() == "Defending", GameLoop.getPhase())
	check("driver: wave 1 running", WaveRunner.getWaveNumber() == 1, tostring(WaveRunner.getWaveNumber()))

	local killsObserved = false
	for tick = 1, 2000 do
		GameLoop.update(simDt)
		if ledger.stats.kills == 1 then
			killsObserved = true
			break
		end
		if GameLoop.getPhase() ~= "Defending" then
			break
		end
	end
	check("driver: first kill happened", killsObserved, "kills=" .. tostring(ledger.stats.kills))
	check("driver: kill reward credited exactly once", ledger.manpower == startingManpower - musketeerCost + killReward * ledger.stats.kills,
		"manpower=" .. tostring(ledger.manpower) .. " kills=" .. tostring(ledger.stats.kills))

	-- Leak check: spawn one ad-hoc raider plus force the remaining wave
	-- raiders along the full path in one big tick (exact-stop movement
	-- with leftover dt). Lives must drop by exactly the leaked count.
	local aliveBefore = EnemyService.getAliveCount()
	local pendingBefore = WaveRunner.getPendingSpawnCount()
	local livesBefore = GameLoop.getLives()
	EnemyService.spawnEnemy("raider", difficultyNormal, nil, nil)
	GameLoop.update(60)
	check("driver: all enemies leaked", EnemyService.getAliveCount() == 0, tostring(EnemyService.getAliveCount()))
	check("driver: lives dropped by exact leak count", GameLoop.getLives() == livesBefore - aliveBefore - pendingBefore - 1,
		"lives=" .. tostring(GameLoop.getLives()))

	-- Wave clear → Intermission.
	for tick = 1, 10 do
		GameLoop.update(simDt)
		if GameLoop.getPhase() == "Intermission" then
			break
		end
	end
	check("driver: wave cleared → Intermission", GameLoop.getPhase() == "Intermission", GameLoop.getPhase())

	-- Intermission timer → Building.
	for tick = 1, 400 do
		GameLoop.update(simDt)
		if GameLoop.getPhase() == "Building" then
			break
		end
	end
	check("driver: intermission → Building", GameLoop.getPhase() == "Building", GameLoop.getPhase())
	check("driver: wave flow kept wave 1", WaveRunner.getWaveNumber() == 1)
	check("driver: lives positive after wave 1", GameLoop.getLives() > 0, tostring(GameLoop.getLives()))
	check("driver: no defeat on wave 1", GameLoop.getPhase() ~= "Defeat")

	-- Cleanup: full restart resets waves/enemies/units/ledgers/map, then
	-- drop the simulated player and resume the live loop for the Studio
	-- session.
	GameLoop.restart()
	PlayerData.removePlayer(fakePlayer)
	check("driver: restart reset phase to Lobby", GameLoop.getPhase() == "Lobby", GameLoop.getPhase())
	check("driver: restart cleared units", #UnitService.getSnapshot() == 0)
	check("driver: restart cleared enemies", EnemyService.getAliveCount() == 0)
	check("driver: map rebuilt", MapLoader.getWaypoints() ~= nil and #MapLoader.getWaypoints() >= 2)
	GameLoop.start()
	end
end

-- Summary. The assertions above create no Instances; the Lane B driver must
-- clean up its own Instances before this summary prints.
print(string.format("[SMOKE] SUMMARY: %d passed, %d failed", passed, failed))
if failed > 0 then
	warn("[SMOKE] SMOKE FAILURES DETECTED — see lines above")
else
	print("[SMOKE] ALL SMOKE CHECKS PASSED")
end
