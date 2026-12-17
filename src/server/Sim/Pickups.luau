--!strict
-- Server-side pickups: gems (XP, shared with nearby teammates), coins, potions, magnets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Content = require(Shared.Content)
local Party = require(Shared.Party)
local Stats = require(Shared.Stats)
local Wire = require(Shared.Wire)

local C = Wire.Color
local FX = Wire.Fx
local PK = Wire.Pickup

local Pickups = {}
Pickups.__index = Pickups

local CAP = 360
local sqrt = math.sqrt

function Pickups.new(ctx: any)
	local self = setmetatable({ ctx = ctx, items = {}, cursor = 0, alive = 0, moving = {}, movingN = 0 }, Pickups)
	for i = 1, CAP do
		self.items[i] = { alive = false, kind = PK.Gem, x = 0, y = 0, value = 1, pulled = false, speed = 0 }
	end
	return self
end

function Pickups.Drop(self: any, kind: number, x: number, y: number, value: number)
	local slot = 0
	for _ = 1, CAP do
		self.cursor = self.cursor % CAP + 1
		if not self.items[self.cursor].alive then
			slot = self.cursor
			break
		end
	end
	if slot == 0 then
		if kind == PK.Gem or kind == PK.Coin then
			local best, bestD, bestId = nil, math.huge, 0
			for i, it in self.items do
				if it.alive and it.kind == kind then
					local d = (it.x - x) ^ 2 + (it.y - y) ^ 2
					if d < bestD then
						best, bestD, bestId = it, d, i
					end
				end
			end
			if best then
				best.value += value
				self.ctx.events:Pickup(bestId, best.kind, best.x, best.y, best.value)
			end
		end
		return
	end
	local it = self.items[slot]
	it.alive, it.kind, it.x, it.y, it.value, it.pulled, it.speed = true, kind, x, y, value, false, 0
	self.alive += 1
	self.ctx.events:Pickup(slot, kind, x, y, value)
end

function Pickups.PullAll(self: any)
	for _, it in self.items do
		if it.alive then
			it.pulled = true
		end
	end
end

function Pickups._collect(self: any, id: number, it: any, m: any)
	local ctx = self.ctx
	local kind = it.kind
	if kind == PK.Gem then
		m.session:AddXp(it.value)
		local P = Content.party
		for _, o in ctx.members do
			if o ~= m and not o.ghost and not o.left then
				local dx, dy = o.x - m.x, o.y - m.y
				if dx * dx + dy * dy <= P.xpShareRange * P.xpShareRange then
					o.session:AddXp(Party.SharedXp(P, it.value))
				end
			end
		end
	elseif kind == PK.Coin then
		m.session:AddGold(it.value)
	elseif kind == PK.Potion then
		local before = m.session.hp
		m.session:Heal(0.25)
		ctx.events:Fx(FX.Heal, m.slot, m.x, m.y, m.session.hp - before)
	else
		ctx.events:Fx(FX.Ring, m.x, m.y, 4, 0.5, C.Sky)
		self:PullAll()
	end
	it.alive = false
	self.alive -= 1
	ctx.events:Gone(id, m.slot)
end

function Pickups.Update(self: any, dt: number)
	local ctx = self.ctx
	local members = ctx.members
	local movingN = 0
	local moving = self.moving
	for id = 1, CAP do
		local it = self.items[id]
		if not it.alive then
			continue
		end
		-- nearest living hero
		local best, bestD2 = nil, math.huge
		for _, m in members do
			if not m.ghost and not m.left then
				local dx, dy = m.x - it.x, m.y - it.y
				local d2 = dx * dx + dy * dy
				if d2 < bestD2 then
					best, bestD2 = m, d2
				end
			end
		end
		if not best then
			continue
		end
		local attract = it.kind == PK.Gem or it.kind == PK.Coin
		if attract then
			local magnet = Stats.Get(best.session.stats, "Magnet")
			if it.pulled or bestD2 < magnet * magnet then
				it.pulled = true
				it.speed = math.min(22, it.speed + 38 * dt)
				local dist = sqrt(bestD2)
				local step = math.min(it.speed * dt, dist)
				if dist > 0 then
					it.x += (best.x - it.x) / dist * step
					it.y += (best.y - it.y) / dist * step
					bestD2 = (dist - step) ^ 2
				end
				movingN += 1
				moving[movingN] = id
			end
		end
		local reach = if it.kind == PK.Potion or it.kind == PK.Magnet then 0.8 else 0.55
		if bestD2 < reach * reach then
			self:_collect(id, it, best)
		end
	end
	self.movingN = movingN
end

function Pickups.ClearAll(self: any)
	for _, it in self.items do
		it.alive = false
	end
	self.alive = 0
	self.movingN = 0
end

return Pickups
