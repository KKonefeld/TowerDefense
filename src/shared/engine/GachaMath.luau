--[[
	GachaMath.luau — pure Summon Gate math (no Roblox namespace).
	rollRarity(weights, random): weighted rarity roll.
	pickUnit(units, rarity, random): uniform pick among gacha units of the given rarity.
	duplicateRefund(cost, ratio): floor(cost * ratio).
]]

local GachaMath = {}

local FLOOR_EPSILON = 1e-9

local function clamp01(value)
	if type(value) ~= "number" then
		return 0
	end
	if value < 0 then
		return 0
	end
	if value > 1 then
		return 1
	end
	return value
end

function GachaMath.rollRarity(weights, random)
	if type(weights) ~= "table" then
		return nil
	end
	local entries = {}
	local total = 0
	for key, weight in pairs(weights) do
		if type(weight) == "number" and weight > 0 then
			total += weight
			table.insert(entries, { key = key, weight = weight })
		end
	end
	if total <= 0 or #entries == 0 then
		return nil
	end
	table.sort(entries, function(a, b)
		return a.key < b.key
	end)
	local roll = clamp01(random and random() or 0)
	local threshold = roll * total
	local cumulative = 0
	for _, entry in ipairs(entries) do
		cumulative += entry.weight
		if threshold <= cumulative + FLOOR_EPSILON then
			return entry.key
		end
	end
	return entries[#entries].key
end

function GachaMath.pickUnit(units, rarity, random)
	if type(units) ~= "table" then
		return nil
	end
	local candidates = {}
	for unitId, unit in pairs(units) do
		local unlock = type(unit) == "table" and unit.unlock or nil
		if unlock ~= nil and unlock.source == "gacha" and unlock.rarity == rarity then
			table.insert(candidates, unitId)
		end
	end
	if #candidates == 0 then
		return nil
	end
	table.sort(candidates)
	local roll = clamp01(random and random() or 0)
	local index = math.floor(roll * #candidates + FLOOR_EPSILON) + 1
	if index > #candidates then
		index = #candidates
	end
	return candidates[index]
end

function GachaMath.duplicateRefund(cost, ratio)
	if type(cost) ~= "number" or cost <= 0 then
		return 0
	end
	if type(ratio) ~= "number" or ratio <= 0 then
		return 0
	end
	return math.floor(cost * ratio + FLOOR_EPSILON)
end

return GachaMath
