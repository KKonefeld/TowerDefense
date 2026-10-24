--[[
	init.client.luau — client boot (LocalScript, StarterPlayerScripts/Client).
	Phase 4 (Lane C): waits for the server-created ReplicatedStorage/Remotes
	tree, verifies every contract remote exists, then boots the remote
	client, UI modules and controllers and wires cross-module selection.
	All gameplay state reaches this file only through RemoteClient
	broadcasts / GetGameState — nothing here touches server-only APIs.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteClient = require(script.Parent.RemoteClient)
local HUD = require(script.Parent.UI.HUD)
local Shop = require(script.Parent.UI.Shop)
local UnitPanel = require(script.Parent.UI.UnitPanel)
local PlacementController = require(script.Parent.Controllers.PlacementController)
local UnitSelectionController = require(script.Parent.Controllers.UnitSelectionController)
local CameraController = require(script.Parent.Controllers.CameraController)

-- The server creates Remotes at boot; wait for the folder, then verify each
-- contract remote child exists before wiring the rest of the client.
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

-- Single boot snapshot; later values always come from server broadcasts.
local snapshot = RemoteClient.GetGameState()

CameraController.start()
PlacementController.start(snapshot)
UnitSelectionController.start(snapshot)
HUD.start(snapshot)
Shop.start()
UnitPanel.start()

-- Selection wiring: shop entry ↔ placed unit are mutually exclusive.
Shop.onUnitSelected(function(unitId)
	PlacementController.selectUnit(unitId)
	if unitId ~= nil then
		UnitSelectionController.clearSelection()
	end
end)

UnitSelectionController.setOnSelection(function(unitData)
	if unitData ~= nil then
		Shop.clearSelection()
		PlacementController.clearSelection()
	end
	UnitPanel.setSelected(unitData)
end)
