--[[
	MapLoader.luau — builds placeholder map parts from MapsConfig (server).
	- Floor: one anchored slab, groundColor, sized from waypoint/node extents.
	- Path: thin anchored parts tracing each waypoint segment, pathColor.
	- Build nodes: anchored parts NAMED with the node id and carrying a
	  `nodeId` attribute, visual = nodeColor.
	rebuild() tears down and rebuilds everything (RestartGame).
	All gameplay numbers come from MapsConfig; the constants below are
	visual-only layering (non-gameplay) for placeholder parts.
]]

local MapLoader = {}

-- Visual-only structural constants (NOT gameplay balance — see
-- BalanceConfig/WavesConfig for gameplay numbers).
local FLOOR_THICKNESS = 1.5
local FLOOR_TOP_Y = 0.05
local FLOOR_MARGIN = 40
local PATH_THICKNESS = 0.2
local PATH_TOP_Y = 0.3
local PATH_WIDTH = 6
local NODE_TOP_Y = 0.6

local configs
local folder = nil

function MapLoader.init(cfgs)
	configs = cfgs
	folder = nil
end

function MapLoader.getMapConfig()
	return configs.maps[configs.defaultMapId]
end

function MapLoader.getWaypoints()
	return MapLoader.getMapConfig().waypoints
end

function MapLoader.getBuildNodes()
	return MapLoader.getMapConfig().buildNodes
end

function MapLoader.getBuildNode(nodeId)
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

local function toColor3(color)
	return Color3.new(color.r, color.g, color.b)
end

local function distance3(a, b)
	local dx = a.x - b.x
	local dy = a.y - b.y
	local dz = a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function MapLoader.build()
	MapLoader.destroy()
	local map = MapLoader.getMapConfig()
	if map == nil then
		error("MapLoader: default map '" .. tostring(configs.defaultMapId) .. "' missing from MapsConfig", 2)
	end

	local workspace = game:GetService("Workspace")
	folder = Instance.new("Folder")
	folder.Name = "Map"
	folder.Parent = workspace

	-- Extents over waypoints and build nodes (for the floor).
	local minX, maxX, minZ, maxZ
	local function expand(position)
		if minX == nil or position.x < minX then
			minX = position.x
		end
		if maxX == nil or position.x > maxX then
			maxX = position.x
		end
		if minZ == nil or position.z < minZ then
			minZ = position.z
		end
		if maxZ == nil or position.z > maxZ then
			maxZ = position.z
		end
	end
	for _, point in ipairs(map.waypoints) do
		expand(point)
	end
	for _, node in ipairs(map.buildNodes) do
		expand(node.position)
	end

	local floorPart = Instance.new("Part")
	floorPart.Name = "Floor"
	floorPart.Anchored = true
	floorPart.CanCollide = false
	floorPart.Color = toColor3(map.groundColor)
	floorPart.Size = Vector3.new(
		(maxX - minX) + FLOOR_MARGIN * 2,
		FLOOR_THICKNESS,
		(maxZ - minZ) + FLOOR_MARGIN * 2
	)
	floorPart.Position = Vector3.new(
		(minX + maxX) / 2,
		FLOOR_TOP_Y - FLOOR_THICKNESS / 2,
		(minZ + maxZ) / 2
	)
	floorPart.Parent = folder

	-- Path: one thin part per waypoint segment, long axis along the segment.
	local pathCenterY = PATH_TOP_Y - PATH_THICKNESS / 2
	for index = 1, #map.waypoints - 1 do
		local a = map.waypoints[index]
		local b = map.waypoints[index + 1]
		local length = distance3(a, b)
		if length > 0 then
			local part = Instance.new("Part")
			part.Name = "Path"
			part.Anchored = true
			part.CanCollide = false
			part.Color = toColor3(map.pathColor)
			part.Size = Vector3.new(PATH_WIDTH, PATH_THICKNESS, length)
			local mid = Vector3.new((a.x + b.x) / 2, pathCenterY, (a.z + b.z) / 2)
			local forward = Vector3.new(b.x, pathCenterY, b.z)
			part.CFrame = CFrame.lookAt(mid, forward)
			part.Parent = folder
		end
	end

	-- Build nodes: named with the node id AND carrying a nodeId attribute.
	for _, node in ipairs(map.buildNodes) do
		local size = node.size or { x = 4, y = 1, z = 4 } -- visual fallback; v1 config always ships size
		local part = Instance.new("Part")
		part.Name = node.id
		part.Anchored = true
		part.CanCollide = false
		part.Color = toColor3(map.nodeColor)
		part.Size = Vector3.new(size.x, size.y, size.z)
		part.Position = Vector3.new(
			node.position.x,
			node.position.y + NODE_TOP_Y - size.y / 2,
			node.position.z
		)
		part:SetAttribute("nodeId", node.id)
		part.Parent = folder
	end
end

function MapLoader.destroy()
	if folder ~= nil then
		folder:Destroy()
		folder = nil
	end
end

-- Clean rebuild (RestartGame).
function MapLoader.rebuild()
	MapLoader.build()
end

return MapLoader
