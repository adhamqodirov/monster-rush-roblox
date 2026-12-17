--!nonstrict
-- Enemy simulation (port of Unity EnemySystem): struct-ish records + spatial hash, pooled primitive parts.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Constants = require(Shared.Constants)
local Content = require(Shared.Content)
local Util = require(script.Parent.Util)
local SpatialHash = require(script.Parent.SpatialHash)

local Enemies = {}
Enemies.__index = Enemies
local CAP = 220
local S = Util.S
local HERO_R = Constants.HERO_RADIUS

-- Primitive look per enemy id: shape, colour, size multiplier (of radius*2*S), hover height in studs.
local LOOK = {
	slime = { Enum.PartType.Ball, Color3.fromRGB(240, 120, 175), 1.5, 0, Enum.Material.SmoothPlastic },
	bat = { Enum.PartType.Ball, Color3.fromRGB(150, 90, 210), 1.5, 3.2, Enum.Material.SmoothPlastic },
	golem = { Enum.PartType.Block, Color3.fromRGB(200, 215, 235), 1.7, 0, Enum.Material.Slate },
	archer = { Enum.PartType.Cylinder, Color3.fromRGB(90, 200, 150), 1.7, 0, Enum.Material.SmoothPlastic },
	charger = { Enum.PartType.Block, Color3.fromRGB(215, 70, 60), 1.6, 0, Enum.Material.SmoothPlastic },
	boss_slime = { Enum.PartType.Ball, Color3.fromRGB(110, 220, 80), 1.9, 0, Enum.Material.SmoothPlastic },
	boss_necromancer = { Enum.PartType.Ball, Color3.fromRGB(160, 80, 220), 2.0, 3, Enum.Material.Neon },
}

function Enemies.new(ctx, folder)
	local self = setmetatable({
		ctx = ctx,
		items = {},
		free = {},
		freeN = CAP,
		alive = 0,
		hash = SpatialHash.new(1.6),
		bossId = 0,
		nb = table.create(48, 0),
		parts = {},
		cfs = {},
		frame = 0,
	}, Enemies)
	for i = 1, CAP do
		self.items[i] = { alive = false, hits = 0, hash = 0, hitFlashColor = false }
		self.free[i] = CAP + 1 - i
	end
	self.folder = folder
	self.pool = {} -- per def index: free parts
	return self
end

function Enemies:_part(def: number)
	local pool = self.pool[def]
	if not pool then
		pool = {}
		self.pool[def] = pool
	end
	local p = table.remove(pool)
	local d = Content.enemies[def]
	local look = LOOK[d.id]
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

function Enemies:Spawn(def: number, pos: Vector2, hpMult: number, damageMult: number): number
	if self.freeN == 0 then
		return 0
	end
	local ctx = self.ctx
	local d = Content.enemies[def]
	local id = self.free[self.freeN]
	self.freeN -= 1
	local e = self.items[id]
	e.alive, e.def, e.behavior = true, def, d.behavior
	e.pos, e.dir, e.knock = pos, Vector2.new(0, -1), Vector2.zero
	e.maxHp = d.hp * hpMult
	e.hp = e.maxHp
	e.radius, e.speed, e.damage = d.radius, d.speed, d.damage * damageMult
	e.flash = 0
	e.flashOn = false
	e.timer = if d.behavior == "Archer" then 1 + math.random() else 3 + math.random() * 2
	e.timer2 = 2
	e.state = 0
	e.phase = math.random() * 6.28
	e.isBoss = d.isBoss
	e.bossNumber = if d.behavior == "BossSlime" then 1 elseif d.behavior == "BossNecromancer" then 2 else 0
	e.split = false
	e.lift = 0
	e.telegraph = 0
	e.facing = Vector2.new(0, -1)
	e.part = self:_part(def)
	e.baseColor = LOOK[d.id][2]
	e.hover = LOOK[d.id][4]
	self.alive += 1
	if e.isBoss then
		self.bossId = id
	end
	return id
end

function Enemies:Release(id: number)
	local e = self.items[id]
	if not e.alive then
		return
	end
	e.alive = false
	table.insert(self.pool[e.def], e.part)
	e.part.CFrame = CFrame.new(0, -500, 0)
	e.part = nil
	self.freeN += 1
	self.free[self.freeN] = id
	self.alive -= 1
end

function Enemies:SpawnBoss(bossNumber: number): Vector2
	local ctx = self.ctx
	local pos = ctx:EdgePoint(math.random() * math.pi * 2, 1)
	local w = ctx.session.waves:Evaluate(ctx.session.time)
	self:Spawn(Content.bossEnemyIndex[bossNumber], pos, 1 + 0.25 * (bossNumber - 1), w.damageMult)
	ctx.fx:Ring(pos, 3.5, 1.2, Color3.fromRGB(255, 80, 70))
	return pos
end

function Enemies:SpawnAround(def: number, center: Vector2, count: number, radius: number)
	local w = self.ctx.session.waves:Evaluate(self.ctx.session.time)
	for i = 1, count do
		local a = (i - 1 + math.random() * 0.5) / count * math.pi * 2
		self:Spawn(def, center + Vector2.new(math.cos(a), math.sin(a)) * radius, w.hpMult * 0.8, w.damageMult)
	end
end

function Enemies:_spawnWave(dt: number)
	local ctx = self.ctx
	local s = ctx.session
	local count = s.waves:SpawnCount(s.time, dt, self.alive)
	if count == 0 then
		return
	end
	local w = s.waves:Evaluate(s.time)
	for _ = 1, count do
		local def = s.waves:PickEnemy(s.time, ctx.rng)
		local pos = ctx:EdgePoint(math.random() * math.pi * 2, 1.5 + math.random() * 2)
		if self:Spawn(def, pos, w.hpMult, w.damageMult) == 0 then
			break
		end
	end
end

local SLIME, BAT = 1, 2

function Enemies:Update(dt: number, spawning: boolean)
	local ctx = self.ctx
	self.frame += 1
	local hero = ctx.heroPos
	local time = ctx.session.time
	if spawning then
		self:_spawnWave(dt)
	end
	local hash = self.hash
	hash:Clear()
	local items = self.items
	for i = 1, CAP do
		local e = items[i]
		if e.alive then
			hash:Insert(i, e.pos)
		end
	end
	local nb = self.nb
	for i = 1, CAP do
		local e = items[i]
		if e.alive then
			local toHero = hero - e.pos
			local dist = toHero.Magnitude
			local dir = if dist > 0.001 then toHero / dist else Vector2.new(0, -1)
			if dist > 34 and not e.isBoss then
				e.pos = ctx:EdgePoint(math.random() * math.pi * 2, 1.5)
			else
				local move = Vector2.zero
				local harmless = false
				local b = e.behavior
				e.lift = 0
				e.telegraph = 0
				if b == "Walker" or b == "Tank" then
					if dist > e.radius + HERO_R * 0.6 then
						move = dir * e.speed
					end
				elseif b == "ZigZag" then
					local side = Vector2.new(-dir.Y, dir.X)
					move = (dir + side * math.sin(time * 5 + e.phase) * 0.9).Unit * e.speed
				elseif b == "Archer" then
					if dist > 6.5 then
						move = dir * e.speed
					elseif dist < 4.2 then
						move = -dir * e.speed * 0.8
					end
					e.timer -= dt
					if e.timer <= 0 and dist < 11 then
						e.timer = 2.2
						ctx.projectiles:SpawnHostile(e.pos, dir * 6.5, e.damage, "EnemyArrow", 3)
					end
				elseif b == "Charger" then
					if e.state == 0 then
						move = if dist > e.radius + 0.2 then dir * e.speed else Vector2.zero
						e.timer -= dt
						if e.timer <= 0 and dist < 8 then
							e.state, e.timer, e.dir = 1, 0.7, dir
						end
					elseif e.state == 1 then
						e.telegraph = 0.5 + 0.5 * math.sin(time * 30)
						e.timer -= dt
						if e.timer <= 0 then
							e.state, e.timer = 2, 0.55
						end
					elseif e.state == 2 then
						move = e.dir * e.speed * 5.2
						e.timer -= dt
						if e.timer <= 0 then
							e.state, e.timer = 3, 0.9
						end
					else
						e.timer -= dt
						if e.timer <= 0 then
							e.state, e.timer = 0, 2.5 + math.random() * 1.5
						end
					end
				elseif b == "BossSlime" then
					move, harmless = self:_bossSlime(e, dt, dir, dist)
				elseif b == "BossNecromancer" then
					move = self:_necromancer(e, dt, dir, dist)
				end
				-- separation, on alternating frames
				if (i + self.frame) % 2 == 0 and not e.isBoss then
					local n = hash:Query(e.pos, e.radius * 1.4, nb)
					local push = Vector2.zero
					for k = 1, n do
						local j = nb[k]
						if j ~= i then
							local delta = e.pos - items[j].pos
							local d2 = delta.X * delta.X + delta.Y * delta.Y
							local min = (e.radius + items[j].radius) * 0.9
							if d2 < min * min and d2 > 0.0001 then
								local d = math.sqrt(d2)
								push += delta / d * (min - d)
							end
						end
					end
					e.pos += push * math.min(1, 24 * dt)
				end
				e.pos += (move + e.knock) * dt
				e.knock *= math.max(0, 1 - 9 * dt)
				if not harmless and dist < e.radius + HERO_R then
					if ctx.session:TryDamageHero(e.damage) then
						ctx:OnHeroHurt(e.damage, e.pos)
					end
				end
				local look = if b == "Archer" or e.isBoss or move.Magnitude < 0.1 then dir else move.Unit
				e.facing = e.facing:Lerp(look, math.min(1, 10 * dt))
				if e.flash > 0 then
					e.flash -= dt
				end
			end
		end
	end
end

function Enemies:_bossSlime(e, dt, dir, dist)
	local ctx = self.ctx
	local move, harmless = Vector2.zero, false
	if e.state == 0 then
		move = if dist > 2 then dir * e.speed else Vector2.zero
		e.timer -= dt
		if e.timer <= 0 then
			e.state, e.timer = 1, 0
			e.jumpFrom, e.jumpTo = e.pos, ctx.heroPos
			ctx.fx:Ring(e.jumpTo, 3.2, 0.95, Color3.fromRGB(255, 80, 80))
		end
	else
		e.timer += dt
		local k = math.clamp(e.timer / 0.95, 0, 1)
		e.pos = e.jumpFrom:Lerp(e.jumpTo, k)
		e.lift = math.sin(k * math.pi) * 3.2
		harmless = true
		if k >= 1 then
			e.state, e.timer = 0, 4.5
			ctx.fx:AddTrauma(0.7)
			ctx.fx:Ring(e.pos, 3.2, 0.35, Color3.fromRGB(255, 230, 160))
			ctx.fx:Burst(e.pos, 18, Color3.fromRGB(180, 255, 120), 7, 0.6, 0.6)
			if (ctx.heroPos - e.pos).Magnitude < 3.2 and ctx.session:TryDamageHero(e.damage * 1.2) then
				ctx:OnHeroHurt(e.damage, e.pos)
			end
			self:SpawnAround(SLIME, e.pos, 3, 1.6)
		end
	end
	if not e.split and e.hp < e.maxHp * 0.5 then
		e.split = true
		self:SpawnAround(SLIME, e.pos, 6, 2)
		ctx.fx:Ring(e.pos, 4, 0.4, Color3.fromRGB(180, 255, 120))
	end
	return move, harmless
end

function Enemies:_necromancer(e, dt, dir, dist)
	local ctx = self.ctx
	local move = Vector2.zero
	if dist > 7.5 then
		move = dir * e.speed
	elseif dist < 5 then
		move = -dir * e.speed
	end
	e.timer -= dt
	if e.timer <= 0 then
		e.timer = 7
		self:SpawnAround(if ctx.rng:NextInt(2) == 0 then SLIME else BAT, e.pos, 5, 1.4)
		ctx.fx:Ring(e.pos, 3, 0.5, Color3.fromRGB(180, 80, 255))
	end
	e.timer2 -= dt
	if e.timer2 <= 0 then
		e.timer2 = if e.hp < e.maxHp * 0.5 then 1.7 else 2.6
		local n = 10
		local offset = ctx.session.time * 0.7
		for i = 0, n - 1 do
			local a = offset + i * math.pi * 2 / n
			ctx.projectiles:SpawnHostile(
				e.pos,
				Vector2.new(math.cos(a), math.sin(a)) * 4.2,
				e.damage * 0.6,
				"EnemyOrb",
				6
			)
		end
	end
	return move
end

function Enemies:Hit(id: number, amount: number, crit: boolean, from: Vector2, knockback: number): boolean
	local e = self.items[id]
	if not e.alive then
		return false
	end
	local ctx = self.ctx
	e.hp -= amount
	e.flash = 0.12
	local def = Content.enemies[e.def]
	local away = e.pos - from
	if away.Magnitude < 0.01 then
		away = Vector2.new(0, 1)
	end
	e.knock += away.Unit * knockback * (1 - def.knockbackResist)
	ctx.fx:DamageNumber(e.pos + Vector2.new(0, e.radius), amount, crit)
	if e.isBoss then
		ctx.fx:HitStop(0.035)
		ctx.fx:AddTrauma(0.1)
	elseif crit then
		ctx.fx:AddTrauma(0.08)
	end
	if e.hp <= 0 then
		self:_kill(id)
		return true
	end
	return false
end

function Enemies:_kill(id: number)
	local ctx = self.ctx
	local e = self.items[id]
	local def = Content.enemies[e.def]
	local boss = 0
	ctx.fx:Burst(
		e.pos,
		if e.isBoss then 40 else 9,
		e.baseColor,
		if e.isBoss then 9 else 4.5,
		if e.isBoss then 0.9 else 0.45,
		if e.isBoss then 0.9 else 0.4
	)
	if e.isBoss then
		ctx.fx:AddTrauma(1)
		ctx.fx:HitStop(0.12)
		ctx.fx:Ring(e.pos, 7, 0.6, Color3.fromRGB(255, 240, 180))
		ctx.pickups:Drop("Gem", e.pos, 300)
		for _ = 1, 6 do
			ctx.pickups:Drop("Coin", e.pos + Vector2.new(math.random() - 0.5, math.random() - 0.5) * 3, 25)
		end
		if e.bossNumber == 1 then
			self:SpawnAround(SLIME, e.pos, 8, 2)
		end
		if self.bossId == id then
			self.bossId = 0
		end
		boss = e.bossNumber
	else
		ctx.pickups:Drop("Gem", e.pos, Constants.XP_BY_TIER[math.clamp(def.xpTier, 1, 3)])
		if math.random() < def.goldChance then
			ctx.pickups:Drop("Coin", e.pos + Vector2.new(math.random() - 0.5, math.random() - 0.5) * 0.6, def.xpTier)
		end
		local roll = math.random()
		if roll < 0.006 then
			ctx.pickups:Drop("Potion", e.pos, 1)
		elseif roll < 0.011 then
			ctx.pickups:Drop("Magnet", e.pos, 1)
		end
	end
	self:Release(id)
	ctx.session:RegisterKill()
	if boss > 0 then
		ctx.session:RegisterBossKill(boss)
	end
end

function Enemies:Nearest(from: Vector2, range: number, exclude: { number }?, excludeN: number?): number
	local best, bestD = 0, range * range
	for i = 1, CAP do
		local e = self.items[i]
		if e.alive then
			local skip = false
			if exclude then
				for k = 1, excludeN do
					if exclude[k] == i then
						skip = true
						break
					end
				end
			end
			if not skip then
				local d = e.pos - from
				local d2 = d.X * d.X + d.Y * d.Y
				if d2 < bestD then
					best, bestD = i, d2
				end
			end
		end
	end
	return best
end

function Enemies:ClearAll()
	for i = 1, CAP do
		if self.items[i].alive then
			self.ctx.fx:Burst(self.items[i].pos, 3, Color3.new(1, 1, 1), 3, 0.4, 0.3)
			self:Release(i)
		end
	end
	self.bossId = 0
end

local HIT = Color3.fromRGB(255, 245, 230)
function Enemies:Draw(time: number)
	local parts, cfs = self.parts, self.cfs
	table.clear(parts)
	table.clear(cfs)
	local n = 0
	for i = 1, CAP do
		local e = self.items[i]
		if e.alive then
			n += 1
			local p = e.part
			parts[n] = p
			local f = e.flash > 0
			if f ~= e.flashOn then
				p.Color = if f then HIT else e.baseColor
				e.flashOn = f
			end
			if e.telegraph > 0.5 then
				p.Color = Color3.fromRGB(255, 160, 80)
				e.flashOn = true
			end
			local half = p.Size.Y * 0.5
			local bob = if e.hover > 0
				then math.sin(time * 5 + e.phase) * 0.5
				else math.abs(math.sin(time * 6 + e.phase)) * 0.35
			local y = half + e.hover + e.lift * S * 0.5 + bob
			local pos = Util.toWorld(e.pos, y)
			local yaw = math.atan2(-e.facing.X, e.facing.Y)
			local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
			if p.Shape == Enum.PartType.Cylinder then
				cf = cf * CFrame.Angles(0, 0, math.pi / 2)
			end
			cfs[n] = cf
		end
	end
	if n > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Enemies
