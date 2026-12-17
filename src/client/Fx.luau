--!nonstrict
-- Pooled visual effects: particles, expanding rings, floating damage numbers, screen-shake trauma.
local Util = require(script.Parent.Util)
local S = Util.S

local Fx = {}
Fx.__index = Fx

local MAX_PARTICLES = 120
local MAX_NUMBERS = 28
local MAX_RINGS = 10
local MAX_BEAMS = 14

function Fx.new(folder: Folder, rng: Random)
	local self = setmetatable({ rng = rng, trauma = 0, hitStop = 0 }, Fx)
	self.particles, self.free = {}, {}
	for i = 1, MAX_PARTICLES do
		local p = Util.part(Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5), Color3.new(1, 1, 1), Enum.Material.Neon)
		p.CFrame = CFrame.new(0, -500, 0)
		p.Parent = folder
		self.particles[i] =
			{ part = p, alive = false, pos = Vector3.zero, vel = Vector3.zero, life = 0, maxLife = 1, size = 0.5 }
		self.free[i] = i
	end
	self.freeN = MAX_PARTICLES
	self.rings = {}
	for i = 1, MAX_RINGS do
		local p = Util.part(Enum.PartType.Cylinder, Vector3.new(0.2, 1, 1), Color3.new(1, 1, 1), Enum.Material.Neon)
		p.Transparency = 1
		p.CFrame = CFrame.new(0, -500, 0)
		p.Parent = folder
		self.rings[i] = { part = p, alive = false, t = 0, dur = 1, radius = 1, pos = Vector3.zero }
	end
	self.beams = {}
	for i = 1, MAX_BEAMS do
		local p =
			Util.part(Enum.PartType.Block, Vector3.new(0.4, 0.4, 1), Color3.fromRGB(150, 205, 255), Enum.Material.Neon)
		p.CFrame = CFrame.new(0, -500, 0)
		p.Parent = folder
		self.beams[i] = { part = p, alive = false, t = 0, dur = 0.2 }
	end
	self.beamCursor = 0
	self.numbers = {}
	for i = 1, MAX_NUMBERS do
		local anchor = Util.part(Enum.PartType.Block, Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1))
		anchor.Transparency = 1
		anchor.CFrame = CFrame.new(0, -500, 0)
		anchor.Parent = folder
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(120, 40)
		gui.AlwaysOnTop = true
		gui.Enabled = false
		gui.Adornee = anchor
		gui.Parent = anchor
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextStrokeTransparency = 0.2
		label.Text = ""
		label.Parent = gui
		self.numbers[i] = { anchor = anchor, gui = gui, label = label, alive = false, t = 0, pos = Vector3.zero }
	end
	self.numCursor = 0
	self.ringCursor = 0
	return self
end

function Fx:AddTrauma(v: number)
	self.trauma = math.min(1, self.trauma + v)
end

function Fx:HitStop(seconds: number)
	self.hitStop = math.max(self.hitStop, seconds)
end

-- pos: world Vector3. speed in studs/s.
function Fx:BurstWorld(pos: Vector3, count: number, color: Color3, speed: number, life: number, size: number)
	local rng = self.rng
	for _ = 1, count do
		if self.freeN == 0 then
			return
		end
		local id = self.free[self.freeN]
		self.freeN -= 1
		local pt = self.particles[id]
		pt.alive = true
		pt.pos = pos
		local a, e = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.1, 1)
		pt.vel = Vector3.new(math.cos(a), e * 1.2, math.sin(a)) * (speed * rng:NextNumber(0.4, 1))
		pt.maxLife = life * rng:NextNumber(0.6, 1)
		pt.life = pt.maxLife
		pt.size = size
		pt.part.Color = color
	end
end

function Fx:Burst(simPos: Vector2, count: number, color: Color3, speed: number, life: number, size: number)
	self:BurstWorld(Util.toWorld(simPos, 1.5), count, color, speed * S * 0.5, life, size * S * 0.3)
end

function Fx:Ring(simPos: Vector2, radius: number, dur: number, color: Color3)
	self.ringCursor = self.ringCursor % MAX_RINGS + 1
	local r = self.rings[self.ringCursor]
	r.alive, r.t, r.dur, r.radius = true, 0, dur, radius * S
	r.pos = Util.toWorld(simPos, 0.3)
	r.part.Color = color
end

-- Lightning beam between two world points.
function Fx:Beam(a: Vector3, b: Vector3, width: number, color: Color3, dur: number)
	self.beamCursor = self.beamCursor % MAX_BEAMS + 1
	local bm = self.beams[self.beamCursor]
	bm.alive, bm.t, bm.dur = true, 0, dur
	local len = (b - a).Magnitude
	bm.part.Size = Vector3.new(width, width, math.max(0.1, len))
	bm.part.Color = color
	bm.cf = CFrame.lookAt((a + b) / 2, b)
	bm.part.Transparency = 0
	bm.part.CFrame = bm.cf
end

function Fx:DamageNumber(simPos: Vector2, amount: number, crit: boolean, onHero: boolean?)
	self.numCursor = self.numCursor % MAX_NUMBERS + 1
	local n = self.numbers[self.numCursor]
	n.alive, n.t = true, 0
	n.pos = Util.toWorld(simPos, 4)
	n.label.Text = tostring(math.max(1, math.floor(amount + 0.5)))
	n.label.TextColor3 = if onHero
		then Color3.fromRGB(255, 90, 80)
		elseif crit then Color3.fromRGB(255, 226, 70)
		else Color3.new(1, 1, 1)
	n.gui.Size = if crit then UDim2.fromOffset(150, 52) else UDim2.fromOffset(100, 34)
	n.label.TextTransparency = 0
	n.label.TextStrokeTransparency = 0.2
	n.gui.Enabled = true
	n.anchor.CFrame = CFrame.new(n.pos)
end

local parts, cfs = {}, {}

function Fx:Update(dt: number)
	self.trauma = math.max(0, self.trauma - dt * 1.4)
	local n = 0
	table.clear(parts)
	table.clear(cfs)
	for i, pt in self.particles do
		if pt.alive then
			pt.life -= dt
			if pt.life <= 0 then
				pt.alive = false
				self.freeN += 1
				self.free[self.freeN] = i
				n += 1
				parts[n], cfs[n] = pt.part, CFrame.new(0, -500, 0)
			else
				pt.vel = pt.vel + Vector3.new(0, -18 * dt, 0)
				pt.pos = pt.pos + pt.vel * dt
				local k = pt.life / pt.maxLife
				local s = pt.size * (0.3 + 0.7 * k)
				pt.part.Size = Vector3.new(s, s, s)
				n += 1
				parts[n], cfs[n] = pt.part, CFrame.new(pt.pos)
			end
		end
	end
	for _, r in self.rings do
		if r.alive then
			r.t += dt
			local k = r.t / r.dur
			if k >= 1 then
				r.alive = false
				r.part.Transparency = 1
				n += 1
				parts[n], cfs[n] = r.part, CFrame.new(0, -500, 0)
			else
				local d = r.radius * 2 * (0.2 + 0.8 * k)
				r.part.Size = Vector3.new(0.3, d, d)
				r.part.Transparency = 0.25 + 0.75 * k
				n += 1
				parts[n], cfs[n] = r.part, CFrame.new(r.pos) * CFrame.Angles(0, 0, math.pi / 2)
			end
		end
	end
	for _, bm in self.beams do
		if bm.alive then
			bm.t += dt
			if bm.t >= bm.dur then
				bm.alive = false
				n += 1
				parts[n], cfs[n] = bm.part, CFrame.new(0, -500, 0)
			else
				bm.part.Transparency = bm.t / bm.dur
			end
		end
	end
	if n > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, nb in self.numbers do
		if nb.alive then
			nb.t += dt
			local k = nb.t / 0.8
			if k >= 1 then
				nb.alive = false
				nb.gui.Enabled = false
			else
				nb.anchor.CFrame = CFrame.new(nb.pos + Vector3.new(0, k * 5, 0))
				nb.label.TextTransparency = math.max(0, k * 2 - 1)
				nb.label.TextStrokeTransparency = 0.2 + 0.8 * math.max(0, k * 2 - 1)
			end
		end
	end
end

return Fx
