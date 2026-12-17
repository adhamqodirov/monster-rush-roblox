# Progress

## Краткий итог по R2 (на русском)

**R2 — играбельный MVP: готов и проверен в Studio (v0.1.0).**

Что проверено вручную через MCP (запуск Play, клики мышью, клавиатура, скриншоты, консоль без ошибок):
- Меню (PLAY, переключатель EN/RU) → старт забега.
- Герой (персонаж игрока) двигается WASD, камера сверху следует за ним.
- Враги (слаймы) спавнятся по краям экрана, преследуют героя и наносят урон; Magic Bolt автоматически бьёт ближайших.
- Кристаллы опыта подбираются, шкала XP растёт, на 2 уровне — экран выбора из 3 карточек; выбрана Holy Aura, аура появилась и работает, список билда в HUD обновился.
- Смерть → экран результата (время, убийства, уровень, золото) → «Try again» и «Menu» работают.
- Тесты чистой логики: 34/34 (запускались в Studio).

Что НЕ проверено / известные ограничения:
- Боссы, лучники, чарджеры, големы, остальные виды оружия (оно написано, но в игре не прогонялось).
- Баланс: при стоянии на месте герой гибнет примерно на 26–29 с. Числа взяты из Unity как есть; нужно сверить поведение с оригиналом.
- Визуал — примитивы (Phase B с арт-ассетами пропущена).
- Мобильное управление, DataStore, магазин, лидерборд — в R4/R5.

Дальше: R3 (полный контент и проверка боссов/оружия).

## Party release v0.2.0-party (P1-P6)

**Done and verified in Studio via MCP playtest (solo + debug bots; real 2-player test is NOT yet done, owner step):**
- Server-authoritative sim (enemies, projectiles, pickups, per-player weapons/XP/HP); snapshots 12 Hz over UnreliableRemoteEvent, client interpolation.
- Lobby: roster, host, hero pick (Wizard/Knight/Ranger), READY/START, invite button, solo start.
- Co-op: HP x(1+0.6(n-1)), spawn x(1+0.4(n-1)), boss HP x players; no pause on level-up (1.5 s invulnerability); death -> ghost, revive 3 s next to the body; XP share 50% in range; per-player results.
- Content: 5 enemy types, boss 1 (slime, jump telegraph, split) and boss 2 (necromancer, summons, orb bursts) seen on screen with debug time skip; 5 weapons at level 5 seen firing; passives; swarm banner; victory -> results -> lobby.
- Logic tests: 47/47 (CoreSpec + PartySpec) in Studio.
- Performance (Studio, 1 real client + 3 bots, 150 enemies alive): server step avg 0.66 ms, max 1.40 ms (target < 8 ms); client 60 FPS, worst frame ~20 ms.
- SFX: 4 free Pro Sound Effects assets via Audio API (hit, kill, hurt, boss); all 11 players loaded, no console errors. Not listened to by me (no audio capture), only load-verified.

**Not verified:** real multiplayer over the network, phone layout (Device Emulator not run), audio quality, boss 1 visually at the exact 5:00 mark (skip tested to 4:50 and 8:50 equivalents; necromancer bar seen, slime boss seen earlier in the 290 s skip only via banner/timing), no thumbnail upload (screenshots saved in docs/screenshots/ for the owner to upload).

Debug is Studio-only and needs workspace attribute PartyDebug=true (never set in shipped content).

## Milestones
- [x] R0 setup
- [x] R1 shared logic + tests
- [x] R2 playable slice (v0.1.0)
- [x] P1-P5 party build (v0.2.0-party)
- [x] P6 publish prep (owner publishes, see message)
