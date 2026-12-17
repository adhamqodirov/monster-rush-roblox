# Monster Rush (Roblox port)

Top-down survivor-like ported from the Unity game Monster Rush. Move with WASD, weapons fire automatically, collect gems, pick upgrades on level-up.

- Code: `src/` (Rojo project `default.project.json`). Pure logic in `src/shared`, tests in `src/tests`.
- Status: v0.1.0 playable slice, see `docs/PROGRESS.md`.

## How to play with friends

1. Open the game link on Roblox (PC, phone or tablet) and press Play.
2. In the lobby pick a hero (Wizard, Knight or Ranger). Up to 4 players per run.
3. Press **INVITE FRIENDS** to send invites, or share the game link. Friends who join mid-run spectate until the next run.
4. The host presses **START RUN** (alone you can start solo). Move with WASD / thumbstick; weapons fire automatically.
5. If a teammate falls, stand next to their ghost for 3 seconds to revive them. Beat the two bosses (5:00 and 9:00) to win.

Screenshots: `docs/screenshots/`. Debug tools work only in Studio with the `PartyDebug` workspace attribute.
