# Хендофф для нового чата: Monster Rush → Roblox Studio

Вставь этот текст в новый чат с Claude целиком.

## Кто я и контекст
- Адхам, PHP/веб-разработчик (~9 лет), последний год почти всё делаю с ИИ-агентами (Claude Code). Mac: MacBook Air 15" M2, проекты в `~/Projects`.
- Потенциальный работодатель — Игорь (Игорь ака). Для него я уже сделал на Unity две игры с ИИ-агентами: «Морской бой» (FleetDuel, онлайн PvP)
  и survival-игру **Monster Rush** (v1.1.0, 3D). Ему понравилось («во это уже получше»).
- 14 декабря Игорь позвонил и спросил, знаю ли я **Roblox Studio**. У него есть игры на Unity, он хочет попробовать делать их и на Roblox со мной.
  Сказал, что, возможно, возьмёт меня до Нового года. Я ответил, что пока не работал, но быстро освою.
- Зарплата не подтверждена (я просил $1000 на старте). Игорь пока не знает, что я уже в Ташкенте; об этом не пишем.
- Цель сейчас: за несколько вечеров сделать **Roblox-версию Monster Rush** и отправить Игорю ссылку на игру.

## Что уже есть (Unity, Monster Rush v1.1.0)
- Папка: `~/Projects/MonsterRush`, GitHub: https://github.com/adhamqodirov/monster-rush (релиз v1.1.0 с APK).
- Unity 6.3 LTS, Android. Top-down 3D survivor: забег 10 минут, джойстик, автоатака, боссы в 5:00 и 9:00.
- 3 героя (Wizard/Knight/Ranger), 5 оружий × 5 уровней, 5 пассивок, 5 врагов + 2 босса, выбор 1 из 3 карт при левел-апе,
  магазин улучшений, лидерборд, RU/EN, мини-карта. Модели Quaternius (CC0), архивы в `~/Projects/MonsterRush/AssetsSource/`.
- Бэкенд: Unity Cloud Code (сервер проверяет забег, хранит золото и улучшения). Все числа и правила в
  `Assets/_Project/Scripts/Core/` (`DefaultContent.cs` и др.), документация в `docs/`.
- Открытые хвосты в Unity: не создан лидерборд `best_runs` в дашборде, игра не проверена на реальном телефоне.

## План для Roblox
- Новая папка: `~/Projects/MonsterRushRoblox`. Там уже лежит `docs/AUTOPILOT_ROBLOX.md`, большой промпт для Claude Code.
- Инструменты: Roblox Studio + встроенный **Studio MCP** (Quick connect → Claude Code), Rojo (код в файлах и в git), Luau.
- Подход: та же игра и те же числа, код переписывается на Luau. Симуляция забега на клиенте, сервер проверяет результат и хранит прогресс
  (DataStore + рейтинг), как было с Cloud Code.
- Этапы R0–R7: настройка → логика и тесты → играбельный срез → весь контент → сервер и мета → полировка → публикация.

## Что сделать мне перед запуском агента
1. Установить Roblox Studio (create.roblox.com → Start Creating), войти в аккаунт.
2. Создать новый **Baseplate**.
3. Studio → Assistant → `…` → **Manage MCP Servers** → включить *Enable Studio as MCP server* → Quick connect → **Claude Code**.
4. Терминал: `cd ~/Projects/MonsterRushRoblox && claude` → `/mcp` (должен быть Roblox Studio) → вставить стартовый промпт (ниже).
5. Когда агент попросит: File → Publish to Roblox, затем Game Settings → Security → *Enable Studio Access to API Services*.

## Стартовый промпт для Claude Code
```
Read docs/AUTOPILOT_ROBLOX.md and execute it end to end, milestones R0–R7, autonomously.
The Unity source is ~/Projects/MonsterRush (read-only). Use /add-dir if you need access to it.
Collect all owner steps into one message in Russian, only when blocked. Do not claim tests or playtests passed unless you ran them.
At the end, give me a Russian report with the game link, the GitHub link and a short message I can send to Igor.
```

## Как мне помогать в новом чате
- Объясняй по-русски, коротко, по шагам.
- Если агент застрял или спрашивает что-то в терминале, я скину скриншот: скажи, что нажать или ответить.
- Помоги написать сообщение Игорю, когда игра будет готова.
