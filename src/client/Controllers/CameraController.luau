--[[
	CameraController.luau — client character-following camera & War Council
	battlefield overview framing.
	Uses Scriptable overview during Lobby map preview, and restores Custom
	free-orbit + zoom on player's Humanoid when deployed onto the battlefield.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ConfigFolder = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("engine"):WaitForChild("config")
local MapsConfig = require(ConfigFolder:WaitForChild("MapsConfig"))

local CameraController = {}

local MIN_ZOOM_DISTANCE = 10
local MAX_ZOOM_DISTANCE = 220
local currentPhase = "Lobby"
local currentMapId: string? = nil
local inShowcase = false
local showcaseListeners: { (boolean) -> () } = {}

local function notifyShowcase()
	for _, cb in ipairs(showcaseListeners) do
		task.spawn(cb, inShowcase)
	end
end

function CameraController.onShowcaseChanged(cb: (boolean) -> ())
	table.insert(showcaseListeners, cb)
end

local SHOWCASE_STAND_NAME = "UnitShowcaseStand"
local SHOWCASE_DECK_SPAWN = Vector3.new(-1400, -4.5, -1372)
local SHOWCASE_DECK_LOOK = Vector3.new(-1400, -4.5, -1404)
local SHOWCASE_CAM_POS = Vector3.new(-1400, 6, -1348)
local SHOWCASE_CAM_LOOK = Vector3.new(-1400, -2, -1404)

local function attachToCharacter(character)
	if currentPhase == "Lobby" and not inShowcase then
		return
	end
	local current = Workspace.CurrentCamera
	if current == nil or character == nil then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	if humanoid ~= nil then
		current.CameraSubject = humanoid
	end
	current.CameraType = Enum.CameraType.Custom
end

function CameraController.isInShowcase(): boolean
	return inShowcase
end

function CameraController.setShowcaseView(enabled: boolean, mapId: string?): boolean
	if mapId ~= nil then
		currentMapId = mapId
	end
	inShowcase = enabled == true
	local player = Players.LocalPlayer
	local current = Workspace.CurrentCamera
	if inShowcase then
		local stand = Workspace:FindFirstChild(SHOWCASE_STAND_NAME)
		local deckSpawn = SHOWCASE_DECK_SPAWN
		local deckLook = SHOWCASE_DECK_LOOK
		local camPos = SHOWCASE_CAM_POS
		local camLook = SHOWCASE_CAM_LOOK
		if stand ~= nil and stand:IsA("Model") then
			local standPos = stand:GetBoundingBox().Position
			deckSpawn = standPos + Vector3.new(0, -4.5, 28)
			deckLook = standPos + Vector3.new(0, -4.5, -4)
			camPos = standPos + Vector3.new(0, 6, 52)
			camLook = standPos + Vector3.new(0, -2, -4)
		end

		if player ~= nil and player.Character ~= nil then
			pcall(function()
				player.Character:PivotTo(CFrame.lookAt(deckSpawn, deckLook))
			end)
			attachToCharacter(player.Character)
		elseif current ~= nil then
			current.CameraType = Enum.CameraType.Scriptable
			current.Focus = CFrame.new(camLook)
			current.CFrame = CFrame.lookAt(camPos, camLook)
		end
	else
		local targetMapId = currentMapId or MapsConfig.defaultMapId
		if currentPhase == "Lobby" then
			CameraController.applyMap(targetMapId)
		else
			CameraController.onDeployToMap(targetMapId)
		end
	end
	notifyShowcase()
	return inShowcase
end

function CameraController.teleportToPoint(pos: Vector3, lookAt: Vector3?)
	local wasShowcase = inShowcase
	inShowcase = false
	local targetLook = lookAt or (pos + Vector3.new(0, 0, -10))
	local player = Players.LocalPlayer
	local current = Workspace.CurrentCamera
	if player ~= nil and player.Character ~= nil then
		pcall(function()
			player.Character:PivotTo(CFrame.lookAt(pos, targetLook))
		end)
		if current ~= nil then
			local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid ~= nil then
				current.CameraSubject = humanoid
			end
			current.CameraType = Enum.CameraType.Custom
		end
	elseif current ~= nil then
		current.CameraType = Enum.CameraType.Scriptable
		current.Focus = CFrame.new(targetLook)
		current.CFrame = CFrame.lookAt(pos + Vector3.new(0, 12, 22), targetLook)
	end
	if wasShowcase then
		notifyShowcase()
	end
end

function CameraController.toggleShowcase(mapId: string?): boolean
	return CameraController.setShowcaseView(not inShowcase, mapId)
end

function CameraController.applyMap(mapId: string?)
	currentMapId = mapId or currentMapId or MapsConfig.defaultMapId
	local map = MapsConfig.Maps[currentMapId] or MapsConfig.Maps[MapsConfig.defaultMapId]
	local current = Workspace.CurrentCamera
	if current ~= nil and map ~= nil and map.camera ~= nil then
		local camPos = Vector3.new(map.camera.position.x, map.camera.position.y * 0.72, map.camera.position.z * 0.78)
		local look = Vector3.new(map.camera.lookAt.x, map.camera.lookAt.y, map.camera.lookAt.z)
		if currentPhase == "Lobby" and not inShowcase then
			current.CameraType = Enum.CameraType.Scriptable
			current.Focus = CFrame.new(look)
			current.CFrame = CFrame.lookAt(camPos, look)
		elseif not inShowcase then
			current.CameraType = Enum.CameraType.Custom
		end
	end
	return true
end

function CameraController.onDeployToMap(mapId: string?)
	currentMapId = mapId or currentMapId or MapsConfig.defaultMapId
	inShowcase = false
	currentPhase = "Building"
	local player = Players.LocalPlayer
	local map = MapsConfig.Maps[currentMapId] or MapsConfig.Maps[MapsConfig.defaultMapId]
	if player ~= nil and player.Character ~= nil and map ~= nil then
		local center = map.camera and map.camera.lookAt or { x = 0, y = 0, z = 0 }
		local spawnPos = Vector3.new(center.x, (center.y or 0) + 5, (center.z or 0) + 28)
		pcall(function()
			player.Character:PivotTo(CFrame.new(spawnPos, Vector3.new(center.x, spawnPos.Y, center.z)))
		end)
	end
	if player ~= nil and player.Character ~= nil then
		attachToCharacter(player.Character)
	end
end

function CameraController.start(snapshot)
	local player = Players.LocalPlayer
	if player == nil then
		return
	end
	currentPhase = (snapshot and snapshot.phase) or "Lobby"
	currentMapId = (snapshot and snapshot.mapId) or MapsConfig.defaultMapId
	inShowcase = false
	player.CameraMinZoomDistance = MIN_ZOOM_DISTANCE
	player.CameraMaxZoomDistance = MAX_ZOOM_DISTANCE

	if currentPhase == "Lobby" then
		CameraController.applyMap(currentMapId)
	elseif player.Character ~= nil then
		attachToCharacter(player.Character)
	end
	player.CharacterAdded:Connect(attachToCharacter)
end

return CameraController
