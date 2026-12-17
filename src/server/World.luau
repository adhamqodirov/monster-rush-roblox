--!strict
-- Builds the arena (meadow ground, props) and the warm late-afternoon lighting from code.
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local World = {}

local ARENA = 900 -- studs, square

local function part(
	parent: Instance,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function lighting()
	Lighting.ClockTime = 16.8
	Lighting.Brightness = 2.4
	Lighting.GeographicLatitude = 30
	Lighting.Ambient = Color3.fromRGB(95, 85, 105)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 110, 125)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 200, 140)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.ShadowSoftness = 0.3
	Lighting.FogColor = Color3.fromRGB(214, 182, 150)
	Lighting.FogStart = 220
	Lighting.FogEnd = 520
	for _, c in Lighting:GetChildren() do
		if c:IsA("PostEffect") or c:IsA("Atmosphere") or c:IsA("Sky") then
			c:Destroy()
		end
	end
	local atm = Instance.new("Atmosphere")
	atm.Density = 0.28
	atm.Offset = 0.2
	atm.Color = Color3.fromRGB(230, 190, 150)
	atm.Decay = Color3.fromRGB(150, 110, 100)
	atm.Glare = 0.25
	atm.Haze = 1.2
	atm.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 28
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.18
	cc.Contrast = 0.1
	cc.TintColor = Color3.fromRGB(255, 240, 225)
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.12
	rays.Spread = 0.6
	rays.Parent = Lighting
end

local function tree(parent: Instance, x: number, z: number, rng: Random)
	local h = rng:NextNumber(10, 18)
	local trunk = part(
		parent,
		"Trunk",
		Enum.PartType.Cylinder,
		Vector3.new(h * 0.6, 2.2, 2.2),
		CFrame.new(x, h * 0.3, z) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(104, 72, 48),
		Enum.Material.Wood
	)
	trunk.CanCollide = true
	local g = Color3.fromHSV(rng:NextNumber(0.24, 0.31), rng:NextNumber(0.45, 0.6), rng:NextNumber(0.5, 0.65))
	local r = h * rng:NextNumber(0.45, 0.6)
	local crown = part(
		parent,
		"Crown",
		Enum.PartType.Ball,
		Vector3.new(r * 2, r * 1.7, r * 2),
		CFrame.new(x, h * 0.75 + r * 0.6, z),
		g,
		Enum.Material.Grass
	)
	crown.CanCollide = false
	part(
		parent,
		"Crown2",
		Enum.PartType.Ball,
		Vector3.new(r * 1.4, r * 1.3, r * 1.4),
		CFrame.new(x + r * 0.5, h * 0.7 + r * 0.9, z + r * 0.3),
		g:Lerp(Color3.new(1, 1, 0.6), 0.12),
		Enum.Material.Grass
	).CanCollide =
		false
end

local function rock(parent: Instance, x: number, z: number, rng: Random)
	local s = rng:NextNumber(2, 6)
	local p = part(
		parent,
		"Rock",
		Enum.PartType.Ball,
		Vector3.new(s * 1.4, s, s * 1.2),
		CFrame.new(x, s * 0.3, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
		Color3.fromRGB(128, 124, 120),
		Enum.Material.Slate
	)
	p.CanCollide = true
end

local function flower(parent: Instance, x: number, z: number, rng: Random)
	local colors = {
		Color3.fromRGB(255, 225, 120),
		Color3.fromRGB(255, 160, 190),
		Color3.fromRGB(190, 170, 255),
		Color3.fromRGB(255, 255, 255),
	}
	local p = part(
		parent,
		"Flower",
		Enum.PartType.Ball,
		Vector3.new(0.9, 0.9, 0.9),
		CFrame.new(x, 0.5, z),
		colors[rng:NextInteger(1, #colors)],
		Enum.Material.SmoothPlastic
	)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
end

function World.build()
	local old = Workspace:FindFirstChild("Arena")
	if old then
		old:Destroy()
	end
	for _, c in Workspace:GetChildren() do
		if c:IsA("Part") and c.Name == "Baseplate" then
			c:Destroy()
		end
	end
	local arena = Instance.new("Folder")
	arena.Name = "Arena"
	arena.Parent = Workspace
	lighting()
	local ground = part(
		arena,
		"Ground",
		Enum.PartType.Block,
		Vector3.new(ARENA * 2, 4, ARENA * 2),
		CFrame.new(0, -2, 0),
		Color3.fromRGB(116, 158, 78),
		Enum.Material.Grass
	)
	ground.CanCollide = true
	local rng = Random.new(1234)
	-- lighter meadow patches
	for _ = 1, 40 do
		local s = rng:NextNumber(30, 90)
		local p = part(
			arena,
			"Patch",
			Enum.PartType.Cylinder,
			Vector3.new(0.2, s, s),
			CFrame.new(rng:NextNumber(-ARENA, ARENA), 0.05, rng:NextNumber(-ARENA, ARENA))
				* CFrame.Angles(0, 0, math.pi / 2),
			Color3.fromRGB(116, 158, 78):Lerp(Color3.fromRGB(170, 190, 90), rng:NextNumber(0.2, 0.6)),
			Enum.Material.Grass
		)
		p.CanCollide = false
		p.CanQuery = false
	end
	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = arena
	for _ = 1, 170 do
		local x, z = rng:NextNumber(-ARENA, ARENA), rng:NextNumber(-ARENA, ARENA)
		if math.abs(x) > 28 or math.abs(z) > 28 then
			tree(props, x, z, rng)
		end
	end
	for _ = 1, 60 do
		local x, z = rng:NextNumber(-ARENA, ARENA), rng:NextNumber(-ARENA, ARENA)
		if math.abs(x) > 14 or math.abs(z) > 14 then
			rock(props, x, z, rng)
		end
	end
	for _ = 1, 500 do
		flower(props, rng:NextNumber(-ARENA, ARENA), rng:NextNumber(-ARENA, ARENA), rng)
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HeroSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Parent = arena
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromOffset(360, 60)
	sign.StudsOffset = Vector3.new(0, 14, 0)
	sign.AlwaysOnTop = true
	sign.Adornee = spawn
	sign.Parent = spawn
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.GothamBlack
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(255, 214, 120)
	text.TextStrokeTransparency = 0.3
	text.Text = "MONSTER RUSH - LOBBY"
	text.Parent = sign
end

return World
