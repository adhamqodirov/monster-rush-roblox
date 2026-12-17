--!strict
local Types = require(script.Parent.Types)
local Stats = require(script.Parent.Stats)
local Lookup = require(script.Parent.Lookup)
local Meta = {}

export type Profile = { gold: number, levels: { [string]: number }, bestScore: number }

function Meta.newProfile(): Profile
	return { gold = 0, levels = {}, bestScore = 0 }
end

function Meta.Cost(def: Types.ShopUpgrade, currentLevel: number): number
	return math.floor(def.baseCost * def.costGrowth ^ currentLevel + 0.5)
end

-- Returns "Bought" | "UnknownUpgrade" | "MaxLevel" | "NotEnoughGold".
function Meta.TryBuy(profile: Profile, content: Types.Content, id: string): string
	local def = Lookup.shop(content, id)
	if not def then
		return "UnknownUpgrade"
	end
	local level = profile.levels[id] or 0
	if level >= def.maxLevel then
		return "MaxLevel"
	end
	local cost = Meta.Cost(def, level)
	if profile.gold < cost then
		return "NotEnoughGold"
	end
	profile.gold -= cost
	profile.levels[id] = level + 1
	return "Bought"
end

function Meta.ApplyTo(profile: Profile, stats: Stats.Sheet, content: Types.Content)
	for _, def in content.shop do
		local level = profile.levels[def.id] or 0
		if level > 0 then
			Stats.Set(stats, "shop:" .. def.id, def.stat, def.kind, def.perLevel * level)
		end
	end
end

return Meta
