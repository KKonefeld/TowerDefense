--[[
	UnitPanel.luau — selected placed-unit panel for Phase 4 client.
	Shows displayName, level, next upgrade cost (EconomyMath.upgradeCost)
	and sell refund preview (EconomyMath.sellRefund). Upgrade/Sell buttons
	call RemoteClient; the server owns the actual economy mutations and
	re-broadcasts UnitUpgraded/UnitSold — this panel is display only.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Engine = Shared:WaitForChild("engine")
local ConfigFolder = Engine:WaitForChild("config")

local UnitsConfig = require(ConfigFolder:WaitForChild("UnitsConfig"))
local EconomyMath = require(Engine:WaitForChild("EconomyMath"))

local RemoteClient = require(script.Parent.Parent.RemoteClient)
local Style = require(script.Parent.Style)

local UnitPanel = {}

local panel: Frame? = nil
local nameLabel = nil
local levelLabel = nil
local upgradeLabel = nil
local sellLabel = nil
local upgradeButton = nil
local sellButton = nil
local selected = nil

local function refresh()
	if panel == nil then
		return
	end
	if selected == nil then
		panel.Visible = false
		return
	end
	local unit = UnitsConfig.Units[selected.unitId]
	if unit == nil then
		panel.Visible = false
		return
	end
	panel.Visible = true
	nameLabel.Text = unit.displayName
	levelLabel.Text = "Level: " .. tostring(selected.level) .. " / " .. tostring(unit.upgrade.maxLevel)

	if selected.level >= unit.upgrade.maxLevel then
		upgradeLabel.Text = "Upgrade: MAX"
		upgradeButton.Visible = false
	else
		upgradeLabel.Text = "Upgrade: " .. tostring(EconomyMath.upgradeCost(unit, selected.level + 1))
		upgradeButton.Visible = true
	end
	sellLabel.Text = "Sell refund: " .. tostring(EconomyMath.sellRefund(unit, selected.level))
end

function UnitPanel.setSelected(unitData)
	selected = unitData
	refresh()
end

function UnitPanel.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "UnitPanel"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	panel = Instance.new("Frame")
	panel.Name = "UnitPanel"
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.new(1, -16, 0.5, 0)
	panel.Size = UDim2.new(0, 260, 0, 170)
	panel.BackgroundColor3 = Style.Colors.Panel
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = gui

	nameLabel = Style.makeLabel("Name", "", Style.FontSizes.Heading, Style.Fonts.Heading)
	nameLabel.Size = UDim2.new(1, -32, 0, 26)
	nameLabel.Position = UDim2.new(0, 16, 0, 10)
	nameLabel.Parent = panel

	levelLabel = Style.makeLabel("Level", "")
	levelLabel.Size = UDim2.new(1, -32, 0, 20)
	levelLabel.Position = UDim2.new(0, 16, 0, 40)
	levelLabel.Parent = panel

	upgradeLabel = Style.makeLabel("Upgrade", "")
	upgradeLabel.Size = UDim2.new(1, -32, 0, 20)
	upgradeLabel.Position = UDim2.new(0, 16, 0, 64)
	upgradeLabel.Parent = panel

	sellLabel = Style.makeLabel("Sell", "")
	sellLabel.Size = UDim2.new(1, -32, 0, 20)
	sellLabel.Position = UDim2.new(0, 16, 0, 88)
	sellLabel.Parent = panel

	upgradeButton = Style.makeButton("UpgradeButton", "Upgrade")
	upgradeButton.Size = UDim2.new(0, 110, 0, 32)
	upgradeButton.Position = UDim2.new(0, 16, 0, 124)
	upgradeButton.Activated:Connect(function()
		if selected ~= nil then
			RemoteClient.UpgradeUnit(selected.id)
		end
	end)
	upgradeButton.Parent = panel

	sellButton = Style.makeButton("SellButton", "Sell")
	sellButton.Size = UDim2.new(0, 110, 0, 32)
	sellButton.Position = UDim2.new(1, -126, 0, 124)
	sellButton.Activated:Connect(function()
		if selected ~= nil then
			RemoteClient.SellUnit(selected.id)
		end
	end)
	sellButton.Parent = panel
end

return UnitPanel
