--!strict
local Types = require(script.Parent.Types)
local Upgrades = {}
Upgrades.MAX_WEAPONS = 4
Upgrades.MAX_PASSIVES = 5

-- Rolls up to `count` distinct cards; maxed items excluded; new items excluded when slots are full;
-- Heal and Gold fill the remainder.
function Upgrades.Roll(
	content: Types.Content,
	owned: { [string]: number },
	count: number,
	rng: Types.Rng
): { Types.Card }
	local weaponsOwned, passivesOwned = 0, 0
	for _, w in content.weapons do
		if (owned[w.id] or 0) > 0 then
			weaponsOwned += 1
		end
	end
	for _, p in content.passives do
		if (owned[p.id] or 0) > 0 then
			passivesOwned += 1
		end
	end
	local candidates: { Types.Card } = {}
	for _, w in content.weapons do
		local lv = owned[w.id] or 0
		if not (lv >= #w.levels or (lv == 0 and weaponsOwned >= Upgrades.MAX_WEAPONS)) then
			table.insert(candidates, { kind = "Weapon", id = w.id, newLevel = lv + 1 })
		end
	end
	for _, p in content.passives do
		local lv = owned[p.id] or 0
		if not (lv >= p.maxLevel or (lv == 0 and passivesOwned >= Upgrades.MAX_PASSIVES)) then
			table.insert(candidates, { kind = "Passive", id = p.id, newLevel = lv + 1 })
		end
	end
	local result: { Types.Card } = {}
	while #result < count and #candidates > 0 do
		local i = rng:NextInt(#candidates) + 1
		table.insert(result, candidates[i])
		table.remove(candidates, i)
	end
	if #result < count then
		table.insert(result, { kind = "Heal", id = "heal", newLevel = 0 })
	end
	if #result < count then
		table.insert(result, { kind = "Gold", id = "gold", newLevel = 0 })
	end
	return result
end

return Upgrades
