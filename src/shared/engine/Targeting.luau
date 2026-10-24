--[[
	Targeting.luau — pure target selection (no Roblox namespace).
	first → max path progress, last → min progress, strong → max hp,
	closest → min distance to `position`. Ties resolve to the first enemy.
]]

local Targeting = {}

local function distance3(a, b)
	local dx = a.x - b.x
	local dy = a.y - b.y
	local dz = a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- selectTarget(enemies, targetMode, position?)
-- enemies: array of { progress: number, hp: number, position: {x,y,z}? }
-- Returns the chosen enemy or nil when nothing matches / args are invalid.
function Targeting.selectTarget(enemies, targetMode, position)
	if type(enemies) ~= "table" or type(targetMode) ~= "string" then
		return nil
	end
	if targetMode ~= "first" and targetMode ~= "last" and targetMode ~= "strong" and targetMode ~= "closest" then
		return nil
	end
	if targetMode == "closest" and type(position) ~= "table" then
		return nil
	end

	local best = nil
	local bestValue = nil
	for _, enemy in ipairs(enemies) do
		if type(enemy) ~= "table" then
			continue
		end
		local value
		if targetMode == "first" then
			value = enemy.progress or 0
		elseif targetMode == "last" then
			value = -(enemy.progress or 0)
		elseif targetMode == "strong" then
			value = enemy.hp or 0
		else
			local enemyPosition = enemy.position
			if type(enemyPosition) ~= "table" then
				continue
			end
			value = -distance3(enemyPosition, position)
		end
		if best == nil or value > bestValue then
			best = enemy
			bestValue = value
		end
	end
	return best
end

return Targeting
