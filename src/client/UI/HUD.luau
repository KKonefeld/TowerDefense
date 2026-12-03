--[[
	HUD.luau — Rzeczpospolita Crown HUD, War Council Lobby, Wave Alerts,
	Speed Vote, Audio Mute Toggle, and Victory/Defeat Summary.
	All gameplay values come strictly from server broadcasts & GetGameState.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Engine = Shared:WaitForChild("engine")
local ConfigFolder = Engine:WaitForChild("config")

local MapsConfig = require(ConfigFolder:WaitForChild("MapsConfig"))
local WavesConfig = require(ConfigFolder:WaitForChild("WavesConfig"))
local BalanceConfig = require(ConfigFolder:WaitForChild("BalanceConfig"))
local FactionsConfig = require(ConfigFolder:WaitForChild("FactionsConfig"))

local RemoteClient = require(script.Parent.Parent.RemoteClient)
local Style = require(script.Parent.Style)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local AudioController = require(script.Parent.Parent.Controllers.AudioController)

local HUD = {}
local externalSyncHandler: ((string, string?, number?) -> ())? = nil

local FEATURED_MAPS = {
	{ id = "kircholm1605", sub = "S-Curve Brook" },
	{ id = "kluszyn1610", sub = "Twin Village Lanes" },
	{ id = "chocim1621", sub = "Dniester Siege" },
}

local function displayNumber(value)
	if value == nil then
		return "—"
	end
	return tostring(value)
end

local function difficultyDisplayName(difficultyId, mapId)
	local mapWaves = WavesConfig.Maps[mapId or MapsConfig.defaultMapId] or WavesConfig.Maps[MapsConfig.defaultMapId]
	local difficulties = mapWaves ~= nil and mapWaves.difficulties or nil
	local difficulty = difficulties ~= nil and difficulties[difficultyId] or nil
	if difficulty ~= nil then
		return difficulty.displayName
	end
	return difficultyId or "Normal"
end

local function factionDisplayName(factionId)
	local faction = FactionsConfig.Factions[factionId]
	if faction ~= nil then
		return faction.displayName
	end
	return factionId or "Rzeczpospolita"
end

local function mapDisplayName(mapId)
	local map = MapsConfig.Maps[mapId]
	if map ~= nil then
		return map.displayName
	end
	return mapId or "Kircholm 1605"
end

function HUD.start(snapshot)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HUD"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = playerGui

	local phase = snapshot ~= nil and snapshot.phase or "Lobby"
	local manpower = snapshot ~= nil and snapshot.manpower or 0
	local lives = snapshot ~= nil and snapshot.lives or 20
	local waveNumber = snapshot ~= nil and snapshot.waveNumber or 0
	local totalWaves = snapshot ~= nil and snapshot.totalWaves or 10
	local isEndless = snapshot ~= nil and snapshot.isEndless == true or false
	local speed = snapshot ~= nil and snapshot.speed or BalanceConfig.speedMultiplierTiers[1]
	local selectedDifficulty = snapshot ~= nil and snapshot.difficulty or BalanceConfig.defaultDifficultyId
	local selectedFaction = snapshot ~= nil and snapshot.factionId or "plc"
	local selectedMode = snapshot ~= nil and snapshot.mode or "story"
	local selectedMapId = snapshot ~= nil and snapshot.mapId or MapsConfig.defaultMapId

	local myUserId = Players.LocalPlayer and tostring(Players.LocalPlayer.UserId) or nil
	local myUnits: { [string]: boolean } = {}
	local myUnitCount = 0
	for _, unit in ipairs(snapshot ~= nil and snapshot.units or {}) do
		if myUserId ~= nil and unit.ownerId == myUserId and unit.id ~= nil then
			myUnits[unit.id] = true
			myUnitCount += 1
		end
	end
	local speedVoteState = { target = nil, votes = 0, required = 1 }
	local waveVoteState = { kind = nil, votes = 0, required = 1 }

	-- Top Crown Ribbon
	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.AnchorPoint = Vector2.new(0.5, 0)
	topBar.Size = UDim2.new(0, 0, 0, 44)
	topBar.AutomaticSize = Enum.AutomaticSize.X
	topBar.Position = UDim2.new(0.5, -45, 0, 10)
	topBar.BackgroundColor3 = Style.Colors.Panel
	topBar.BorderSizePixel = 0
	topBar.Parent = gui
	Style.applyFrameTheme(topBar, 10, 2, Style.Colors.BorderGold)

	local topLayout = Instance.new("UIListLayout")
	topLayout.FillDirection = Enum.FillDirection.Horizontal
	topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	topLayout.Padding = UDim.new(0, 16)
	topLayout.Parent = topBar

	local topPadding = Instance.new("UIPadding")
	topPadding.PaddingLeft = UDim.new(0, 16)
	topPadding.PaddingRight = UDim.new(0, 16)
	topPadding.Parent = topBar

	local function makeTopLabel(name, initialText, color)
		local label = Style.makeLabel(name, initialText, Style.FontSizes.Body, Style.Fonts.Heading)
		label.Size = UDim2.new(0, 0, 0, 22)
		label.AutomaticSize = Enum.AutomaticSize.X
		if color ~= nil then
			label.TextColor3 = color
		end
		label.Parent = topBar
		return label
	end

	local mapLabel = makeTopLabel("Map", "Kircholm 1605", Style.Colors.Accent)
	local manpowerLabel = makeTopLabel("Manpower", "Manpower: —", Style.Colors.Accent)
	local livesLabel = makeTopLabel("Lives", "Lives: —")
	local waveLabel = makeTopLabel("Wave", "Wave: 0/10")
	local towersLabel = makeTopLabel("Towers", "Towers: 0/" .. tostring(BalanceConfig.maxUnitsPerPlayer))
	local phaseLabel = makeTopLabel("Phase", "Phase: Lobby", Style.Colors.TextMuted)
	local difficultyLabel = makeTopLabel("Difficulty", "Normal", Style.Colors.TextMuted)
	local factionLabel = makeTopLabel("Faction", "Rzeczpospolita", Style.Colors.TextMuted)
	factionLabel.Visible = false

	-- Speed toggle + Audio mute + Unit Gallery (top-right corner)
	local galleryButton = Style.makeButton("GalleryButton", "UNITS [G]")
	galleryButton.AnchorPoint = Vector2.new(1, 0)
	galleryButton.Position = UDim2.new(1, -188, 0, 12)
	galleryButton.Size = UDim2.new(0, 84, 0, 40)
	galleryButton.TextSize = 12
	galleryButton.Parent = gui

	local muteButton = Style.makeButton("MuteButton", "SFX: ON")
	muteButton.AnchorPoint = Vector2.new(1, 0)
	muteButton.Position = UDim2.new(1, -98, 0, 12)
	muteButton.Size = UDim2.new(0, 82, 0, 40)
	muteButton.TextSize = 12
	muteButton.Parent = gui
	muteButton.Activated:Connect(function()
		local nextMuted = not AudioController.isMuted()
		AudioController.setMuted(nextMuted)
		muteButton.Text = nextMuted and "SFX: OFF" or "SFX: ON"
	end)

	local speedButton = Style.makeButton("SpeedButton", "1x")
	speedButton.AnchorPoint = Vector2.new(1, 0)
	speedButton.Position = UDim2.new(1, -18, 0, 12)
	speedButton.Size = UDim2.new(0, 72, 0, 40)
	speedButton.Parent = gui

	-- Wave Announcement Banner
	local alertBanner = Instance.new("Frame")
	alertBanner.Name = "AlertBanner"
	alertBanner.AnchorPoint = Vector2.new(0.5, 0)
	alertBanner.Position = UDim2.new(0.5, 0, 0, 64)
	alertBanner.Size = UDim2.new(0, 380, 0, 36)
	alertBanner.BackgroundColor3 = Style.Colors.Crimson
	alertBanner.BackgroundTransparency = 0.12
	alertBanner.BorderSizePixel = 0
	alertBanner.Visible = false
	alertBanner.Parent = gui
	Style.applyFrameTheme(alertBanner, 8, 2, Style.Colors.BorderGold)

	local alertText = Style.makeLabel("AlertText", "", 15, Style.Fonts.Heading)
	alertText.Size = UDim2.new(1, -16, 1, 0)
	alertText.Position = UDim2.new(0, 8, 0, 0)
	alertText.TextXAlignment = Enum.TextXAlignment.Center
	alertText.TextColor3 = Style.Colors.TextPrimary
	alertText.Parent = alertBanner

	local alertSeq = 0
	local function showBanner(msg: string, isBoss: boolean?)
		alertSeq += 1
		local mySeq = alertSeq
		alertBanner.BackgroundColor3 = isBoss and Color3.fromRGB(168, 22, 26) or Style.Colors.Panel
		alertText.Text = msg
		alertText.TextColor3 = isBoss and Style.Colors.Accent or Style.Colors.TextPrimary
		alertBanner.Visible = true
		task.delay(3.2, function()
			if alertSeq == mySeq then
				alertBanner.Visible = false
			end
		end)
	end

	-- War Council Lobby Panel
	local lobbyPanel = Instance.new("Frame")
	lobbyPanel.Name = "LobbyPanel"
	lobbyPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	lobbyPanel.Position = UDim2.new(0.5, 0, 0.52, 0)
	lobbyPanel.Size = UDim2.new(0, 580, 0, 344)
	lobbyPanel.BackgroundColor3 = Style.Colors.Panel
	lobbyPanel.BorderSizePixel = 0
	lobbyPanel.Parent = gui
	Style.applyFrameTheme(lobbyPanel, 12, 2.5, Style.Colors.BorderGold)

	local lobbyTitle = Style.makeLabel("LobbyTitle", "WAR COUNCIL · RZECZPOSPOLITA COMMAND", 20, Style.Fonts.Title)
	lobbyTitle.Size = UDim2.new(1, -32, 0, 30)
	lobbyTitle.Position = UDim2.new(0, 16, 0, 12)
	lobbyTitle.TextColor3 = Style.Colors.Accent
	lobbyTitle.TextXAlignment = Enum.TextXAlignment.Center
	lobbyTitle.Parent = lobbyPanel

	local lobbySub = Style.makeLabel("LobbySub", "Choose battlefield, campaign difficulty, and mode to deploy.", 13)
	lobbySub.Size = UDim2.new(1, -32, 0, 18)
	lobbySub.Position = UDim2.new(0, 16, 0, 42)
	lobbySub.TextColor3 = Style.Colors.TextMuted
	lobbySub.TextXAlignment = Enum.TextXAlignment.Center
	lobbySub.Parent = lobbyPanel

	local mapHeader = Style.makeLabel("MapHeader", "CAMPAIGN BATTLEFIELD", 12, Style.Fonts.Heading)
	mapHeader.Size = UDim2.new(1, -32, 0, 16)
	mapHeader.Position = UDim2.new(0, 18, 0, 68)
	mapHeader.TextColor3 = Style.Colors.Accent
	mapHeader.Parent = lobbyPanel

	local mapRow = Instance.new("Frame")
	mapRow.Name = "MapRow"
	mapRow.Position = UDim2.new(0, 18, 0, 88)
	mapRow.Size = UDim2.new(1, -36, 0, 56)
	mapRow.BackgroundTransparency = 1
	mapRow.Parent = lobbyPanel
	local mapLayout = Instance.new("UIListLayout")
	mapLayout.FillDirection = Enum.FillDirection.Horizontal
	mapLayout.SortOrder = Enum.SortOrder.LayoutOrder
	mapLayout.Padding = UDim.new(0, 10)
	mapLayout.Parent = mapRow

	local diffHeader = Style.makeLabel("DiffHeader", "DIFFICULTY", 12, Style.Fonts.Heading)
	diffHeader.Size = UDim2.new(1, -32, 0, 16)
	diffHeader.Position = UDim2.new(0, 18, 0, 154)
	diffHeader.TextColor3 = Style.Colors.Accent
	diffHeader.Parent = lobbyPanel

	local difficultyRow = Instance.new("Frame")
	difficultyRow.Name = "DifficultyRow"
	difficultyRow.Position = UDim2.new(0, 18, 0, 174)
	difficultyRow.Size = UDim2.new(1, -36, 0, 36)
	difficultyRow.BackgroundTransparency = 1
	difficultyRow.Parent = lobbyPanel
	local difficultyLayout = Instance.new("UIListLayout")
	difficultyLayout.FillDirection = Enum.FillDirection.Horizontal
	difficultyLayout.SortOrder = Enum.SortOrder.LayoutOrder
	difficultyLayout.Padding = UDim.new(0, 10)
	difficultyLayout.Parent = difficultyRow

	local modeHeader = Style.makeLabel("ModeHeader", "BATTLE MODE", 12, Style.Fonts.Heading)
	modeHeader.Size = UDim2.new(1, -32, 0, 16)
	modeHeader.Position = UDim2.new(0, 18, 0, 220)
	modeHeader.TextColor3 = Style.Colors.Accent
	modeHeader.Parent = lobbyPanel

	local modeRow = Instance.new("Frame")
	modeRow.Name = "ModeRow"
	modeRow.Position = UDim2.new(0, 18, 0, 240)
	modeRow.Size = UDim2.new(1, -36, 0, 36)
	modeRow.BackgroundTransparency = 1
	modeRow.Parent = lobbyPanel
	local modeLayout = Instance.new("UIListLayout")
	modeLayout.FillDirection = Enum.FillDirection.Horizontal
	modeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	modeLayout.Padding = UDim.new(0, 10)
	modeLayout.Parent = modeRow

	local enterBuildingButton = Style.makeButton("EnterBuildingButton", "DEPLOY ARMY TO BATTLEFIELD", true)
	enterBuildingButton.Size = UDim2.new(1, -36, 0, 44)
	enterBuildingButton.Position = UDim2.new(0, 18, 1, -56)
	enterBuildingButton.TextSize = 16
	enterBuildingButton.Parent = lobbyPanel
	Style.applyFrameTheme(enterBuildingButton, 8, 2, Style.Colors.Accent)

	-- Start / Skip Wave (bottom-right corner)
	local startWaveButton = Style.makeButton("StartWaveButton", "Start Wave", true)
	startWaveButton.AnchorPoint = Vector2.new(1, 1)
	startWaveButton.Position = UDim2.new(1, -18, 1, -16)
	startWaveButton.Size = UDim2.new(0, 188, 0, 56)
	startWaveButton.TextSize = 17
	startWaveButton.Parent = gui
	Style.applyFrameTheme(startWaveButton, 10, 2, Style.Colors.BorderGold)

	-- Victory / Defeat Overlay
	local resultOverlay = Instance.new("Frame")
	resultOverlay.Name = "ResultOverlay"
	resultOverlay.Size = UDim2.new(1, 0, 1, 0)
	resultOverlay.BackgroundColor3 = Style.Colors.Overlay
	resultOverlay.BackgroundTransparency = 0.45
	resultOverlay.Visible = false
	resultOverlay.ZIndex = 10
	resultOverlay.Parent = gui

	local resultCard = Instance.new("Frame")
	resultCard.Name = "ResultCard"
	resultCard.AnchorPoint = Vector2.new(0.5, 0.5)
	resultCard.Position = UDim2.new(0.5, 0, 0.5, 0)
	resultCard.Size = UDim2.new(0, 420, 0, 210)
	resultCard.BackgroundColor3 = Style.Colors.Panel
	resultCard.ZIndex = 11
	resultCard.Parent = resultOverlay
	Style.applyFrameTheme(resultCard, 12, 2.5, Style.Colors.BorderGold)

	local resultTitle = Style.makeLabel("ResultTitle", "VICTORY!", Style.FontSizes.Title, Style.Fonts.Title)
	resultTitle.Size = UDim2.new(1, -24, 0, 46)
	resultTitle.Position = UDim2.new(0, 12, 0, 18)
	resultTitle.TextXAlignment = Enum.TextXAlignment.Center
	resultTitle.TextColor3 = Style.Colors.Accent
	resultTitle.ZIndex = 12
	resultTitle.Parent = resultCard

	local resultSummary = Style.makeLabel("ResultSummary", "", 15)
	resultSummary.Size = UDim2.new(1, -32, 0, 44)
	resultSummary.Position = UDim2.new(0, 16, 0, 74)
	resultSummary.TextXAlignment = Enum.TextXAlignment.Center
	resultSummary.TextWrapped = true
	resultSummary.ZIndex = 12
	resultSummary.Parent = resultCard

	local restartButton = Style.makeButton("RestartButton", "RETURN TO WAR COUNCIL", true)
	restartButton.AnchorPoint = Vector2.new(0.5, 1)
	restartButton.Position = UDim2.new(0.5, 0, 1, -20)
	restartButton.Size = UDim2.new(0, 260, 0, 44)
	restartButton.ZIndex = 12
	restartButton.Parent = resultCard

	local difficultyButtons = {}
	local modeButtons = {}
	local mapButtons = {}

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
		for modeId, button in pairs(modeButtons) do
			if modeId == selectedMode then
				button.BackgroundColor3 = Style.Colors.Accent
				button.TextColor3 = Style.Colors.AccentText
			else
				button.BackgroundColor3 = Style.Colors.PanelAccent
				button.TextColor3 = Style.Colors.TextPrimary
			end
		end
		for mapId, button in pairs(mapButtons) do
			if mapId == selectedMapId then
				button.BackgroundColor3 = Style.Colors.Accent
				button.TextColor3 = Style.Colors.AccentText
			else
				button.BackgroundColor3 = Style.Colors.PanelAccent
				button.TextColor3 = Style.Colors.TextPrimary
			end
		end
	end

	local function rebuildDifficultyButtons()
		for _, button in pairs(difficultyButtons) do
			button:Destroy()
		end
		difficultyButtons = {}
		local mapWaves = WavesConfig.Maps[selectedMapId] or WavesConfig.Maps[MapsConfig.defaultMapId]
		if mapWaves ~= nil then
			for index, difficultyId in ipairs({ "normal", "hard", "nightmare" }) do
				local difficulty = mapWaves.difficulties[difficultyId]
				if difficulty ~= nil then
					local multStr = difficulty.hpMult ~= 1 and string.format(" (%.1fx)", difficulty.hpMult) or ""
					local button = Style.makeButton("Difficulty_" .. difficultyId, difficulty.displayName .. multStr)
					button.LayoutOrder = index
					button.Size = UDim2.new(0, 174, 0, 36)
					button.Activated:Connect(function()
						selectedDifficulty = difficultyId
						updateSelectionHighlights()
						RemoteClient.SelectDifficulty(difficultyId)
					end)
					button.Parent = difficultyRow
					difficultyButtons[difficultyId] = button
				end
			end
		end
	end
	rebuildDifficultyButtons()

	for index, entry in ipairs({
		{ id = "story", label = "Story Campaign (10 Waves)" },
		{ id = "endless", label = "Endless Siege" },
	}) do
		local button = Style.makeButton("Mode_" .. entry.id, entry.label)
		button.LayoutOrder = index
		button.Size = UDim2.new(0, 266, 0, 36)
		button.Activated:Connect(function()
			selectedMode = entry.id
			updateSelectionHighlights()
			RemoteClient.SelectMode(entry.id)
		end)
		button.Parent = modeRow
		modeButtons[entry.id] = button
	end

	for index, entry in ipairs(FEATURED_MAPS) do
		local map = MapsConfig.Maps[entry.id]
		if map ~= nil then
			local button = Style.makeButton("Map_" .. entry.id, map.displayName .. "\n" .. entry.sub)
			button.LayoutOrder = index
			button.Size = UDim2.new(0, 174, 0, 54)
			button.TextSize = 13
			button.TextWrapped = true
			button.Activated:Connect(function()
				selectedMapId = entry.id
				if selectedDifficulty == nil then
					selectedDifficulty = BalanceConfig.defaultDifficultyId
				end
				rebuildDifficultyButtons()
				updateSelectionHighlights()
				RemoteClient.SelectMap(entry.id)
				CameraController.applyMap(entry.id)
			end)
			button.Parent = mapRow
			mapButtons[entry.id] = button
		end
	end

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
		if speedVoteState.target ~= nil and speedVoteState.votes > 0 then
			speedButton.Text = string.format("→ %dx (%d/%d)", speedVoteState.target, speedVoteState.votes, speedVoteState.required)
		else
			speedButton.Text = tostring(speed) .. "x"
		end
	end

	local function updateTowers()
		towersLabel.Text = "Towers: " .. tostring(myUnitCount) .. "/" .. tostring(BalanceConfig.maxUnitsPerPlayer)
	end

	local function updateWaveButton()
		if phase == "Building" then
			startWaveButton.Visible = true
			if waveVoteState.kind == "startWave" and waveVoteState.votes > 0 then
				startWaveButton.Text = string.format("Start Wave (%d/%d)", waveVoteState.votes, waveVoteState.required)
			else
				startWaveButton.Text = "Start Wave " .. tostring(waveNumber + 1)
			end
		elseif phase == "Intermission" or (phase == "Defending" and (isEndless or waveNumber < totalWaves)) then
			startWaveButton.Visible = true
			if waveVoteState.kind == "skipWave" and waveVoteState.votes > 0 then
				startWaveButton.Text = string.format("Next Wave (%d/%d)", waveVoteState.votes, waveVoteState.required)
			elseif phase == "Intermission" then
				startWaveButton.Text = "Call Wave " .. tostring(waveNumber + 1)
			else
				startWaveButton.Text = "Next Wave"
			end
		else
			startWaveButton.Visible = false
		end
	end

	local function updateLabels()
		difficultyLabel.Text = difficultyDisplayName(selectedDifficulty, selectedMapId)
		factionLabel.Text = factionDisplayName(selectedFaction)
		mapLabel.Text = mapDisplayName(selectedMapId)
	end

	local function updatePhaseUI()
		phaseLabel.Text = "Phase: " .. phase
		local showingGallery = CameraController.isInShowcase()
		lobbyPanel.Visible = (phase == "Lobby") and not showingGallery
		galleryButton.Text = showingGallery and "MAP [G]" or "UNITS [G]"
		updateWaveButton()
		if phase == "Victory" or phase == "Defeat" then
			resultTitle.Text = phase == "Victory" and "VICTORY FOR THE COMMONWEALTH!" or "LINE BREACHED — DEFEAT"
			resultTitle.TextColor3 = phase == "Victory" and Style.Colors.Accent or Style.Colors.Invalid
			resultSummary.Text = string.format(
				"Battlefield: %s  ·  Wave: %d  ·  Lives Remaining: %d",
				mapDisplayName(selectedMapId),
				waveNumber,
				lives or 0
			)
			resultOverlay.Visible = true
		else
			resultOverlay.Visible = false
		end
	end

	-- ---------- actions ----------

	local function toggleUnitGallery()
		CameraController.toggleShowcase(selectedMapId)
		updatePhaseUI()
	end

	galleryButton.Activated:Connect(toggleUnitGallery)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.G then
			toggleUnitGallery()
		end
	end)

	speedButton.Activated:Connect(function()
		local nxt = BalanceConfig.speedMultiplierTiers[1]
		for index, tier in ipairs(BalanceConfig.speedMultiplierTiers) do
			if tier == speed then
				nxt = BalanceConfig.speedMultiplierTiers[index + 1] or BalanceConfig.speedMultiplierTiers[1]
				break
			end
		end
		RemoteClient.ToggleSpeed(nxt)
	end)

	enterBuildingButton.Activated:Connect(function()
		RemoteClient.SelectFaction(selectedFaction or "plc")
		RemoteClient.SelectDifficulty(selectedDifficulty or BalanceConfig.defaultDifficultyId)
		RemoteClient.SelectMode(selectedMode or "story")
		RemoteClient.SelectMap(selectedMapId or MapsConfig.defaultMapId)
		task.defer(function()
			RemoteClient.EnterBuilding()
		end)
	end)

	startWaveButton.Activated:Connect(function()
		if phase == "Building" then
			RemoteClient.StartWave()
		elseif phase == "Intermission" or phase == "Defending" then
			RemoteClient.SkipWave()
		end
	end)

	restartButton.Activated:Connect(function()
		RemoteClient.RestartGame()
	end)

	-- ---------- server broadcasts ----------

	RemoteClient.onPhaseChanged(function(payload)
		local prevPhase = phase
		phase = payload.phase or phase
		if prevPhase == "Lobby" and phase == "Building" then
			local state = RemoteClient.GetGameState()
			if state ~= nil then
				selectedMapId = state.mapId or selectedMapId
				selectedDifficulty = state.difficulty or selectedDifficulty
				selectedMode = state.mode or selectedMode
				totalWaves = state.totalWaves or totalWaves
				updateWave()
				updateLabels()
			end
			CameraController.onDeployToMap(selectedMapId)
		elseif phase == "Lobby" then
			local state = RemoteClient.GetGameState()
			if state ~= nil then
				manpower = state.manpower or 0
				lives = state.lives or 20
				waveNumber = state.waveNumber or 0
				totalWaves = state.totalWaves or 10
				isEndless = false
				myUnits = {}
				myUnitCount = 0
				selectedDifficulty = state.difficulty or BalanceConfig.defaultDifficultyId
				selectedFaction = state.factionId or "plc"
				selectedMode = state.mode or "story"
				selectedMapId = state.mapId or MapsConfig.defaultMapId
			end
			rebuildDifficultyButtons()
			updateManpower()
			updateLives()
			updateWave()
			updateTowers()
			updateLabels()
			updateSelectionHighlights()
			CameraController.applyMap(selectedMapId)
		end
		updatePhaseUI()
	end)

	RemoteClient.onWaveChanged(function(payload)
		waveNumber = payload.waveNumber or waveNumber
		totalWaves = payload.totalWaves or totalWaves
		isEndless = payload.isEndless == true
		updateWave()
		updateWaveButton()
		if waveNumber >= 9 then
			showBanner("WARNING: ENEMY FIELD COMMANDER APPROACHING!", true)
		elseif waveNumber > 0 then
			showBanner(string.format("WAVE %d — STAND THE LINE!", waveNumber), false)
		end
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
		speedVoteState = { target = nil, votes = 0, required = 1 }
		updateSpeed()
	end)

	RemoteClient.onUnitPlaced(function(payload)
		if myUserId ~= nil and payload.ownerId == myUserId and payload.unitInstanceId ~= nil and not myUnits[payload.unitInstanceId] then
			myUnits[payload.unitInstanceId] = true
			myUnitCount += 1
			updateTowers()
		end
	end)

	RemoteClient.onUnitSold(function(payload)
		if payload.unitInstanceId ~= nil and myUnits[payload.unitInstanceId] then
			myUnits[payload.unitInstanceId] = nil
			myUnitCount = math.max(0, myUnitCount - 1)
			updateTowers()
		end
	end)

	RemoteClient.onVoteUpdated(function(payload)
		if payload.kind == "speed" then
			speedVoteState = {
				target = payload.target,
				votes = payload.votes or 0,
				required = payload.required or 1,
			}
			updateSpeed()
		elseif payload.kind == "startWave" or payload.kind == "skipWave" then
			waveVoteState = {
				kind = (payload.votes or 0) > 0 and payload.kind or nil,
				votes = payload.votes or 0,
				required = payload.required or 1,
			}
			updateWaveButton()
		end
	end)

	RemoteClient.onGameResult(function(payload)
		phase = payload.result or phase
		updatePhaseUI()
	end)

	CameraController.onShowcaseChanged(function()
		updatePhaseUI()
	end)

	externalSyncHandler = function(mapId: string, newPhase: string?, newTotalWaves: number?)
		selectedMapId = mapId
		if newPhase ~= nil then
			phase = newPhase
		end
		if newTotalWaves ~= nil then
			totalWaves = newTotalWaves
		end
		myUnits = {}
		myUnitCount = 0
		rebuildDifficultyButtons()
		updateTowers()
		updateWave()
		updateLabels()
		updateSelectionHighlights()
		updatePhaseUI()
	end

	-- Initial paint
	updateManpower()
	updateLives()
	updateWave()
	updateTowers()
	updateSpeed()
	updateLabels()
	updateSelectionHighlights()
	updatePhaseUI()
	if phase == "Lobby" then
		CameraController.applyMap(selectedMapId)
	end
end

function HUD.syncExternalMap(mapId: string, newPhase: string?, newTotalWaves: number?)
	if externalSyncHandler ~= nil then
		externalSyncHandler(mapId, newPhase, newTotalWaves)
	end
end

return HUD
