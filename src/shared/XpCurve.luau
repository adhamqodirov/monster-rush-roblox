--!strict
local XpCurve = {}

function XpCurve.XpToNext(level: number): number
	if level < 1 then
		level = 1
	end
	local n = level - 1
	return 5 + 4 * n + n * n // 2
end

function XpCurve.TotalXpForLevel(level: number): number
	local total = 0
	for l = 1, level - 1 do
		total += XpCurve.XpToNext(l)
	end
	return total
end

function XpCurve.LevelFromTotalXp(totalXp: number): number
	local level, remaining = 1, totalXp
	while remaining >= XpCurve.XpToNext(level) do
		remaining -= XpCurve.XpToNext(level)
		level += 1
	end
	return level
end

return XpCurve
