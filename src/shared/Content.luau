--!strict
-- Port of Unity DefaultContent.cs. Every balance number of the game lives here.
local Types = require(script.Parent.Types)

local function L(damage, cooldown, count, pierce, area, speed, chains): Types.WeaponLevel
	return {
		damage = damage,
		cooldown = cooldown,
		count = count,
		pierce = pierce,
		area = area,
		speed = speed,
		chains = chains or 0,
	}
end

local function hero(id, weapon, hp, speed, armor, crit): Types.Hero
	return {
		id = id,
		nameKey = "hero." .. id,
		descKey = "hero." .. id .. ".desc",
		startingWeaponId = weapon,
		maxHp = hp,
		moveSpeed = speed,
		armor = armor,
		critChance = crit,
	}
end

local function passive(id, stat, kind, perLevel): Types.Passive
	return {
		id = id,
		nameKey = "passive." .. id,
		descKey = "passive." .. id .. ".desc",
		stat = stat,
		kind = kind,
		perLevel = perLevel,
		maxLevel = 5,
	}
end

local function enemy(id, behavior, hp, speed, damage, radius, tier, gold, resist): Types.Enemy
	return {
		id = id,
		behavior = behavior,
		hp = hp,
		speed = speed,
		damage = damage,
		radius = radius,
		xpTier = tier,
		goldChance = gold,
		knockbackResist = resist,
		isBoss = behavior == "BossSlime" or behavior == "BossNecromancer",
	}
end

local function wave(start, rate, hp, dmg, ...): Types.Wave
	return { startSec = start, spawnPerSec = rate, hpMult = hp, damageMult = dmg, weights = { ... } }
end

local function shop(id, stat, kind, perLevel, cost): Types.ShopUpgrade
	return {
		id = id,
		nameKey = "shop." .. id,
		stat = stat,
		kind = kind,
		perLevel = perLevel,
		maxLevel = 5,
		baseCost = cost,
		costGrowth = 1.8,
	}
end

local Content: Types.Content = {
	party = {
		maxPlayers = 4,
		hpPerExtraPlayer = 0.6, -- enemy HP x (1 + 0.6 * (players - 1))
		spawnPerExtraPlayer = 0.4, -- spawn rate x (1 + 0.4 * (players - 1))
		bossHpPerExtraPlayer = 1, -- boss HP x players
		xpShare = 0.5, -- teammates in range get this share of a picked-up gem
		xpShareRange = 12,
		reviveSeconds = 3,
		reviveRadius = 1.8,
		reviveHpFraction = 0.4,
		reviveInvulnSeconds = 2,
		levelUpInvulnSeconds = 1.5,
		spawnHalfWidth = 11, -- server-side stand-in for the camera frustum, in sim units
		spawnUp = 15,
		spawnDown = 10,
		snapshotHz = 12,
		resultsSeconds = 12,
		maxUnits = 500, -- arena half-size the wire format can encode
	},
	runLengthSeconds = 600,
	maxAliveEnemies = 150,
	bossTimes = { 300, 540 },
	bossEnemyIndex = { 6, 7 }, -- 1-based indices into enemies (boss_slime, boss_necromancer)
	swarmFirstSec = 75,
	swarmIntervalSec = 90,
	swarmDurationSec = 12,
	swarmRateMultiplier = 2.5,
	swarmEnemyIndex = 2, -- bat (1-based)
	heroes = {
		hero("wizard", "magic_bolt", 100, 4.2, 0, 0.05),
		hero("knight", "axes", 140, 3.7, 2, 0.05),
		hero("ranger", "piercing_arrow", 80, 4.8, 0, 0.12),
	},
	weapons = {
		{
			id = "magic_bolt",
			nameKey = "weapon.bolt",
			descKey = "weapon.bolt.desc",
			levels = {
				L(10, 1.00, 1, 0, 0, 9),
				L(12, 0.90, 2, 0, 0, 9),
				L(14, 0.85, 2, 1, 0, 10),
				L(17, 0.80, 3, 1, 0, 10),
				L(21, 0.70, 4, 2, 0, 11),
			},
		},
		{
			id = "axes",
			nameKey = "weapon.axes",
			descKey = "weapon.axes.desc",
			levels = {
				L(8, 0.5, 2, 0, 1.6, 160),
				L(10, 0.5, 2, 0, 1.7, 175),
				L(12, 0.45, 3, 0, 1.8, 185),
				L(14, 0.45, 3, 0, 1.95, 200),
				L(18, 0.4, 4, 0, 2.1, 220),
			},
		},
		{
			id = "lightning",
			nameKey = "weapon.lightning",
			descKey = "weapon.lightning.desc",
			levels = {
				L(14, 1.6, 1, 0, 3, 0, 2),
				L(17, 1.5, 1, 0, 3, 0, 3),
				L(20, 1.4, 2, 0, 3.2, 0, 3),
				L(24, 1.3, 2, 0, 3.4, 0, 4),
				L(30, 1.1, 3, 0, 3.6, 0, 5),
			},
		},
		{
			id = "aura",
			nameKey = "weapon.aura",
			descKey = "weapon.aura.desc",
			levels = {
				L(5, 1.0, 1, 0, 1.6, 0),
				L(6, 0.9, 1, 0, 1.8, 0),
				L(8, 0.8, 1, 0, 2.0, 0),
				L(10, 0.7, 1, 0, 2.2, 0),
				L(13, 0.6, 1, 0, 2.5, 0),
			},
		},
		{
			id = "piercing_arrow",
			nameKey = "weapon.arrow",
			descKey = "weapon.arrow.desc",
			levels = {
				L(11, 0.85, 1, 2, 0, 15),
				L(13, 0.80, 2, 2, 0, 15),
				L(16, 0.75, 2, 3, 0, 16),
				L(19, 0.70, 3, 3, 0, 16),
				L(23, 0.60, 3, 5, 0, 17),
			},
		},
	},
	passives = {
		passive("max_hp", "MaxHp", "PercentAdd", 0.12),
		passive("move_speed", "MoveSpeed", "PercentAdd", 0.07),
		passive("magnet", "Magnet", "PercentAdd", 0.3),
		passive("might", "Might", "Flat", 0.1),
		passive("haste", "Haste", "Flat", 0.08),
	},
	enemies = {
		enemy("slime", "Walker", 12, 1.6, 6, 0.38, 1, 0.03, 0),
		enemy("bat", "ZigZag", 6, 3.1, 4, 0.30, 1, 0.02, 0),
		enemy("golem", "Tank", 70, 0.95, 14, 0.62, 2, 0.12, 0.8),
		enemy("archer", "Archer", 14, 1.4, 5, 0.36, 2, 0.08, 0.2),
		enemy("charger", "Charger", 28, 1.8, 12, 0.5, 2, 0.10, 0.4),
		enemy("boss_slime", "BossSlime", 1200, 1.3, 20, 1.5, 3, 1, 0.95),
		enemy("boss_necromancer", "BossNecromancer", 2600, 1.1, 20, 0.9, 3, 1, 0.95),
	},
	-- 7 weights per wave: slime bat golem archer charger boss boss
	waves = {
		wave(0, 0.9, 1.0, 1.0, 1, 0, 0, 0, 0, 0, 0),
		wave(30, 1.5, 1.1, 1.0, 1, 0.4, 0, 0, 0, 0, 0),
		wave(60, 2.1, 1.35, 1.05, 1, 0.6, 0.1, 0, 0, 0, 0),
		wave(120, 2.7, 1.8, 1.1, 1, 0.6, 0.2, 0.25, 0, 0, 0),
		wave(180, 3.2, 2.3, 1.2, 1, 0.6, 0.3, 0.3, 0.15, 0, 0),
		wave(240, 3.7, 2.9, 1.3, 0.9, 0.6, 0.4, 0.35, 0.25, 0, 0),
		wave(300, 3.0, 3.4, 1.4, 0.8, 0.5, 0.4, 0.35, 0.3, 0, 0),
		wave(360, 4.0, 4.0, 1.5, 0.8, 0.6, 0.5, 0.4, 0.35, 0, 0),
		wave(420, 4.4, 4.7, 1.6, 0.7, 0.6, 0.55, 0.45, 0.4, 0, 0),
		wave(480, 4.8, 5.5, 1.75, 0.7, 0.6, 0.6, 0.5, 0.45, 0, 0),
		wave(540, 5.2, 6.4, 1.9, 0.6, 0.6, 0.6, 0.5, 0.5, 0, 0),
	},
	shop = {
		shop("max_hp", "MaxHp", "Flat", 12, 50),
		shop("might", "Might", "Flat", 0.05, 80),
		shop("armor", "Armor", "Flat", 1, 70),
		shop("move_speed", "MoveSpeed", "PercentAdd", 0.04, 60),
		shop("regen", "Regen", "Flat", 0.25, 90),
	},
}

return Content
