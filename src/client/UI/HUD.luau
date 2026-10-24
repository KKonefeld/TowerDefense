--[[
	HUD.luau — Phase 4 client HUD (ScreenGui).
	Every gameplay value shown here comes from server broadcasts or the
	read-only GetGameState snapshot: Manpower (EconomyChanged), lives
	(LivesChanged), wave (WaveChanged), phase (PhaseChanged), speed
	(SpeedChanged), faction/difficulty (GetGameState). The client never
	computes Manpower/lives/wave itself.
	Lobby controls (faction/difficulty/Enter Building), Start Wave, the
	speed toggle and the Victory/Defeat overlay with Restart are part of
	this surface for the v1 manual checklist.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Engine = Shared:WaitForChild("engine")
local ConfigFolder = Engine:WaitForChild("config")

local MapsConfig = require(ConfigFolder:WaitForChild("MapsConfig"))
local WavesConfig = require(ConfigFolder:WaitForChild("WavesConfig"))
local BalanceConfig = require(ConfigFolder:WaitForChild("BalanceConfig"))
local FactionsConfig = require(ConfigFolder:WaitForChild("FactionsConfig"))

local RemoteClient = require(script.Parent.Parent.RemoteClient)
local Style = require(script.Parent.Style)

local HUD = {}

local function displayNumber(value)
	if value == nil then
		return "—"
	end
	return tostring(value)
end

local function difficultyDisplayName(difficultyId)
	local mapWaves = WavesConfig.Maps[MapsConfig.defaultMapId]
	local difficulties = mapWaves ~= nil and mapWaves.difficulties or nil
	local difficulty = difficulties ~= nil and difficulties[difficultyId] or nil
	if difficulty ~= nil then
		return difficulty.displayName
	end
	return difficultyId or "—"
end

local function factionDisplayName(factionId)
	local faction = FactionsConfig.Factions[factionId]
	if faction ~= nil then
		return faction.displayName
	end
	return factionId or "—"
end

function HUD.start(snapshot)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HUD"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = playerGui

	-- State mirrors server broadcasts only.
	local phase = snapshot ~= nil and snapshot.phase or "Lobby"
	local manpower = snapshot ~= nil and snapshot.manpower or nil
	local lives = snapshot ~= nil and snapshot.lives or nil
	local waveNumber = snapshot ~= nil and snapshot.waveNumber or 0
	local totalWaves = snapshot ~= nil and snapshot.totalWaves or 0
	local isEndless = false
	local speed = snapshot ~= nil and snapshot.speed or BalanceConfig.speedMultiplierTiers[1]
	local selectedDifficulty = snapshot ~= nil and snapshot.difficulty or nil
	local selectedFaction = snapshot ~= nil and snapshot.factionId or nil

	-- Top bar.
	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.new(1, -24, 0, 44)
	topBar.Position = UDim2.new(0, 12, 0, 12)
	topBar.BackgroundColor3 = Style.Colors.Panel
	topBar.BorderSizePixel = 0
	topBar.Parent = gui

	local topLayout = Instance.new("UIListLayout")
	topLayout.FillDirection = Enum.FillDirection.Horizontal
	topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	topLayout.Padding = UDim.new(0, 24)
	topLayout.Parent = topBar

	local topPadding = Instance.new("UIPadding")
	topPadding.PaddingLeft = UDim.new(0, 16)
	topPadding.PaddingRight = UDim.new(0, 16)
	topPadding.Parent = topBar

	local function makeTopLabel(name, initialText)
		local label = Style.makeLabel(name, initialText)
		label.Size = UDim2.new(0, 0, 0, 20)
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Parent = topBar
		return label
	end

	local phaseLabel = makeTopLabel("Phase", "Phase: Lobby")
	local manpowerLabel = makeTopLabel("Manpower", "Manpower: —")
	local livesLabel = makeTopLabel("Lives", "Lives: —")
	local waveLabel = makeTopLabel("Wave", "Wave: 0/0")
	local difficultyLabel = makeTopLabel("Difficulty", "Difficulty: —")
	local factionLabel = makeTopLabel("Faction", "Faction: —")

	-- Speed toggle (sibling of the top bar so the list layout never moves it).
	local speedButton = Style.makeButton("SpeedButton", "1x")
	speedButton.AnchorPoint = Vector2.new(1, 0.5)
	speedButton.Position = UDim2.new(1, -36, 0, 34)
	speedButton.Size = UDim2.new(0, 80, 0, 28)
	speedButton.Parent = gui

	-- Lobby panel: faction + difficulty selection + Enter Building.
	local lobbyPanel = Instance.new("Frame")
	lobbyPanel.Name = "LobbyPanel"
	lobbyPanel.AnchorPoint = Vector2.new(0.5, 0)
	lobbyPanel.Position = UDim2.new(0.5, 0, 0.24, 0)
	lobbyPanel.Size = UDim2.new(0, 520, 0, 190)
	lobbyPanel.BackgroundColor3 = Style.Colors.Panel
	lobbyPanel.BorderSizePixel = 0
	lobbyPanel.Parent = gui

	local lobbyTitle = Style.makeLabel("LobbyTitle", "Lobby — choose faction and difficulty", Style.FontSizes.Heading, Style.Fonts.Heading)
	lobbyTitle.Size = UDim2.new(1, -32, 0, 30)
	lobbyTitle.Position = UDim2.new(0, 16, 0, 8)
	lobbyTitle.Parent = lobbyPanel

	local factionRow = Instance.new("Frame")
	factionRow.Name = "FactionRow"
	factionRow.Position = UDim2.new(0, 16, 0, 48)
	factionRow.Size = UDim2.new(1, -32, 0, 36)
	factionRow.BackgroundTransparency = 1
	factionRow.Parent = lobbyPanel

	local factionLayout = Instance.new("UIListLayout")
	factionLayout.FillDirection = Enum.FillDirection.Horizontal
	factionLayout.Padding = UDim.new(0, 8)
	factionLayout.Parent = factionRow

	local difficultyRow = Instance.new("Frame")
	difficultyRow.Name = "DifficultyRow"
	difficultyRow.Position = UDim2.new(0, 16, 0, 96)
	difficultyRow.Size = UDim2.new(1, -32, 0, 36)
	difficultyRow.BackgroundTransparency = 1
	difficultyRow.Parent = lobbyPanel

	local difficultyLayout = Instance.new("UIListLayout")
	difficultyLayout.FillDirection = Enum.FillDirection.Horizontal
	difficultyLayout.Padding = UDim.new(0, 8)
	difficultyLayout.Parent = difficultyRow

	local enterBuildingButton = Style.makeButton("EnterBuildingButton", "Enter Building")
	enterBuildingButton.Size = UDim2.new(1, -32, 0, 40)
	enterBuildingButton.Position = UDim2.new(0, 16, 0, 142)
	enterBuildingButton.Parent = lobbyPanel

	-- Start Wave (Building only).
	local startWaveButton = Style.makeButton("StartWaveButton", "Start Wave")
	startWaveButton.AnchorPoint = Vector2.new(0.5, 1)
	startWaveButton.Position = UDim2.new(0.5, 0, 1, -16)
	startWaveButton.Size = UDim2.new(0, 220, 0, 44)
	startWaveButton.Parent = gui

	-- Victory/Defeat overlay.
	local resultOverlay = Instance.new("Frame")
	resultOverlay.Name = "ResultOverlay"
	resultOverlay.Size = UDim2.new(1, 0, 1, 0)
	resultOverlay.BackgroundColor3 = Style.Colors.Overlay
	resultOverlay.BackgroundTransparency = 0.55
	resultOverlay.Visible = false
	resultOverlay.ZIndex = 10
	resultOverlay.Parent = gui

	local resultTitle = Style.makeLabel("ResultTitle", "Victory!", Style.FontSizes.Title, Style.Fonts.Title)
	resultTitle.AnchorPoint = Vector2.new(0.5, 0.5)
	resultTitle.Position = UDim2.new(0.5, 0, 0.38, 0)
	resultTitle.Size = UDim2.new(0, 400, 0, 56)
	resultTitle.TextXAlignment = Enum.TextXAlignment.Center
	resultTitle.ZIndex = 11
	resultTitle.Parent = resultOverlay

	local restartButton = Style.makeButton("RestartButton", "Restart")
	restartButton.AnchorPoint = Vector2.new(0.5, 0.5)
	restartButton.Position = UDim2.new(0.5, 0, 0.52, 0)
	restartButton.Size = UDim2.new(0, 220, 0, 48)
	restartButton.ZIndex = 11
	restartButton.Parent = resultOverlay

	local factionButtons = {}
	local difficultyButtons = {}

	-- Declared before the buttons below because their Activated closures
	-- call this function (Luau resolves locals lexically at declaration).
	local function updateSelectionHighlights()
		for difficultyId, button in pairs(difficultyButtons) do
			if difficultyId == selectedDifficulty then
				button.BackgroundColor3 = Style.Colors.Accent
				button.TextColor3 = Style.Colors.AccentText
			else
				button.BackgroundColor3 = Style.Colors.PanelAccent
				button.TextColor3 = Style.Colors.TextPrimary
			end
		end
		for factionId, button in pairs(factionButtons) do
			if factionId == selectedFaction then
				button.BackgroundColor3 = Style.Colors.Accent
				button.TextColor3 = Style.Colors.AccentText
			else
				button.BackgroundColor3 = Style.Colors.PanelAccent
				button.TextColor3 = Style.Colors.TextPrimary
			end
		end
	end

	-- Faction buttons: every playable faction in FactionsConfig.
	for factionId, faction in pairs(FactionsConfig.Factions) do
		if faction.playable then
			local button = Style.makeButton("Faction_" .. factionId, faction.displayName)
			button.Size = UDim2.new(0, 150, 0, 34)
			button.Activated:Connect(function()
				selectedFaction = factionId
				updateSelectionHighlights()
				RemoteClient.SelectFaction(factionId)
			end)
			button.Parent = factionRow
			factionButtons[factionId] = button
		end
	end

	-- Difficulty buttons: WavesConfig difficulties for the default map.
	local mapWaves = WavesConfig.Maps[MapsConfig.defaultMapId]
	if mapWaves ~= nil then
		for difficultyId, difficulty in pairs(mapWaves.difficulties) do
			local button = Style.makeButton("Difficulty_" .. difficultyId, difficulty.displayName)
			button.Size = UDim2.new(0, 120, 0, 34)
			button.Activated:Connect(function()
				selectedDifficulty = difficultyId
				updateSelectionHighlights()
				RemoteClient.SelectDifficulty(difficultyId)
			end)
			button.Parent = difficultyRow
			difficultyButtons[difficultyId] = button
		end
	end

	-- ---------- display updates (server data only) ----------

	local function updateManpower()
		manpowerLabel.Text = "Manpower: " .. displayNumber(manpower)
	end

	local function updateLives()
		livesLabel.Text = "Lives: " .. displayNumber(lives)
	end

	local function updateWave()
		if isEndless then
			waveLabel.Text = "Wave: " .. tostring(waveNumber) .. "/∞"
		else
			waveLabel.Text = "Wave: " .. tostring(waveNumber) .. "/" .. tostring(totalWaves)
		end
	end

	local function updateSpeed()
		speedButton.Text = tostring(speed) .. "x"
	end

	local function updateDifficultyFaction()
		difficultyLabel.Text = "Difficulty: " .. difficultyDisplayName(selectedDifficulty)
		factionLabel.Text = "Faction: " .. factionDisplayName(selectedFaction)
	end

	local function showResult(result)
		if result == "Victory" then
			resultTitle.Text = "Victory!"
		else
			resultTitle.Text = "Defeat"
		end
		resultOverlay.Visible = true
	end

	local function hideResult()
		resultOverlay.Visible = false
	end

	local function updatePhaseLabel()
		phaseLabel.Text = "Phase: " .. phase
		lobbyPanel.Visible = phase == "Lobby"
		startWaveButton.Visible = phase == "Building"
		if phase == "Victory" or phase == "Defeat" then
			showResult(phase)
		else
			hideResult()
		end
	end

	-- Difficulty/faction only arrive via GetGameState (no dedicated
	-- broadcast in the contract), so re-read them on every phase change.
	-- Restart zeroes both: nil snapshot values must clear the labels.
	local function refreshDifficultyFactionFromServer()
		local state = RemoteClient.GetGameState()
		selectedDifficulty = state ~= nil and state.difficulty or nil
		selectedFaction = state ~= nil and state.factionId or nil
		updateDifficultyFaction()
		updateSelectionHighlights()
	end

	-- ---------- actions ----------

	speedButton.Activated:Connect(function()
		local next = BalanceConfig.speedMultiplierTiers[1]
		for index, tier in ipairs(BalanceConfig.speedMultiplierTiers) do
			if tier == speed then
				next = BalanceConfig.speedMultiplierTiers[index + 1] or BalanceConfig.speedMultiplierTiers[1]
				break
			end
		end
		RemoteClient.ToggleSpeed(next)
	end)

	enterBuildingButton.Activated:Connect(function()
		RemoteClient.EnterBuilding()
	end)

	startWaveButton.Activated:Connect(function()
		RemoteClient.StartWave()
	end)

	restartButton.Activated:Connect(function()
		RemoteClient.RestartGame()
	end)

	-- ---------- server broadcasts ----------

	RemoteClient.onPhaseChanged(function(payload)
		phase = payload.phase or phase
		if phase == "Lobby" then
			-- Restart resync: rebuild every mirror label from the
			-- authoritative snapshot (manpower/lives/wave are zeroed;
			-- difficulty/faction cleared).
			local state = RemoteClient.GetGameState()
			if state ~= nil then
				manpower = state.manpower
				lives = state.lives
				waveNumber = state.waveNumber or 0
				totalWaves = state.totalWaves or 0
				isEndless = false
				updateManpower()
				updateLives()
				updateWave()
			end
			selectedDifficulty = state ~= nil and state.difficulty or nil
			selectedFaction = state ~= nil and state.factionId or nil
			updateDifficultyFaction()
			updateSelectionHighlights()
		end
		updatePhaseLabel()
		refreshDifficultyFactionFromServer()
	end)
	RemoteClient.onWaveChanged(function(payload)
		waveNumber = payload.waveNumber or waveNumber
		totalWaves = payload.totalWaves or totalWaves
		isEndless = payload.isEndless == true
		updateWave()
	end)
	RemoteClient.onEconomyChanged(function(payload)
		manpower = payload.manpower
		updateManpower()
	end)
	RemoteClient.onLivesChanged(function(payload)
		lives = payload.lives
		updateLives()
	end)
	RemoteClient.onSpeedChanged(function(payload)
		speed = payload.multiplier or speed
		updateSpeed()
	end)
	RemoteClient.onGameResult(function(payload)
		showResult(payload.result or phase)
	end)

	-- ---------- initial paint from boot snapshot ----------

	phaseLabel.Text = "Phase: " .. phase
	updateManpower()
	updateLives()
	updateWave()
	updateSpeed()
	updateDifficultyFaction()
	updateSelectionHighlights()
	updatePhaseLabel()
end

return HUD
