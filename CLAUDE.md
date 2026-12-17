# Monster Rush (Roblox port)
- Source of numbers: Unity project ~/Projects/MonsterRush (read-only). Plan: docs/AUTOPILOT_ROBLOX.md.
- All Luau in src/ (Rojo). shared/ is `--!strict`, pure logic, no Instances. All balance numbers live in shared/Content.luau.
- Simulation runs in Unity-like units (x,y); render scale = Constants.STUDS_PER_UNIT.
- Format with `stylua src`, lint with `selene src`. Code/docs in English; docs/REPORT_RU.md in Russian.
- Check the Studio output after each change. Never claim a test passed unless it was run.
