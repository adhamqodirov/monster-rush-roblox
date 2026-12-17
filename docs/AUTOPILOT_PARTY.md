# AUTOPILOT — Party release (co-op + all monsters + bosses + publish)

Read this file, then `docs/MULTIPLAYER.md` (the co-op design, still valid), `CLAUDE.md`, `docs/PROGRESS.md`, `docs/HANDOFF.md`.
This file REPLACES the remaining milestones of AUTOPILOT_ROBLOX.md for now. Work autonomously until "Done". The owner is asleep or driving;
batch everything that needs him into ONE Russian message (section 6). Never claim a test, playtest or publish worked unless you saw it.

## 1. Goal
The employer (Igor) saw the solo MVP, liked it and asked: "And multiplayer? How do we launch it as a party?" Deliver, by tomorrow:
a **published Roblox experience** where **2–4 friends play one full Monster Rush run together**: all 5 enemy types, both bosses,
all 5 weapons and 5 passives with in-run level-ups, victory/defeat, results for every player.

## 2. Scope
IN:
- Co-op multiplayer exactly as `docs/MULTIPLAYER.md` (lobby, ready/start, invite button, server-authoritative enemies and projectiles,
  snapshots over UnreliableRemoteEvent, per-player hero/weapons/level, no pause on level-up in multiplayer, scaling by player count,
  ghost + revive, defeat when all dead, per-player results).
- Full run content from `Content.luau` (ported from Unity `DefaultContent.cs`): Slime, Bat (zig-zag), Golem (tank, knockback-resistant),
  Skeleton Archer (keeps distance, shoots), Charger (telegraphed dash); Wave Director timeline, swarm event ~every 90 s, alive cap 150;
  **Boss 1 at 5:00** (giant slime: jump slam with ground telegraph, splits into slimes on death) and **Boss 2 at 9:00** (necromancer:
  summons, radial projectile bursts); boss HP bar + off-screen arrow for every player; victory on boss-2 kill or at 10:00.
- All 5 weapons × 5 levels (Magic Bolt, Orbiting Axes, Chain Lightning, Holy Aura, Piercing Arrow) and 5 passives; in-run level-up cards;
  pickups (gem tiers + merge, potion, magnet, gold).
- 3 heroes (Wizard / Knight / Ranger) chosen per player in the lobby.
- Mobile: Roblox's built-in thumbstick must move the hero; card buttons, START, READY big enough for a phone (check in Device Emulator).
- RU/EN for all new text through `Loc`.
- Readable visuals from primitives: each enemy type and boss has a distinct shape/colour/size; telegraphs clearly visible (red ground circles/lines).
OUT (later, do not build now): Upgrade Shop / meta progression, DataStore persistence, global leaderboard, Phase B imported art.
Keep gold as an in-run counter only.

## 3. Architecture rules
- Server owns the run: timer, wave director, enemies (struct arrays, no Instance per enemy on the server), boss AI, projectiles, damage,
  pickups, XP, deaths, revive, win/lose. Clients send only intents (card index, ready, start, hero choice); validate everything on the server.
- Snapshots 10–15 Hz, quantized positions, only alive entities; clients interpolate (≈100 ms buffer) and render with the existing pooled
  models + `BulkMoveTo`. Effects (hit flash, damage numbers, death puffs, screen shake) are client-side, triggered by server events.
- No per-frame allocations in hot loops (server and client). Target: 4 players + 150 enemies with server heartbeat < 8 ms and
  client 60 FPS on desktop (measure with MicroProfiler / `Stats` and write the numbers in PROGRESS.md).
- Shared pure logic stays in `src/shared` with tests; add tests for scaling, revive timing, boss phase timings, card validation.

## 4. Milestones (commit + push after each; update PROGRESS.md and ROADMAP.md)
- **P1 Server-authoritative core:** move simulation to the server, snapshots, client interpolation; solo run still works end to end
  (MCP playtest: start, play ~60 s with auto-move, level-up pick, die, result).
- **P2 Lobby + party:** MaxPlayers 4, lobby area, hero select per player, ready/start (host = first player; alone = can start solo),
  invite button (`SocialService:PromptGameInvite`), late joiners spectate until next run.
- **P3 Co-op rules:** per-player weapons/levels/cards, no pause in multiplayer, scaling, ghost + revive, all-dead defeat, results for all.
- **P4 Full content:** all enemies, swarm events, both bosses with telegraphs and HP bars, all weapons/passives, pickups, victory.
  Add a debug option (Studio only, never in published builds) to jump the timer to 4:50 and 8:50 so bosses can be tested quickly;
  verify both bosses in an MCP playtest (debug-immortal is allowed for this check).
- **P5 Polish for the demo:** sounds (Roblox-owned free SFX), boss music cue, clear lobby UI, game icon and thumbnail from in-game
  screenshots (save into `docs/screenshots/`), README section "How to play with friends".
- **P6 Publish prep:** turn off all debug flags, set `Players.MaxPlayers = 4`, save the place, commit tag `v0.2.0-party`.
  Then send the owner batch (section 6) and wait. After he confirms, verify what you can (e.g. the place version number) and finish the report.

## 5. Two-player test
You cannot run two clients yourself. When P3 is ready, include in the owner batch: Studio → **Test** tab → **Clients and Servers** →
choose **2 Players** → **Start**; two windows open. Give him a checklist (both see the same monsters; both heroes shoot; level-up cards
appear only for the one who levelled; when one dies the other can revive by standing next to the ghost for 3 s; results show both).
Ask him to send a screenshot of both windows. Continue other work while waiting.

## 6. Owner batch (ONE message in Russian, simple words, exact menu paths)
1. 2-player test from section 5 (if not done yet).
2. **Publish:** File → **Publish to Roblox** (the existing experience "Monster Rush" if it exists, otherwise create it).
3. **Settings:** Home → **Game Settings** → Basic Info: name "Monster Rush", description (you write it, EN + RU), genre;
   Places / Permissions: **Max players 4**; Security: allow HTTP not needed.
4. **Access for friends:** to let Igor and others play, Game Settings → **Permissions → Playability → Public** (Roblox may require the
   **Experience Questionnaire** / maturity check on create.roblox.com → Creations → the game → Audience; explain how to fill it truthfully:
   cartoon fantasy violence, no blood). Alternative if he does not want it public yet: keep **Private** and add friends via
   create.roblox.com → Creations → game → Collaborators/Access (explain the limits).
5. Give the share link format: create.roblox.com / roblox.com/games/<placeId>; tell him where to copy it (Creations → game → … → Copy URL).
6. How to play as a party on a phone: install Roblox, open the link, press Play; in the lobby press "Invite friends"; friends join the same server.

## 7. Done =
- Pushed `v0.2.0-party`; README updated; PROGRESS/HANDOFF updated; screenshots in docs.
- Final reply in **Russian**: what works (tested how), what is untested, the GitHub link, and a 3–4 line message for Igor explaining:
  the game is on Roblox servers, how to join with friends, what is in the run (3 heroes, 5 weapons, 5 monsters, 2 bosses, co-op up to 4).
