--!strict
-- All player-facing text: { English, Russian }.
local Loc = {}
Loc.language = 1 -- 1 = EN, 2 = RU

local T: { [string]: { string } } = {
	["menu.title"] = { "MONSTER RUSH", "МОНСТР РАШ" },
	["menu.subtitle"] = { "SURVIVE THE NIGHT", "ПЕРЕЖИВИ НОЧЬ" },
	["menu.play"] = { "PLAY", "ИГРАТЬ" },
	["menu.settings"] = { "SETTINGS", "НАСТРОЙКИ" },
	["menu.upgrades"] = { "UPGRADES", "УЛУЧШЕНИЯ" },
	["menu.leaderboard"] = { "LEADERBOARD", "РЕЙТИНГ" },
	["common.back"] = { "BACK", "НАЗАД" },
	["settings.sound"] = { "Sound effects", "Звуки" },
	["settings.language"] = { "Language", "Язык" },
	["pause.title"] = { "PAUSED", "ПАУЗА" },
	["pause.resume"] = { "RESUME", "ПРОДОЛЖИТЬ" },
	["pause.quit"] = { "QUIT RUN", "ВЫЙТИ ИЗ ЗАБЕГА" },
	["hud.level"] = { "LV %d", "УР %d" },
	["hud.score"] = { "SCORE %d", "СЧЁТ %d" },
	["hud.boss.slime"] = { "GIANT SLIME", "ГИГАНТСКАЯ СЛИЗЬ" },
	["hud.boss.necro"] = { "NECROMANCER", "НЕКРОМАНТ" },
	["banner.boss"] = { "BOSS INCOMING!", "ИДЁТ БОСС!" },
	["banner.swarm"] = { "SWARM!", "РОЙ!" },
	["levelup.title"] = { "LEVEL UP!", "НОВЫЙ УРОВЕНЬ!" },
	["levelup.pick"] = { "Choose an upgrade", "Выбери улучшение" },
	["card.new"] = { "NEW", "НОВОЕ" },
	["card.level"] = { "LV %d", "УР %d" },
	["card.heal"] = { "Healing", "Лечение" },
	["card.heal.desc"] = { "Restore 30% of your health.", "Восстанавливает 30% здоровья." },
	["card.gold"] = { "Gold Pouch", "Мешок золота" },
	["card.gold.desc"] = { "+25 gold for the shop.", "+25 золота для магазина." },
	["weapon.bolt"] = { "Magic Bolt", "Магическая стрела" },
	["weapon.bolt.desc"] = {
		"Homing bolts at the nearest foes.",
		"Самонаводящиеся стрелы в ближайших врагов.",
	},
	["weapon.axes"] = { "Orbiting Axes", "Вращающиеся топоры" },
	["weapon.axes.desc"] = {
		"Blades circle you and shred anything close.",
		"Лезвия кружат вокруг тебя и рубят всё рядом.",
	},
	["weapon.lightning"] = { "Chain Lightning", "Цепная молния" },
	["weapon.lightning.desc"] = {
		"Strikes a foe and leaps between neighbours.",
		"Бьёт врага и перескакивает на соседей.",
	},
	["weapon.aura"] = { "Holy Aura", "Священная аура" },
	["weapon.aura.desc"] = {
		"A pulsing zone that hurts everything inside.",
		"Пульсирующая зона, ранящая всех внутри.",
	},
	["weapon.arrow"] = { "Piercing Arrow", "Пронзающая стрела" },
	["weapon.arrow.desc"] = {
		"Fast arrows that fly straight through enemies.",
		"Быстрые стрелы, летящие сквозь врагов.",
	},
	["passive.max_hp"] = { "Vitality", "Живучесть" },
	["passive.max_hp.desc"] = {
		"+12% max health per level.",
		"+12% к макс. здоровью за уровень.",
	},
	["passive.move_speed"] = { "Swift Boots", "Быстрые сапоги" },
	["passive.move_speed.desc"] = { "+7% move speed per level.", "+7% к скорости за уровень." },
	["passive.magnet"] = { "Magnetism", "Магнетизм" },
	["passive.magnet.desc"] = {
		"+30% pickup radius per level.",
		"+30% к радиусу подбора за уровень.",
	},
	["passive.might"] = { "Might", "Мощь" },
	["passive.might.desc"] = { "+10% damage per level.", "+10% к урону за уровень." },
	["passive.haste"] = { "Haste", "Скорость атаки" },
	["passive.haste.desc"] = {
		"Weapons recharge 8% faster per level.",
		"Оружие перезаряжается на 8% быстрее за уровень.",
	},
	["result.victory"] = { "VICTORY", "ПОБЕДА" },
	["result.defeat"] = { "YOU DIED", "ТЫ ПОГИБ" },
	["result.time"] = { "Time", "Время" },
	["result.kills"] = { "Kills", "Убийства" },
	["result.level"] = { "Level", "Уровень" },
	["result.gold"] = { "Gold earned", "Золота получено" },
	["result.best"] = { "Best score", "Рекорд" },
	["result.newbest"] = { "NEW RECORD!", "НОВЫЙ РЕКОРД!" },
	["result.retry"] = { "TRY AGAIN", "ЕЩЁ РАЗ" },
	["result.menu"] = { "MENU", "МЕНЮ" },
	["shop.title"] = { "UPGRADES", "УЛУЧШЕНИЯ" },
	["shop.max"] = { "MAX", "МАКС" },
	["shop.max_hp"] = { "Tough Skin", "Крепкая шкура" },
	["shop.might"] = { "Strength", "Сила" },
	["shop.armor"] = { "Armor", "Броня" },
	["shop.move_speed"] = { "Fleet Feet", "Лёгкая поступь" },
	["shop.regen"] = { "Regeneration", "Регенерация" },
	["lb.title"] = { "LEADERBOARD", "РЕЙТИНГ" },
	["lb.loading"] = { "Loading...", "Загрузка..." },
	["lb.empty"] = { "No runs yet. Be the first!", "Пока нет забегов. Стань первым!" },
	["lb.unavailable"] = { "Leaderboard unavailable.", "Рейтинг недоступен." },
	["lb.you"] = { "YOU", "ТЫ" },
	["heroes.title"] = { "CHOOSE YOUR HERO", "ВЫБЕРИ ГЕРОЯ" },
	["heroes.start"] = { "START", "В БОЙ" },
	["lobby.title"] = { "PARTY LOBBY", "ЛОББИ ПАТИ" },
	["lobby.hero"] = { "Choose your hero", "Выбери героя" },
	["lobby.ready"] = { "READY", "ГОТОВ" },
	["lobby.unready"] = { "NOT READY", "НЕ ГОТОВ" },
	["lobby.start"] = { "START RUN", "НАЧАТЬ ЗАБЕГ" },
	["lobby.invite"] = { "INVITE FRIENDS", "ПРИГЛАСИТЬ ДРУЗЕЙ" },
	["lobby.waitHost"] = { "Waiting for the host to start", "Ждём, пока хост начнёт" },
	["lobby.waitReady"] = { "Waiting for everyone to be ready", "Ждём, пока все будут готовы" },
	["lobby.solo"] = {
		"Press START to play solo, or invite friends",
		"Жми СТАРТ для соло или позови друзей",
	},
	["lobby.spectate"] = {
		"A run is in progress. You join the next one.",
		"Забег уже идёт. Ты присоединишься к следующему.",
	},
	["lobby.host"] = { "HOST", "ХОСТ" },
	["lobby.loading"] = { "loading...", "загрузка..." },
	["lobby.inviteFail"] = {
		"Invites are not available here.",
		"Приглашения здесь недоступны.",
	},
	["hud.ghost"] = {
		"YOU FELL! A teammate must stand at your body to revive you.",
		"ТЫ ПАЛ! Напарник должен встать рядом с телом.",
	},
	["hud.reviving"] = { "REVIVING %d%%", "ВОЗРОЖДЕНИЕ %d%%" },
	["hud.spectating"] = { "Spectating %s", "Наблюдаешь за %s" },
	["hud.team"] = { "PARTY", "КОМАНДА" },
	["hud.down"] = { "DOWN", "ПАЛ" },
	["result.party"] = { "Party results", "Итоги команды" },
	["result.damage"] = { "Damage", "Урон" },
	["result.back"] = { "Back to lobby in %d...", "Возврат в лобби через %d..." },
	["result.alive"] = { "survived", "выжил" },
	["result.fallen"] = { "fell", "пал" },
	["hero.wizard"] = { "Wizard", "Маг" },
	["hero.wizard.desc"] = {
		"Balanced. Homing magic bolts.",
		"Сбалансированный. Самонаводящиеся стрелы.",
	},
	["hero.knight"] = { "Knight", "Рыцарь" },
	["hero.knight.desc"] = {
		"Tough and armoured, but slow.",
		"Крепкий и бронированный, но медленный.",
	},
	["hero.ranger"] = { "Ranger", "Следопыт" },
	["hero.ranger.desc"] = { "Fast and sharp, but fragile.", "Быстрый и меткий, но хрупкий." },
	["stat.hp"] = { "HEALTH", "ЗДОРОВЬЕ" },
	["stat.speed"] = { "SPEED", "СКОРОСТЬ" },
	["stat.armor"] = { "ARMOR", "БРОНЯ" },
	["stat.crit"] = { "CRIT", "КРИТ" },
}

function Loc.keys(): { [string]: { string } }
	return T
end

function Loc.get(key: string, ...: any): string
	local entry = T[key]
	if not entry then
		return key
	end
	local text = entry[Loc.language] or entry[1]
	if select("#", ...) > 0 then
		return string.format(text, ...)
	end
	return text
end

function Loc.setLanguage(lang: number)
	Loc.language = if lang == 2 then 2 else 1
end

return Loc
