--!strict
local Types = require(script.Parent.Types)
local Lookup = {}

function Lookup.weapon(c: Types.Content, id: string): Types.Weapon?
	for _, w in c.weapons do
		if w.id == id then
			return w
		end
	end
	return nil
end

function Lookup.passive(c: Types.Content, id: string): Types.Passive?
	for _, p in c.passives do
		if p.id == id then
			return p
		end
	end
	return nil
end

function Lookup.shop(c: Types.Content, id: string): Types.ShopUpgrade?
	for _, s in c.shop do
		if s.id == id then
			return s
		end
	end
	return nil
end

function Lookup.hero(c: Types.Content, id: string?): Types.Hero?
	for _, h in c.heroes do
		if h.id == id then
			return h
		end
	end
	return nil
end

function Lookup.heroOrDefault(c: Types.Content, id: string?): Types.Hero
	return Lookup.hero(c, id) or c.heroes[1]
end

return Lookup
