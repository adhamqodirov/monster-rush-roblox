--!strict
-- Pure co-op rules: scaling by player count, revive timing, shared XP.
local Types = require(script.Parent.Types)

local Party = {}

function Party.HpMult(rules: Types.PartyRules, players: number): number
	return 1 + rules.hpPerExtraPlayer * (math.max(1, players) - 1)
end

function Party.SpawnMult(rules: Types.PartyRules, players: number): number
	return 1 + rules.spawnPerExtraPlayer * (math.max(1, players) - 1)
end

function Party.BossHpMult(rules: Types.PartyRules, players: number): number
	return 1 + rules.bossHpPerExtraPlayer * (math.max(1, players) - 1)
end

-- Revive progress: grows while at least one living teammate stands in range, drains otherwise.
-- Returns the new progress (seconds) and whether the revive completed.
function Party.ReviveStep(rules: Types.PartyRules, progress: number, dt: number, helpers: number): (number, boolean)
	if helpers > 0 then
		progress += dt
	else
		progress = math.max(0, progress - dt)
	end
	if progress >= rules.reviveSeconds then
		return 0, true
	end
	return progress, false
end

function Party.SharedXp(rules: Types.PartyRules, value: number): number
	return value * rules.xpShare
end

-- Defeat when nobody is left standing (players who left count as dead).
function Party.AllDown(aliveFlags: { boolean }): boolean
	for _, alive in aliveFlags do
		if alive then
			return false
		end
	end
	return true
end

return Party
