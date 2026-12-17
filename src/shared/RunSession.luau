--!strict
-- Port of Unity RunSession: the rules of one run (time, HP, XP, cards, kills, gold). No Instances.
local Types = require(script.Parent.Types)
local Stats = require(script.Parent.Stats)
local Damage = require(script.Parent.Damage)
local XpCurve = require(script.Parent.XpCurve)
local Upgrades = require(script.Parent.Upgrades)
local WaveDirector = require(script.Parent.WaveDirector)
local Lookup = require(script.Parent.Lookup)
local Meta = require(script.Parent.Meta)
local Constants = require(script.Parent.Constants)

local RunSession = {}
RunSession.__index = RunSession

export type Session = {
	content: Types.Content,
	rng: Types.Rng,
	stats: Stats.Sheet,
	hero: Types.Hero,
	waves: WaveDirector.Director,
	owned: { [string]: number },
	state: string, -- Playing | LevelUp | Paused | BossIntro | Victory | Death
	time: number,
	hp: number,
	level: number,
	xp: number,
	kills: number,
	gold: number,
	bossesKilled: number,
	invulnerableLeft: number,
	choices: { Types.Card },
	resumeState: string,
	bossIntroLeft: number,
	pendingLevelUps: number,
	onState: ((string) -> ())?,
	onBossDue: ((number) -> ())?,
	onHeroHurt: ((number) -> ())?,
	onLevelUp: ((number) -> ())?,
	[any]: any,
}

function RunSession.new(content: Types.Content, profile: Meta.Profile?, rng: Types.Rng, heroId: string?): Session
	local stats = Stats.new()
	local hero = Lookup.heroOrDefault(content, heroId)
	Stats.SetBase(stats, "MaxHp", hero.maxHp)
	Stats.SetBase(stats, "MoveSpeed", hero.moveSpeed)
	Stats.SetBase(stats, "Armor", hero.armor)
	Stats.SetBase(stats, "CritChance", hero.critChance)
	if profile then
		Meta.ApplyTo(profile, stats, content)
	end
	local self = setmetatable({
		content = content,
		rng = rng,
		stats = stats,
		hero = hero,
		waves = WaveDirector.new(content),
		owned = { [hero.startingWeaponId] = 1 },
		state = "Playing",
		time = 0,
		hp = Stats.Get(stats, "MaxHp"),
		level = 1,
		xp = 0,
		kills = 0,
		gold = 0,
		bossesKilled = 0,
		invulnerableLeft = 0,
		choices = {},
		resumeState = "Playing",
		bossIntroLeft = 0,
		pendingLevelUps = 0,
	}, RunSession)
	return self :: any
end

function RunSession.MaxHp(self: Session): number
	return Stats.Get(self.stats, "MaxHp")
end

function RunSession.XpToNext(self: Session): number
	return XpCurve.XpToNext(self.level)
end

function RunSession.IsFinished(self: Session): boolean
	return self.state == "Victory" or self.state == "Death"
end

function RunSession.GetLevel(self: Session, id: string): number
	return self.owned[id] or 0
end

local function setState(self: Session, state: string)
	if self.state == state then
		return
	end
	self.state = state
	if self.onState then
		self.onState(state)
	end
end

local function beginLevelUp(self: Session)
	self.choices = Upgrades.Roll(self.content, self.owned, 3, self.rng)
	setState(self, "LevelUp")
	if self.onLevelUp then
		self.onLevelUp(self.level)
	end
end

function RunSession.Tick(self: Session, dt: number)
	if self.state == "BossIntro" then
		self.bossIntroLeft -= dt
		if self.bossIntroLeft <= 0 then
			setState(self, "Playing")
		end
		return
	end
	if self.state ~= "Playing" then
		return
	end
	if self.pendingLevelUps > 0 then
		beginLevelUp(self)
		return
	end
	local previous = self.time
	self.time += dt
	self.invulnerableLeft = math.max(0, self.invulnerableLeft - dt)
	local regen = Stats.Get(self.stats, "Regen")
	local maxHp = RunSession.MaxHp(self)
	if regen > 0 and self.hp < maxHp then
		self.hp = math.min(maxHp, self.hp + regen * dt)
	end
	local boss = self.waves:BossDue(previous, self.time)
	if boss > 0 then
		self.bossIntroLeft = Constants.BOSS_INTRO_SECONDS
		setState(self, "BossIntro")
		if self.onBossDue then
			self.onBossDue(boss)
		end
	end
	if self.time >= self.content.runLengthSeconds then
		setState(self, "Victory")
	end
end

function RunSession.TryDamageHero(self: Session, raw: number): boolean
	if RunSession.IsFinished(self) or self.invulnerableLeft > 0 then
		return false
	end
	local dmg = Damage.Incoming(raw, Stats.Get(self.stats, "Armor"))
	self.hp = math.max(0, self.hp - dmg)
	self.invulnerableLeft = Constants.INVULNERABILITY_SECONDS
	if self.onHeroHurt then
		self.onHeroHurt(dmg)
	end
	if self.hp <= 0 then
		setState(self, "Death")
	end
	return true
end

function RunSession.Heal(self: Session, fraction: number)
	local maxHp = RunSession.MaxHp(self)
	self.hp = math.min(maxHp, self.hp + maxHp * fraction)
end

function RunSession.AddGold(self: Session, amount: number)
	self.gold += math.max(0, amount)
end

function RunSession.RegisterKill(self: Session)
	self.kills += 1
end

function RunSession.RegisterBossKill(self: Session, bossNumber: number)
	self.bossesKilled += 1
	if bossNumber == #self.content.bossTimes and not RunSession.IsFinished(self) then
		setState(self, "Victory")
	end
end

function RunSession.AddXp(self: Session, amount: number)
	if RunSession.IsFinished(self) or amount <= 0 then
		return
	end
	self.xp += amount
	while self.xp >= RunSession.XpToNext(self) do
		self.xp -= RunSession.XpToNext(self)
		self.level += 1
		self.pendingLevelUps += 1
	end
	if self.pendingLevelUps > 0 and self.state == "Playing" then
		beginLevelUp(self)
	end
end

function RunSession.Pause(self: Session)
	if self.state == "Playing" or self.state == "BossIntro" then
		self.resumeState = self.state
		setState(self, "Paused")
	end
end

function RunSession.Resume(self: Session)
	if self.state == "Paused" then
		setState(self, self.resumeState)
	end
end

-- index is 1-based.
function RunSession.Choose(self: Session, index: number)
	if self.state ~= "LevelUp" or index < 1 or index > #self.choices then
		return
	end
	local card = self.choices[index]
	if card.kind == "Weapon" then
		self.owned[card.id] = card.newLevel
	elseif card.kind == "Passive" then
		self.owned[card.id] = card.newLevel
		local def = assert(Lookup.passive(self.content, card.id))
		local oldMax = RunSession.MaxHp(self)
		Stats.Set(self.stats, "passive:" .. def.id, def.stat, def.kind, def.perLevel * card.newLevel)
		if def.stat == "MaxHp" then
			self.hp += RunSession.MaxHp(self) - oldMax
		end
	elseif card.kind == "Heal" then
		RunSession.Heal(self, Constants.HEAL_FRACTION)
	elseif card.kind == "Gold" then
		RunSession.AddGold(self, Constants.FALLBACK_GOLD)
	end
	self.choices = {}
	self.pendingLevelUps -= 1
	if self.pendingLevelUps > 0 then
		beginLevelUp(self)
	else
		setState(self, "Playing")
	end
end

-- Brings a dead hero back (co-op revive). Only valid from the Death state.
function RunSession.Revive(self: Session, hpFraction: number, invulnerableSeconds: number)
	if self.state ~= "Death" then
		return
	end
	self.hp = math.max(1, RunSession.MaxHp(self) * hpFraction)
	self.invulnerableLeft = invulnerableSeconds
	self.state = "Playing"
	if self.pendingLevelUps > 0 then
		beginLevelUp(self)
	elseif self.onState then
		self.onState("Playing")
	end
end

function RunSession.Summary(self: Session): Types.RunSummary
	return {
		durationSeconds = self.time,
		kills = self.kills,
		level = self.level,
		gold = self.gold,
		bossesKilled = self.bossesKilled,
		victory = self.state == "Victory",
		heroId = self.hero.id,
	}
end

return RunSession
