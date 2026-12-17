--!strict
-- Server-side enemy simulation: struct-of-tables pool, scalar maths only (no Vector2) in the hot loops.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared.Constants)
local Content = require(Shared.Content)
local Party = require(Shared.Party)
local Wire = require(Shared.Wire)
local Spatial = require(script.Parent.Spatial)

local C = Wire.Color
local FX = Wire.Fx
local PK = Wire.Pickup

local Enemies = {}
Enemies.__index = Enemies

local CAP = 200
local HERO_R = Constants.HERO_RADIUS
local SLIME, BAT = 1, 2
local sqrt, sin, cos, random = math.sqrt, math.sin, math.cos, math.random

function Enemies.new(ctx: any)
	local self = setmetatable({
		ctx = ctx,
		items = {},
		free = {},
		freeN = CAP,
		alive = 0,
		hash = Spatial.new(1.6),
		nb = {},
		frame = 0,
		list = {}, -- alive ids, rebuilt each snapshot
		listN = 0,
	}, Enemies)
	for i = 1, CAP do
		self.items[i] = {
			alive = false,
			def = 1,
			behavior = "Walker",
			x = 0,
			y = 0,
			kx = 0,
			ky = 0,
			fx = 0,
			fy = -1,
			hp = 1,
			maxHp = 1,
			radius = 0.3,
			speed = 1,
			damage = 1,
			timer = 0,
			timer2 = 0,
			state = 0,
			phase = 0,
			dirx = 0,
			diry = -1,
			isBoss = false,
			bossNumber = 0,
			split = false,
			lift = 0,
			telegraph = false,
			jx0 = 0,
			jy0 = 0,
			jx1 = 0,
			jy1 = 0,
			axeReady = { 0, 0, 0, 0 },
		}
		self.free[i] = CAP + 1 - i
	end
	return self
end

function Enemies.Spawn(self: any, def: number, x: number, y: number, hpMult: number, damageMult: number): number
	if self.freeN == 0 then
		return 0
	end
	local d = Content.enemies[def]
	local id = self.free[self.freeN]
	self.freeN -= 1
	local e = self.items[id]
	e.alive, e.def, e.behavior = true, def, d.behavior
	e.x, e.y, e.kx, e.ky, e.fx, e.fy = x, y, 0, 0, 0, -1
	e.maxHp = d.hp * hpMult
	e.hp = e.maxHp
	e.radius, e.speed, e.damage = d.radius, d.speed, d.damage * damageMult
	e.timer = if d.behavior == "Archer" then 1 + random() else 3 + random() * 2
	e.timer2 = 2
	e.state = 0
	e.phase = random() * 6.28
	e.isBoss = d.isBoss
	e.bossNumber = if d.behavior == "BossSlime" then 1 elseif d.behavior == "BossNecromancer" then 2 else 0
	e.split, e.lift, e.telegraph = false, 0, false
	for i = 1, 4 do
		e.axeReady[i] = 0
	end
	self.alive += 1
	return id
end

function Enemies.Release(self: any, id: number)
	local e = self.items[id]
	if not e.alive then
		return
	end
	e.alive = false
	self.freeN += 1
	self.free[self.freeN] = id
	self.alive -= 1
end

function Enemies.SpawnBoss(self: any, bossNumber: number)
	local ctx = self.ctx
	local anchor = ctx:RandomAliveMember()
	if not anchor then
		return
	end
	local x, y = ctx:EdgePoint(anchor.x, anchor.y, random() * math.pi * 2, 1)
	local w = ctx.waves:Evaluate(ctx.time)
	local hp = (1 + 0.25 * (bossNumber - 1)) * Party.BossHpMult(Content.party, ctx.playerCount)
	self:Spawn(Content.bossEnemyIndex[bossNumber], x, y, hp, w.damageMult)
	ctx.events:Fx(FX.Ring, x, y, 3.5, 1.2, C.Red)
	ctx.events:Fx(FX.Nudge, x, y)
end

function Enemies.SpawnAround(self: any, def: number, cx: number, cy: number, count: number, radius: number)
	local ctx = self.ctx
	local w = ctx.waves:Evaluate(ctx.time)
	local hp = w.hpMult * 0.8 * Party.HpMult(Content.party, ctx.playerCount)
	for i = 1, count do
		local a = (i - 1 + random() * 0.5) / count * math.pi * 2
		self:Spawn(def, cx + cos(a) * radius, cy + sin(a) * radius, hp, w.damageMult)
	end
end

function Enemies._spawnWave(self: any, dt: number)
	local ctx = self.ctx
	local count = ctx.waves:SpawnCount(ctx.time, dt * Party.SpawnMult(Content.party, ctx.playerCount), self.alive)
	if count == 0 then
		return
	end
	local w = ctx.waves:Evaluate(ctx.time)
	local hp = w.hpMult * Party.HpMult(Content.party, ctx.playerCount)
	for _ = 1, count do
		local anchor = ctx:RandomAliveMember()
		if not anchor then
			return
		end
		local def = ctx.waves:PickEnemy(ctx.time, ctx.rng)
		local x, y = ctx:EdgePoint(anchor.x, anchor.y, random() * math.pi * 2, 1.5 + random() * 2)
		if self:Spawn(def, x, y, hp, w.damageMult) == 0 then
			break
		end
	end
end

function Enemies.Update(self: any, dt: number, spawning: boolean)
	local ctx = self.ctx
	self.frame += 1
	local time = ctx.time
	if spawning then
		self:_spawnWave(dt)
	end
	local hash = self.hash
	hash:Clear()
	local items = self.items
	for i = 1, CAP do
		local e = items[i]
		if e.alive then
			hash:Insert(i, e.x, e.y)
		end
	end
	local nb = self.nb
	local frame = self.frame
	for i = 1, CAP do
		local e = items[i]
		if not e.alive then
			continue
		end
		local m, d2 = ctx:NearestMember(e.x, e.y)
		if not m then
			continue
		end
		local dist = sqrt(d2)
		local dirx, diry = 0, -1
		if dist > 0.001 then
			dirx, diry = (m.x - e.x) / dist, (m.y - e.y) / dist
		end
		if dist > 34 and not e.isBoss then
			e.x, e.y = ctx:EdgePoint(m.x, m.y, random() * math.pi * 2, 1.5)
			continue
		end
		local mx, my = 0, 0
		local harmless = false
		local b = e.behavior
		e.lift = 0
		e.telegraph = false
		if b == "Walker" or b == "Tank" then
			if dist > e.radius + HERO_R * 0.6 then
				mx, my = dirx * e.speed, diry * e.speed
			end
		elseif b == "ZigZag" then
			local k = sin(time * 5 + e.phase) * 0.9
			local vx, vy = dirx - diry * k, diry + dirx * k
			local len = sqrt(vx * vx + vy * vy)
			if len > 0.0001 then
				mx, my = vx / len * e.speed, vy / len * e.speed
			end
		elseif b == "Archer" then
			if dist > 6.5 then
				mx, my = dirx * e.speed, diry * e.speed
			elseif dist < 4.2 then
				mx, my = -dirx * e.speed * 0.8, -diry * e.speed * 0.8
			end
			e.timer -= dt
			if e.timer <= 0 and dist < 11 then
				e.timer = 2.2
				ctx.projectiles:SpawnHostile(e.x, e.y, dirx * 6.5, diry * 6.5, e.damage, Wire.Proj.EnemyArrow, 3)
			end
		elseif b == "Charger" then
			local st = e.state
			if st == 0 then
				if dist > e.radius + 0.2 then
					mx, my = dirx * e.speed, diry * e.speed
				end
				e.timer -= dt
				if e.timer <= 0 and dist < 8 then
					e.state, e.timer, e.dirx, e.diry = 1, 0.7, dirx, diry
				end
			elseif st == 1 then
				e.telegraph = true
				e.timer -= dt
				if e.timer <= 0 then
					e.state, e.timer = 2, 0.55
				end
			elseif st == 2 then
				mx, my = e.dirx * e.speed * 5.2, e.diry * e.speed * 5.2
				e.timer -= dt
				if e.timer <= 0 then
					e.state, e.timer = 3, 0.9
				end
			else
				e.timer -= dt
				if e.timer <= 0 then
					e.state, e.timer = 0, 2.5 + random() * 1.5
				end
			end
		elseif b == "BossSlime" then
			mx, my, harmless = self:_bossSlime(e, dt, dirx, diry, dist, m)
		elseif b == "BossNecromancer" then
			mx, my = self:_necromancer(e, dt, dirx, diry, dist)
		end
		if (i + frame) % 2 == 0 and not e.isBoss then
			local n = hash:Query(e.x, e.y, e.radius * 1.4, nb)
			local px, py = 0, 0
			for k = 1, n do
				local j = nb[k]
				if j ~= i then
					local o = items[j]
					local dx, dy = e.x - o.x, e.y - o.y
					local dd = dx * dx + dy * dy
					local min = (e.radius + o.radius) * 0.9
					if dd < min * min and dd > 0.0001 then
						local d = sqrt(dd)
						px += dx / d * (min - d)
						py += dy / d * (min - d)
					end
				end
			end
			local k = math.min(1, 24 * dt)
			e.x += px * k
			e.y += py * k
		end
		e.x += (mx + e.kx) * dt
		e.y += (my + e.ky) * dt
		local decay = math.max(0, 1 - 9 * dt)
		e.kx *= decay
		e.ky *= decay
		if not harmless and dist < e.radius + HERO_R then
			ctx:HurtMember(m, e.damage, e.x, e.y)
		end
		local lx, ly = dirx, diry
		if not (b == "Archer" or e.isBoss) then
			local sp = sqrt(mx * mx + my * my)
			if sp > 0.1 then
				lx, ly = mx / sp, my / sp
			end
		end
		local k = math.min(1, 10 * dt)
		e.fx += (lx - e.fx) * k
		e.fy += (ly - e.fy) * k
	end
end

function Enemies._bossSlime(self: any, e: any, dt: number, dirx: number, diry: number, dist: number, target: any)
	local ctx = self.ctx
	local mx, my, harmless = 0, 0, false
	if e.state == 0 then
		if dist > 2 then
			mx, my = dirx * e.speed, diry * e.speed
		end
		e.timer -= dt
		if e.timer <= 0 then
			e.state, e.timer = 1, 0
			e.jx0, e.jy0, e.jx1, e.jy1 = e.x, e.y, target.x, target.y
			ctx.events:Fx(FX.Telegraph, e.jx1, e.jy1, 3.2, 0.95)
		end
	else
		e.timer += dt
		local k = math.clamp(e.timer / 0.95, 0, 1)
		e.x = e.jx0 + (e.jx1 - e.jx0) * k
		e.y = e.jy0 + (e.jy1 - e.jy0) * k
		e.lift = sin(k * math.pi) * 3.2
		harmless = true
		if k >= 1 then
			e.state, e.timer = 0, 4.5
			ctx.events:Fx(FX.Trauma, 0.7)
			ctx.events:Fx(FX.Ring, e.x, e.y, 3.2, 0.35, C.Cream)
			ctx.events:Fx(FX.Burst, e.x, e.y, 18, C.Lime, 7, 0.6)
			for _, m in ctx.members do
				local dx, dy = m.x - e.x, m.y - e.y
				if not m.ghost and not m.left and dx * dx + dy * dy < 3.2 * 3.2 then
					ctx:HurtMember(m, e.damage * 1.2, e.x, e.y)
				end
			end
			self:SpawnAround(SLIME, e.x, e.y, 3, 1.6)
		end
	end
	if not e.split and e.hp < e.maxHp * 0.5 then
		e.split = true
		self:SpawnAround(SLIME, e.x, e.y, 6, 2)
		ctx.events:Fx(FX.Ring, e.x, e.y, 4, 0.4, C.Lime)
	end
	return mx, my, harmless
end

function Enemies._necromancer(self: any, e: any, dt: number, dirx: number, diry: number, dist: number)
	local ctx = self.ctx
	local mx, my = 0, 0
	if dist > 7.5 then
		mx, my = dirx * e.speed, diry * e.speed
	elseif dist < 5 then
		mx, my = -dirx * e.speed, -diry * e.speed
	end
	e.timer -= dt
	if e.timer <= 0 then
		e.timer = 7
		self:SpawnAround(if ctx.rng:NextInt(2) == 0 then SLIME else BAT, e.x, e.y, 5, 1.4)
		ctx.events:Fx(FX.Ring, e.x, e.y, 3, 0.5, C.Purple)
	end
	e.timer2 -= dt
	if e.timer2 <= 0 then
		e.timer2 = if e.hp < e.maxHp * 0.5 then 1.7 else 2.6
		local n = 10
		local offset = ctx.time * 0.7
		for i = 0, n - 1 do
			local a = offset + i * math.pi * 2 / n
			ctx.projectiles:SpawnHostile(e.x, e.y, cos(a) * 4.2, sin(a) * 4.2, e.damage * 0.6, Wire.Proj.EnemyOrb, 6)
		end
	end
	return mx, my
end

function Enemies.Hit(
	self: any,
	id: number,
	amount: number,
	crit: boolean,
	fromX: number,
	fromY: number,
	knock: number,
	owner: any
)
	local e = self.items[id]
	if not e.alive then
		return
	end
	local ctx = self.ctx
	e.hp -= amount
	if owner then
		owner.damage += amount
	end
	ctx.events:Hit(id, e.x, e.y, amount, crit)
	local ax, ay = e.x - fromX, e.y - fromY
	local len = sqrt(ax * ax + ay * ay)
	if len < 0.01 then
		ax, ay, len = 0, 1, 1
	end
	local resist = 1 - Content.enemies[e.def].knockbackResist
	e.kx += ax / len * knock * resist
	e.ky += ay / len * knock * resist
	if e.isBoss then
		ctx.events:Fx(FX.Trauma, 0.1)
	elseif crit then
		ctx.events:Fx(FX.Trauma, 0.05)
	end
	if e.hp <= 0 then
		self:_kill(id, owner)
	end
end

function Enemies._kill(self: any, id: number, killer: any)
	local ctx = self.ctx
	local e = self.items[id]
	local def = Content.enemies[e.def]
	local boss = 0
	local x, y = e.x, e.y
	ctx.events:Kill(id, e.def, x, y)
	if e.isBoss then
		ctx.events:Fx(FX.Trauma, 1)
		ctx.events:Fx(FX.Ring, x, y, 7, 0.6, C.BossKill)
		ctx.pickups:Drop(PK.Gem, x, y, 300)
		for _ = 1, 6 do
			ctx.pickups:Drop(PK.Coin, x + (random() - 0.5) * 3, y + (random() - 0.5) * 3, 25)
		end
		if e.bossNumber == 1 then
			self:SpawnAround(SLIME, x, y, 8, 2)
		end
		boss = e.bossNumber
	else
		ctx.pickups:Drop(PK.Gem, x, y, Constants.XP_BY_TIER[math.clamp(def.xpTier, 1, 3)])
		if random() < def.goldChance then
			ctx.pickups:Drop(PK.Coin, x + (random() - 0.5) * 0.6, y + (random() - 0.5) * 0.6, def.xpTier)
		end
		local roll = random()
		if roll < 0.006 then
			ctx.pickups:Drop(PK.Potion, x, y, 1)
		elseif roll < 0.011 then
			ctx.pickups:Drop(PK.Magnet, x, y, 1)
		end
	end
	self:Release(id)
	if killer then
		killer.session:RegisterKill()
	end
	if boss > 0 then
		ctx:OnBossKilled(boss)
	end
end

-- Nearest living enemy to (x, y) within `range`, skipping ids in `exclude[1..excludeN]`. Returns 0 if none.
function Enemies.Nearest(
	self: any,
	x: number,
	y: number,
	range: number,
	exclude: { number }?,
	excludeN: number?
): number
	local best, bestD = 0, range * range
	local items = self.items
	for i = 1, CAP do
		local e = items[i]
		if e.alive then
			local skip = false
			if exclude and excludeN then
				for k = 1, excludeN do
					if exclude[k] == i then
						skip = true
						break
					end
				end
			end
			if not skip then
				local dx, dy = e.x - x, e.y - y
				local d2 = dx * dx + dy * dy
				if d2 < bestD then
					best, bestD = i, d2
				end
			end
		end
	end
	return best
end

function Enemies.BuildList(self: any): number
	local list, n = self.list, 0
	for i = 1, CAP do
		if self.items[i].alive then
			n += 1
			list[n] = i
		end
	end
	self.listN = n
	return n
end

function Enemies.ClearAll(self: any)
	for i = 1, CAP do
		self:Release(i)
	end
end

return Enemies
