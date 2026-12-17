--!strict
-- (base + flat) * (1 + sum percent) * product multipliers; modifiers carry a source tag.
local Stats = {}
Stats.__index = Stats

type Mod = { source: string, stat: string, kind: string, value: number }
export type Sheet = typeof(setmetatable({} :: { base: { [string]: number }, mods: { Mod } }, Stats))

function Stats.new(): Sheet
	return setmetatable({
		base = {
			MaxHp = 100,
			MoveSpeed = 4.2,
			Armor = 0,
			Magnet = 1.6,
			Might = 0,
			Haste = 0,
			Regen = 0,
			CritChance = 0.05,
		},
		mods = {},
	}, Stats)
end

function Stats.SetBase(self: Sheet, stat: string, value: number)
	self.base[stat] = value
end

function Stats.Add(self: Sheet, source: string, stat: string, kind: string, value: number)
	table.insert(self.mods, { source = source, stat = stat, kind = kind, value = value })
end

function Stats.RemoveSource(self: Sheet, source: string)
	for i = #self.mods, 1, -1 do
		if self.mods[i].source == source then
			table.remove(self.mods, i)
		end
	end
end

function Stats.Set(self: Sheet, source: string, stat: string, kind: string, value: number)
	Stats.RemoveSource(self, source)
	Stats.Add(self, source, stat, kind, value)
end

function Stats.Get(self: Sheet, stat: string): number
	local flat, percent, mult = 0, 0, 1
	for _, m in self.mods do
		if m.stat == stat then
			if m.kind == "Flat" then
				flat += m.value
			elseif m.kind == "PercentAdd" then
				percent += m.value
			else
				mult *= m.value
			end
		end
	end
	return ((self.base[stat] or 0) + flat) * (1 + percent) * mult
end

function Stats.CooldownScale(self: Sheet): number
	return 1 / (1 + math.max(-0.9, Stats.Get(self, "Haste")))
end

return Stats
