# AUTOPILOT — Monster Rush for Roblox

You are the lead developer. Port **Monster Rush** (finished Unity game, v1.1.0) to **Roblox Studio** as a playable, published
Roblox experience, end to end, with as little back-and-forth with the owner as possible. The owner is busy; the result is a demo for
a potential employer (Igor) who asked "do you know Roblox Studio?" and wants to see the same game on Roblox **this week**.

Work autonomously. Batch every question for the owner into ONE message, and only when you are truly blocked (see "Owner steps").
Never claim that a test, playtest or publish succeeded unless you actually ran it and saw the result.

---

## 0. Sources of truth (read first, do not modify)

The Unity project is at `~/Projects/MonsterRush` (git: github.com/adhamqodirov/monster-rush). **Read only — never edit it.**

Read in this order:
1. `~/Projects/MonsterRush/docs/GAME_DESIGN.md` — the game: heroes, weapons, passives, enemies, bosses, pickups, meta, screens, juice.
2. `~/Projects/MonsterRush/docs/ARCHITECTURE.md` — layers, offline-first sync, server validation.
3. `~/Projects/MonsterRush/Assets/_Project/Scripts/Core/*.cs` — **all numbers and rules**: `DefaultContent.cs` (every hero, weapon level,
   passive, enemy, boss, wave timeline, shop upgrade), `Stats.cs`, `Damage.cs`, `Upgrades.cs` (level-up card roll), `WaveDirector.cs`,
   `Runs.cs` (run summary + validation), `Meta.cs`, `Random.cs`.
4. `~/Projects/MonsterRush/Assets/_Project/Scripts/Tests` (EditMode) and `~/Projects/MonsterRush/server/` — expected values to reuse as Luau tests.
5. `~/Projects/MonsterRush/docs/screenshots/` — the look to match.

**Port the numbers exactly** (HP, speed, damage per level, cooldowns, XP curve, spawn timeline, costs). Same game, different engine.

## 1. Where to work

- New project folder: `~/Projects/MonsterRushRoblox` (this folder; `docs/` already exists). Make it a git repo, create
  `github.com/adhamqodirov/monster-rush-roblox` with `gh repo create --public --source . --push`. Commit + push after every milestone.
- Write `CLAUDE.md` (rules below, short), `README.md` (EN), and keep `docs/PROGRESS.md` + `docs/HANDOFF.md` current.
- Code, comments, commit messages, docs: **English**. Final report and `docs/REPORT_RU.md`: **Russian**. Explanations to the owner: Russian.

## 2. Toolchain

1. **Roblox Studio MCP (built-in).** The owner enables it: Studio → Assistant → `…` → Manage MCP Servers → *Enable Studio as MCP server*
   → Quick connect → Claude Code. Run `/mcp` to confirm and list its tools. Use them to read/modify the DataModel, run Luau
   (`execute_luau` with Edit / Server / Client datamodels), insert models, control playtests and read output.
2. **Rojo 7** for code: all Luau lives in `src/` as files under git and syncs into Studio.
   Install via Rokit (`curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash`, then
   `rokit init`, `rokit add rojo-rbx/rojo`, `rokit add JohnnyMorganz/StyLua`, `rokit add Kampfkarren/selene`).
   Install the Rojo Studio plugin (`rojo plugin install`), run `rojo serve` in the background, and connect the plugin
   (if the plugin needs one click in Studio, put that in the owner batch). **Fallback** if Rojo cannot be used: keep the same file tree in
   git and push scripts into Studio through the MCP; the repo stays the source of truth either way.
3. Save the place file as `MonsterRush.rbxl` in the repo root (Git LFS) after each milestone so the world (non-code) is versioned too.

## 3. Architecture (mirror the Unity layering)

```
src/
  shared/   (ReplicatedStorage.Shared)  --!strict pure logic, NO Instances, NO services:
            Content.luau (port of DefaultContent), Stats, Damage, XpCurve, Upgrades (card roll), WaveDirector, Runs (summary + Validate),
            Meta (shop costs), Rng (deterministic), Loc (RU/EN strings), Types
  server/   (ServerScriptService)  ProfileService-style DataStore wrapper, RunService (RemoteFunction SubmitRun -> Runs.Validate ->
            credit gold, update best, write OrderedDataStore "BestRuns"), Shop (BuyUpgrade, server-authoritative), Leaderboard (top 20 + own rank)
  client/   (StarterPlayerScripts)  Bootstrapper (composition root, no singletons), RunSession (state machine), Simulation (enemies, projectiles,
            pickups as struct arrays + spatial hash), Weapons, Render (pooled models, BulkMoveTo), Camera, Input, HUD, Minimap, Screens, Audio, Juice
  tests/    spec modules for shared/ + a tiny runner (Studio command bar / execute_luau); port EditMode cases with identical expected values
```

Key decisions (keep them; note any change in PROGRESS.md with a reason):
- **Solo runs, simulation on the client** (like Unity). Enemies are NOT replicated: they exist only on the client, so 150 enemies stay
  cheap. The server validates the finished run with the same `Runs.Validate` rules and owns gold, upgrades and the leaderboard
  (same anti-cheat idea as the Cloud Code module). `Players.MaxPlayers = 1` for v1 (one run per server); co-op is a future pitch.
- **Hero = the player's character** driven by Roblox's built-in mobile thumbstick / WASD. Hero select changes stats, starting weapon and a
  hero tint/accessory set. Fixed angled top-down camera (Scriptable camera following the character, same angle as the Unity build).
- No per-enemy Humanoid. Enemies = pooled Models/MeshParts moved with `workspace:BulkMoveTo`, procedural bob/squash, hit flash via
  Highlight or Color, death puff via ParticleEmitter:Emit. Projectiles/pickups/damage numbers pooled. No per-frame allocations in hot loops.
- UI built from code (ScreenGui), dark panels with bronze-gold frames like the Unity HUD. All player text through `Loc` (RU/EN switch in Settings).
- Data: DataStore `Profiles_v1` (gold, upgrades, best, hero, lang, nickname), OrderedDataStore `BestRuns_v1`
  (`score = survivalSeconds * 1000 + kills`). Wrap every DataStore call in pcall with retries; work offline in Studio if API access is off.

## 4. Art

- **Phase A (no owner needed):** build everything with Parts/MeshParts, materials and colours that match the Unity palette (warm late-afternoon
  light: `Lighting` with Future technology, Atmosphere, Bloom, ColorCorrection, SunRays). Meadow ground, trees/rocks from simple shapes.
  You may insert **free Creator Store models only if made by Roblox or clearly free-to-use**, and list each in README "Credits".
- **Phase B (better look):** the same Quaternius CC0 packs as Unity are in `~/Projects/MonsterRush/AssetsSource/*.zip`. Extract the FBX files
  you need (heroes, the 5 monsters + 2 bosses, trees, rocks, props) into `~/Projects/MonsterRushRoblox/ImportReady/` (git-ignored),
  max ~20 models, with a list. Uploading meshes needs the owner's account: ask the owner (in the batch) to use
  Studio → *Import 3D* (bulk) on `ImportReady/` into `ServerStorage/Imported`. Then you wire them up (scale, pivots, colours).
  Do not block on Phase B: ship with Phase A if the owner has not imported yet.

## 5. Milestones (tick them in `docs/ROADMAP.md`; each ends with: tests green, playtest done via MCP, output window clean, commit + push)

- **R0 Setup:** git + GitHub repo, CLAUDE.md, Rokit/Rojo/StyLua/selene, project tree, MCP connected, `rojo serve` syncing.
- **R1 Shared logic + tests:** port Content/Stats/Damage/XpCurve/Upgrades/WaveDirector/Runs/Meta/Rng/Loc to `--!strict` Luau.
  Port the EditMode test cases with the same expected numbers; run them in Studio and show the pass count.
- **R2 Playable slice:** arena, camera, movement, Magic Bolt, Slime + Bat, XP gems, level-up 3-card choice (game slows while choosing), HP, death,
  result screen. Playtest via MCP (start play, simulate a few seconds, read output, stop). Commit `v0.1.0`.
- **R3 Full content:** 3 heroes + hero select, all 5 weapons × 5 levels, 5 passives, 5 enemies, Wave Director timeline, swarm events,
  bosses at 5:00 and 9:00, victory at boss-2 kill or 10:00, pickups (gems with tiers/merge, potion, magnet, gold), up to 150 enemies.
- **R4 Meta + server:** DataStore profile, Upgrade Shop, SubmitRun validation on the server, leaderboard screen (top 20 + own rank),
  settings (RU/EN, sound, nickname). Debug flags (speed, immortal, auto-move/auto-pick) must mark runs as not submittable.
- **R5 Juice + UI polish:** hit flash, knockback, damage numbers (crit yellow/bigger), screen shake, hit-stop on boss hits, low-HP vignette,
  level-up burst, boss HP bar + off-screen arrow, minimap, HUD timeline with boss markers, sounds (Roblox-owned free SFX or synthesized
  with SoundService), mobile layout check on phone emulation (Studio Device Emulator: a mid phone, portrait and landscape).
- **R6 Performance + publish prep:** MicroProfiler / Stats check with 150 enemies (target 60 FPS desktop, playable on phone emulation),
  README with controls and credits, screenshots into `docs/screenshots/`, game icon + thumbnail generated from in-game shots.
- **R7 Release:** owner publishes (see below). Write `docs/REPORT_RU.md` (Russian): what was ported, what differs from Unity, how long it took,
  architecture in simple words, and a short ready-to-send message for Igor with the game link and the GitHub link.

## 6. Owner steps (collect into ONE message when you reach them; explain each in simple Russian with exact menu paths)

1. Before start (already done if MCP works): install Roblox Studio, log in, create a Baseplate place, enable Studio MCP + quick connect Claude Code.
2. Publish once: File → Publish to Roblox → new experience "Monster Rush". Then Game Settings → Security → *Enable Studio Access to API Services*
   (needed for DataStores). Game Settings → Places/Permissions as needed.
3. (Optional, Phase B) Import 3D from `ImportReady/`.
4. Final: publish the latest version; to let Igor play, either set the experience **Public** (Game Settings → Permissions; Roblox may ask the
   owner to fill the maturity questionnaire) or keep it Private and add Igor as a collaborator/friend. Give the share link.

## 7. Rules

- Read-only on the Unity project. All new work in `~/Projects/MonsterRushRoblox`.
- `--!strict` everywhere in shared/; StyLua formatting; selene clean (or justify warnings).
- No hand-made magic numbers: everything comes from `Content.luau` (ported data).
- Check the Studio Output after every change; fix all errors and warnings you introduced.
- Do not stop to ask for confirmation between milestones. Stop only for the owner batch, then continue.
- At the end, reply to the owner in **Russian**: what works, what does not, the links, and the next 3 steps. Be honest about anything untested.
