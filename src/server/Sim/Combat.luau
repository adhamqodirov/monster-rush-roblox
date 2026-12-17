--!strict
-- Server-side weapons and projectiles for every living hero. Scalar maths, pooled projectile tables.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared.Constants)
local Content = require(Shared.Content)
local Stats = require(Shared.Stats)
local Wire = require(Shared.Wire)

local C = Wire.Color
local FX = Wire.Fx
local PROJ = Wire.Proj

local Combat = {}
Combat.__index = Combat

local CAP = 200
local MAX_AXES = 5
local HERO_R = Constants.HERO_RADIUS
local sqrt, cos, sin = math.sqrt, math.cos, math.sin

function Combat.new(ctx: any)
	local self =
		setmetatable({ ctx = ctx, items = {}, cursor = 0, cand = {}, list = {}, listN = 0, weaponById = {} }, Combat)
	for _, w in Content.weapons do
		self.weaponById[w.id] = w
	end
	for i = 1, CAP do
		self.items[i] = {
			alive = false,
			kind = 1,
			hostile = false,
			homing = false,
			x = 0,
			y = 0,
			vx = 0,
			vy = 0,
			speed = 0,
			damage = 0,
			pierce = 0,
			target = 0,
			life = 0,
			owner = false,
			hits = {},
		}
	end
	return self
end

function Combat._acquire(self: any, kind: number): any
	for _ = 1, CAP do
		self.cursor = self.cursor % CAP + 1
		local it = self.items[self.cursor]
		if not it.alive then
			it.alive = true
			it.kind = kind
			table.clear(it.hits)
			return it
		end
	end
	return nil
end

function Combat.SpawnBolt(
	self: any,
	owner: any,
	x: number,
	y: number,
	dx: number,
	dy: number,
	speed: number,
	damage: number,
	pierce: number,
	target: number
)
	local it = self:_acquire(PROJ.Bolt)
	if not it then
		return
	end
	local len = sqrt(dx * dx + dy * dy)
	if len < 0.001 then
		dx, dy, len = 0, 1, 1
	end
	it.hostile, it.homing, it.owner = false, true, owner
	it.x, it.y, it.speed = x, y, speed
	it.vx, it.vy = dx / len * speed, dy / len * speed
	it.damage, it.pierce, it.target, it.life = damage, pierce, target, 2.6
end

function Combat.SpawnArrow(
	self: any,
	owner: any,
	x: number,
	y: number,
	dx: number,
	dy: number,
	speed: number,
	damage: number,
	pierce: number
)
	local it = self:_acquire(PROJ.Arrow)
	if not it then
		return
	end
	local len = sqrt(dx * dx + dy * dy)
	if len < 0.001 then
		dx, dy, len = 0, 1, 1
	end
	it.hostile, it.homing, it.owner = false, false, owner
	it.x, it.y, it.speed = x, y, speed
	it.vx, it.vy = dx / len * speed, dy / len * speed
	it.damage, it.pierce, it.target, it.life = damage, pierce, 0, 1.1
end

function Combat.SpawnHostile(
	self: any,
	x: number,
	y: number,
	vx: number,
	vy: number,
	damage: number,
	kind: number,
	life: number
)
	local it = self:_acquire(kind)
	if not it then
		return
	end
	it.hostile, it.homing, it.owner = true, false, false
	it.x, it.y, it.vx, it.vy = x, y, vx, vy
	it.speed = sqrt(vx * vx + vy * vy)
	it.damage, it.pierce, it.target, it.life = damage, 0, 0, life
end

function Combat._level(self: any, m: any, id: string): any?
	local lv = m.session.owned[id]
	if not lv or lv <= 0 then
		return nil
	end
	local def = self.weaponById[id]
	return def.levels[math.min(lv, #def.levels)]
end

local function rotate(x: number, y: number, ang: number): (number, number)
	local c, s = cos(ang), sin(ang)
	return x * c - y * s, x * s + y * c
end

function Combat.Update(self: any, dt: number)
	local ctx = self.ctx
	for _, m in ctx.members do
		if not m.ghost and not m.left then
			local cs = Stats.CooldownScale(m.session.stats)
			self:_bolt(m, dt, cs)
			self:_arrow(m, dt, cs)
			self:_axes(m, dt)
			self:_lightning(m, dt, cs)
			self:_aura(m, dt, cs)
		else
			m.axeCount, m.auraRadius = 0, 0
		end
	end
	self:_projectiles(dt)
end

function Combat._bolt(self: any, m: any, dt: number, cs: number)
	local w = self:_level(m, "magic_bolt")
	if not w then
		return
	end
	m.boltT -= dt
	if m.boltT > 0 then
		return
	end
	local E = self.ctx.enemies
	local ox, oy = m.x, m.y + 0.3
	local first = E:Nearest(ox, oy, 12)
	if first == 0 then
		m.boltT = 0.1
		return
	end
	local struck = m.struck
	local n = 1
	struck[1] = first
	for _ = 2, w.count do
		if n >= 8 then
			break
		end
		local nx = E:Nearest(ox, oy, 12, struck, n)
		if nx == 0 then
			break
		end
		n += 1
		struck[n] = nx
	end
	for i = 0, w.count - 1 do
		local target = struck[i % n + 1]
		local t = E.items[target]
		local dx, dy = t.x - ox, t.y - oy
		if i >= n then
			local ang = math.rad((i - n + 1) * 14 * (if i % 2 == 0 then 1 else -1))
			dx, dy = rotate(dx, dy, ang)
		end
		self:SpawnBolt(m, ox, oy, dx, dy, w.speed, w.damage, w.pierce, target)
	end
	m.boltT = w.cooldown * cs
end

function Combat._arrow(self: any, m: any, dt: number, cs: number)
	local w = self:_level(m, "piercing_arrow")
	if not w then
		return
	end
	m.arrowT -= dt
	if m.arrowT > 0 then
		return
	end
	local E = self.ctx.enemies
	local target = E:Nearest(m.x, m.y, 11)
	if target == 0 then
		m.arrowT = 0.1
		return
	end
	local t = E.items[target]
	local ax, ay = t.x - m.x, t.y - m.y
	for i = 0, w.count - 1 do
		local ang = math.rad((i - (w.count - 1) * 0.5) * 9)
		local dx, dy = rotate(ax, ay, ang)
		self:SpawnArrow(m, m.x, m.y, dx, dy, w.speed, w.damage, w.pierce)
	end
	m.arrowT = w.cooldown * cs
end

function Combat._axes(self: any, m: any, dt: number)
	local w = self:_level(m, "axes")
	m.axeCount = if w then math.min(w.count, MAX_AXES) else 0
	if not w then
		return
	end
	local ctx = self.ctx
	m.axeAngle = (m.axeAngle + w.speed * dt) % 360
	local E = ctx.enemies
	local cand = self.cand
	local time = ctx.time
	for i = 1, m.axeCount do
		local a = math.rad(m.axeAngle + (i - 1) * 360 / w.count)
		local px, py = m.x + cos(a) * w.area, m.y + sin(a) * w.area
		local n = E.hash:Query(px, py, 1.4, cand)
		for k = 1, n do
			local id = cand[k]
			local e = E.items[id]
			if e.alive and e.axeReady[m.slot] <= time then
				local reach = e.radius + 0.55
				local dx, dy = e.x - px, e.y - py
				if dx * dx + dy * dy <= reach * reach then
					e.axeReady[m.slot] = time + math.max(0.25, w.cooldown)
					local amount, crit = ctx:RollDamage(m, w.damage)
					E:Hit(id, amount, crit, m.x, m.y, 5, m)
				end
			end
		end
	end
end

function Combat._randomVisible(self: any, m: any): number
	local ctx = self.ctx
	local P = Content.party
	local picked, seen = 0, 0
	for i, e in ctx.enemies.items do
		if e.alive then
			local dx, dy = e.x - m.x, e.y - m.y
			if math.abs(dx) < P.spawnHalfWidth - 0.5 and dy < P.spawnUp - 0.5 and dy > -P.spawnDown + 0.5 then
				seen += 1
				if math.random(1, seen) == 1 then
					picked = i
				end
			end
		end
	end
	return picked
end

function Combat._zap(self: any, m: any, id: number, damage: number, fromX: number, fromY: number)
	local ctx = self.ctx
	local e = ctx.enemies.items[id]
	local amount, crit = ctx:RollDamage(m, damage)
	ctx.events:Fx(FX.Burst, e.x, e.y, 5, C.BoltBlue, 4, 0.3)
	ctx.enemies:Hit(id, amount, crit, fromX, fromY, 2, m)
end

function Combat._lightning(self: any, m: any, dt: number, cs: number)
	local w = self:_level(m, "lightning")
	if not w then
		return
	end
	m.lightningT -= dt
	if m.lightningT > 0 then
		return
	end
	local ctx = self.ctx
	local E = ctx.enemies
	local struck = m.struck
	for _ = 1, w.count do
		local target = self:_randomVisible(m)
		if target == 0 then
			break
		end
		local n = 1
		struck[1] = target
		local t = E.items[target]
		local ax, ay = t.x, t.y
		local damage = w.damage
		ctx.events:Fx(FX.Beam, ax, ay + 10, ax, ay, 4, C.BoltBlue)
		self:_zap(m, target, damage, ax, ay + 8)
		for _ = 1, w.chains do
			if n >= 8 then
				break
			end
			local nx = E:Nearest(ax, ay, w.area, struck, n)
			if nx == 0 then
				break
			end
			local ne = E.items[nx]
			ctx.events:Fx(FX.Beam, ax, ay, ne.x, ne.y, 2.4, C.BoltBlue)
			damage *= 0.85
			n += 1
			struck[n] = nx
			self:_zap(m, nx, damage, ax, ay)
			ax, ay = ne.x, ne.y
		end
	end
	m.lightningT = w.cooldown * cs
end

function Combat._aura(self: any, m: any, dt: number, cs: number)
	local w = self:_level(m, "aura")
	m.auraRadius = if w then w.area else 0
	if not w then
		return
	end
	m.auraT -= dt
	if m.auraT > 0 then
		return
	end
	m.auraT = w.cooldown * cs
	local ctx = self.ctx
	local E = ctx.enemies
	ctx.events:Fx(FX.Ring, m.x, m.y, w.area, 0.45, C.Gold)
	local cand = self.cand
	local n = E.hash:Query(m.x, m.y, w.area + 1, cand)
	for k = 1, n do
		local id = cand[k]
		local e = E.items[id]
		if e.alive then
			local reach = w.area + e.radius
			local dx, dy = e.x - m.x, e.y - m.y
			if dx * dx + dy * dy <= reach * reach then
				local amount, crit = ctx:RollDamage(m, w.damage)
				E:Hit(id, amount, crit, m.x, m.y, 2.5, m)
			end
		end
	end
end

function Combat._projectiles(self: any, dt: number)
	local ctx = self.ctx
	local E = ctx.enemies
	local items = E.items
	local cand = self.cand
	local limit = Content.party.maxUnits
	local n = 0
	local list = self.list
	for pi = 1, CAP do
		local p = self.items[pi]
		if not p.alive then
			continue
		end
		p.life -= dt
		if p.life <= 0 or math.abs(p.x) > limit or math.abs(p.y) > limit then
			p.alive = false
			continue
		end
		if not p.hostile then
			if p.homing and (p.target < 1 or not items[p.target].alive) then
				p.target = E:Nearest(p.x, p.y, 9)
			end
			if p.target >= 1 then
				local t = items[p.target]
				local wx, wy = t.x - p.x, t.y - p.y
				local wl = sqrt(wx * wx + wy * wy)
				if wl > 0.001 then
					local k = math.min(1, 9 * dt)
					p.vx += (wx / wl * p.speed - p.vx) * k
					p.vy += (wy / wl * p.speed - p.vy) * k
				end
			end
			p.x += p.vx * dt
			p.y += p.vy * dt
			local cnt = E.hash:Query(p.x, p.y, 0.8, cand)
			for k = 1, cnt do
				local id = cand[k]
				local e = items[id]
				if e.alive and not p.hits[id] then
					local reach = e.radius + 0.3
					local dx, dy = e.x - p.x, e.y - p.y
					if dx * dx + dy * dy <= reach * reach then
						local amount, crit = ctx:RollDamage(p.owner, p.damage)
						local sp = sqrt(p.vx * p.vx + p.vy * p.vy)
						local bx, by = p.x, p.y
						if sp > 0.001 then
							bx, by = p.x - p.vx / sp, p.y - p.vy / sp
						end
						p.hits[id] = true
						p.pierce -= 1
						if p.pierce < 0 then
							ctx.events:Fx(FX.Burst, p.x, p.y, 4, C.Spark, 3, 0.25)
							p.alive = false
						end
						E:Hit(id, amount, crit, bx, by, 4, p.owner)
						break
					end
				end
			end
		else
			p.x += p.vx * dt
			p.y += p.vy * dt
			local reach = HERO_R + 0.3
			for _, m in ctx.members do
				if not m.ghost and not m.left then
					local dx, dy = p.x - m.x, p.y - m.y
					if dx * dx + dy * dy < reach * reach then
						ctx:HurtMember(m, p.damage, p.x, p.y)
						p.alive = false
						break
					end
				end
			end
		end
		if p.alive then
			n += 1
			list[n] = pi
		end
	end
	self.listN = n
end

function Combat.ClearAll(self: any)
	for i = 1, CAP do
		self.items[i].alive = false
	end
	self.listN = 0
end

return Combat
