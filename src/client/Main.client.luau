--!nonstrict
-- Composition root: lobby -> run -> results, all driven by what the server replicates.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Loc = require(Shared.Loc)
local Content = require(Shared.Content)

local CameraRig = require(script.Parent.CameraRig)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Util = require(script.Parent.Util)
local View = require(script.Parent.View)

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local state = Net.state

local hud = Hud.new()
local folder = Instance.new("Folder")
folder.Name = "RunFx"
folder.Parent = workspace
local fx = Fx.new(folder, Random.new())
local rig = CameraRig.new(camera, Vector2.zero)
local view = View.new(folder, fx, rig, hud)

local cardsKey = nil
local resultsEnd = 0
local lobbyStatus = nil

local function myChar()
	return player.Character
end

local function showLobby()
	if state.phase ~= "Lobby" or not state.roster then
		hud:Hide("lobby")
		return
	end
	hud:ShowLobby(state.roster, player.UserId, {
		onHero = function(id)
			Net.send("Hero", id)
		end,
		onReady = function(v)
			Net.send("Ready", v)
		end,
		onStart = function()
			Net.send("Start")
		end,
		onInvite = function()
			local ok, err = pcall(function()
				SocialService:PromptGameInvite(player)
			end)
			if not ok then
				warn("[MonsterRush] invite failed: " .. tostring(err))
				lobbyStatus = Loc.get("lobby.inviteFail")
				showLobby()
			end
		end,
		onLang = function()
			Loc.setLanguage(if Loc.language == 1 then 2 else 1)
			showLobby()
		end,
	}, lobbyStatus)
	lobbyStatus = nil
end

Net.handlers.reset = function()
	view:Reset()
	cardsKey = nil
	hud:Hide("cards")
end

Net.handlers.roster = function()
	showLobby()
end

Net.handlers.runStart = function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
	hud:Hide("lobby")
	hud:Hide("result")
	hud:ShowHud(state.mySlot > 0)
end

Net.handlers.me = function(me)
	local want = me.state == "LevelUp" and not me.ghost
	if want then
		local key = me.level .. ":" .. #me.choices
		if key ~= cardsKey then
			cardsKey = key
			hud:ShowCards(me.choices, function(i)
				Net.send("Card", i)
				hud:Hide("cards")
			end)
		end
	elseif cardsKey then
		cardsKey = nil
		hud:Hide("cards")
	end
end

Net.handlers.batch = function(batch)
	view:HandleBatch(batch)
end

Net.handlers.results = function(results)
	cardsKey = nil
	hud:Hide("cards")
	hud:ShowHud(false)
	hud:ShowResults(results, player.UserId)
	resultsEnd = os.clock() + Content.party.resultsSeconds
end

Net.handlers.toLobby = function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
	hud:Hide("result")
	hud:ShowHud(false)
	showLobby()
end

RunService:BindToRenderStep("MonsterRushCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local now = os.clock()
	fx:Update(dt)
	local follow = nil
	local input = Vector2.zero
	local char = myChar()
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hrp then
		follow = Util.fromWorld(hrp.Position)
		if hum then
			local md = hum.MoveDirection
			input = Vector2.new(md.X, -md.Z)
		end
	end
	local spectatingName = nil
	if state.phase == "Running" and state.mySlot == 0 then
		for slot, info in state.slots do
			local pl = state.players[slot]
			if pl and not pl.ghost and not pl.left then
				local p = view:_playerPos(slot)
				if p then
					follow, spectatingName = p, info.name
					break
				end
			end
		end
	end
	rig:Update(follow or rig.follow, input, fx.trauma, dt)
	if state.phase == "Running" or state.phase == "Results" then
		view:Render(dt, now)
	end
	if state.phase == "Running" then
		local me = state.me
		if me and state.mySlot > 0 then
			local boss = view:GetBoss()
			hud:Update(me, state.time, me.kills, state, boss, if boss then Util.toWorld(boss.pos, 3) else nil, camera)
		elseif spectatingName then
			hud:SetSpectating(spectatingName)
		end
	elseif state.phase == "Results" then
		hud:SetResultCountdown(resultsEnd - now)
	end
end)

showLobby()
print("[MonsterRush] client ready")
