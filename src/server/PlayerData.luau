--[[
	PlayerData.luau — per-player ledger registry (server).
	Ledger shape: {
		factionId: string?,
		difficulty: string?,
		joined: boolean,                 -- true after EnterBuilding (join gate)
		manpower: number,                -- 0 until joined; startingManpower on join
		units: { string },               -- unit instance ids owned by this player
		stats: { kills: number, waveBonuses: number },
	}
	PlayerAdded creates the ledger (spectator state: joined = false,
	manpower = 0). EnterBuilding (RemoteHandlers) joins the player and
	grants startingManpower. PlayerRemoving auto-sells the player's units
	(refund via EconomyService, nodes freed; anything left becomes
	unowned) and drops the ledger.
	No Roblox namespace at module top level (Lune-requirable).
]]

local PlayerData = {}

local configs
local services

function PlayerData.init(cfgs, deps)
	configs = cfgs
	services = deps
	PlayerData.ledgers = {}
	PlayerData.byUserId = {}

	if PlayerData.connections ~= nil then
		for _, connection in ipairs(PlayerData.connections) do
			connection:Disconnect()
		end
	end

	local players = game:GetService("Players")
	PlayerData.connections = {
		players.PlayerAdded:Connect(function(player)
			PlayerData.getLedger(player)
		end),
		players.PlayerRemoving:Connect(function(player)
			PlayerData.onPlayerRemoving(player)
		end),
	}
end

function PlayerData.getLedger(player)
	local ledger = PlayerData.ledgers[player]
	if ledger == nil then
		ledger = {
			player = player,
			factionId = nil,
			difficulty = nil,
			joined = false, -- join gate: true only after EnterBuilding
			manpower = 0, -- startingManpower is granted by EnterBuilding
			units = {},
			stats = {
				kills = 0,
				waveBonuses = 0,
			},
		}
		PlayerData.ledgers[player] = ledger
		PlayerData.byUserId[tostring(player.UserId)] = ledger
	end
	return ledger
end

function PlayerData.getLedgerByUserId(userId)
	if type(userId) ~= "string" then
		return nil
	end
	return PlayerData.byUserId[userId]
end

function PlayerData.setFaction(player, factionId)
	local ledger = PlayerData.getLedger(player)
	ledger.factionId = factionId
end

function PlayerData.setDifficulty(player, difficultyId)
	local ledger = PlayerData.getLedger(player)
	ledger.difficulty = difficultyId
end

function PlayerData.addUnit(player, unitInstanceId)
	local ledger = PlayerData.getLedger(player)
	table.insert(ledger.units, unitInstanceId)
end

function PlayerData.removeUnit(player, unitInstanceId)
	local ledger = PlayerData.ledgers[player]
	if ledger == nil then
		return
	end
	for index = #ledger.units, 1, -1 do
		if ledger.units[index] == unitInstanceId then
			table.remove(ledger.units, index)
			break
		end
	end
end

-- All ledgers that currently receive wave-clear bonuses: joined players
-- only (spectators get nothing).
function PlayerData.getActiveLedgers()
	local result = {}
	for _, ledger in pairs(PlayerData.ledgers) do
		if ledger.joined == true then
			table.insert(result, ledger)
		end
	end
	return result
end

-- Every ledger (joined or spectator); GameLoop.restart uses this to
-- broadcast EconomyChanged after resetAll zeroes manpower.
function PlayerData.getAllLedgers()
	local result = {}
	for _, ledger in pairs(PlayerData.ledgers) do
		table.insert(result, ledger)
	end
	return result
end

function PlayerData.onPlayerRemoving(player)
	local ledger = PlayerData.ledgers[player]
	if ledger == nil then
		return
	end
	-- Auto-sells the player's units (refund + nodes freed); units that
	-- somehow remain become unowned and keep simulating.
	services.unitService.releasePlayer(player)
	ledger.units = {}
	PlayerData.ledgers[player] = nil
	PlayerData.byUserId[tostring(player.UserId)] = nil
end

-- RestartGame support: reset every selection and balance without dropping
-- the players themselves (they may still be in the game). Ledgers are
-- zeroed (joined = false, manpower = 0): everyone must re-enter Building.
function PlayerData.resetAll()
	for _, ledger in pairs(PlayerData.ledgers) do
		ledger.factionId = nil
		ledger.difficulty = nil
		ledger.joined = false
		ledger.manpower = 0
		ledger.units = {}
		ledger.stats.kills = 0
		ledger.stats.waveBonuses = 0
	end
end

-- DevTests helper: drop a simulated (non-Instance) player ledger.
function PlayerData.removePlayer(player)
	PlayerData.onPlayerRemoving(player)
end

return PlayerData
