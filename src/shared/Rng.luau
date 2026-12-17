--!strict
-- Deterministic xorshift32 generator (same algorithm as the Unity XorShiftRandom).
local Types = require(script.Parent.Types)
local Rng = {}
Rng.__index = Rng

local MASK = 0xFFFFFFFF

function Rng.new(seed: number): Types.Rng
	local s = (bit32.band(seed, MASK) * 2654435761 + 0x9E3779B9) % 4294967296
	if s == 0 then
		s = 0xA341316C
	end
	return setmetatable({ _state = s }, Rng) :: any
end

local function nextU32(self: any): number
	local x: number = self._state
	x = bit32.bxor(x, bit32.band(bit32.lshift(x, 13), MASK))
	x = bit32.bxor(x, bit32.rshift(x, 17))
	x = bit32.bxor(x, bit32.band(bit32.lshift(x, 5), MASK))
	self._state = x
	return x
end

function Rng.NextFloat(self: any): number
	return bit32.rshift(nextU32(self), 8) / 16777216
end

function Rng.NextInt(self: any, maxExclusive: number): number
	assert(maxExclusive > 0, "maxExclusive must be positive")
	return nextU32(self) % maxExclusive
end

return Rng
