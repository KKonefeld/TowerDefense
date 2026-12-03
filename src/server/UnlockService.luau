--[[
	UnlockService.luau — per-player unit unlock registry (server).
	Session-only: player → Set of explicitly unlocked unitIds (gacha
	exclusives). Catalog units (unlock.unlockedByDefault) pass directly.
]]

local function requirePath(relative)
	if script ~= nil then
		local node
		if string.sub(relative, 1, 7) == "shared/" then
			node = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
			relative = string.sub(relative, 8)
		else
			error("UnlockService: unexpected require path '" .. relative .. "'", 2)
		end
		for part in string.gmatch(relative, "[^/]+") do
			node = node:FindFirstChild(part)
			if node == nil then
				error("UnlockService: missing require path segment '" .. part .. "'", 2)
			end
		end
		return require(node)
	end
	return require("../" .. relative)
end

local GachaMath = requirePath("shared/engine/GachaMath")

local UnlockService = {}

local configs
local economyService
local unlocks = {}

function UnlockService.init(cfgs, deps)
	configs = cfgs
	economyService = deps.economyService
	unlocks = {}
end

function UnlockService.isUnlocked(player, unitId)
	local unit = configs.units[unitId]
	if unit == nil then
		return false
	end
	local unlock = unit.unlock
	if unlock ~= nil and unlock.unlockedByDefault == true then
		return true
	end
	local set = unlocks[player]
	return set ~= nil and set[unitId] == true
end

function UnlockService.unlock(player, unitId)
	local set = unlocks[player]
	if set == nil then
		set = {}
		unlocks[player] = set
	end
	set[unitId] = true
end

function UnlockService.getUnlockedUnitIds(player)
	local set = unlocks[player]
	local result = {}
	if set ~= nil then
		for unitId in pairs(set) do
			table.insert(result, unitId)
		end
	end
	table.sort(result)
	return result
end

function UnlockService.removePlayer(player)
	unlocks[player] = nil
end

function UnlockService.clearAll()
	unlocks = {}
end

function UnlockService.summon(player, random)
	local rng = random or math.random
	local balance = configs.balance
	local cost = balance.summonCost
	if economyService == nil or not economyService.canAfford(player, cost) then
		return nil
	end
	if not economyService.spend(player, cost) then
		return nil
	end

	local rarity = GachaMath.rollRarity(balance.summonRarityWeights, rng)
	local unitId = GachaMath.pickUnit(configs.units, rarity, rng)
	if unitId == nil then
		economyService.refund(player, cost)
		return nil
	end

	local isDuplicate = UnlockService.isUnlocked(player, unitId)
	local refund = 0
	if isDuplicate then
		refund = GachaMath.duplicateRefund(cost, balance.summonDuplicateRefundRatio)
	else
		UnlockService.unlock(player, unitId)
	end
	if refund > 0 then
		economyService.refund(player, refund)
	end

	return {
		unitId = unitId,
		isDuplicate = isDuplicate,
		refund = refund,
	}
end

return UnlockService
