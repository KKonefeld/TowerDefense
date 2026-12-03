--[[
	UnitPanel.luau — selected placed-unit panel.
	Shows portrait thumbnail, displayName, level, combat stats (DMG / RNG / Rate),
	TargetMode cycle button ([T] First / Last / Strong / Closest), Upgrade [E],
	and Sell [X]. All mutations go through RemoteClient.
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

local TARGET_LABELS = {
	first = "Target: First",
	last = "Target: Last",
	strong = "Target: Strongest",
	closest = "Target: Closest",
}
local TARGET_MODES = { "first", "last", "strong", "closest" }

local panel: Frame? = nil
local portraitImg: ImageLabel? = nil
local nameLabel = nil
local levelLabel = nil
local statsLabel = nil
local targetButton: TextButton? = nil
local upgradeButton: TextButton? = nil
local sellButton: TextButton? = nil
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
	local lvl = selected.level or 1
	local atk = unit.upgrade.attacks[lvl] or unit.upgrade.attacks[1]
	local mode = selected.targetMode or atk.targetMode or "first"

	panel.Visible = true
	if portraitImg ~= nil then
		portraitImg.Image = unit.thumbnail or ""
	end
	nameLabel.Text = unit.displayName
	levelLabel.Text = string.format("Level %d / %d", lvl, unit.upgrade.maxLevel)
	statsLabel.Text = string.format("DMG %d  ·  RNG %d  ·  %.2g/s", atk.damage, atk.range, atk.fireRate)

	if targetButton ~= nil then
		targetButton.Text = (TARGET_LABELS[mode] or ("Target: " .. tostring(mode))) .. " [T]"
	end

	if lvl >= unit.upgrade.maxLevel then
		upgradeButton.Text = "MAX LEVEL"
		upgradeButton.BackgroundColor3 = Style.Colors.Panel
		upgradeButton.Active = false
	else
		local cost = EconomyMath.upgradeCost(unit, lvl + 1)
		upgradeButton.Text = string.format("Upgrade (%d MP) [E]", cost)
		upgradeButton.BackgroundColor3 = Style.Colors.Crimson
		upgradeButton.Active = true
	end

	local refund = EconomyMath.sellRefund(unit, lvl)
	sellButton.Text = string.format("Sell (+%d MP) [X]", refund)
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
	gui.DisplayOrder = 7
	gui.Parent = playerGui

	panel = Instance.new("Frame")
	panel.Name = "UnitPanel"
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.new(1, -18, 0.48, 0)
	panel.Size = UDim2.new(0, 276, 0, 224)
	panel.BackgroundColor3 = Style.Colors.Panel
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = gui
	Style.applyFrameTheme(panel, 10, 2, Style.Colors.BorderGold)

	portraitImg = Instance.new("ImageLabel")
	portraitImg.Name = "Portrait"
	portraitImg.Size = UDim2.new(0, 58, 0, 58)
	portraitImg.Position = UDim2.new(0, 12, 0, 12)
	portraitImg.BackgroundColor3 = Style.Colors.Background
	portraitImg.BorderSizePixel = 0
	portraitImg.ScaleType = Enum.ScaleType.Crop
	portraitImg.Parent = panel
	Style.applyFrameTheme(portraitImg, 8, 1.5, Style.Colors.BorderGold)

	nameLabel = Style.makeLabel("Name", "", Style.FontSizes.Heading, Style.Fonts.Heading)
	nameLabel.Size = UDim2.new(1, -88, 0, 24)
	nameLabel.Position = UDim2.new(0, 80, 0, 12)
	nameLabel.TextColor3 = Style.Colors.Accent
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.Parent = panel

	levelLabel = Style.makeLabel("Level", "", 13)
	levelLabel.Size = UDim2.new(1, -88, 0, 18)
	levelLabel.Position = UDim2.new(0, 80, 0, 36)
	levelLabel.Parent = panel

	statsLabel = Style.makeLabel("Stats", "", 12)
	statsLabel.Size = UDim2.new(1, -88, 0, 18)
	statsLabel.Position = UDim2.new(0, 80, 0, 54)
	statsLabel.TextColor3 = Style.Colors.TextMuted
	statsLabel.Parent = panel

	targetButton = Style.makeButton("TargetButton", "Target: First [T]", false)
	targetButton.Size = UDim2.new(1, -24, 0, 32)
	targetButton.Position = UDim2.new(0, 12, 0, 84)
	targetButton.TextSize = 13
	targetButton.Activated:Connect(function()
		if selected == nil then
			return
		end
		local cur = selected.targetMode or "first"
		local nxt = TARGET_MODES[1]
		for i, m in ipairs(TARGET_MODES) do
			if m == cur then
				nxt = TARGET_MODES[i + 1] or TARGET_MODES[1]
				break
			end
		end
		RemoteClient.SetTargetMode(selected.id, nxt)
	end)
	targetButton.Parent = panel

	upgradeButton = Style.makeButton("UpgradeButton", "Upgrade [E]", true)
	upgradeButton.Size = UDim2.new(1, -24, 0, 38)
	upgradeButton.Position = UDim2.new(0, 12, 0, 124)
	upgradeButton.TextSize = 14
	upgradeButton.Activated:Connect(function()
		if selected ~= nil and upgradeButton.Active then
			RemoteClient.UpgradeUnit(selected.id)
		end
	end)
	upgradeButton.Parent = panel

	sellButton = Style.makeButton("SellButton", "Sell [X]", false)
	sellButton.Size = UDim2.new(1, -24, 0, 34)
	sellButton.Position = UDim2.new(0, 12, 0, 170)
	sellButton.TextSize = 13
	sellButton.Activated:Connect(function()
		if selected ~= nil then
			RemoteClient.SellUnit(selected.id)
		end
	end)
	sellButton.Parent = panel
end

return UnitPanel
