--[[
	init.server.luau — server boot (ServerScriptService/Server).
	Boot order:
	  1. load the 7 config modules + Config aggregate and validate the full
	     schema (error() listing ALL failures — boot stops on bad config),
	  2. createRemotes() in ReplicatedStorage,
	  3. build the map (MapLoader),
	  4. wire every service, connect remote handlers, start the GameLoop.
]]

local Server = script.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Config = require(Shared.engine.Config)
local Remotes = require(Shared.Remotes)
local UnitsConfig = require(Shared.engine.config.UnitsConfig)
local EnemiesConfig = require(Shared.engine.config.EnemiesConfig)
local WavesConfig = require(Shared.engine.config.WavesConfig)
local MapsConfig = require(Shared.engine.config.MapsConfig)
local BalanceConfig = require(Shared.engine.config.BalanceConfig)
local FactionsConfig = require(Shared.engine.config.FactionsConfig)
local SkinsConfig = require(Shared.engine.config.SkinsConfig)

local configs = Config.fromModules(UnitsConfig, EnemiesConfig, WavesConfig, MapsConfig, BalanceConfig, FactionsConfig, SkinsConfig)
local validation = Config.validateAll(configs)
if not validation.ok then
	error("Config validation failed:\n" .. table.concat(validation.errors, "\n"))
end

local remotes = Remotes.createRemotes()

local PlayerData = require(Server.PlayerData)
local GameLoop = require(Server.GameLoop)
local EconomyService = require(Server.EconomyService)
local MapLoader = require(Server.MapLoader)
local EnemyService = require(Server.EnemyService)
local WaveRunner = require(Server.WaveRunner)
local UnitService = require(Server.UnitService)
local Combat = require(Server.Combat)
local TowerUpgradeService = require(Server.TowerUpgradeService)
local RemoteHandlers = require(Server.RemoteHandlers)

local services = {
	configs = configs,
	remotes = remotes,
	playerData = PlayerData,
	gameLoop = GameLoop,
	economyService = EconomyService,
	mapLoader = MapLoader,
	enemyService = EnemyService,
	waveRunner = WaveRunner,
	unitService = UnitService,
	combat = Combat,
	towerUpgradeService = TowerUpgradeService,
	remoteHandlers = RemoteHandlers,
}

MapLoader.init(configs)
MapLoader.build()

PlayerData.init(configs, services)
EconomyService.init(configs, services)
EnemyService.init(configs, services)
Combat.init(configs, services)
UnitService.init(configs, services)
WaveRunner.init(configs, services)
GameLoop.init(configs, services)

RemoteHandlers.init(configs, services)

GameLoop.start()

