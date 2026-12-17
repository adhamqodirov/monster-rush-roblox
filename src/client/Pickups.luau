--!nonstrict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Stats = require(Shared.Stats)
local Util = require(script.Parent.Util)

local Pickups = {}
Pickups.__index = Pickups
local CAP = 360

local GEM_COLORS = { Color3.fromRGB(110, 190, 255), Color3.fromRGB(110, 255, 140), Color3.fromRGB(255, 115, 240) }

function Pickups.new(ctx, folder)
	local self = setmetatable({ ctx = ctx, items = {}, cursor = 0, alive = 0, parts = {}, cfs = {} }, Pickups)
	for i = 1, CAP do
		local p = Util.part(Enum.PartType.Ball, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.Neon)
		p.CFrame = CFrame.new(0, -500, 0)
		p.Parent = folder
		self.items[i] = {
			alive = false,
			part = p,
			type = "Gem",
			pos = Vector2.zero,
			value = 1,
			pulled = false,
			speed = 0,
			phase = 0,
		}
	end
	return self
end

local function style(it)
	local p = it.part
	if it.type == "Gem" then
		local tier = if it.value >= 8 then 3 elseif it.value >= 3 then 2 else 1
		p.Shape = Enum.PartType.Ball
		p.Color = GEM_COLORS[tier]
		local s = (0.9 + 0.45 * (tier - 1)) * (if it.value >= 100 then 2.2 else 1)
		p.Size = Vector3.new(s, s * 1.3, s)
	elseif it.type == "Coin" then
		p.Shape = Enum.PartType.Cylinder
		p.Color = Color3.fromRGB(255, 205, 70)
		local s = if it.value >= 10 then 2.4 else 1.2
		p.Size = Vector3.new(0.3, s, s)
	elseif it.type == "Potion" then
		p.Shape = Enum.PartType.Ball
		p.Color = Color3.fromRGB(255, 70, 90)
		p.Size = Vector3.new(1.8, 2.2, 1.8)
	else
		p.Shape = Enum.PartType.Block
		p.Color = Color3.fromRGB(80, 160, 255)
		p.Size = Vector3.new(1.8, 1.8, 1.8)
	end
end

function Pickups:Drop(type: string, pos: Vector2, value: number)
	local slot
	for _ = 1, CAP do
		self.cursor = self.cursor % CAP + 1
		if not self.items[self.cursor].alive then
			slot = self.cursor
			break
		end
	end
	if not slot then
		if type == "Gem" or type == "Coin" then
			local best, bestD = nil, math.huge
			for _, it in self.items do
				if it.alive and it.type == type then
					local d = (it.pos - pos).Magnitude
					if d < bestD then
						best, bestD = it, d
					end
				end
			end
			if best then
				best.value += value
				style(best)
			end
		end
		return
	end
	local it = self.items[slot]
	it.alive, it.type, it.pos, it.value, it.pulled, it.speed, it.phase =
		true, type, pos, value, false, 0, math.random() * 6.28
	style(it)
	self.alive += 1
end

function Pickups:PullAll()
	for _, it in self.items do
		if it.alive then
			it.pulled = true
		end
	end
end

function Pickups:Collect(it)
	local ctx = self.ctx
	local session = ctx.session
	if it.type == "Gem" then
		ctx.fx:Burst(it.pos, 3, Color3.fromRGB(160, 230, 255), 2, 0.25, 0.4)
		session:AddXp(it.value)
	elseif it.type == "Coin" then
		ctx.fx:Burst(it.pos, 3, Color3.fromRGB(255, 215, 80), 2, 0.25, 0.4)
		session:AddGold(it.value)
	elseif it.type == "Potion" then
		session:Heal(0.25)
		ctx.fx:Burst(ctx.heroPos, 12, Color3.fromRGB(255, 100, 130), 3, 0.6, 0.6)
		ctx.fx:DamageNumber(ctx.heroPos + Vector2.new(0, 0.4), session:MaxHp() * 0.25, false)
	else
		ctx.fx:Ring(ctx.heroPos, 4, 0.5, Color3.fromRGB(130, 200, 255))
		self:PullAll()
	end
	it.alive = false
	self.alive -= 1
end

function Pickups:Update(dt: number)
	local ctx = self.ctx
	local hero = ctx.heroPos
	local magnet = Stats.Get(ctx.session.stats, "Magnet")
	for _, it in self.items do
		if it.alive then
			local to = hero - it.pos
			local d2 = to.X * to.X + to.Y * to.Y
			local attract = it.type == "Gem" or it.type == "Coin"
			if attract and (it.pulled or d2 < magnet * magnet) then
				it.pulled = true
				it.speed = math.min(22, it.speed + 38 * dt)
				local step = math.min(it.speed * dt, math.sqrt(d2))
				if d2 > 0 then
					it.pos += to.Unit * step
				end
			end
			local reach = if it.type == "Potion" or it.type == "Magnet" then 0.8 else 0.55
			if d2 < reach * reach then
				self:Collect(it)
			end
		end
	end
end

function Pickups:Draw(time: number)
	local parts, cfs = self.parts, self.cfs
	table.clear(parts)
	table.clear(cfs)
	local n = 0
	for _, it in self.items do
		n += 1
		parts[n] = it.part
		if it.alive then
			local bob = math.sin(time * 3.5 + it.phase) * 0.25
			local y = 1.1 + bob
			local cf = CFrame.new(Util.toWorld(it.pos, y)) * CFrame.Angles(0, time * 2.6 + it.phase, 0)
			if it.type == "Coin" then
				cf = cf * CFrame.Angles(0, 0, math.pi / 2)
			end
			cfs[n] = cf
		else
			cfs[n] = CFrame.new(0, -500, 0)
		end
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

return Pickups
