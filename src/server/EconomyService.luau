--[[
	EconomyService.luau — server ledger spend/earn/refund/validate.
	Every mutation goes through this module; manpower never goes negative.
	Kill reward = EconomyMath.killReward(enemyConfig, difficulty) (floored).
	Wave-clear bonus is credited equally to all active players (story:
	wave.rewardBonus; endless: WaveMath formula). Broadcasts EconomyChanged
	{manpower} per player after every change.
	canSpend/afterSpend are pure (probe/test friendly) and are the exact
	math used by spend().
]]

-- Dual-environment require: Roblox (ModuleScript tree) vs Lune (file paths).
local function requirePath(relative)
	if script ~= nil then
		local node
		if string.sub(relative, 1, 7) == "shared/" then
			node = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
			relative = string.sub(relative, 8)
		elseif string.sub(relative, 1, 7) == "server/" then
			node = script.Parent
			relative = string.sub(relative, 8)
		else
			error("EconomyService: unexpected require path '" .. relative .. "'", 2)
		end
		for part in string.gmatch(relative, "[^/]+") do
			node = node:FindFirstChild(part)
			if node == nil then
				error("EconomyService: missing require path segment '" .. part .. "'", 2)
			end
		end
		return require(node)
	end
	return require("../" .. relative)
end

local EconomyMath = requirePath("shared/engine/EconomyMath")

local EconomyService = {}

local configs
local services
local playerData
local remotes

-- Pure affordability check (no negative spends; fractional amounts floored).
function EconomyService.canSpend(manpower, amount)
	if type(amount) ~= "number" or amount < 0 then
		return false
	end
	return manpower >= math.floor(amount)
end

-- Pure spend math: never below 0.
function EconomyService.afterSpend(manpower, amount)
	local cost = math.floor(amount)
	if manpower < cost then
		return manpower
	end
	return manpower - cost
end

function EconomyService.init(cfgs, deps)
	configs = cfgs
	services = deps
	playerData = deps.playerData
	remotes = deps.remotes
end

local function broadcastEconomyChanged(ledger)
	-- Simulated (non-Instance) players used by DevTests have no client.
	if typeof(ledger.player) ~= "Instance" then
		return
	end
	remotes.EconomyChanged:FireClient(ledger.player, {
		manpower = ledger.manpower,
	})
end

-- GameLoop.restart support: push a ledger's current manpower to its client
-- (skip simulated players). Public because restart lives in GameLoop.
function EconomyService.broadcastManpower(ledger)
	if ledger == nil then
		return
	end
	broadcastEconomyChanged(ledger)
end

function EconomyService.getManpower(player)
	local ledger = playerData.getLedger(player)
	if ledger == nil then
		return 0
	end
	return ledger.manpower
end

function EconomyService.canAfford(player, amount)
	local ledger = playerData.getLedger(player)
	if ledger == nil then
		return false
	end
	return EconomyService.canSpend(ledger.manpower, amount)
end

-- Returns true when the spend happened, false when it was rejected.
function EconomyService.spend(player, amount)
	local ledger = playerData.getLedger(player)
	if ledger == nil or not EconomyService.canSpend(ledger.manpower, amount) then
		return false
	end
	ledger.manpower = EconomyService.afterSpend(ledger.manpower, amount)
	broadcastEconomyChanged(ledger)
	return true
end

-- Returns the credited amount (floored, 0 when nothing was credited).
function EconomyService.earn(player, amount)
	local ledger = playerData.getLedger(player)
	if ledger == nil then
		return 0
	end
	local gain = math.floor(amount)
	if gain <= 0 then
		return 0
	end
	ledger.manpower += gain
	broadcastEconomyChanged(ledger)
	return gain
end

function EconomyService.refund(player, amount)
	return EconomyService.earn(player, amount)
end

-- Last-hit kill reward, credited exactly once per kill (guarded by the
-- enemy.dead flag in Combat). ownerId is a userId string or nil (nil =
-- unowned unit keeps fighting but its kills credit nobody).
function EconomyService.creditKill(ownerId, enemyConfig, difficulty)
	if ownerId == nil then
		return
	end
	local ledger = playerData.getLedgerByUserId(ownerId)
	if ledger == nil then
		return
	end
	local amount = EconomyMath.killReward(enemyConfig, difficulty)
	if amount > 0 then
		EconomyService.earn(ledger.player, amount)
	end
	ledger.stats.kills += 1
end

-- Wave-clear bonus credited equally to all active players.
function EconomyService.creditWaveClearBonus(amount)
	local bonus = math.floor(amount)
	if bonus <= 0 then
		return
	end
	for _, ledger in ipairs(playerData.getActiveLedgers()) do
		EconomyService.earn(ledger.player, bonus)
		ledger.stats.waveBonuses += bonus
	end
end

return EconomyService
