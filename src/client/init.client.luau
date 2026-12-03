--[[
	init.client.luau — client boot (LocalScript, StarterPlayerScripts/Client).
	Verifies contract remotes, fetches GetGameState snapshot, and boots all
	UI + CombatVFX + Audio + Placement + Selection controllers cleanly.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteClient = require(script.RemoteClient)
local HUD = require(script.UI.HUD)
local Shop = require(script.UI.Shop)
local UnitPanel = require(script.UI.UnitPanel)
local DevPanel = require(script.UI.DevPanel)
local PlacementController = require(script.Controllers.PlacementController)
local UnitSelectionController = require(script.Controllers.UnitSelectionController)
local CameraController = require(script.Controllers.CameraController)
local CombatVFXController = require(script.Controllers.CombatVFXController)
local AudioController = require(script.Controllers.AudioController)
local FlagWaveController = require(script.Controllers.FlagWaveController)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local missing: { string } = {}
for _, name in ipairs(RemoteClient.GetRemoteNames()) do
	if remotes:WaitForChild(name, 5) == nil then
		table.insert(missing, name)
	end
end
if #missing > 0 then
	warn("[TowerDefense] Client boot: remotes missing: " .. table.concat(missing, ", "))
end

local snapshot = RemoteClient.GetGameState()

CameraController.start(snapshot)
CombatVFXController.start()
AudioController.start()
FlagWaveController.start()
PlacementController.start(snapshot)
UnitSelectionController.start(snapshot)
HUD.start(snapshot)
Shop.start(snapshot)
UnitPanel.start()
DevPanel.start(function(mapId, newPhase, newTotalWaves)
	HUD.syncExternalMap(mapId, newPhase, newTotalWaves)
	PlacementController.syncExternalMap(mapId, newPhase)
end)

Shop.onUnitSelected(function(unitId)
	PlacementController.selectUnit(unitId)
	if unitId ~= nil then
		UnitSelectionController.clearSelection()
	end
end)

PlacementController.onCleared(function()
	Shop.clearSelection()
end)

UnitSelectionController.setOnSelection(function(unitData)
	if unitData ~= nil then
		Shop.clearSelection()
		PlacementController.clearSelection()
	end
	UnitPanel.setSelected(unitData)
end)
