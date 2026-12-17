# Handoff
- Code lives in src/ (Rojo). Build: `rojo build default.project.json -o build/MonsterRush.rbxl`, open in Studio. Run `stylua src` and `selene src` before committing.
- Sim units are Unity-like (x,y); render scale Constants.STUDS_PER_UNIT = 3; world = (x*3, h, -y*3).
- Server: src/server (Lobby, Sim/*). Client: src/client (Net, View, Hud, Sfx). Wire format: src/shared/Wire.luau. Balance: src/shared/Content.luau.
- Debug (Studio only): set workspace attribute PartyDebug=true on the server, then Cmd:FireServer("Dbg", op, ...) ops: bot, forceStart, skip, immortal, hurt, give, clearEnemies.
- Owner steps left: 2-player test, Publish to Roblox, Game Settings (Max players 4), access, thumbnail upload.
- Players.MaxPlayers cannot be set from code; set it in Game Settings.
