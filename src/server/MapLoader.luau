--[[
	MapLoader.luau — builds map parts from MapsConfig + optional ServerStorage scenery (server).
	Supports:
	  - Floor & WalkablePlacement tagging for freeform unit placement
	  - Primary waypoints AND multi-lane branches
	  - Water zones (visually rendered, non-queryable / non-buildable)
	  - Optional Stone/Gold Build Nodes (kept as high-ground overlooks)
	  - Clones ServerStorage.Maps.<mapId>.Scenery (when present)
]]

local MapLoader = {}

local FLOOR_THICKNESS = 1.5
local FLOOR_TOP_Y = 0
local FLOOR_MARGIN = 75
local PATH_THICKNESS = 0.16
local PATH_TOP_Y = 0.14
local PATH_WIDTH = 7.5
local NODE_TOP_Y = 0.35

local configs
local currentMapId
local folder = nil
local walkableParts = {}

local function safeTagWalkable(instance)
	table.insert(walkableParts, instance)
	pcall(function()
		local collectionService = game:GetService("CollectionService")
		collectionService:AddTag(instance, "WalkablePlacement")
	end)
end

function MapLoader.init(cfgs)
	configs = cfgs
	currentMapId = cfgs.defaultMapId
	folder = nil
	walkableParts = {}
end

function MapLoader.getCurrentMapId()
	return currentMapId or (configs and configs.defaultMapId)
end

function MapLoader.getMapConfig()
	local mapId = MapLoader.getCurrentMapId()
	return configs.maps[mapId]
end

function MapLoader.selectMap(mapId)
	if configs.maps[mapId] == nil then
		return false
	end
	if currentMapId == mapId then
		return true
	end
	currentMapId = mapId
	MapLoader.build()
	return true
end

function MapLoader.reset()
	currentMapId = configs.defaultMapId
	MapLoader.build()
end

function MapLoader.getWaypoints()
	return MapLoader.getMapConfig().waypoints
end

function MapLoader.getPaths()
	local map = MapLoader.getMapConfig()
	if type(map.branches) == "table" and #map.branches > 0 then
		return map.branches
	end
	return { { weight = 1, waypoints = map.waypoints } }
end

function MapLoader.getBuildNodes()
	return MapLoader.getMapConfig().buildNodes
end

function MapLoader.getBuildNode(nodeId)
	if nodeId == nil then
		return nil
	end
	for _, node in ipairs(MapLoader.getBuildNodes()) do
		if node.id == nodeId then
			return node
		end
	end
	return nil
end

function MapLoader.getNodePosition(nodeId)
	local node = MapLoader.getBuildNode(nodeId)
	if node == nil then
		return nil
	end
	return node.position
end

function MapLoader.getSpawnPosition()
	local waypoints = MapLoader.getWaypoints()
	return waypoints[1]
end

-- Server-authoritative downward raycast onto walkable ground surfaces
-- (Floor, build nodes, hill plateaus/ridges). Falls back cleanly in Lune.
function MapLoader.getGroundY(x, z, fallbackY)
	local defaultY = fallbackY or FLOOR_TOP_Y
	local ok, result = pcall(function()
		local workspace = game:GetService("Workspace")
		if workspace == nil or workspace.Raycast == nil or #walkableParts == 0 then
			return nil
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = walkableParts
		local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -240, 0), params)
		if hit ~= nil then
			if hit.Instance ~= workspace.Terrain or (hit.Position.Y <= 6.0 and hit.Normal.Y >= 0.80) then
				return hit.Position.Y
			end
			-- If ray clipped a steep or high perimeter terrain hill, fall back to Floor below it
			local floorOnly = RaycastParams.new()
			floorOnly.FilterType = Enum.RaycastFilterType.Exclude
			floorOnly.FilterDescendantsInstances = { workspace.Terrain }
			local hitFloor = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -240, 0), floorOnly)
			return hitFloor and hitFloor.Position.Y or nil
		end
		return nil
	end)
	if ok and type(result) == "number" then
		return result
	end
	return defaultY
end

local function toColor3(color)
	return Color3.new(color.r, color.g, color.b)
end

local function distance3(a, b)
	local dx = a.x - b.x
	local dy = a.y - b.y
	local dz = a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function renderPolylineRoad(points, map, targetFolder)
	local pathOffsetY = PATH_TOP_Y - PATH_THICKNESS / 2
	for index = 1, #points - 1 do
		local a = points[index]
		local b = points[index + 1]
		local length = distance3(a, b)
		if length > 0 then
			local part = Instance.new("Part")
			part.Name = "Path"
			part.Anchored = true
			part.CanCollide = false
			pcall(function()
				part.CanQuery = false
			end)
			part.Material = Enum.Material.Ground
			part.Color = toColor3(map.pathColor)
			part.Size = Vector3.new(PATH_WIDTH, PATH_THICKNESS, length)
			local aPos = Vector3.new(a.x, a.y + pathOffsetY, a.z)
			local bPos = Vector3.new(b.x, b.y + pathOffsetY, b.z)
			local mid = (aPos + bPos) * 0.5
			part.CFrame = CFrame.lookAt(mid, bPos)
			part.Parent = targetFolder
		end
	end
	for index = 2, #points - 1 do
		local wp = points[index]
		local cap = Instance.new("Part")
		cap.Name = "Path"
		cap.Shape = Enum.PartType.Cylinder
		cap.Anchored = true
		cap.CanCollide = false
		pcall(function()
			cap.CanQuery = false
		end)
		cap.Material = Enum.Material.Ground
		cap.Color = toColor3(map.pathColor)
		cap.Size = Vector3.new(PATH_THICKNESS, PATH_WIDTH, PATH_WIDTH)
		cap.CFrame = CFrame.new(wp.x, wp.y + pathOffsetY, wp.z) * CFrame.Angles(0, 0, math.rad(90))
		cap.Parent = targetFolder
	end
end

function MapLoader.build()
	MapLoader.destroy()
	local mapId = MapLoader.getCurrentMapId()
	local map = MapLoader.getMapConfig()
	if map == nil then
		error("MapLoader: map '" .. tostring(mapId) .. "' missing from MapsConfig", 2)
	end

	local workspace = game:GetService("Workspace")
	folder = Instance.new("Folder")
	folder.Name = "Map"
	folder.Parent = workspace
	walkableParts = {}

	local minX, maxX, minZ, maxZ, minY
	local function expand(position)
		if minX == nil or position.x < minX then minX = position.x end
		if maxX == nil or position.x > maxX then maxX = position.x end
		if minZ == nil or position.z < minZ then minZ = position.z end
		if maxZ == nil or position.z > maxZ then maxZ = position.z end
		if minY == nil or position.y < minY then minY = position.y end
	end
	for _, point in ipairs(map.waypoints) do
		expand(point)
	end
	for _, branch in ipairs(map.branches or {}) do
		for _, point in ipairs(branch.waypoints or {}) do
			expand(point)
		end
	end
	for _, node in ipairs(map.buildNodes) do
		expand(node.position)
	end
	minY = minY or 0

	local floorPart = Instance.new("Part")
	floorPart.Name = "Floor"
	floorPart.Anchored = true
	floorPart.CanCollide = true
	floorPart.Material = Enum.Material.Grass
	floorPart.Color = toColor3(map.groundColor)
	floorPart.Size = Vector3.new(
		(maxX - minX) + FLOOR_MARGIN * 2,
		FLOOR_THICKNESS,
		(maxZ - minZ) + FLOOR_MARGIN * 2
	)
	floorPart.Position = Vector3.new(
		(minX + maxX) / 2,
		minY + FLOOR_TOP_Y - FLOOR_THICKNESS / 2,
		(minZ + maxZ) / 2
	)
	floorPart.Parent = folder
	safeTagWalkable(floorPart)
	if workspace:FindFirstChildOfClass("Terrain") then
		table.insert(walkableParts, workspace.Terrain)
	end

	-- Road surface (branches when defined, otherwise primary waypoints).
	if type(map.branches) == "table" and #map.branches > 0 then
		for _, branch in ipairs(map.branches) do
			renderPolylineRoad(branch.waypoints, map, folder)
		end
	else
		renderPolylineRoad(map.waypoints, map, folder)
	end

	-- Optional pre-built map scenery in ServerStorage/Maps/<mapId>/Scenery.
	local hasCustomWater = false
	local ok, serverStorage = pcall(function()
		return game:GetService("ServerStorage")
	end)
	if ok and serverStorage ~= nil then
		local mapsFolder = serverStorage:FindFirstChild("Maps")
		local mapFolder = mapsFolder and mapsFolder:FindFirstChild(mapId)
		local sceneryTemplate = mapFolder and mapFolder:FindFirstChild("Scenery")
		if sceneryTemplate ~= nil then
			local sceneryClone = sceneryTemplate:Clone()
			sceneryClone.Name = "Scenery"
			sceneryClone.Parent = folder
			pcall(function()
				local collectionService = game:GetService("CollectionService")
				for _, desc in ipairs(sceneryClone:GetDescendants()) do
					if desc:IsA("BasePart") then
						local lower = string.lower(desc.Name)
						if string.find(lower, "water", 1, true) ~= nil then
							hasCustomWater = true
						end
						if collectionService:HasTag(desc, "WalkablePlacement")
							or string.find(lower, "plateau", 1, true) ~= nil
							or string.find(lower, "bastion", 1, true) ~= nil
							or string.find(lower, "ridge", 1, true) ~= nil
							or string.find(lower, "knoll", 1, true) ~= nil
							or string.find(lower, "hill", 1, true) ~= nil
						then
							desc.CanCollide = true
							desc.CanQuery = true
							safeTagWalkable(desc)
						else
							-- Decorative trees/fences/stakes never block placement mouse raycasts.
							if not desc.CanCollide then
								desc.CanQuery = false
							end
						end
					end
				end
			end)
		end
	end

	-- Water zones (fallback hazard overlay when Scenery doesn't provide its own Water).
	if not hasCustomWater then
		for index, zone in ipairs(map.waterZones or {}) do
			local water = Instance.new("Part")
			water.Name = "WaterZone_" .. tostring(index)
			water.Anchored = true
			water.CanCollide = false
			pcall(function()
				water.CanQuery = false
			end)
			water.Material = Enum.Material.Glass
			water.Transparency = 0.25
			water.Color = Color3.fromRGB(48, 112, 148)
			water.Size = Vector3.new(zone.width, 0.22, zone.depth)
			water.Position = Vector3.new(zone.x, minY + 0.04, zone.z)
			water.Parent = folder
		end
	end
end

function MapLoader.destroy()
	walkableParts = {}
	if folder ~= nil then
		folder:Destroy()
		folder = nil
	end
	local ok, ws = pcall(function()
		return game:GetService("Workspace")
	end)
	if ok and ws ~= nil then
		local existing = ws:FindFirstChild("Map")
		while existing ~= nil do
			existing:Destroy()
			existing = ws:FindFirstChild("Map")
		end
	end
end

function MapLoader.rebuild()
	MapLoader.build()
end

return MapLoader
