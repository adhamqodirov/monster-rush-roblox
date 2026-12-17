--!nonstrict
-- Composition root: menu -> run -> result.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Hud = require(script.Parent.Hud)
local Run = require(script.Parent.Run)

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

local hud = Hud.new()
local current = nil
local heroId = "wizard"

local showMenu, startRun

function showMenu()
	if current then
		current:Destroy()
		current = nil
	end
	hud:Hide("result")
	hud:ShowMenu(function()
		startRun()
	end)
end

function startRun()
	hud:Hide("menu")
	hud:Hide("result")
	if current then
		current:Destroy()
	end
	current = Run.new(hud, heroId, nil, function(run, _summary, quit)
		if quit then
			showMenu()
			return
		end
		hud:ShowResult(run.session, function()
			startRun()
		end, function()
			showMenu()
		end)
	end)
end

local player = Players.LocalPlayer
if not player.Character then
	player.CharacterAdded:Wait()
end
showMenu()
print("[MonsterRush] client ready")
