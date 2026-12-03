--[[
	PlayerData.luau — per-player ledger registry (server).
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
			mode = "story",
			mapId = configs.defaultMapId,
			joined = false,
			manpower = 0,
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

function PlayerData.setMode(player, modeId)
	local ledger = PlayerData.getLedger(player)
	ledger.mode = modeId
end

function PlayerData.setMap(player, mapId)
	local ledger = PlayerData.getLedger(player)
	ledger.mapId = mapId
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

function PlayerData.getActiveLedgers()
	local result = {}
	for _, ledger in pairs(PlayerData.ledgers) do
		if ledger.joined == true then
			table.insert(result, ledger)
		end
	end
	return result
end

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
	services.unitService.releasePlayer(player)
	ledger.units = {}
	if services.unlockService ~= nil then
		services.unlockService.removePlayer(player)
	end
	PlayerData.ledgers[player] = nil
	PlayerData.byUserId[tostring(player.UserId)] = nil
	if services.remoteHandlers ~= nil and services.remoteHandlers.onPlayerRemoved ~= nil then
		services.remoteHandlers.onPlayerRemoved(player)
	end
end

function PlayerData.resetAll()
	for _, ledger in pairs(PlayerData.ledgers) do
		ledger.factionId = nil
		ledger.difficulty = nil
		ledger.mode = "story"
		ledger.mapId = configs.defaultMapId
		ledger.joined = false
		ledger.manpower = 0
		ledger.units = {}
		ledger.stats.kills = 0
		ledger.stats.waveBonuses = 0
	end
end

function PlayerData.removePlayer(player)
	PlayerData.onPlayerRemoving(player)
end

return PlayerData
