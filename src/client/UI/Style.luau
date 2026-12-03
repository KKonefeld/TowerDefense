--[[
	Style.luau — Rzeczpospolita (Polish-Lithuanian Commonwealth) UI constants
	and factories for HUD/Shop/UnitPanel and the placement ghost.
	Palette: deep walnut-burgundy panels, royal crimson accents, burnished
	gold borders/highlights, and warm parchment ivory typography.
]]

local Style = {}

Style.Colors = {
	Background = Color3.fromRGB(24, 15, 17),
	Panel = Color3.fromRGB(38, 20, 25),
	PanelAccent = Color3.fromRGB(64, 30, 38),
	Crimson = Color3.fromRGB(152, 28, 40),
	BorderGold = Color3.fromRGB(196, 150, 62),
	TextPrimary = Color3.fromRGB(246, 238, 220),
	TextMuted = Color3.fromRGB(186, 168, 142),
	Accent = Color3.fromRGB(222, 172, 66),
	AccentText = Color3.fromRGB(28, 16, 10),
	Valid = Color3.fromRGB(72, 204, 104),
	Invalid = Color3.fromRGB(218, 68, 68),
	Neutral = Color3.fromRGB(122, 200, 220),
	Overlay = Color3.fromRGB(12, 6, 8),
}

Style.Fonts = {
	Title = Enum.Font.Merriweather,
	Heading = Enum.Font.Merriweather,
	Body = Enum.Font.GothamMedium,
}

Style.FontSizes = {
	Title = 30,
	Heading = 18,
	Body = 14,
	Small = 12,
}

function Style.applyFrameTheme(instance: GuiObject, radius: number?, strokeThickness: number?, strokeColor: Color3?)
	local corner = instance:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 8)
	corner.Parent = instance

	local stroke = instance:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.Thickness = strokeThickness or 1.5
	stroke.Color = strokeColor or Style.Colors.BorderGold
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = instance
end

function Style.makeLabel(name: string, text: string, size: number?, font: Enum.Font?)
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

function Style.makeButton(name: string, text: string, isPrimary: boolean?)
	local button = Instance.new("TextButton")
	button.Name = name
	button.AutoButtonColor = true
	button.BackgroundColor3 = if isPrimary then Style.Colors.Crimson else Style.Colors.PanelAccent
	button.BorderSizePixel = 0
	button.Text = text
	button.Font = Style.Fonts.Heading
	button.TextSize = Style.FontSizes.Body
	button.TextColor3 = Style.Colors.TextPrimary
	Style.applyFrameTheme(button, 6, 1.5, Style.Colors.BorderGold)
	return button
end

return Style
