--[[
	Shop.luau — bottom Rzeczpospolita Unit Dock with painterly thumbnails,
	keyboard hotkeys [1..7], affordability dimming, and Summon Gate recruit button.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Engine = Shared:WaitForChild("engine")
local ConfigFolder = Engine:WaitForChild("config")

local UnitsConfig = require(ConfigFolder:WaitForChild("UnitsConfig"))
local BalanceConfig = require(ConfigFolder:WaitForChild("BalanceConfig"))

local RemoteClient = require(script.Parent.Parent.RemoteClient)
local Style = require(script.Parent.Parent.UI.Style)

local Shop = {}

local ACTIVE_PHASES = { Building = true, Defending = true, Intermission = true }

local selectedUnitId: string? = nil
local currentPhase = "Lobby"
local currentManpower = 0
local cards: { [string]: { button: TextButton, costLabel: TextLabel, stroke: UIStroke? } } = {}
local orderedIds: { string } = {}
local unlockedExtra: { [string]: boolean } = {}
local selectionListener: ((string?) -> ())? = nil
local panelRef: Frame? = nil
local summonBtnRef: TextButton? = nil
local dockRowRef: Frame? = nil
local lastPullRef: TextLabel? = nil

local function isUnlocked(unit)
	if unit.unlock ~= nil and unit.unlock.unlockedByDefault == true then
		return true
	end
	return unlockedExtra[unit.id] == true
end

local function updateHighlights()
	for unitId, card in pairs(cards) do
		local unit = UnitsConfig.Units[unitId]
		local affordable = unit ~= nil and currentManpower >= unit.cost
		if unitId == selectedUnitId then
			card.button.BackgroundColor3 = Style.Colors.PanelAccent
			if card.stroke ~= nil then
				card.stroke.Thickness = 3
				card.stroke.Color = Style.Colors.Accent
			end
		else
			card.button.BackgroundColor3 = Style.Colors.Background
			if card.stroke ~= nil then
				card.stroke.Thickness = 1.6
				card.stroke.Color = affordable and Style.Colors.BorderGold or Color3.fromRGB(92, 64, 58)
			end
		end
		card.costLabel.TextColor3 = affordable and Style.Colors.Accent or Style.Colors.Invalid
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
		Shop.clearSelection()
		return
	end
	selectedUnitId = unitId
	updateHighlights()
	notifySelection()
end

local function rebuildCards()
	if dockRowRef == nil or panelRef == nil then
		return
	end
	for _, child in ipairs(dockRowRef:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	cards = {}
	orderedIds = {}

	local unlocked = {}
	for _, unit in pairs(UnitsConfig.Units) do
		if isUnlocked(unit) then
			table.insert(unlocked, unit)
		end
	end
	table.sort(unlocked, function(a, b)
		if a.cost == b.cost then
			return a.id < b.id
		end
		return a.cost < b.cost
	end)

	local cardWidth = 104
	local cardGap = 8
	local summonExtra = 114
	local totalWidth = math.max(300, #unlocked * cardWidth + math.max(0, #unlocked - 1) * cardGap + summonExtra + 32)
	panelRef.Size = UDim2.new(0, totalWidth, 0, 126)

	for index, unit in ipairs(unlocked) do
		table.insert(orderedIds, unit.id)

		local card = Instance.new("TextButton")
		card.Name = "Unit_" .. unit.id
		card.LayoutOrder = index
		card.Size = UDim2.new(0, cardWidth, 1, 0)
		card.BackgroundColor3 = Style.Colors.Background
		card.BorderSizePixel = 0
		card.Text = ""
		card.AutoButtonColor = true
		card.Parent = dockRowRef
		Style.applyFrameTheme(card, 8, 1.6, Style.Colors.BorderGold)
		local stroke = card:FindFirstChildOfClass("UIStroke")

		-- Portrait Thumbnail (top area)
		local portrait = Instance.new("ImageLabel")
		portrait.Name = "Portrait"
		portrait.Size = UDim2.new(1, -10, 0, 62)
		portrait.Position = UDim2.new(0, 5, 0, 5)
		portrait.BackgroundColor3 = Style.Colors.Panel
		portrait.BorderSizePixel = 0
		portrait.ScaleType = Enum.ScaleType.Crop
		portrait.Image = unit.thumbnail or ""
		portrait.Parent = card
		local imgCorner = Instance.new("UICorner")
		imgCorner.CornerRadius = UDim.new(0, 6)
		imgCorner.Parent = portrait

		-- Hotkey badge [1]..[N]
		local keyBadge = Instance.new("TextLabel")
		keyBadge.Name = "Hotkey"
		keyBadge.Size = UDim2.new(0, 18, 0, 16)
		keyBadge.Position = UDim2.new(0, 3, 0, 3)
		keyBadge.BackgroundColor3 = Style.Colors.Overlay
		keyBadge.BackgroundTransparency = 0.25
		keyBadge.BorderSizePixel = 0
		keyBadge.Font = Style.Fonts.Body
		keyBadge.Text = tostring(index)
		keyBadge.TextSize = 11
		keyBadge.TextColor3 = Style.Colors.TextPrimary
		keyBadge.Parent = portrait
		local kCorner = Instance.new("UICorner")
		kCorner.CornerRadius = UDim.new(0, 4)
		kCorner.Parent = keyBadge

		-- Unit Name
		local nameLbl = Style.makeLabel("UnitName", unit.displayName, 11, Style.Fonts.Heading)
		nameLbl.Size = UDim2.new(1, -8, 0, 15)
		nameLbl.Position = UDim2.new(0, 4, 0, 69)
		nameLbl.TextXAlignment = Enum.TextXAlignment.Center
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.Parent = card

		-- Cost Tag
		local costLbl = Style.makeLabel("Cost", tostring(unit.cost) .. " MP", 12, Style.Fonts.Body)
		costLbl.Size = UDim2.new(1, -8, 0, 15)
		costLbl.Position = UDim2.new(0, 4, 0, 84)
		costLbl.TextXAlignment = Enum.TextXAlignment.Center
		costLbl.TextColor3 = Style.Colors.Accent
		costLbl.Parent = card

		card.Activated:Connect(function()
			selectUnit(unit.id)
		end)

		cards[unit.id] = {
			button = card,
			costLabel = costLbl,
			stroke = stroke,
		}
	end

	updateHighlights()
end

local function updateVisibility()
	if panelRef == nil then
		return
	end
	panelRef.Visible = ACTIVE_PHASES[currentPhase] == true
	if summonBtnRef ~= nil then
		summonBtnRef.Visible = (currentPhase == "Intermission")
	end
end

function Shop.start(snapshot)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Shop"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = playerGui

	local state = snapshot or RemoteClient.GetGameState()
	if state ~= nil then
		currentPhase = state.phase or currentPhase
		currentManpower = state.manpower or 0
		for _, unitId in ipairs(state.unlockedUnits or {}) do
			unlockedExtra[unitId] = true
		end
	end

	local panel = Instance.new("Frame")
	panel.Name = "ShopPanel"
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, -55, 1, -12)
	panel.Size = UDim2.new(0, 540, 0, 126)
	panel.BackgroundColor3 = Style.Colors.Panel
	panel.BorderSizePixel = 0
	panel.Parent = gui
	Style.applyFrameTheme(panel, 10, 2, Style.Colors.BorderGold)
	panelRef = panel

	local title = Style.makeLabel("Title", "CHORĄGIEW · DEPLOY TROOPS (1-7)", 11, Style.Fonts.Heading)
	title.Size = UDim2.new(1, -24, 0, 16)
	title.Position = UDim2.new(0, 12, 0, 3)
	title.TextColor3 = Style.Colors.Accent
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel

	lastPullRef = Style.makeLabel("LastPull", "", 11, Style.Fonts.Body)
	lastPullRef.Size = UDim2.new(0.5, -12, 0, 16)
	lastPullRef.Position = UDim2.new(0.5, 0, 0, 3)
	lastPullRef.TextColor3 = Style.Colors.Valid
	lastPullRef.TextXAlignment = Enum.TextXAlignment.Right
	lastPullRef.Parent = panel

	local row = Instance.new("Frame")
	row.Name = "Units"
	row.Position = UDim2.new(0, 10, 0, 21)
	row.Size = UDim2.new(1, -126, 1, -27)
	row.BackgroundTransparency = 1
	row.Parent = panel
	dockRowRef = row

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row

	local summonBtn = Style.makeButton("SummonGateButton", "RECRUIT\n" .. tostring(BalanceConfig.summonCost) .. " MP", true)
	summonBtn.AnchorPoint = Vector2.new(1, 0.5)
	summonBtn.Position = UDim2.new(1, -10, 0.5, 8)
	summonBtn.Size = UDim2.new(0, 102, 0, 96)
	summonBtn.TextSize = 13
	summonBtn.TextWrapped = true
	summonBtn.Parent = panel
	summonBtnRef = summonBtn
	summonBtn.Activated:Connect(function()
		RemoteClient.SummonUnit()
	end)

	rebuildCards()
	updateVisibility()

	-- Keyboard hotkeys [1..7] for fast troop selection
	local NUMBER_KEYS = {
		Enum.KeyCode.One,
		Enum.KeyCode.Two,
		Enum.KeyCode.Three,
		Enum.KeyCode.Four,
		Enum.KeyCode.Five,
		Enum.KeyCode.Six,
		Enum.KeyCode.Seven,
	}
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or ACTIVE_PHASES[currentPhase] == nil then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		for idx, code in ipairs(NUMBER_KEYS) do
			if input.KeyCode == code and orderedIds[idx] ~= nil then
				selectUnit(orderedIds[idx])
				return
			end
		end
	end)

	RemoteClient.onEconomyChanged(function(payload)
		currentManpower = payload.manpower or currentManpower
		updateHighlights()
	end)

	RemoteClient.onUnitUnlocked(function(payload)
		if payload.unitId ~= nil then
			unlockedExtra[payload.unitId] = true
			rebuildCards()
		end
	end)

	RemoteClient.onSummonResult(function(payload)
		if lastPullRef == nil then
			return
		end
		local unit = UnitsConfig.Units[payload.unitId]
		local name = unit ~= nil and unit.displayName or tostring(payload.unitId)
		if payload.isDuplicate then
			lastPullRef.Text = "Duplicate: " .. name .. " (+" .. tostring(payload.refund) .. " MP)"
			lastPullRef.TextColor3 = Style.Colors.TextMuted
		else
			lastPullRef.Text = "Recruited: " .. name .. "!"
			lastPullRef.TextColor3 = Style.Colors.Valid
		end
	end)

	RemoteClient.onPhaseChanged(function(payload)
		currentPhase = payload.phase or currentPhase
		if currentPhase == "Lobby" then
			local fresh = RemoteClient.GetGameState()
			if fresh ~= nil then
				currentManpower = fresh.manpower or 0
				unlockedExtra = {}
				for _, unitId in ipairs(fresh.unlockedUnits or {}) do
					unlockedExtra[unitId] = true
				end
				rebuildCards()
			end
		end
		if ACTIVE_PHASES[currentPhase] == nil then
			Shop.clearSelection()
		end
		updateVisibility()
	end)
end

return Shop
