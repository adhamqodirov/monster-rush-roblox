--!strict
local Types = require(script.Parent.Types)
local Damage = {}
Damage.CRIT_MULTIPLIER = 2

function Damage.Outgoing(baseDamage: number, might: number, critChance: number, rng: Types.Rng): (number, boolean)
	local amount = baseDamage * (1 + math.max(-0.9, might))
	local crit = critChance > 0 and rng:NextFloat() < critChance
	return if crit then amount * Damage.CRIT_MULTIPLIER else amount, crit
end

function Damage.Incoming(raw: number, armor: number): number
	return math.max(1, raw - math.max(0, armor))
end

return Damage
