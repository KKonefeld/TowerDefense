--[[
	Style.luau — placeholder UI colors/typography constants (Phase 4 client).
	Single source of visual constants for HUD/Shop/UnitPanel and the
	placement ghost so the placeholder look stays consistent. Roblox
	datatypes are allowed here: this is client UI surface, not shared
	engine logic (shared/engine stays Roblox-namespace-free).
]]

local Style = {}

Style.Colors = {
	Background = Color3.fromRGB(22, 26, 38),
	Panel = Color3.fromRGB(34, 40, 58),
	PanelAccent = Color3.fromRGB(50, 58, 82),
	TextPrimary = Color3.fromRGB(235, 235, 240),
	TextMuted = Color3.fromRGB(158, 164, 180),
	Accent = Color3.fromRGB(222, 162, 54),
	AccentText = Color3.fromRGB(30, 22, 8),
	Valid = Color3.fromRGB(64, 204, 96),
	Invalid = Color3.fromRGB(222, 74, 74),
	Neutral = Color3.fromRGB(122, 200, 220),
	Overlay = Color3.fromRGB(0, 0, 0),
}

Style.Fonts = {
	Title = Enum.Font.GothamBlack,
	Heading = Enum.Font.GothamBold,
	Body = Enum.Font.Gotham,
}

Style.FontSizes = {
	Title = 28,
	Heading = 18,
	Body = 14,
	Small = 12,
}

-- Small factories shared by all UI modules (placeholder visuals only).
function Style.makeLabel(name: string, text: string, size: number?, font: Font?)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = font or Style.Fonts.Body
	label.TextSize = size or Style.FontSizes.Body
	label.TextColor3 = Style.Colors.TextPrimary
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	return label
end

function Style.makeButton(name: string, text: string)
	local button = Instance.new("TextButton")
	button.Name = name
	button.AutoButtonColor = true
	button.BackgroundColor3 = Style.Colors.PanelAccent
	button.BorderSizePixel = 0
	button.Text = text
	button.Font = Style.Fonts.Heading
	button.TextSize = Style.FontSizes.Body
	button.TextColor3 = Style.Colors.TextPrimary
	return button
end

return Style
