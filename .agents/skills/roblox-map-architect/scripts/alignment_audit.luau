--!strict
-- Mandatory Alignment, Grounding, Z-Fighting & Orientation Audit
-- Run via Roblox_Studio MCP `execute_luau` (or Studio Command Bar) after placing/moving map assets.
-- Configure `TARGET_ROOT` and `AUTO_SNAP_FLOATING` as needed before running.

local TARGET_ROOT: Instance = workspace:FindFirstChild("Map") or workspace
local AUTO_SNAP_FLOATING: boolean = true
local MAX_FLOAT_GAP: number = 0.05
local RAY_DEPTH: number = 25
local COPLANAR_DOT_THRESHOLD: number = 0.999
local COPLANAR_DIST_EPSILON: number = 0.01

local function getWorldBoundingBox(inst: Instance): (CFrame?, Vector3?, number?)
	local cf: CFrame?
	local size: Vector3?
	if inst:IsA("Model") then
		cf, size = inst:GetBoundingBox()
	elseif inst:IsA("BasePart") then
		cf, size = inst.CFrame, inst.Size
	end
	if not cf or not size then
		return nil, nil, nil
	end
	local half = size * 0.5
	local minY = math.huge
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local worldCorner = cf:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
				if worldCorner.Y < minY then
					minY = worldCorner.Y
				end
			end
		end
	end
	return cf, size, minY
end

local function isInsideIgnoredContainer(inst: Instance): boolean
	if inst:IsA("Terrain") then
		return true
	end
	if inst:FindFirstAncestorOfClass("Camera") then
		return true
	end
	return false
end

local function getAssetRoots(root: Instance): { Instance }
	local assets: { Instance } = {}
	for _, child in root:GetChildren() do
		if not isInsideIgnoredContainer(child) and (child:IsA("Model") or child:IsA("BasePart")) then
			table.insert(assets, child)
		end
	end
	return assets
end

local function snapToGround(asset: Instance, deltaY: number)
	if asset:IsA("Model") then
		asset:PivotTo(asset:GetPivot() - Vector3.new(0, deltaY, 0))
	elseif asset:IsA("BasePart") then
		asset.CFrame -= Vector3.new(0, deltaY, 0)
	end
end

-- 1. Grounding Audit (Zero Floating Objects)
local floatingCount = 0
local snappedCount = 0
local noGroundCount = 0

for _, asset in getAssetRoots(TARGET_ROOT) do
	local cf, size, minY = getWorldBoundingBox(asset)
	if cf and size and minY then
		local bottomCenter = Vector3.new(cf.Position.X, minY, cf.Position.Z)
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { asset }

		local rayOrigin = bottomCenter + Vector3.new(0, 0.25, 0)
		local result = workspace:Raycast(rayOrigin, Vector3.new(0, -RAY_DEPTH, 0), rayParams)
		if result then
			local gap = bottomCenter.Y - result.Position.Y
			if gap > MAX_FLOAT_GAP then
				floatingCount += 1
				warn(string.format("[FLOAT] %s gap=%.3f studs above %s", asset:GetFullName(), gap, result.Instance:GetFullName()))
				if AUTO_SNAP_FLOATING then
					snapToGround(asset, gap)
					snappedCount += 1
				end
			end
		else
			noGroundCount += 1
			warn(string.format("[NO_GROUND] %s has no surface within %.1f studs below", asset:GetFullName(), RAY_DEPTH))
		end
	end
end

-- 2. Overlap & Z-Fighting Audit
local allParts: { BasePart } = {}
for _, desc in TARGET_ROOT:GetDescendants() do
	if desc:IsA("BasePart") and not desc:IsA("Terrain") then
		table.insert(allParts, desc)
	end
end

local checkedPairs: { [BasePart]: { [BasePart]: boolean } } = {}
local zFightCount = 0
local overlapCount = 0

local function markPairChecked(a: BasePart, b: BasePart): boolean
	if checkedPairs[a] and checkedPairs[a][b] then
		return false
	end
	if checkedPairs[b] and checkedPairs[b][a] then
		return false
	end
	if not checkedPairs[a] then
		checkedPairs[a] = {}
	end
	checkedPairs[a][b] = true
	return true
end

local function getFacePlanes(part: BasePart): { { normal: Vector3, d: number } }
	local cf = part.CFrame
	local half = part.Size * 0.5
	local axes = {
		{ dir = cf.RightVector, ext = half.X },
		{ dir = -cf.RightVector, ext = half.X },
		{ dir = cf.UpVector, ext = half.Y },
		{ dir = -cf.UpVector, ext = half.Y },
		{ dir = cf.LookVector, ext = half.Z },
		{ dir = -cf.LookVector, ext = half.Z },
	}
	local planes = {}
	for _, axis in axes do
		local pointOnFace = cf.Position + axis.dir * axis.ext
		table.insert(planes, {
			normal = axis.dir,
			d = axis.dir:Dot(pointOnFace),
		})
	end
	return planes
end

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Include
overlapParams.FilterDescendantsInstances = { TARGET_ROOT }

for _, partA in allParts do
	local hits = workspace:GetPartsInPart(partA, overlapParams)
	for _, partB in hits do
		if partA ~= partB then
			if markPairChecked(partA, partB) then
				overlapCount += 1

				local planesA = getFacePlanes(partA)
				local planesB = getFacePlanes(partB)
				local coplanarFound = false
				for _, pA in planesA do
					for _, pB in planesB do
						if pA.normal:Dot(pB.normal) > COPLANAR_DOT_THRESHOLD and math.abs(pA.d - pB.d) < COPLANAR_DIST_EPSILON then
							coplanarFound = true
							break
						end
					end
					if coplanarFound then
						break
					end
				end

				if coplanarFound then
					zFightCount += 1
					warn(string.format("[Z-FIGHT] Coplanar overlap: %s <-> %s", partA:GetFullName(), partB:GetFullName()))
				end
			end
		end
	end
end

-- 3. Orientation Check (Doors, Windows, Stairs, Props)
local orientedMatches = 0
for _, asset in getAssetRoots(TARGET_ROOT) do
	local lowerName = string.lower(asset.Name)
	if string.find(lowerName, "door")
		or string.find(lowerName, "gate")
		or string.find(lowerName, "stair")
		or string.find(lowerName, "window")
		or string.find(lowerName, "lantern")
		or string.find(lowerName, "rack")
		or string.find(lowerName, "bench")
	then
		local cf = getWorldBoundingBox(asset)
		if cf then
			orientedMatches += 1
			print(string.format(
				"[ORIENT] %s pos=(%.2f, %.2f, %.2f) look=(%.2f, %.2f, %.2f)",
				asset.Name,
				cf.Position.X,
				cf.Position.Y,
				cf.Position.Z,
				cf.LookVector.X,
				cf.LookVector.Y,
				cf.LookVector.Z
			))
		end
	end
end

print(string.format(
	"[AUDIT SUMMARY] Target=%s | Floating=%d (Snapped=%d, NoGround=%d) | PartOverlaps=%d | ZFighting=%d | OrientedChecked=%d",
	TARGET_ROOT:GetFullName(),
	floatingCount,
	snappedCount,
	noGroundCount,
	overlapCount,
	zFightCount,
	orientedMatches
))
