--[[
	economy_service_spec.luau — EconomyService ledger math with an injected
	playerData double (headless). Covers: affordability (negative/fractional/
	oversized amounts), spend that never goes negative, floored earns/refunds,
	last-hit kill credits counted exactly once, and equal wave-clear bonuses.
]]

local Harness = require("../harness")
local EconomyService = require("../../src/server/EconomyService")

-- Fresh bank per test: EconomyService.init + recording fake playerData.
local function newBank(overrides)
	overrides = overrides or {}
	local playerA = { UserId = 1 }
	local playerB = { UserId = 2 }
	local ledgers = {
		[playerA] = {
			player = playerA,
			factionId = "plc",
			difficulty = "normal",
			manpower = if overrides.manpowerA == nil then 250 else overrides.manpowerA,
			units = {},
			stats = { kills = 0, waveBonuses = 0 },
		},
		[playerB] = {
			player = playerB,
			factionId = "plc",
			difficulty = "normal",
			manpower = if overrides.manpowerB == nil then 250 else overrides.manpowerB,
			units = {},
			stats = { kills = 0, waveBonuses = 0 },
		},
	}
	local byUserId = {
		["1"] = ledgers[playerA],
		["2"] = ledgers[playerB],
	}
	local playerData = {
		getLedger = function(player)
			return ledgers[player]
		end,
		getLedgerByUserId = function(userId)
			return byUserId[userId]
		end,
		getActiveLedgers = function()
			local result = {}
			for _, ledger in pairs(ledgers) do
				table.insert(result, ledger)
			end
			return result
		end,
	}
	EconomyService.init(nil, { playerData = playerData, remotes = {} })
	return {
		playerA = playerA,
		playerB = playerB,
		ledgers = ledgers,
		byUserId = byUserId,
	}
end

Harness.describe("EconomyService.canSpend", function()
	Harness.it("rejects negative, non-numeric and oversized amounts", function()
		newBank()
		Harness.expect(EconomyService.canSpend(10, -1)).toBeFalsey()
		Harness.expect(EconomyService.canSpend(10, nil)).toBeFalsey()
		Harness.expect(EconomyService.canSpend(10, "50")).toBeFalsey()
		Harness.expect(EconomyService.canSpend(10, math.huge)).toBeFalsey()
	end)

	Harness.it("floors fractional costs before comparing", function()
		newBank()
		Harness.expect(EconomyService.canSpend(10, 9.9)).toBeTruthy()
		-- Fractional cost floors to 10: exactly affordable, not overspent.
		Harness.expect(EconomyService.canSpend(10, 10.4)).toBeTruthy()
		Harness.expect(EconomyService.canSpend(10, 10.9)).toBeTruthy()
		-- Floored cost 11 exceeds the balance.
		Harness.expect(EconomyService.canSpend(10, 11.1)).toBeFalsey()
		Harness.expect(EconomyService.canSpend(10, 10)).toBeTruthy()
	end)
end)

Harness.describe("EconomyService.afterSpend", function()
	Harness.it("never returns a negative balance", function()
		newBank()
		Harness.expect(EconomyService.afterSpend(10, 100)).toBe(10)
		Harness.expect(EconomyService.afterSpend(3, 4.7)).toBe(3)
	end)

	Harness.it("deducts the floored cost", function()
		newBank()
		Harness.expect(EconomyService.afterSpend(10, 4.7)).toBe(6)
	end)
end)

Harness.describe("EconomyService.spend", function()
	Harness.it("deducts the floored amount from the ledger", function()
		local bank = newBank()
		Harness.expect(EconomyService.spend(bank.playerA, 50)).toBeTruthy()
		Harness.expect(bank.ledgers[bank.playerA].manpower).toBe(200)
	end)

	Harness.it("rejects a spend beyond the ledger balance", function()
		local bank = newBank({ manpowerA = 10 })
		Harness.expect(EconomyService.spend(bank.playerA, 50)).toBeFalsey()
		Harness.expect(bank.ledgers[bank.playerA].manpower).toBe(10)
	end)

	Harness.it("rejects a spend for an unknown player", function()
		newBank()
		Harness.expect(EconomyService.spend({ UserId = 99 }, 50)).toBeFalsey()
	end)
end)

Harness.describe("EconomyService.earn / refund", function()
	Harness.it("earn credits floored gains only", function()
		local bank = newBank()
		Harness.expect(EconomyService.earn(bank.playerA, 17.9)).toBe(17)
		Harness.expect(bank.ledgers[bank.playerA].manpower).toBe(267)
	end)

	Harness.it("earn ignores zero and negative amounts", function()
		local bank = newBank()
		Harness.expect(EconomyService.earn(bank.playerA, -50)).toBe(0)
		Harness.expect(EconomyService.earn(bank.playerA, 0)).toBe(0)
		Harness.expect(bank.ledgers[bank.playerA].manpower).toBe(250)
	end)

	Harness.it("refund routes through earn and never pays a negative refund", function()
		local bank = newBank()
		Harness.expect(EconomyService.refund(bank.playerA, -50)).toBe(0)
		Harness.expect(bank.ledgers[bank.playerA].manpower).toBe(250)
		Harness.expect(EconomyService.refund(bank.playerA, 35)).toBe(35)
		Harness.expect(bank.ledgers[bank.playerA].manpower).toBe(285)
	end)
end)

Harness.describe("EconomyService.creditKill", function()
	Harness.it("credits floor(reward * rewardMult) and counts the kill exactly once", function()
		local bank = newBank()
		local enemyConfig = { id = "skirmisher", reward = 14 }
		local difficulty = { id = "hard", rewardMult = 1.25 }
		EconomyService.creditKill("1", enemyConfig, difficulty)
		Harness.expect(bank.ledgers[bank.playerA].manpower).toBe(267) -- floor(17.5) = 17
		Harness.expect(bank.ledgers[bank.playerA].stats.kills).toBe(1)
	end)

	Harness.it("credits nobody when the owner id is nil or unknown", function()
		local bank = newBank()
		local enemyConfig = { id = "raider", reward = 10 }
		local difficulty = { id = "normal", rewardMult = 1 }
		EconomyService.creditKill(nil, enemyConfig, difficulty)
		EconomyService.creditKill("42", enemyConfig, difficulty)
		Harness.expect(bank.ledgers[bank.playerA].manpower).toBe(250)
		Harness.expect(bank.ledgers[bank.playerA].stats.kills).toBe(0)
	end)
end)

Harness.describe("EconomyService.creditWaveClearBonus", function()
	Harness.it("floors the bonus and splits it equally across active ledgers", function()
		local bank = newBank()
		EconomyService.creditWaveClearBonus(20.9)
		Harness.expect(bank.ledgers[bank.playerA].manpower).toBe(270)
		Harness.expect(bank.ledgers[bank.playerB].manpower).toBe(270)
		Harness.expect(bank.ledgers[bank.playerA].stats.waveBonuses).toBe(20)
		Harness.expect(bank.ledgers[bank.playerB].stats.waveBonuses).toBe(20)
	end)

	Harness.it("credits nothing for non-positive bonuses", function()
		local bank = newBank()
		EconomyService.creditWaveClearBonus(0)
		EconomyService.creditWaveClearBonus(-25)
		Harness.expect(bank.ledgers[bank.playerA].manpower).toBe(250)
		Harness.expect(bank.ledgers[bank.playerB].manpower).toBe(250)
	end)
end)
