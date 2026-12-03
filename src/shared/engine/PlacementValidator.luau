--[[
	PlacementValidator.luau — pure freeform unit placement validator (no Roblox namespace).
	Allows units to be placed anywhere on valid ground inside playable map bounds,
	blocking:
	  1. invalid / non-finite coordinates
	  2. out-of-bounds positions outside map extent + playable margin
	  3. positions overlapping enemy road / branches (within pathExclusionMargin)
	  4. positions inside map.waterZones
	  5. positions within placementFootprintRadius of any existing placed unit
]]

local PlacementValidator = {}

local DEFAULT_MARGIN = 55
local DEFAULT_PATH_EXCLUSION = 4.5
local DEFAULT_UNIT_RADIUS = 2.6

local function isFiniteNumber(value)
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function PlacementValidator.pointToSegmentDistanceXZ(px, pz, ax, az, bx, bz)
	local vx = bx - ax
	local vz = bz - az
	local wx = px - ax
	local wz = pz - az
	local lenSq = vx * vx + vz * vz
	if lenSq <= 1e-8 then
		local dx = px - ax
		local dz = pz - az
		return math.sqrt(dx * dx + dz * dz)
	end
	local t = (wx * vx + wz * vz) / lenSq
	if t < 0 then
		t = 0
	elseif t > 1 then
		t = 1
	end
	local cx = ax + vx * t
	local cz = az + vz * t
	local dx = px - cx
	local dz = pz - cz
	return math.sqrt(dx * dx + dz * dz)
end

function PlacementValidator.getPlayableBounds(map, margin)
	local pad = isFiniteNumber(margin) and margin or DEFAULT_MARGIN
	if type(map.bounds) == "table"
		and isFiniteNumber(map.bounds.minX)
		and isFiniteNumber(map.bounds.maxX)
		and isFiniteNumber(map.bounds.minZ)
		and isFiniteNumber(map.bounds.maxZ)
	then
		return map.bounds
	end

	local minX, maxX, minZ, maxZ
	local function expand(pt)
		if type(pt) ~= "table" then
			return
		end
		if minX == nil or pt.x < minX then
			minX = pt.x
		end
		if maxX == nil or pt.x > maxX then
			maxX = pt.x
		end
		if minZ == nil or pt.z < minZ then
			minZ = pt.z
		end
		if maxZ == nil or pt.z > maxZ then
			maxZ = pt.z
		end
	end

	for _, pt in ipairs(map.waypoints or {}) do
		expand(pt)
	end
	for _, branch in ipairs(map.branches or {}) do
		for _, pt in ipairs(branch.waypoints or {}) do
			expand(pt)
		end
	end
	for _, node in ipairs(map.buildNodes or {}) do
		expand(node.position)
	end

	if minX == nil then
		return { minX = -100, maxX = 100, minZ = -100, maxZ = 100 }
	end
	return {
		minX = minX - pad,
		maxX = maxX + pad,
		minZ = minZ - pad,
		maxZ = maxZ + pad,
	}
end

local function isTooCloseToPolyline(px, pz, points, minDistance)
	if type(points) ~= "table" or #points < 2 then
		return false
	end
	for index = 1, #points - 1 do
		local a = points[index]
		local b = points[index + 1]
		if PlacementValidator.pointToSegmentDistanceXZ(px, pz, a.x, a.z, b.x, b.z) < minDistance then
			return true
		end
	end
	return false
end

function PlacementValidator.isInWater(px, pz, map)
	local zones = map and map.waterZones
	if type(zones) ~= "table" then
		return false
	end
	for _, zone in ipairs(zones) do
		local halfW = (zone.width or 0) * 0.5
		local halfD = (zone.depth or 0) * 0.5
		if math.abs(px - zone.x) <= halfW and math.abs(pz - zone.z) <= halfD then
			return true
		end
	end
	return false
end

function PlacementValidator.validatePosition(position, map, existingPositions, balance)
	if type(position) ~= "table" or not isFiniteNumber(position.x) or not isFiniteNumber(position.y) or not isFiniteNumber(position.z) then
		return { ok = false, reason = "invalid_coords" }
	end
	if type(map) ~= "table" then
		return { ok = false, reason = "missing_map" }
	end

	local bal = type(balance) == "table" and balance or {}
	local margin = bal.mapPlayableMargin or DEFAULT_MARGIN
	local pathExclusion = bal.pathExclusionMargin or DEFAULT_PATH_EXCLUSION
	local unitRadius = bal.placementFootprintRadius or DEFAULT_UNIT_RADIUS

	local bounds = PlacementValidator.getPlayableBounds(map, margin)
	if position.x < bounds.minX or position.x > bounds.maxX or position.z < bounds.minZ or position.z > bounds.maxZ then
		return { ok = false, reason = "out_of_bounds" }
	end

	if position.y < -20 or position.y > 120 then
		return { ok = false, reason = "invalid_elevation" }
	end

	if isTooCloseToPolyline(position.x, position.z, map.waypoints, pathExclusion) then
		return { ok = false, reason = "on_path" }
	end
	for _, branch in ipairs(map.branches or {}) do
		if isTooCloseToPolyline(position.x, position.z, branch.waypoints, pathExclusion) then
			return { ok = false, reason = "on_path" }
		end
	end

	if PlacementValidator.isInWater(position.x, position.z, map) then
		return { ok = false, reason = "in_water" }
	end

	if type(existingPositions) == "table" then
		local minSq = unitRadius * unitRadius
		for _, other in ipairs(existingPositions) do
			if type(other) == "table" and isFiniteNumber(other.x) and isFiniteNumber(other.z) then
				local dx = position.x - other.x
				local dz = position.z - other.z
				if (dx * dx + dz * dz) < minSq then
					return { ok = false, reason = "too_close_to_unit" }
				end
			end
		end
	end

	return { ok = true, reason = nil }
end

return PlacementValidator
