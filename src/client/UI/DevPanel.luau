--[[
	DevPanel.luau — Studio-only top Developer Toolbar for instant teleports
	(Unit Showcase, Map Center, Enemy Spawn, Defense Base), live map switching
	(Kircholm 1605, Kluszyn 1610, Chocim 1621), +1000 MP, Unlock All, and Wave skip.
	Active ONLY when RunService:IsStudio() == true.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Style = require(script.Parent.Style)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)

local DevPanel = {}

function DevPanel.start(onMapSwitched: ((string, string?, number?) -> ())?)
	if not RunService:IsStudio() then
		return
	end

	local devRemote = ReplicatedStorage:WaitForChild("DevRemote", 5)
	if devRemote == nil or not devRemote:IsA("RemoteEvent") then
		return
	end

	local player = Players.LocalPlayer
	local playerGui = player and player:WaitForChild("PlayerGui", 5)
	if playerGui == nil then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "DevPanelGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.Parent = playerGui

	local expanded = true

	-- Compact top-left toggle pill (zero overlap with TopBar, AlertBanner, or top-right buttons)
	local toggleBtn = Style.makeButton("DevToggle", "DEV [F8]")
	toggleBtn.Position = UDim2.new(0, 12, 0, 10)
	toggleBtn.Size = UDim2.new(0, 86, 0, 40)
	toggleBtn.BackgroundColor3 = Color3.fromRGB(115, 24, 30)
	toggleBtn.TextSize = 12
	toggleBtn.Parent = gui

	-- Collapsible horizontal developer ribbon right beneath the DEV pill
	local strip = Instance.new("Frame")
	strip.Name = "DevStrip"
	strip.Position = UDim2.new(0, 12, 0, 56)
	strip.Size = UDim2.new(0, 0, 0, 38)
	strip.AutomaticSize = Enum.AutomaticSize.X
	strip.BackgroundColor3 = Style.Colors.Panel
	strip.BackgroundTransparency = 0.06
	strip.BorderSizePixel = 0
	strip.Visible = expanded
	strip.Parent = gui
	Style.applyFrameTheme(strip, 8, 1.5, Style.Colors.BorderGold)

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 5)
	layout.Parent = strip

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = strip

	local order = 0
	local function addTag(text: string)
		order += 1
		local lbl = Style.makeLabel("Tag_" .. text, text, 11, Style.Fonts.Heading)
		lbl.Size = UDim2.new(0, 0, 0, 26)
		lbl.AutomaticSize = Enum.AutomaticSize.X
		lbl.TextColor3 = Style.Colors.Accent
		lbl.LayoutOrder = order
		lbl.Parent = strip
	end

	local function addDivider()
		order += 1
		local div = Instance.new("Frame")
		div.Name = "Div_" .. tostring(order)
		div.Size = UDim2.new(0, 1, 0, 22)
		div.BackgroundColor3 = Style.Colors.BorderGold
		div.BackgroundTransparency = 0.45
		div.BorderSizePixel = 0
		div.LayoutOrder = order
		div.Parent = strip
	end

	local function addBtn(name: string, label: string, bg: Color3?, onClick: () -> ())
		order += 1
		local btn = Style.makeButton(name, label)
		btn.Size = UDim2.new(0, 0, 0, 26)
		btn.AutomaticSize = Enum.AutomaticSize.X
		btn.TextSize = 11
		btn.LayoutOrder = order
		if bg ~= nil then
			btn.BackgroundColor3 = bg
		end
		local bPad = Instance.new("UIPadding")
		bPad.PaddingLeft = UDim.new(0, 8)
		bPad.PaddingRight = UDim.new(0, 8)
		bPad.Parent = btn
		btn.Parent = strip
		btn.Activated:Connect(onClick)
		return btn
	end

	addTag("TP:")
	addBtn("TpShowcase", "Units", Color3.fromRGB(130, 32, 38), function()
		CameraController.setShowcaseView(true)
		devRemote:FireServer({ action = "teleport", target = "showcase" })
	end)
	addBtn("TpCenter", "Center", nil, function()
		devRemote:FireServer({ action = "teleport", target = "mapCenter" })
	end)
	addBtn("TpSpawn", "Spawn", nil, function()
		devRemote:FireServer({ action = "teleport", target = "spawn" })
	end)
	addBtn("TpBase", "Base", nil, function()
		devRemote:FireServer({ action = "teleport", target = "base" })
	end)

	addDivider()
	addTag("MAP:")
	addBtn("MapKircholm", "Kircholm", nil, function()
		devRemote:FireServer({ action = "switchMap", mapId = "kircholm1605" })
	end)
	addBtn("MapKluszyn", "Kluszyn", nil, function()
		devRemote:FireServer({ action = "switchMap", mapId = "kluszyn1610" })
	end)
	addBtn("MapChocim", "Chocim", nil, function()
		devRemote:FireServer({ action = "switchMap", mapId = "chocim1621" })
	end)

	addDivider()
	addTag("DEV:")
	addBtn("DevMP", "+1000 MP", Style.Colors.ButtonSuccess, function()
		devRemote:FireServer({ action = "grantManpower", amount = 1000 })
	end)
	addBtn("DevUnlock", "Unlock All", Style.Colors.ButtonPrimary, function()
		devRemote:FireServer({ action = "unlockAll" })
	end)
	addBtn("DevWave", "Wave ->", Style.Colors.Crimson, function()
		devRemote:FireServer({ action = "nextWave" })
	end)

	devRemote.OnClientEvent:Connect(function(payload)
		if type(payload) ~= "table" then
			return
		end
		if payload.event == "teleported" and type(payload.pos) == "table" then
			local p = Vector3.new(payload.pos.x, payload.pos.y, payload.pos.z)
			local l = type(payload.lookAt) == "table" and Vector3.new(payload.lookAt.x, payload.lookAt.y, payload.lookAt.z) or nil
			if payload.target == "showcase" then
				CameraController.setShowcaseView(true)
			else
				CameraController.teleportToPoint(p, l)
			end
		elseif payload.event == "mapSwitched" then
			local p = type(payload.pos) == "table" and Vector3.new(payload.pos.x, payload.pos.y, payload.pos.z) or Vector3.new(0, 5, 24)
			local l = type(payload.lookAt) == "table" and Vector3.new(payload.lookAt.x, payload.lookAt.y, payload.lookAt.z) or Vector3.new(0, 5, 0)
			if onMapSwitched ~= nil and type(payload.mapId) == "string" then
				onMapSwitched(payload.mapId, payload.phase, payload.totalWaves)
			end
			CameraController.teleportToPoint(p, l)
		end
	end)

	local function toggleStrip()
		expanded = not expanded
		strip.Visible = expanded
		toggleBtn.Text = expanded and "DEV [F8]" or "DEV+ [F8]"
	end

	toggleBtn.Activated:Connect(toggleStrip)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F8 then
			toggleStrip()
		end
	end)
end

return DevPanel
