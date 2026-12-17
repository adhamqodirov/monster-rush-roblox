--!strict
local Types = require(script.Parent.Types)
local WaveDirector = {}
WaveDirector.__index = WaveDirector

export type State = { spawnPerSec: number, hpMult: number, damageMult: number, swarm: boolean }
export type Director = typeof(setmetatable({} :: { content: Types.Content, carry: number }, WaveDirector))

function WaveDirector.new(content: Types.Content): Director
	return setmetatable({ content = content, carry = 0 }, WaveDirector)
end

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local function index(content: Types.Content, t: number): number
	local i = 1
	while i < #content.waves and content.waves[i + 1].startSec <= t do
		i += 1
	end
	return i
end

function WaveDirector.IsSwarm(self: Director, t: number): boolean
	local c = self.content
	if t < c.swarmFirstSec then
		return false
	end
	return (t - c.swarmFirstSec) % c.swarmIntervalSec < c.swarmDurationSec
end

function WaveDirector.Evaluate(self: Director, t: number): State
	local waves = self.content.waves
	local i = index(self.content, t)
	local a = waves[i]
	local b = waves[i + 1] or a
	local span = b.startSec - a.startSec
	local k = if span > 0 then math.clamp((t - a.startSec) / span, 0, 1) else 0
	local swarm = self:IsSwarm(t)
	local rate = lerp(a.spawnPerSec, b.spawnPerSec, k) * (if swarm then self.content.swarmRateMultiplier else 1)
	return {
		spawnPerSec = rate,
		hpMult = lerp(a.hpMult, b.hpMult, k),
		damageMult = lerp(a.damageMult, b.damageMult, k),
		swarm = swarm,
	}
end

function WaveDirector.SpawnCount(self: Director, t: number, dt: number, alive: number): number
	local cap = self.content.maxAliveEnemies
	if alive >= cap then
		self.carry = 0
		return 0
	end
	self.carry += self:Evaluate(t).spawnPerSec * dt
	local count = math.floor(self.carry)
	self.carry -= count
	return math.min(count, cap - alive)
end

-- Returns a 1-based index into content.enemies.
function WaveDirector.PickEnemy(self: Director, t: number, rng: Types.Rng): number
	if self:IsSwarm(t) then
		return self.content.swarmEnemyIndex
	end
	local weights = self.content.waves[index(self.content, t)].weights
	local total = 0
	for _, w in weights do
		total += w
	end
	local roll = rng:NextFloat() * total
	for i, w in weights do
		roll -= w
		if roll < 0 and w > 0 then
			return i
		end
	end
	return 1
end

-- 1-based boss number due between previousT and t, or 0.
function WaveDirector.BossDue(self: Director, previousT: number, t: number): number
	for i, bt in self.content.bossTimes do
		if previousT < bt and t >= bt then
			return i
		end
	end
	return 0
end

return WaveDirector
