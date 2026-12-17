--!strict
-- Ports of the Unity EditMode tests (same expected numbers).
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Content = require(Shared.Content)
local Stats = require(Shared.Stats)
local Damage = require(Shared.Damage)
local XpCurve = require(Shared.XpCurve)
local Upgrades = require(Shared.Upgrades)
local WaveDirector = require(Shared.WaveDirector)
local Runs = require(Shared.Runs)
local Meta = require(Shared.Meta)
local Rng = require(Shared.Rng)
local RunSession = require(Shared.RunSession)

local S = {}

function S.stats_stack(t)
	local s = Stats.new()
	Stats.SetBase(s, "MaxHp", 100)
	Stats.Add(s, "a", "MaxHp", "Flat", 20)
	Stats.Add(s, "b", "MaxHp", "PercentAdd", 0.10)
	Stats.Add(s, "c", "MaxHp", "PercentAdd", 0.20)
	Stats.Add(s, "d", "MaxHp", "Multiply", 1.5)
	t.near(Stats.Get(s, "MaxHp"), 234, 0.001)
end
function S.stats_set_replaces(t)
	local s = Stats.new()
	Stats.Set(s, "passive:might", "Might", "Flat", 0.1)
	Stats.Set(s, "passive:might", "Might", "Flat", 0.2)
	t.near(Stats.Get(s, "Might"), 0.2, 0.0001)
end
function S.stats_remove_source(t)
	local s = Stats.new()
	Stats.Add(s, "x", "Armor", "Flat", 2)
	Stats.Add(s, "y", "Armor", "Flat", 3)
	Stats.RemoveSource(s, "x")
	t.near(Stats.Get(s, "Armor"), 3, 0.0001)
end
function S.haste(t)
	local s = Stats.new()
	Stats.Add(s, "h", "Haste", "Flat", 0.5)
	t.near(Stats.CooldownScale(s), 1 / 1.5, 0.0001)
end
function S.outgoing_might_no_crit(t)
	local rng = Rng.new(1)
	for _ = 1, 100 do
		local a, c = Damage.Outgoing(10, 0.5, 0, rng)
		t.near(a, 15, 0.001)
		t.ok(not c)
	end
end
function S.outgoing_full_crit(t)
	local a, c = Damage.Outgoing(10, 0, 1, Rng.new(2))
	t.ok(c)
	t.near(a, 20, 0.001)
end
function S.crit_rate(t)
	local rng, crits = Rng.new(7), 0
	for _ = 1, 20000 do
		local _, c = Damage.Outgoing(1, 0, 0.25, rng)
		if c then
			crits += 1
		end
	end
	t.near(crits, 5000, 300)
end
function S.incoming(t)
	t.near(Damage.Incoming(10, 0), 10, 0.001)
	t.near(Damage.Incoming(10, 4), 6, 0.001)
	t.near(Damage.Incoming(10, 50), 1, 0.001)
end
function S.xp_curve(t)
	t.eq(XpCurve.XpToNext(1), 5)
	local prev = 0
	for level = 1, 40 do
		local need = XpCurve.XpToNext(level)
		t.ok(need > prev)
		prev = need
		local total = XpCurve.TotalXpForLevel(level)
		t.eq(XpCurve.LevelFromTotalXp(total), level)
		if level > 1 then
			t.eq(XpCurve.LevelFromTotalXp(total - 1), level - 1)
		end
	end
end
function S.roll_three_distinct(t)
	local cards = Upgrades.Roll(Content, {}, 3, Rng.new(3))
	t.eq(#cards, 3)
	t.ok(cards[1].id ~= cards[2].id and cards[2].id ~= cards[3].id and cards[1].id ~= cards[3].id)
end
function S.roll_excludes_maxed(t)
	local owned = {}
	for _, w in Content.weapons do
		owned[w.id] = #w.levels
	end
	for seed = 0, 49 do
		for _, c in Upgrades.Roll(Content, owned, 3, Rng.new(seed)) do
			t.ok(c.kind ~= "Weapon")
		end
	end
end
function S.roll_slots_full(t)
	local owned = { magic_bolt = 1, axes = 1, lightning = 1, aura = 1 }
	for seed = 0, 49 do
		for _, c in Upgrades.Roll(Content, owned, 3, Rng.new(seed)) do
			if c.kind == "Weapon" then
				t.ok(c.newLevel > 1)
			end
		end
	end
end
function S.roll_fallback(t)
	local owned = {}
	for _, w in Content.weapons do
		owned[w.id] = #w.levels
	end
	for _, p in Content.passives do
		owned[p.id] = p.maxLevel
	end
	local cards = Upgrades.Roll(Content, owned, 3, Rng.new(1))
	t.eq(#cards, 2)
	t.eq(cards[1].kind, "Heal")
	t.eq(cards[2].kind, "Gold")
end
function S.roll_deterministic(t)
	local a = Upgrades.Roll(Content, {}, 3, Rng.new(99))
	local b = Upgrades.Roll(Content, {}, 3, Rng.new(99))
	for i = 1, 3 do
		t.eq(a[i].id, b[i].id)
	end
end
function S.content_consistent(t)
	for _, w in Content.waves do
		t.eq(#w.weights, #Content.enemies)
	end
end
function S.spawn_rate_grows(t)
	local d = WaveDirector.new(Content)
	t.ok(d:Evaluate(0).spawnPerSec < d:Evaluate(200).spawnPerSec)
	t.ok(d:Evaluate(200).spawnPerSec < d:Evaluate(580).spawnPerSec)
	t.ok(d:Evaluate(0).hpMult < d:Evaluate(580).hpMult)
end
function S.swarm_windows(t)
	local d = WaveDirector.new(Content)
	t.ok(not d:IsSwarm(10))
	t.ok(d:IsSwarm(Content.swarmFirstSec + 1))
	t.ok(not d:IsSwarm(Content.swarmFirstSec + Content.swarmDurationSec + 1))
	t.ok(d:IsSwarm(Content.swarmFirstSec + Content.swarmIntervalSec + 1))
	t.ok(d:Evaluate(Content.swarmFirstSec + 1).spawnPerSec > d:Evaluate(Content.swarmFirstSec + 20).spawnPerSec)
end
function S.spawn_count(t)
	local d = WaveDirector.new(Content)
	local total = 0
	for _ = 1, 600 do
		total += d:SpawnCount(1, 1 / 60, 0)
	end
	t.ok(total >= 8 and total <= 20, "total " .. total)
	t.eq(d:SpawnCount(100, 1, Content.maxAliveEnemies), 0)
	t.ok(d:SpawnCount(500, 5, Content.maxAliveEnemies - 3) <= 3)
end
function S.pick_enemy_early(t)
	local d, rng = WaveDirector.new(Content), Rng.new(5)
	for _ = 1, 200 do
		t.eq(d:PickEnemy(10, rng), 1)
	end
end
function S.pick_enemy_mix(t)
	local d, rng, seen, n = WaveDirector.new(Content), Rng.new(11), {}, 0
	for _ = 1, 2000 do
		local e = d:PickEnemy(400, rng)
		t.ok(not Content.enemies[e].isBoss)
		if not seen[e] then
			seen[e] = true
			n += 1
		end
	end
	t.ok(n >= 5)
end
function S.boss_due(t)
	local d = WaveDirector.new(Content)
	t.eq(d:BossDue(100, 101), 0)
	t.eq(d:BossDue(299.99, 300.01), 1)
	t.eq(d:BossDue(300.01, 301), 0)
	t.eq(d:BossDue(539, 541), 2)
end

local function good()
	return { durationSeconds = 300, kills = 900, level = 14, gold = 120, bossesKilled = 1, victory = false }
end
function S.run_ok(t)
	t.ok((Runs.Validate(good(), Content)))
end
function S.run_victory(t)
	local ok, r = Runs.Validate(
		{ durationSeconds = 600, kills = 2800, level = 30, gold = 400, bossesKilled = 2, victory = true },
		Content
	)
	t.ok(ok, tostring(r))
end
function S.run_cheats(t)
	local cases: { [string]: (any) -> () } = {
		too_long = function(s)
			s.durationSeconds = 900
		end,
		too_many_kills = function(s)
			s.kills = 50000
		end,
		level_unreachable = function(s)
			s.level = 99
		end,
		gold_too_high = function(s)
			s.gold = 999999
		end,
		victory_too_early = function(s)
			s.victory, s.durationSeconds, s.kills, s.level, s.gold, s.bossesKilled = true, 60, 50, 3, 0, 0
		end,
		too_many_bosses = function(s)
			s.bossesKilled = 5
		end,
		negative_values = function(s)
			s.kills = -1
		end,
	}
	for reason, mutate in cases do
		local s = good()
		mutate(s)
		local ok, r = Runs.Validate(s, Content)
		t.ok(not ok, reason)
		t.eq(r, reason)
	end
end
function S.run_null_and_score(t)
	local _, r = Runs.Validate(nil, Content)
	t.eq(r, "missing_summary")
	t.eq(Runs.Score(good()), 300900)
end
function S.hero_validation(t)
	local run: any = { durationSeconds = 60, kills = 20, level = 2, gold = 5, bossesKilled = 0, victory = false }
	t.ok((Runs.Validate(run, Content)))
	run.heroId = "knight"
	t.ok((Runs.Validate(run, Content)))
	run.heroId = "god_mode"
	local ok, r = Runs.Validate(run, Content)
	t.ok(not ok)
	t.eq(r, "unknown_hero")
end
function S.shop_cost_rises(t)
	local def = Content.shop[1]
	for l = 0, def.maxLevel - 2 do
		t.ok(Meta.Cost(def, l) < Meta.Cost(def, l + 1))
	end
end
function S.try_buy(t)
	local p = Meta.newProfile()
	p.gold = 1000
	local cost = Meta.Cost(Content.shop[1], 0)
	t.eq(Meta.TryBuy(p, Content, "max_hp"), "Bought")
	t.eq(p.gold, 1000 - cost)
	t.eq(p.levels.max_hp, 1)
	local q = Meta.newProfile()
	t.eq(Meta.TryBuy(q, Content, "nope"), "UnknownUpgrade")
	t.eq(Meta.TryBuy(q, Content, "max_hp"), "NotEnoughGold")
	q.gold = 100000
	q.levels.max_hp = 5
	t.eq(Meta.TryBuy(q, Content, "max_hp"), "MaxLevel")
end
function S.shop_applies(t)
	local p = Meta.newProfile()
	p.levels.max_hp = 3
	local st = Stats.new()
	Meta.ApplyTo(p, st, Content)
	t.near(Stats.Get(st, "MaxHp"), 136, 0.001)
end
function S.rng_deterministic(t)
	local a, b = Rng.new(42), Rng.new(42)
	for _ = 1, 1000 do
		local x = a:NextFloat()
		t.eq(x, b:NextFloat())
		t.ok(x >= 0 and x < 1)
		local n = a:NextInt(7)
		t.ok(n >= 0 and n <= 6)
		b:NextInt(7)
	end
end
function S.heroes(t)
	t.eq(#Content.heroes, 3)
	local w = RunSession.new(Content, nil, Rng.new(1), "wizard")
	local k = RunSession.new(Content, nil, Rng.new(1), "knight")
	local r = RunSession.new(Content, nil, Rng.new(1), "ranger")
	t.ok(RunSession.MaxHp(k) > RunSession.MaxHp(w))
	t.ok(Stats.Get(k.stats, "Armor") > Stats.Get(w.stats, "Armor"))
	t.ok(Stats.Get(k.stats, "MoveSpeed") < Stats.Get(w.stats, "MoveSpeed"))
	t.ok(Stats.Get(r.stats, "MoveSpeed") > Stats.Get(w.stats, "MoveSpeed"))
	t.ok(RunSession.MaxHp(r) < RunSession.MaxHp(w))
	t.eq(RunSession.new(Content, nil, Rng.new(1), "dragon").hero.id, "wizard")
	t.eq(RunSession.Summary(r).heroId, "ranger")
end
function S.session_levelup_flow(t)
	local s = RunSession.new(Content, nil, Rng.new(1), "wizard")
	s:AddXp(5)
	t.eq(s.state, "LevelUp")
	t.eq(s.level, 2)
	t.eq(#s.choices, 3)
	s:Choose(1)
	t.eq(s.state, "Playing")
end
function S.session_death_and_armor(t)
	local s = RunSession.new(Content, nil, Rng.new(1), "knight")
	t.ok(s:TryDamageHero(10))
	t.near(s.hp, 140 - 8, 0.001)
	t.ok(not s:TryDamageHero(10), "invulnerable")
	s:Tick(0.6)
	s.hp = 1
	s:TryDamageHero(50)
	t.eq(s.state, "Death")
end
function S.session_boss_intro(t)
	local s = RunSession.new(Content, nil, Rng.new(1), "wizard")
	s.time = 299.99
	s:Tick(0.02)
	t.eq(s.state, "BossIntro")
	s:Tick(3)
	t.eq(s.state, "Playing")
end

return S
