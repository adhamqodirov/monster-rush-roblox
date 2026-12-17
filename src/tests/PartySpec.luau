--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Content = require(Shared.Content)
local Party = require(Shared.Party)
local Wire = require(Shared.Wire)
local Rng = require(Shared.Rng)
local RunSession = require(Shared.RunSession)
local WaveDirector = require(Shared.WaveDirector)

local S = {}
local R = Content.party

function S.scaling_solo_is_identity(t)
	t.near(Party.HpMult(R, 1), 1, 1e-9)
	t.near(Party.SpawnMult(R, 1), 1, 1e-9)
	t.near(Party.BossHpMult(R, 1), 1, 1e-9)
end

function S.scaling_four_players(t)
	t.near(Party.HpMult(R, 4), 2.8, 1e-9)
	t.near(Party.SpawnMult(R, 4), 2.2, 1e-9)
	t.near(Party.BossHpMult(R, 4), 4, 1e-9)
end

function S.revive_needs_full_time(t)
	local p, done = 0, false
	for _ = 1, 29 do
		p, done = Party.ReviveStep(R, p, 0.1, 1)
		t.ok(not done, "not yet")
	end
	p, done = Party.ReviveStep(R, p, 0.2, 1)
	t.ok(done, "revived after 3s")
	t.eq(p, 0)
end

function S.revive_drains_when_alone(t)
	local p = Party.ReviveStep(R, 0, 2, 1)
	t.near(p, 2, 1e-9)
	p = Party.ReviveStep(R, p, 1.5, 0)
	t.near(p, 0.5, 1e-9)
	p = Party.ReviveStep(R, p, 5, 0)
	t.eq(p, 0)
end

function S.two_helpers_do_not_speed_up(t)
	local p = Party.ReviveStep(R, 0, 1, 3)
	t.near(p, 1, 1e-9)
end

function S.all_down(t)
	t.ok(Party.AllDown({ false, false }))
	t.ok(not Party.AllDown({ false, true }))
end

function S.revive_restores_state(t)
	local s = RunSession.new(Content, nil, Rng.new(1), "wizard")
	s.hp = 1
	s:TryDamageHero(50)
	t.eq(s.state, "Death")
	RunSession.Revive(s, R.reviveHpFraction, R.reviveInvulnSeconds)
	t.eq(s.state, "Playing")
	t.near(s.hp, 40, 1e-6)
	t.ok(not s:TryDamageHero(10), "invulnerable after revive")
end

function S.revive_ignored_when_alive(t)
	local s = RunSession.new(Content, nil, Rng.new(1), "wizard")
	s.hp = 5
	RunSession.Revive(s, 1, 1)
	t.eq(s.hp, 5)
end

function S.card_validation(t)
	local s = RunSession.new(Content, nil, Rng.new(3), "wizard")
	s:Choose(1) -- not in LevelUp: ignored
	t.eq(s.level, 1)
	s:AddXp(5)
	t.eq(s.state, "LevelUp")
	s:Choose(0)
	s:Choose(4)
	s:Choose(-1)
	t.eq(s.state, "LevelUp", "bad indexes ignored")
	s:Choose(2)
	t.eq(s.state, "Playing")
	s:Choose(1)
	t.eq(s.state, "Playing", "second choose ignored")
end

function S.boss_phase_timings(t)
	local w = WaveDirector.new(Content)
	t.eq(w:BossDue(299.9, 300), 1)
	t.eq(w:BossDue(539.9, 540.1), 2)
	t.eq(w:BossDue(100, 101), 0)
	t.ok(w:IsSwarm(75) and w:IsSwarm(86.9) and not w:IsSwarm(87.1))
	t.ok(w:IsSwarm(165))
end

function S.wire_enemies_roundtrip(t)
	local items = {
		[7] = { def = 3, telegraph = true, x = 12.5, y = -30.25, hp = 35, maxHp = 70, fx = 0, fy = 1, lift = 1.5 },
		[200] = { def = 6, telegraph = false, x = -300, y = 299.9, hp = 1200, maxHp = 1200, fx = -1, fy = 0, lift = 0 },
	}
	local b = Wire.packEnemies(items, { 7, 200 }, 1, 2, 70000)
	t.ok(buffer.len(b) <= 900)
	local got = {}
	local seq = Wire.unpackEnemies(b, function(id, def, tele, x, y, hp, face, lift)
		got[id] = { def, tele, x, y, hp, face, lift }
	end)
	t.eq(seq, 70000 % 65536)
	t.eq(got[7][1], 3)
	t.eq(got[7][2], true)
	t.near(got[7][3], 12.5, 0.02)
	t.near(got[7][4], -30.25, 0.02)
	t.near(got[7][5], 0.5, 0.01)
	t.near(got[7][6], math.pi / 2, 0.03)
	t.near(got[7][7], 1.5, 0.05)
	t.eq(got[200][2], false)
	t.near(got[200][3], -300, 0.02)
end

function S.wire_packet_sizes(t)
	local items, list = {}, {}
	for i = 1, Wire.MAX_ENEMIES do
		items[i] = { def = 1, telegraph = false, x = 0, y = 0, hp = 1, maxHp = 1, fx = 1, fy = 0, lift = 0 }
		list[i] = i
	end
	t.ok(buffer.len(Wire.packEnemies(items, list, 1, Wire.MAX_ENEMIES, 1)) <= 900)
	local proj = {}
	for i = 1, Wire.MAX_PROJECTILES do
		proj[i] = { kind = 1, x = 0, y = 0, vx = 1, vy = 0 }
		list[i] = i
	end
	t.ok(buffer.len(Wire.packProjectiles(proj, list, 1, Wire.MAX_PROJECTILES, 1)) <= 900)
	t.ok(8 + 4 * Wire.PLAYER_STRIDE <= 900)
	local pk = {}
	for i = 1, Wire.MAX_PICKUPS do
		pk[i] = { x = 0, y = 0 }
		list[i] = i
	end
	t.ok(buffer.len(Wire.packPickups(pk, list, 1, Wire.MAX_PICKUPS, 1)) <= 900)
end

function S.wire_projectiles_and_players(t)
	local items = { [1] = { kind = 2, x = 5, y = -5, vx = 0, vy = -15 } }
	local b = Wire.packProjectiles(items, { 1 }, 1, 1, 3)
	Wire.unpackProjectiles(b, function(kind, x, y, speed, dir)
		t.eq(kind, 2)
		t.near(x, 5, 0.02)
		t.near(y, -5, 0.02)
		t.near(speed, 15, 0.13)
		t.near(dir, -math.pi / 2, 0.03)
	end)
	local pb = Wire.packPlayers(
		{ { slot = 2, ghost = true, left = false, hp01 = 0.5, axeCount = 3, axeAngle = 90, auraRadius = 1.6 } },
		9,
		123.5
	)
	local seq, time = Wire.unpackPlayers(pb, function(slot, ghost, left, hp, axes, ang, aura)
		t.eq(slot, 2)
		t.eq(ghost, true)
		t.eq(left, false)
		t.near(hp, 0.5, 0.01)
		t.eq(axes, 3)
		t.near(ang, 90, 1.5)
		t.near(aura, 1.6, 0.05)
	end)
	t.eq(seq, 9)
	t.near(time, 123.5, 0.01)
end

return S
