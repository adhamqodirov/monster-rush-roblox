--!strict
local Players = game:GetService("Players")
local World = require(script.Parent.World)

World.build()
Players.RespawnTime = 1
print("[MonsterRush] server ready")
