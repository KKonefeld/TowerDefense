--[[
	CameraController.luau — Phase 4 client camera. On join, sets the camera
	from MapsConfig.defaultMapId.camera { position, lookAt } (plain
	{x,y,z} triples converted to Roblox datatypes at this boundary only).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Engine = Shared:WaitForChild("engine")
local ConfigFolder = Engine:WaitForChild("config")

local MapsConfig = require(ConfigFolder:WaitForChild("MapsConfig"))

local CameraController = {}

function CameraController.start()
	local map = MapsConfig.Maps[MapsConfig.defaultMapId]
	local cameraConfig = map ~= nil and map.camera or nil
	local current = Workspace.CurrentCamera
	if map == nil or cameraConfig == nil or current == nil then
		return
	end
	current.CameraType = Enum.CameraType.Scriptable
	current.CFrame = CFrame.lookAt(
		Vector3.new(cameraConfig.position.x, cameraConfig.position.y, cameraConfig.position.z),
		Vector3.new(cameraConfig.lookAt.x, cameraConfig.lookAt.y, cameraConfig.lookAt.z)
	)
end

return CameraController
