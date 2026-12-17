--!strict
local Types = require(script.Parent.Types)
local XpCurve = require(script.Parent.XpCurve)
local Lookup = require(script.Parent.Lookup)
local Runs = {}

Runs.RULES = {
	TIME_TOLERANCE = 5,
	MAX_KILLS_PER_SECOND = 14,
	KILL_BURST_ALLOWANCE = 40,
	MAX_XP_PER_KILL = 8,
	BOSS_XP = 300,
	MAX_GOLD_PER_KILL = 3,
	BOSS_GOLD = 150,
	GOLD_SLACK = 50,
	MAX_BOSSES = 2,
}

function Runs.Score(s: Types.RunSummary): number
	return math.floor(s.durationSeconds) * 1000 + s.kills
end

-- Returns ok, reason.
function Runs.Validate(s: Types.RunSummary?, content: Types.Content): (boolean, string?)
	local R = Runs.RULES
	if s == nil or type(s) ~= "table" then
		return false, "missing_summary"
	end
	local d, k, g, lv, b = s.durationSeconds, s.kills, s.gold, s.level, s.bossesKilled
	if
		type(d) ~= "number"
		or type(k) ~= "number"
		or type(g) ~= "number"
		or type(lv) ~= "number"
		or type(b) ~= "number"
	then
		return false, "negative_values"
	end
	if d ~= d or d < 0 or k < 0 or g < 0 or lv < 1 or b < 0 then
		return false, "negative_values"
	end
	if s.heroId and s.heroId ~= "" and Lookup.hero(content, s.heroId) == nil then
		return false, "unknown_hero"
	end
	if d > content.runLengthSeconds + R.TIME_TOLERANCE then
		return false, "too_long"
	end
	if b > R.MAX_BOSSES then
		return false, "too_many_bosses"
	end
	if k > d * R.MAX_KILLS_PER_SECOND + R.KILL_BURST_ALLOWANCE then
		return false, "too_many_kills"
	end
	if lv > XpCurve.LevelFromTotalXp(k * R.MAX_XP_PER_KILL + b * R.BOSS_XP) then
		return false, "level_unreachable"
	end
	if g > k * R.MAX_GOLD_PER_KILL + b * R.BOSS_GOLD + R.GOLD_SLACK then
		return false, "gold_too_high"
	end
	if s.victory and d < content.bossTimes[#content.bossTimes] then
		return false, "victory_too_early"
	end
	return true, nil
end

return Runs
