--[[
	Shop.luau — unit shop for Phase 4 client. Rendered entirely from shared
	UnitsConfig (unlockedByDefault units only): displayName, cost and a
	per-level attack summary. Clicking an entry selects it for placement
	(the selection is consumed by PlacementController); clicking the same
	entry again deselects. Selection resets whenever the phase leaves
	Building.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Engine = Shared:WaitForChild("engine")
local ConfigFolder = Engine:WaitForChild("config")

local UnitsConfig = require(ConfigFolder:WaitForChild("UnitsConfig"))

local RemoteClient = require(script.Parent.Parent.RemoteClient)
local Style = require(script.Parent.Style)

local Shop = {}

local selectedUnitId: string? = nil
local buttons: { [string]: TextButton } = {}
local selectionListener: ((string?) -> ())? = nil

local function unitSummaryText(unit)
	local lines = {
		unit.displayName,
		"Cost: " .. tostring(unit.cost),
	}
	local levels = {}
	for level in pairs(unit.upgrade.attacks) do
		table.insert(levels, level)
	end
	table.sort(levels)
	for _, level in ipairs(levels) do
		local attack = unit.upgrade.attacks[level]
		table.insert(lines, string.format(
			"L%d: %d dmg · rng %d · %.2g/s",
			level,
			attack.damage,
			attack.range,
			attack.fireRate
		))
	end
	return table.concat(lines, "\n")
end

local function updateHighlights()
	for unitId, button in pairs(buttons) do
		if unitId == selectedUnitId then
			button.BackgroundColor3 = Style.Colors.Accent
			button.TextColor3 = Style.Colors.AccentText
		else
			button.BackgroundColor3 = Style.Colors.PanelAccent
			button.TextColor3 = Style.Colors.TextPrimary
		end
	end
end

local function notifySelection()
	if selectionListener ~= nil then
		selectionListener(selectedUnitId)
	end
end

function Shop.onUnitSelected(listener: (string?) -> ())
	selectionListener = listener
end

function Shop.getSelectedUnitId(): string?
	return selectedUnitId
end

function Shop.clearSelection()
	if selectedUnitId == nil then
		return
	end
	selectedUnitId = nil
	updateHighlights()
	notifySelection()
end

local function selectUnit(unitId: string)
	if selectedUnitId == unitId then
		return
	end
	selectedUnitId = unitId
	updateHighlights()
	notifySelection()
end

function Shop.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Shop"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Name = "ShopPanel"
	panel.Position = UDim2.new(0, 16, 0, 68)
	panel.Size = UDim2.new(0, 240, 0, 440)
	panel.BackgroundColor3 = Style.Colors.Panel
	panel.BorderSizePixel = 0
	panel.Parent = gui

	local title = Style.makeLabel("Title", "Units", Style.FontSizes.Heading, Style.Fonts.Heading)
	title.Size = UDim2.new(1, -16, 0, 28)
	title.Position = UDim2.new(0, 8, 0, 6)
	title.Parent = panel

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Units"
	scroll.Position = UDim2.new(0, 8, 0, 40)
	scroll.Size = UDim2.new(1, -24, 1, -48)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 4
	scroll.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local units = UnitsConfig.Units
	local unlocked = {}
	for _, unit in pairs(units) do
		if unit.unlock ~= nil and unit.unlock.unlockedByDefault then
			table.insert(unlocked, unit)
		end
	end
	table.sort(unlocked, function(a, b)
		return a.cost < b.cost
	end)

	for index, unit in ipairs(unlocked) do
		local button = Style.makeButton("Unit_" .. unit.id, unitSummaryText(unit))
		button.Size = UDim2.new(1, -8, 0, 96)
		button.LayoutOrder = index
		button.Font = Style.Fonts.Body
		button.TextSize = Style.FontSizes.Small
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.TextWrapped = true
		button.Activated:Connect(function()
			if selectedUnitId == unit.id then
				Shop.clearSelection()
			else
				selectUnit(unit.id)
			end
		end)
		buttons[unit.id] = button
		button.Parent = scroll
	end

	-- Placement is only meaningful during Building; reset selection otherwise.
	RemoteClient.onPhaseChanged(function(payload)
		if payload.phase ~= "Building" then
			Shop.clearSelection()
		end
	end)

	updateHighlights()
end

return Shop
