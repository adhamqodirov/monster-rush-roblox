--!strict
-- Compact binary snapshot format (buffers) for the UnreliableRemoteEvent. One packet must stay under ~900 bytes.
-- Positions are simulation units quantised to 1/64; ids are slot indexes of the server pools.
local Wire = {}

Wire.K_PLAYERS = 1
Wire.K_ENEMIES = 2
Wire.K_PROJECTILES = 3
Wire.K_PICKUPS = 4

-- Presentation colour ids used by fx events (palette lives on the client).
Wire.Color = {
	Red = 1,
	Cream = 2,
	Lime = 3,
	Purple = 4,
	Gold = 5,
	Sky = 6,
	Spark = 7,
	BoltBlue = 8,
	Gem = 9,
	Coin = 10,
	White = 11,
	Potion = 12,
	Blood = 13,
	BossKill = 14,
	Green = 15,
}

-- fx event kinds (server -> client), stride 7: kind, a..f
Wire.Fx = {
	Ring = 1, -- x, y, radius, dur, color
	Burst = 2, -- x, y, count, color, speed, life
	Beam = 3, -- x1, y1, x2, y2, width(studs), color
	Trauma = 4, -- amount
	Telegraph = 6, -- x, y, radius, dur
	Banner = 7, -- textId (1 boss, 2 swarm), seconds
	Nudge = 8, -- x, y
	HeroHurt = 9, -- slot, x, y, amount
	Heal = 10, -- slot, x, y, amount
}

-- pickup kinds
Wire.Pickup = { Gem = 1, Coin = 2, Potion = 3, Magnet = 4 }

-- projectile kinds
Wire.Proj = { Bolt = 1, Arrow = 2, EnemyArrow = 3, EnemyOrb = 4 }

Wire.ENEMY_STRIDE = 9
Wire.PROJECTILE_STRIDE = 7
Wire.PICKUP_STRIDE = 6
Wire.PLAYER_STRIDE = 6
Wire.MAX_ENEMIES = 95
Wire.MAX_PROJECTILES = 120
Wire.MAX_PICKUPS = 140

local SCALE = 64
local TWO_PI = math.pi * 2

local function q(v: number): number
	return math.clamp(math.floor(v * SCALE + 0.5), -32767, 32767)
end

local function angleByte(dx: number, dy: number): number
	local a = math.atan2(dy, dx) + math.pi
	return math.floor(a / TWO_PI * 255 + 0.5) % 256
end

local function byteAngle(b: number): number
	return b / 255 * TWO_PI - math.pi
end

function Wire.kind(b: buffer): number
	return buffer.readu8(b, 0)
end

function Wire.packEnemies(items: { any }, list: { number }, from: number, to: number, seq: number): buffer
	local n = to - from + 1
	local b = buffer.create(4 + n * Wire.ENEMY_STRIDE)
	buffer.writeu8(b, 0, Wire.K_ENEMIES)
	buffer.writeu16(b, 1, seq % 65536)
	buffer.writeu8(b, 3, n)
	local o = 4
	for i = from, to do
		local id = list[i]
		local e = items[id]
		buffer.writeu8(b, o, id)
		buffer.writeu8(b, o + 1, e.def + (if e.telegraph then 16 else 0))
		buffer.writei16(b, o + 2, q(e.x))
		buffer.writei16(b, o + 4, q(e.y))
		buffer.writeu8(b, o + 6, math.floor(math.clamp(e.hp / e.maxHp, 0, 1) * 255 + 0.5))
		buffer.writeu8(b, o + 7, angleByte(e.fx, e.fy))
		buffer.writeu8(b, o + 8, math.clamp(math.floor(e.lift * 20), 0, 255))
		o += Wire.ENEMY_STRIDE
	end
	return b
end

-- fn(id, def, telegraph, x, y, hp01, facingRad, lift)
function Wire.unpackEnemies(
	b: buffer,
	fn: (number, number, boolean, number, number, number, number, number) -> ()
): number
	local seq = buffer.readu16(b, 1)
	local n = buffer.readu8(b, 3)
	local o = 4
	for _ = 1, n do
		local df = buffer.readu8(b, o + 1)
		fn(
			buffer.readu8(b, o),
			df % 16,
			df >= 16,
			buffer.readi16(b, o + 2) / SCALE,
			buffer.readi16(b, o + 4) / SCALE,
			buffer.readu8(b, o + 6) / 255,
			byteAngle(buffer.readu8(b, o + 7)),
			buffer.readu8(b, o + 8) / 20
		)
		o += Wire.ENEMY_STRIDE
	end
	return seq
end

-- Projectile items need: kind (1..N), x, y, vx, vy.
function Wire.packProjectiles(items: { any }, list: { number }, from: number, to: number, seq: number): buffer
	local n = to - from + 1
	local b = buffer.create(4 + n * Wire.PROJECTILE_STRIDE)
	buffer.writeu8(b, 0, Wire.K_PROJECTILES)
	buffer.writeu16(b, 1, seq % 65536)
	buffer.writeu8(b, 3, n)
	local o = 4
	for i = from, to do
		local p = items[list[i]]
		buffer.writeu8(b, o, p.kind)
		buffer.writei16(b, o + 1, q(p.x))
		buffer.writei16(b, o + 3, q(p.y))
		buffer.writeu8(b, o + 5, math.clamp(math.floor(math.sqrt(p.vx * p.vx + p.vy * p.vy) * 8 + 0.5), 0, 255))
		buffer.writeu8(b, o + 6, angleByte(p.vx, p.vy))
		o += Wire.PROJECTILE_STRIDE
	end
	return b
end

-- fn(kind, x, y, speed, dirRad)
function Wire.unpackProjectiles(b: buffer, fn: (number, number, number, number, number) -> ()): number
	local seq = buffer.readu16(b, 1)
	local n = buffer.readu8(b, 3)
	local o = 4
	for _ = 1, n do
		fn(
			buffer.readu8(b, o),
			buffer.readi16(b, o + 1) / SCALE,
			buffer.readi16(b, o + 3) / SCALE,
			buffer.readu8(b, o + 5) / 8,
			byteAngle(buffer.readu8(b, o + 6))
		)
		o += Wire.PROJECTILE_STRIDE
	end
	return seq
end

function Wire.packPickups(items: { any }, list: { number }, from: number, to: number, seq: number): buffer
	local n = to - from + 1
	local b = buffer.create(4 + n * Wire.PICKUP_STRIDE)
	buffer.writeu8(b, 0, Wire.K_PICKUPS)
	buffer.writeu16(b, 1, seq % 65536)
	buffer.writeu8(b, 3, n)
	local o = 4
	for i = from, to do
		local id = list[i]
		local p = items[id]
		buffer.writeu16(b, o, id)
		buffer.writei16(b, o + 2, q(p.x))
		buffer.writei16(b, o + 4, q(p.y))
		o += Wire.PICKUP_STRIDE
	end
	return b
end

-- fn(id, x, y)
function Wire.unpackPickups(b: buffer, fn: (number, number, number) -> ()): number
	local seq = buffer.readu16(b, 1)
	local n = buffer.readu8(b, 3)
	local o = 4
	for _ = 1, n do
		fn(buffer.readu16(b, o), buffer.readi16(b, o + 2) / SCALE, buffer.readi16(b, o + 4) / SCALE)
		o += Wire.PICKUP_STRIDE
	end
	return seq
end

-- Player members need: slot, ghost, left, hp01 (number), axeCount, axeAngle (degrees), auraRadius.
function Wire.packPlayers(members: { any }, seq: number, time: number): buffer
	local n = #members
	local b = buffer.create(8 + n * Wire.PLAYER_STRIDE)
	buffer.writeu8(b, 0, Wire.K_PLAYERS)
	buffer.writeu16(b, 1, seq % 65536)
	buffer.writeu8(b, 3, n)
	buffer.writef32(b, 4, time)
	local o = 8
	for _, m in members do
		buffer.writeu8(b, o, m.slot)
		buffer.writeu8(b, o + 1, (if m.ghost then 1 else 0) + (if m.left then 2 else 0))
		buffer.writeu8(b, o + 2, math.floor(math.clamp(m.hp01, 0, 1) * 255 + 0.5))
		buffer.writeu8(b, o + 3, math.clamp(m.axeCount, 0, 255))
		buffer.writeu8(b, o + 4, math.floor((m.axeAngle % 360) / 360 * 255 + 0.5))
		buffer.writeu8(b, o + 5, math.clamp(math.floor(m.auraRadius * 20 + 0.5), 0, 255))
		o += Wire.PLAYER_STRIDE
	end
	return b
end

-- fn(slot, ghost, left, hp01, axeCount, axeAngleDeg, auraRadius); returns seq, time
function Wire.unpackPlayers(
	b: buffer,
	fn: (number, boolean, boolean, number, number, number, number) -> ()
): (number, number)
	local seq = buffer.readu16(b, 1)
	local n = buffer.readu8(b, 3)
	local time = buffer.readf32(b, 4)
	local o = 8
	for _ = 1, n do
		local flags = buffer.readu8(b, o + 1)
		fn(
			buffer.readu8(b, o),
			flags % 2 == 1,
			flags >= 2,
			buffer.readu8(b, o + 2) / 255,
			buffer.readu8(b, o + 3),
			buffer.readu8(b, o + 4) / 255 * 360,
			buffer.readu8(b, o + 5) / 20
		)
		o += Wire.PLAYER_STRIDE
	end
	return seq, time
end

return Wire
