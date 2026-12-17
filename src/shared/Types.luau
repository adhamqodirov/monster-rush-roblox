--!strict
export type Rng = { NextFloat: (self: Rng) -> number, NextInt: (self: Rng, maxExclusive: number) -> number }
export type WeaponLevel = {
	damage: number,
	cooldown: number,
	count: number,
	pierce: number,
	area: number,
	speed: number,
	chains: number,
}
export type Weapon = { id: string, nameKey: string, descKey: string, levels: { WeaponLevel } }
export type Passive = {
	id: string,
	nameKey: string,
	descKey: string,
	stat: string,
	kind: string,
	perLevel: number,
	maxLevel: number,
}
export type Enemy = {
	id: string,
	behavior: string,
	hp: number,
	speed: number,
	damage: number,
	radius: number,
	xpTier: number,
	goldChance: number,
	knockbackResist: number,
	isBoss: boolean,
}
export type Wave = { startSec: number, spawnPerSec: number, hpMult: number, damageMult: number, weights: { number } }
export type ShopUpgrade = {
	id: string,
	nameKey: string,
	stat: string,
	kind: string,
	perLevel: number,
	maxLevel: number,
	baseCost: number,
	costGrowth: number,
}
export type Hero = {
	id: string,
	nameKey: string,
	descKey: string,
	startingWeaponId: string,
	maxHp: number,
	moveSpeed: number,
	armor: number,
	critChance: number,
}
export type PartyRules = {
	maxPlayers: number,
	hpPerExtraPlayer: number,
	spawnPerExtraPlayer: number,
	bossHpPerExtraPlayer: number,
	xpShare: number,
	xpShareRange: number,
	reviveSeconds: number,
	reviveRadius: number,
	reviveHpFraction: number,
	reviveInvulnSeconds: number,
	levelUpInvulnSeconds: number,
	spawnHalfWidth: number,
	spawnUp: number,
	spawnDown: number,
	snapshotHz: number,
	resultsSeconds: number,
	maxUnits: number,
}
export type Content = {
	party: PartyRules,
	runLengthSeconds: number,
	maxAliveEnemies: number,
	bossTimes: { number },
	bossEnemyIndex: { number },
	swarmFirstSec: number,
	swarmIntervalSec: number,
	swarmDurationSec: number,
	swarmRateMultiplier: number,
	swarmEnemyIndex: number,
	weapons: { Weapon },
	passives: { Passive },
	enemies: { Enemy },
	waves: { Wave },
	shop: { ShopUpgrade },
	heroes: { Hero },
}
export type Card = { kind: string, id: string, newLevel: number }
export type RunSummary = {
	runId: string?,
	durationSeconds: number,
	kills: number,
	level: number,
	gold: number,
	bossesKilled: number,
	victory: boolean,
	heroId: string?,
}
return {}
