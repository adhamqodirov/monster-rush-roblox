--!nonstrict
-- Renders the replicated run: pooled primitive models moved with BulkMoveTo, plus the client-side effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Content = require(Shared.Content)
local Wire = require(Shared.Wire)
local Net = require(script.Parent.Net)
local Util = require(script.Parent.Util)
local Sfx = require(script.Parent.Sfx)

local S = Util.S
local state = Net.state
local FX = Wire.Fx
local PK = Wire.Pickup

local PAL = {
	[1] = Color3.fromRGB(255, 80, 70),
	[2] = Color3.fromRGB(255, 230, 160),
	[3] = Color3.fromRGB(180, 255, 120),
	[4] = Color3.fromRGB(180, 80, 255),
	[5] = Color3.fromRGB(255, 240, 140),
	[6] = Color3.fromRGB(130, 200, 255),
	[7] = Color3.fromRGB(255, 230, 100),
	[8] = Color3.fromRGB(160, 215, 255),
	[9] = Color3.fromRGB(160, 230, 255),
	[10] = Color3.fromRGB(255, 215, 80),
	[11] = Color3.new(1, 1, 1),
	[12] = Color3.fromRGB(255, 100, 130),
	[13] = Color3.fromRGB(255, 70, 60),
	[14] = Color3.fromRGB(255, 240, 180),
	[15] = Color3.fromRGB(110, 255, 140),
}

local LOOK = {
	slime = { Enum.PartType.Ball, Color3.fromRGB(240, 120, 175), 1.5, 0, Enum.Material.SmoothPlastic },
	bat = { Enum.PartType.Ball, Color3.fromRGB(150, 90, 210), 1.5, 3.2, Enum.Material.SmoothPlastic },
	golem = { Enum.PartType.Block, Color3.fromRGB(200, 215, 235), 1.7, 0, Enum.Material.Slate },
	archer = { Enum.PartType.Cylinder, Color3.fromRGB(90, 200, 150), 1.7, 0, Enum.Material.SmoothPlastic },
	charger = { Enum.PartType.Block, Color3.fromRGB(215, 70, 60), 1.6, 0, Enum.Material.SmoothPlastic },
	boss_slime = { Enum.PartType.Ball, Color3.fromRGB(110, 220, 80), 1.9, 0, Enum.Material.SmoothPlastic },
	boss_necromancer = { Enum.PartType.Ball, Color3.fromRGB(160, 80, 220), 2.0, 3, Enum.Material.Neon },
}

local PROJ = {
	[1] = { color = Color3.fromRGB(110, 190, 255), shape = Enum.PartType.Ball, size = Vector3.new(1.6, 1.6, 1.6) },
	[2] = { color = Color3.fromRGB(255, 225, 150), shape = Enum.PartType.Block, size = Vector3.new(0.4, 0.4, 2.6) },
	[3] = { color = Color3.fromRGB(255, 120, 90), shape = Enum.PartType.Block, size = Vector3.new(0.4, 0.4, 2.2) },
	[4] = { color = Color3.fromRGB(210, 100, 255), shape = Enum.PartType.Ball, size = Vector3.new(1.7, 1.7, 1.7) },
}

local GEM_COLORS = { Color3.fromRGB(110, 190, 255), Color3.fromRGB(110, 255, 140), Color3.fromRGB(255, 115, 240) }
local HIDDEN = CFrame.new(0, -500, 0)
local HIT = Color3.fromRGB(255, 245, 230)
local MAX_AXES = 5
local SLOTS = 4
local HEIGHT_BOSS_MIN = 6

local View = {}
View.__index = View

local function stylePickup(p, part)
	if p.kind == PK.Gem then
		local tier = if p.value >= 8 then 3 elseif p.value >= 3 then 2 else 1
		part.Shape = Enum.PartType.Ball
		part.Color = GEM_COLORS[tier]
		local s = (0.9 + 0.45 * (tier - 1)) * (if p.value >= 100 then 2.2 else 1)
		part.Size = Vector3.new(s, s * 1.3, s)
	elseif p.kind == PK.Coin then
		part.Shape = Enum.PartType.Cylinder
		part.Color = Color3.fromRGB(255, 205, 70)
		local s = if p.value >= 10 then 2.4 else 1.2
		part.Size = Vector3.new(0.3, s, s)
	elseif p.kind == PK.Potion then
		part.Shape = Enum.PartType.Ball
		part.Color = Color3.fromRGB(255, 70, 90)
		part.Size = Vector3.new(1.8, 2.2, 1.8)
	else
		part.Shape = Enum.PartType.Block
		part.Color = Color3.fromRGB(80, 160, 255)
		part.Size = Vector3.new(1.8, 1.8, 1.8)
	end
end

function View.new(folder: Folder, fx, rig, hud)
	local self = setmetatable({
		folder = folder,
		fx = fx,
		rig = rig,
		hud = hud,
		enemyPool = {},
		projParts = {},
		pickupPool = {},
		parts = {},
		cfs = {},
		telegraphs = {},
		axes = {},
		auras = {},
		telegraphCursor = 0,
		sfx = Sfx.new(),
	}, View)
	for i = 1, 200 do
		local p = Util.part(Enum.PartType.Ball, Vector3.one, Color3.new(1, 1, 1), Enum.Material.Neon)
		p.CFrame = HIDDEN
		p.Parent = folder
		self.projParts[i] = p
	end
	for i = 1, SLOTS * MAX_AXES do
		local p =
			Util.part(Enum.PartType.Block, Vector3.new(0.6, 0.6, 3), Color3.fromRGB(255, 190, 80), Enum.Material.Neon)
		p.CFrame = HIDDEN
		p.Parent = folder
		self.axes[i] = p
	end
	for i = 1, SLOTS do
		local p =
			Util.part(Enum.PartType.Cylinder, Vector3.new(0.2, 4, 4), Color3.fromRGB(255, 225, 120), Enum.Material.Neon)
		p.Transparency = 0.85
		p.CFrame = HIDDEN
		p.Parent = folder
		self.auras[i] = p
	end
	for i = 1, 6 do
		local p =
			Util.part(Enum.PartType.Cylinder, Vector3.new(0.15, 4, 4), Color3.fromRGB(255, 50, 50), Enum.Material.Neon)
		p.Transparency = 0.55
		p.CFrame = HIDDEN
		p.Parent = folder
		self.telegraphs[i] = { part = p, alive = false, t = 0, dur = 1, pos = Vector3.zero, size = 4 }
	end
	return self
end

-- ===== pools =====

function View:_enemyPart(def)
	local pool = self.enemyPool[def]
	if not pool then
		pool = {}
		self.enemyPool[def] = pool
	end
	local d = Content.enemies[def]
	local look = LOOK[d.id]
	local p = table.remove(pool)
	if not p then
		p = Util.part(look[1], Vector3.one, look[2], look[5])
		p.CastShadow = true
		p.Parent = self.folder
	end
	local size = d.radius * 2 * S * look[3]
	if look[1] == Enum.PartType.Cylinder then
		p.Size = Vector3.new(size * 1.3, size, size)
	else
		p.Size = Vector3.new(size, size, size)
	end
	p.Color = look[2]
	return p
end

function View:_releaseEnemy(e)
	if e.part then
		e.part.CFrame = HIDDEN
		table.insert(self.enemyPool[e.partDef], e.part)
		e.part, e.partDef = nil, nil
	end
end

function View:RemoveEnemy(id)
	local e = state.enemies[id]
	if e then
		self:_releaseEnemy(e)
		state.enemies[id] = nil
	end
end

function View:_pickupPart()
	local p = table.remove(self.pickupPool)
	if not p then
		p = Util.part(Enum.PartType.Ball, Vector3.one, Color3.new(1, 1, 1), Enum.Material.Neon)
		p.Parent = self.folder
	end
	return p
end

function View:RemovePickup(id)
	local p = state.pickups[id]
	if p then
		if p.part then
			p.part.CFrame = HIDDEN
			table.insert(self.pickupPool, p.part)
		end
		state.pickups[id] = nil
	end
end

function View:Reset()
	for id in state.enemies do
		self:RemoveEnemy(id)
	end
	for id in state.pickups do
		self:RemovePickup(id)
	end
	for _, t in self.telegraphs do
		t.alive = false
		t.part.CFrame = HIDDEN
	end
	for _, p in self.projParts do
		p.CFrame = HIDDEN
	end
	for _, p in self.axes do
		p.CFrame = HIDDEN
	end
	for _, p in self.auras do
		p.CFrame = HIDDEN
	end
end

function View:Destroy()
	self:Reset()
	self.folder:Destroy()
end

-- ===== server events =====

function View:HandleBatch(b)
	local fx = self.fx
	local h = b.h
	if h then
		self.sfx:Play("hit")
		for i = 1, #h, 5 do
			local id, x, y, amount, crit = h[i], h[i + 1], h[i + 2], h[i + 3], h[i + 4]
			local e = state.enemies[id]
			if e then
				e.flash = 0.12
			end
			fx:DamageNumber(Vector2.new(x, y + 0.5), amount, crit == 1)
		end
	end
	local k = b.k
	if k then
		self.sfx:Play("kill")
		for i = 1, #k, 4 do
			local id, def, x, y = k[i], k[i + 1], k[i + 2], k[i + 3]
			local boss = def >= HEIGHT_BOSS_MIN
			local look = LOOK[Content.enemies[def].id]
			fx:Burst(
				Vector2.new(x, y),
				if boss then 40 else 9,
				look[2],
				if boss then 9 else 4.5,
				if boss then 0.9 else 0.45,
				if boss then 0.9 else 0.4
			)
			if boss then
				fx:Ring(Vector2.new(x, y), 7, 0.6, PAL[14])
			end
			self:RemoveEnemy(id)
		end
	end
	local f = b.f
	if f then
		for i = 1, #f, 7 do
			self:_fx(f[i], f[i + 1], f[i + 2], f[i + 3], f[i + 4], f[i + 5], f[i + 6])
		end
	end
	local p = b.p
	if p then
		for i = 1, #p, 5 do
			local id, kind, x, y, value = p[i], p[i + 1], p[i + 2], p[i + 3], p[i + 4]
			local it = state.pickups[id]
			if not it then
				it = { phase = math.random() * 6.28 }
				state.pickups[id] = it
			end
			it.kind, it.x, it.y, it.value, it.tx, it.ty = kind, x, y, value, nil, nil
			if not it.part then
				it.part = self:_pickupPart()
			end
			stylePickup(it, it.part)
		end
	end
	local g = b.g
	if g then
		for i = 1, #g, 2 do
			local it = state.pickups[g[i]]
			if it then
				local v = Vector2.new(it.x, it.y)
				if it.kind == PK.Gem then
					fx:Burst(v, 3, PAL[9], 2, 0.25, 0.4)
				elseif it.kind == PK.Coin then
					fx:Burst(v, 3, PAL[10], 2, 0.25, 0.4)
				end
				self:RemovePickup(g[i])
			end
		end
	end
end

function View:_fx(kind, a, b, c, d, e, f)
	local fx = self.fx
	if kind == FX.Ring then
		fx:Ring(Vector2.new(a, b), c, d, PAL[e])
	elseif kind == FX.Burst then
		fx:Burst(Vector2.new(a, b), c, PAL[d], e, f, f)
	elseif kind == FX.Beam then
		if e > 3 then
			fx:Beam(Util.toWorld(Vector2.new(c, d), 30), Util.toWorld(Vector2.new(c, d), 1), 0.7, PAL[f], 0.2)
		else
			fx:Beam(Util.toWorld(Vector2.new(a, b), 2), Util.toWorld(Vector2.new(c, d), 2), 0.4, PAL[f], 0.18)
		end
	elseif kind == FX.Trauma then
		fx:AddTrauma(a)
	elseif kind == FX.Telegraph then
		self.telegraphCursor = self.telegraphCursor % #self.telegraphs + 1
		local t = self.telegraphs[self.telegraphCursor]
		t.alive, t.t, t.dur = true, 0, d
		t.pos = Util.toWorld(Vector2.new(a, b), 0.25)
		t.size = c * 2 * S
	elseif kind == FX.Banner then
		self.hud:Banner(a, b)
		if a == 1 then
			self.sfx:Play("boss")
		end
	elseif kind == FX.Nudge then
		self.rig:Nudge(Vector2.new(a, b))
	elseif kind == FX.HeroHurt then
		fx:DamageNumber(Vector2.new(b, c + 0.4), d, false, true)
		fx:Burst(Vector2.new(b, c), 8, PAL[13], 4, 0.35, 0.5)
		if a == state.mySlot then
			fx:AddTrauma(0.35)
			self.sfx:Play("hurt")
		end
	elseif kind == FX.Heal then
		fx:Burst(Vector2.new(b, c), 12, PAL[12], 3, 0.6, 0.6)
		fx:DamageNumber(Vector2.new(b, c + 0.4), d, false)
	end
end

-- ===== per-frame drawing =====

function View:_playerPos(slot)
	local info = state.slots[slot]
	if not info then
		return nil
	end
	local player = Players:GetPlayerByUserId(info.userId)
	local char = player and player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		return Util.fromWorld(hrp.Position)
	end
	return nil
end

function View:GetBoss()
	for _, e in state.enemies do
		if e.def >= HEIGHT_BOSS_MIN and e.pos then
			return e
		end
	end
	return nil
end

function View:Render(dt, time)
	local parts, cfs = self.parts, self.cfs
	table.clear(parts)
	table.clear(cfs)
	local n = 0
	local now = os.clock()
	local rt = now - 0.1
	-- enemies
	for id, e in state.enemies do
		if Net.stale(e) then
			self:RemoveEnemy(id)
			continue
		end
		if e.part and e.partDef ~= e.def then
			self:_releaseEnemy(e)
		end
		if not e.part then
			e.part = self:_enemyPart(e.def)
			e.partDef = e.def
			e.flashOn = false
		end
		local span = e.bt - e.at
		local k = if span > 0.001 then math.clamp((rt - e.at) / span, 0, 1.3) else 1
		local x, y = e.ax + (e.bx - e.ax) * k, e.ay + (e.by - e.ay) * k
		e.pos = Vector2.new(x, y)
		local look = LOOK[Content.enemies[e.def].id]
		local p = e.part
		if e.flash > 0 then
			e.flash -= dt
		end
		local flashing = e.flash > 0
		local want = if e.tele then Color3.fromRGB(255, 160, 80) elseif flashing then HIT else look[2]
		if e.flashOn ~= (flashing or e.tele) then
			p.Color = want
			e.flashOn = flashing or e.tele
		end
		local half = p.Size.Y * 0.5
		local bob = if look[4] > 0
			then math.sin(time * 5 + e.phase) * 0.5
			else math.abs(math.sin(time * 6 + e.phase)) * 0.35
		local height = half + look[4] + e.lift * S * 0.5 + bob
		local yaw = math.atan2(-math.cos(e.face), math.sin(e.face))
		local cf = CFrame.new(Util.toWorld(e.pos, height)) * CFrame.Angles(0, yaw, 0)
		if p.Shape == Enum.PartType.Cylinder then
			cf = cf * CFrame.Angles(0, 0, math.pi / 2)
		end
		n += 1
		parts[n], cfs[n] = p, cf
	end
	-- projectiles (extrapolated from the last snapshot)
	local alive = (state.lastSeq - state.projSeq) % 65536 <= 1 and state.projSeq >= 0
	local pn = if alive then state.projN else 0
	local age = math.min(now - state.projT, 0.3)
	for i = 1, 200 do
		local part = self.projParts[i]
		n += 1
		parts[n] = part
		if i <= pn then
			local st = PROJ[state.pkind[i]]
			if part.Shape ~= st.shape then
				part.Shape = st.shape
			end
			part.Color, part.Size = st.color, st.size
			local dir = state.pdir[i]
			local vx, vy = math.cos(dir), math.sin(dir)
			local px = state.px[i] + vx * state.pspd[i] * age
			local py = state.py[i] + vy * state.pspd[i] * age
			local pos = Util.toWorld(Vector2.new(px, py), 2.6)
			if state.pkind[i] == 2 or state.pkind[i] == 3 then
				cfs[n] = CFrame.lookAt(pos, pos + Vector3.new(vx, 0, -vy))
			else
				cfs[n] = CFrame.new(pos)
			end
		else
			cfs[n] = HIDDEN
		end
	end
	-- pickups
	for _, it in state.pickups do
		if it.tx then
			local a = 1 - math.exp(-18 * dt)
			it.x += (it.tx - it.x) * a
			it.y += (it.ty - it.y) * a
		end
		local bob = math.sin(time * 3.5 + it.phase) * 0.25
		local cf = CFrame.new(Util.toWorld(Vector2.new(it.x, it.y), 1.1 + bob))
			* CFrame.Angles(0, time * 2.6 + it.phase, 0)
		if it.kind == PK.Coin then
			cf = cf * CFrame.Angles(0, 0, math.pi / 2)
		end
		n += 1
		parts[n], cfs[n] = it.part, cf
	end
	-- player weapons (axes / aura) and telegraphs
	for slot = 1, SLOTS do
		local pl = state.players[slot]
		local pos = if pl and not pl.ghost and not pl.left then self:_playerPos(slot) else nil
		local count = if pos then pl.axeCount else 0
		local area = ({ [2] = 1.7, [3] = 1.9, [4] = 2.05, [5] = 2.1 })[count] or 1.7
		for i = 1, MAX_AXES do
			local part = self.axes[(slot - 1) * MAX_AXES + i]
			n += 1
			parts[n] = part
			if i <= count then
				local a = math.rad(pl.axeAngle + (i - 1) * 360 / count)
				local ap = Vector2.new(pos.X + math.cos(a) * area, pos.Y + math.sin(a) * area)
				cfs[n] = CFrame.new(Util.toWorld(ap, 2.4))
					* CFrame.Angles(0, time * 9, 0)
					* CFrame.Angles(0, math.pi / 2, 0)
			else
				cfs[n] = HIDDEN
			end
		end
		local aura = self.auras[slot]
		n += 1
		parts[n] = aura
		if pos and pl.auraR > 0 then
			local d = pl.auraR * 2 * S
			aura.Size = Vector3.new(0.2, d, d)
			aura.Transparency = 0.85 + math.sin(time * 5) * 0.05
			cfs[n] = CFrame.new(Util.toWorld(pos, 0.25)) * CFrame.Angles(0, time * 0.5, math.pi / 2)
		else
			cfs[n] = HIDDEN
		end
	end
	for _, t in self.telegraphs do
		n += 1
		parts[n] = t.part
		if t.alive then
			t.t += dt
			if t.t >= t.dur then
				t.alive = false
				cfs[n] = HIDDEN
			else
				local k = t.t / t.dur
				t.part.Size = Vector3.new(0.15, t.size, t.size)
				t.part.Transparency = 0.7 - 0.35 * k
				cfs[n] = CFrame.new(t.pos) * CFrame.Angles(0, 0, math.pi / 2)
			end
		else
			cfs[n] = HIDDEN
		end
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

return View
