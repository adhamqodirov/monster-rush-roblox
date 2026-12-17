--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local World = require(script.Parent.World)
local Lobby = require(script.Parent.Lobby)

World.build()
Players.RespawnTime = 1

local folder = Instance.new("Folder")
folder.Name = "Remotes"
local ev = Instance.new("RemoteEvent")
ev.Name = "Ev"
ev.Parent = folder
local cmd = Instance.new("RemoteEvent")
cmd.Name = "Cmd"
cmd.Parent = folder
local snap = Instance.new("UnreliableRemoteEvent")
snap.Name = "Snap"
snap.Parent = folder
folder.Parent = ReplicatedStorage

Lobby.new({ ev = ev, cmd = cmd, snap = snap }):Connect()
print("[MonsterRush] server ready")
