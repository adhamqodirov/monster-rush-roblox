--!nonstrict
-- Small UI toolkit built from code: dark panels with bronze-gold frames.
local Ui = {}

Ui.GOLD = Color3.fromRGB(214, 160, 70)
Ui.PANEL = Color3.fromRGB(26, 21, 34)
Ui.TEXT = Color3.fromRGB(246, 238, 220)

function Ui.panel(parent: Instance, size: UDim2, pos: UDim2?, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos or UDim2.new()
	f.AnchorPoint = anchor or Vector2.zero
	f.BackgroundColor3 = Ui.PANEL
	f.BackgroundTransparency = 0.05
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = Ui.GOLD
	s.Thickness = 2.5
	s.Parent = f
	f.Parent = parent
	return f
end

function Ui.label(parent: Instance, text: string, size: UDim2, pos: UDim2?, anchor: Vector2?, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos or UDim2.new()
	l.AnchorPoint = anchor or Vector2.zero
	l.Font = Enum.Font.GothamBold
	l.Text = text
	l.TextColor3 = color or Ui.TEXT
	l.TextScaled = true
	l.TextWrapped = true
	l.Parent = parent
	return l
end

function Ui.button(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	onClick: () -> ()
): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos or UDim2.new()
	b.AnchorPoint = anchor or Vector2.zero
	b.BackgroundColor3 = Color3.fromRGB(122, 78, 30)
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Font = Enum.Font.GothamBlack
	b.Text = text
	b.TextColor3 = Ui.TEXT
	b.TextScaled = true
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = b
	local s = Instance.new("UIStroke")
	s.Color = Ui.GOLD
	s.Thickness = 2.5
	s.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.2, 0), UDim.new(0.2, 0)
	pad.Parent = b
	b.Activated:Connect(onClick)
	b.Parent = parent
	return b
end

function Ui.bar(parent: Instance, size: UDim2, pos: UDim2?, anchor: Vector2?, color: Color3): (Frame, Frame)
	local back = Instance.new("Frame")
	back.Size = size
	back.Position = pos or UDim2.new()
	back.AnchorPoint = anchor or Vector2.zero
	back.BackgroundColor3 = Color3.fromRGB(14, 11, 18)
	back.BorderSizePixel = 0
	local s = Instance.new("UIStroke")
	s.Color = Ui.GOLD
	s.Thickness = 2
	s.Parent = back
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = back
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 6)
	fc.Parent = fill
	fill.Parent = back
	back.Parent = parent
	return back, fill
end

return Ui
