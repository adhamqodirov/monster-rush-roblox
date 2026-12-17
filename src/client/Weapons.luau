--!nonstrict
-- The five auto-weapons, driven by Content levels and the levels the session owns (port of Unity WeaponSystem).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Content = require(Shared.Content)
local Stats = require(Shared.Stats)
local Lookup = require(Shared.Lookup)
local Util = require(script.Parent.Util)
local S = Util.S

local Weapons = {}
Weapons.__index = Weapons
local MAX_AXES = 5

function Weapons.new(ctx, folder)
	local self = setmetatable({
		ctx = ctx,
		boltT = 0,
		arrowT = 0,
		lightningT = 0,
		auraT = 0,
		axeAngle = 0,
		cand = table.create(96, 0),
		struck = table.create(8, 0),
		axePos = {},
		axeCount = 0,
		auraRadius = 0,
	}, Weapons)
	self.axes = {}
	for i = 1, MAX_AXES do
		local p =
			Util.part(Enum.PartType.Block, Vector3.new(0.6, 0.6, 3), Color3.fromRGB(255, 190, 80), Enum.Material.Neon)
		p.CFrame = CFrame.new(0, -500, 0)
		p.Parent = folder
		self.axes[i] = p
		self.axePos[i] = Vector2.zero
	end
	local aura =
		Util.part(Enum.PartType.Cylinder, Vector3.new(0.2, 4, 4), Color3.fromRGB(255, 225, 120), Enum.Material.Neon)
	aura.Transparency = 0.85
	aura.CFrame = CFrame.new(0, -500, 0)
	aura.Parent = folder
	self.auraPart = aura
	return self
end

function Weapons:_level(id: string)
	local lv = self.ctx.session:GetLevel(id)
	if lv <= 0 then
		return nil
	end
	local def = Lookup.weapon(Content, id)
	return def.levels[math.min(lv, #def.levels)]
end

function Weapons:Update(dt: number)
	local cs = Stats.CooldownScale(self.ctx.session.stats)
	self:_bolt(dt, cs)
	self:_arrow(dt, cs)
	self:_axes(dt)
	self:_lightning(dt, cs)
	self:_aura(dt, cs)
end

function Weapons:_bolt(dt, cs)
	local w = self:_level("magic_bolt")
	if not w then
		return
	end
	self.boltT -= dt
	if self.boltT > 0 then
		return
	end
	local ctx = self.ctx
	local origin = ctx.heroPos + Vector2.new(0, 0.3)
	local E = ctx.enemies
	local first = E:Nearest(origin, 12)
	if first == 0 then
		self.boltT = 0.1
		return
	end
	local struck = self.struck
	local n = 1
	struck[1] = first
	for _ = 2, w.count do
		if n >= 8 then
			break
		end
		local nx = E:Nearest(origin, 12, struck, n)
		if nx == 0 then
			break
		end
		n += 1
		struck[n] = nx
	end
	for i = 0, w.count - 1 do
		local target = struck[i % n + 1]
		local dir = E.items[target].pos - origin
		if i >= n then
			local ang = math.rad((i - n + 1) * 14 * (if i % 2 == 0 then 1 else -1))
			dir = Vector2.new(
				dir.X * math.cos(ang) - dir.Y * math.sin(ang),
				dir.X * math.sin(ang) + dir.Y * math.cos(ang)
			)
		end
		if dir.Magnitude < 0.01 then
			dir = Vector2.new(0, 1)
		end
		ctx.projectiles:SpawnBolt(origin, dir, w.speed, w.damage, w.pierce, target)
	end
	self.boltT = w.cooldown * cs
end

function Weapons:_arrow(dt, cs)
	local w = self:_level("piercing_arrow")
	if not w then
		return
	end
	self.arrowT -= dt
	if self.arrowT > 0 then
		return
	end
	local ctx = self.ctx
	local origin = ctx.heroPos
	local target = ctx.enemies:Nearest(origin, 11)
	if target == 0 then
		self.arrowT = 0.1
		return
	end
	local aim = ctx.enemies.items[target].pos - origin
	if aim.Magnitude < 0.01 then
		aim = Vector2.new(0, 1)
	end
	for i = 0, w.count - 1 do
		local ang = math.rad((i - (w.count - 1) * 0.5) * 9)
		local dir =
			Vector2.new(aim.X * math.cos(ang) - aim.Y * math.sin(ang), aim.X * math.sin(ang) + aim.Y * math.cos(ang))
		ctx.projectiles:SpawnArrow(origin, dir, w.speed, w.damage, w.pierce)
	end
	self.arrowT = w.cooldown * cs
end

function Weapons:_axes(dt)
	local w = self:_level("axes")
	self.axeCount = if w then math.min(w.count, MAX_AXES) else 0
	if not w then
		return
	end
	local ctx = self.ctx
	self.axeAngle += w.speed * dt
	local E = ctx.enemies
	local cand = self.cand
	local time = ctx.session.time
	for i = 1, self.axeCount do
		local a = math.rad(self.axeAngle + (i - 1) * 360 / w.count)
		local pos = ctx.heroPos + Vector2.new(math.cos(a), math.sin(a)) * w.area
		self.axePos[i] = pos
		local n = E.hash:Query(pos, 1.4, cand)
		for k = 1, n do
			local e = E.items[cand[k]]
			if e.alive and (e.axeReady or 0) <= time then
				local reach = e.radius + 0.55
				local d = e.pos - pos
				if d.X * d.X + d.Y * d.Y <= reach * reach then
					e.axeReady = time + math.max(0.25, w.cooldown)
					local amount, crit = ctx:RollDamage(w.damage)
					E:Hit(cand[k], amount, crit, ctx.heroPos, 5)
				end
			end
		end
	end
end

function Weapons:_randomVisible()
	local E = self.ctx.enemies
	local picked, seen = 0, 0
	for i, e in E.items do
		if e.alive and self.ctx:IsVisible(e.pos, -0.5) then
			seen += 1
			if math.random(1, seen) == 1 then
				picked = i
			end
		end
	end
	return picked
end

function Weapons:_lightning(dt, cs)
	local w = self:_level("lightning")
	if not w then
		return
	end
	self.lightningT -= dt
	if self.lightningT > 0 then
		return
	end
	local ctx = self.ctx
	local E = ctx.enemies
	local struck = self.struck
	for _ = 1, w.count do
		local target = self:_randomVisible()
		if target == 0 then
			break
		end
		local n = 1
		struck[1] = target
		local at = E.items[target].pos
		local damage = w.damage
		ctx.fx:Beam(Util.toWorld(at, 30), Util.toWorld(at, 1), 1.4, Color3.fromRGB(140, 205, 255), 0.2)
		self:_zap(target, damage, at + Vector2.new(0, 8))
		for _ = 1, w.chains do
			if n >= 8 then
				break
			end
			local nx = E:Nearest(at, w.area, struck, n)
			if nx == 0 then
				break
			end
			local np = E.items[nx].pos
			ctx.fx:Beam(Util.toWorld(at, 2), Util.toWorld(np, 2), 0.8, Color3.fromRGB(130, 190, 255), 0.18)
			damage *= 0.85
			n += 1
			struck[n] = nx
			self:_zap(nx, damage, at)
			at = np
		end
	end
	self.lightningT = w.cooldown * cs
end

function Weapons:_zap(id, damage, from)
	local ctx = self.ctx
	local amount, crit = ctx:RollDamage(damage)
	ctx.fx:Burst(ctx.enemies.items[id].pos, 5, Color3.fromRGB(160, 215, 255), 4, 0.3, 0.25)
	ctx.enemies:Hit(id, amount, crit, from, 2)
end

function Weapons:_aura(dt, cs)
	local w = self:_level("aura")
	self.auraRadius = if w then w.area else 0
	if not w then
		return
	end
	self.auraT -= dt
	if self.auraT > 0 then
		return
	end
	self.auraT = w.cooldown * cs
	local ctx = self.ctx
	local E = ctx.enemies
	ctx.fx:Ring(ctx.heroPos, w.area, 0.45, Color3.fromRGB(255, 240, 140))
	local n = E.hash:Query(ctx.heroPos, w.area + 1, self.cand)
	for k = 1, n do
		local id = self.cand[k]
		local e = E.items[id]
		if e.alive then
			local reach = w.area + e.radius
			local d = e.pos - ctx.heroPos
			if d.X * d.X + d.Y * d.Y <= reach * reach then
				local amount, crit = ctx:RollDamage(w.damage)
				E:Hit(id, amount, crit, ctx.heroPos, 2.5)
			end
		end
	end
end

local parts, cfs = {}, {}
function Weapons:Draw(time: number)
	table.clear(parts)
	table.clear(cfs)
	local ctx = self.ctx
	for i = 1, MAX_AXES do
		parts[i] = self.axes[i]
		if i <= self.axeCount then
			local pos = Util.toWorld(self.axePos[i], 2.4)
			cfs[i] = CFrame.new(pos) * CFrame.Angles(0, time * 9, 0) * CFrame.Angles(0, math.pi / 2, 0)
		else
			cfs[i] = CFrame.new(0, -500, 0)
		end
	end
	parts[MAX_AXES + 1] = self.auraPart
	if self.auraRadius > 0 then
		local d = self.auraRadius * 2 * S
		self.auraPart.Size = Vector3.new(0.2, d, d)
		self.auraPart.Transparency = 0.85 + math.sin(time * 5) * 0.05
		cfs[MAX_AXES + 1] = CFrame.new(Util.toWorld(ctx.heroPos, 0.25)) * CFrame.Angles(0, time * 0.5, math.pi / 2)
	else
		cfs[MAX_AXES + 1] = CFrame.new(0, -500, 0)
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

function Weapons:Hide()
	self.axeCount, self.auraRadius = 0, 0
end

return Weapons
