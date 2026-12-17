--!nonstrict
local Util = require(script.Parent.Util)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Constants = require(Shared.Constants)

local Projectiles = {}
Projectiles.__index = Projectiles
local CAP = 200

local STYLE = {
	Bolt = { color = Color3.fromRGB(110, 190, 255), shape = Enum.PartType.Ball, size = Vector3.new(1.6, 1.6, 1.6) },
	Arrow = { color = Color3.fromRGB(255, 225, 150), shape = Enum.PartType.Block, size = Vector3.new(0.4, 0.4, 2.6) },
	EnemyArrow = {
		color = Color3.fromRGB(255, 120, 90),
		shape = Enum.PartType.Block,
		size = Vector3.new(0.4, 0.4, 2.2),
	},
	EnemyOrb = { color = Color3.fromRGB(210, 100, 255), shape = Enum.PartType.Ball, size = Vector3.new(1.7, 1.7, 1.7) },
}

function Projectiles.new(ctx, folder)
	local self = setmetatable(
		{ ctx = ctx, items = {}, cursor = 0, parts = {}, cfs = {}, cand = table.create(24, 0) },
		Projectiles
	)
	for i = 1, CAP do
		local p = Util.part(Enum.PartType.Ball, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.Neon)
		p.CFrame = CFrame.new(0, -500, 0)
		p.Parent = folder
		self.items[i] =
			{ alive = false, part = p, hits = {}, hitN = 0, kind = "Bolt", pos = Vector2.zero, vel = Vector2.zero }
	end
	return self
end

function Projectiles:_acquire(kind: string)
	for _ = 1, CAP do
		self.cursor = self.cursor % CAP + 1
		local it = self.items[self.cursor]
		if not it.alive then
			it.alive = true
			it.kind = kind
			table.clear(it.hits)
			local st = STYLE[kind]
			it.part.Shape = st.shape
			it.part.Color = st.color
			it.part.Size = st.size
			return it
		end
	end
	return nil
end

function Projectiles:SpawnBolt(
	pos: Vector2,
	dir: Vector2,
	speed: number,
	damage: number,
	pierce: number,
	target: number
)
	local it = self:_acquire("Bolt")
	if not it then
		return
	end
	it.hostile, it.homing, it.pos, it.speed, it.vel = false, true, pos, speed, dir.Unit * speed
	it.damage, it.pierce, it.target, it.life = damage, pierce, target, 2.6
end

function Projectiles:SpawnArrow(pos: Vector2, dir: Vector2, speed: number, damage: number, pierce: number)
	local it = self:_acquire("Arrow")
	if not it then
		return
	end
	it.hostile, it.homing, it.pos, it.speed, it.vel = false, false, pos, speed, dir.Unit * speed
	it.damage, it.pierce, it.target, it.life = damage, pierce, -1, 1.1
end

function Projectiles:SpawnHostile(pos: Vector2, vel: Vector2, damage: number, kind: string, life: number)
	local it = self:_acquire(kind)
	if not it then
		return
	end
	it.hostile, it.homing, it.pos, it.vel, it.speed = true, false, pos, vel, vel.Magnitude
	it.damage, it.pierce, it.target, it.life = damage, 0, -1, life
end

function Projectiles:Update(dt: number)
	local ctx = self.ctx
	local enemies = ctx.enemies
	local cand = self.cand
	for _, p in self.items do
		if p.alive then
			p.life -= dt
			if p.life <= 0 or (p.pos - ctx.heroPos).Magnitude > 30 then
				p.alive = false
			elseif not p.hostile then
				local E = enemies.items
				if p.homing and (p.target < 1 or not E[p.target].alive) then
					p.target = enemies:Nearest(p.pos, 9)
				end
				if p.target >= 1 then
					local want = (E[p.target].pos - p.pos)
					if want.Magnitude > 0.001 then
						p.vel = p.vel:Lerp(want.Unit * p.speed, math.min(1, 9 * dt))
					end
				end
				p.pos += p.vel * dt
				local n = enemies.hash:Query(p.pos, 0.8, cand)
				for k = 1, n do
					local id = cand[k]
					local e = E[id]
					if e.alive and not p.hits[id] then
						local reach = e.radius + 0.3
						local d = e.pos - p.pos
						if d.X * d.X + d.Y * d.Y <= reach * reach then
							local amount, crit = ctx:RollDamage(p.damage)
							enemies:Hit(id, amount, crit, p.pos - p.vel.Unit, 4)
							p.hits[id] = true
							p.pierce -= 1
							if p.pierce < 0 then
								ctx.fx:Burst(p.pos, 4, Color3.fromRGB(255, 230, 100), 3, 0.25, 0.4)
								p.alive = false
							end
							break
						end
					end
				end
			else
				p.pos += p.vel * dt
				local reach = Constants.HERO_RADIUS + 0.3
				local d = p.pos - ctx.heroPos
				if d.X * d.X + d.Y * d.Y < reach * reach then
					if ctx.session:TryDamageHero(p.damage) then
						ctx:OnHeroHurt(p.damage, p.pos)
					end
					p.alive = false
				end
			end
		end
	end
end

function Projectiles:Draw()
	local parts, cfs = self.parts, self.cfs
	table.clear(parts)
	table.clear(cfs)
	local n = 0
	for _, p in self.items do
		n += 1
		parts[n] = p.part
		if p.alive then
			local pos = Util.toWorld(p.pos, 2.6)
			local v = p.vel
			if p.kind == "Arrow" or p.kind == "EnemyArrow" then
				cfs[n] = CFrame.lookAt(pos, pos + Vector3.new(v.X, 0, -v.Y))
			else
				cfs[n] = CFrame.new(pos)
			end
		else
			cfs[n] = CFrame.new(0, -500, 0)
		end
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

return Projectiles
