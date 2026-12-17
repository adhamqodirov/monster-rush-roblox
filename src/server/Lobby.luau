--!strict
-- Party lobby: roster, hero choice, ready/start, run lifecycle (lobby -> run -> results -> lobby).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Content = require(Shared.Content)
local Lookup = require(Shared.Lookup)

local Debug = require(script.Parent.Debug)
local Run = require(script.Parent.Sim.Run)

local Lobby = {}
Lobby.__index = Lobby

local LOBBY_SPEED = 16

function Lobby.new(remotes: { ev: RemoteEvent, snap: UnreliableRemoteEvent, cmd: RemoteEvent })
	local self = setmetatable({
		remotes = remotes,
		info = {} :: { [number]: any },
		order = {} :: { number },
		run = nil :: any,
		phase = "Lobby",
		botN = 0,
		resultsAt = 0,
	}, Lobby)
	return self
end

local function isConnected(player: Player?): boolean
	return player ~= nil and player.Presence == Enum.PlayerPresence.Connected
end

function Lobby.HostId(self: any): number?
	for _, uid in self.order do
		local e = self.info[uid]
		if e and not e.bot and isConnected(e.player) then
			return uid
		end
	end
	return nil
end

function Lobby.Broadcast(self: any)
	local members = {}
	for _, uid in self.order do
		local e = self.info[uid]
		if e then
			table.insert(members, {
				userId = uid,
				name = e.name,
				hero = e.hero,
				ready = e.ready,
				bot = e.bot,
				connected = e.bot or isConnected(e.player),
				playing = self.run ~= nil and self.run.byUserId[uid] ~= nil,
			})
		end
	end
	self.remotes.ev:FireAllClients("Roster", { phase = self.phase, hostId = self:HostId(), members = members })
end

function Lobby._setupCharacter(self: any, player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid", 5) :: Humanoid?
	if not hum then
		return
	end
	hum.UseJumpPower = true
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.WalkSpeed = LOBBY_SPEED
	if self.run then
		local m = self.run.byUserId[player.UserId]
		if m then
			m.hrp = nil -- re-read next tick
		end
	end
end

function Lobby.AddPlayer(self: any, player: Player)
	local uid = player.UserId
	self.info[uid] = { player = player, name = player.DisplayName, hero = "wizard", ready = false, bot = false }
	table.insert(self.order, uid)
	player.CharacterAdded:Connect(function(char)
		self:_setupCharacter(player, char)
	end)
	if player.Character then
		task.spawn(function()
			self:_setupCharacter(player, player.Character)
		end)
	end
	player:GetPropertyChangedSignal("Presence"):Connect(function()
		self:Broadcast()
	end)
	if self.run then
		self.remotes.ev:FireClient(player, "RunStart", { slots = self.run:SlotList(), late = true })
		self.run:SendFull(player)
	end
	self:Broadcast()
end

function Lobby.RemovePlayer(self: any, player: Player)
	local uid = player.UserId
	if not self.info[uid] then
		return
	end
	self.info[uid] = nil
	table.remove(self.order, table.find(self.order, uid))
	if self.run then
		self.run:PlayerLeft(player)
		local humans = 0
		for _, e in self.info do
			if not e.bot then
				humans += 1
			end
		end
		if humans == 0 then
			self:_endRun()
		end
	end
	self:Broadcast()
end

function Lobby.AddBot(self: any)
	if self.phase ~= "Lobby" or #self.order >= Content.party.maxPlayers then
		return
	end
	self.botN += 1
	local uid = -self.botN
	self.info[uid] = {
		player = nil,
		name = "Bot " .. self.botN,
		hero = ({ "knight", "ranger", "wizard" })[self.botN % 3 + 1],
		ready = true,
		bot = true,
	}
	table.insert(self.order, uid)
	self:Broadcast()
end

function Lobby.CanStart(self: any, requesterId: number?, force: boolean?): boolean
	if self.phase ~= "Lobby" then
		return false
	end
	local host = self:HostId()
	if not force and (requesterId == nil or requesterId ~= host) then
		return false
	end
	local count = 0
	for _, uid in self.order do
		local e = self.info[uid]
		if e and (e.bot or isConnected(e.player)) then
			count += 1
			if not force and uid ~= host and not e.ready then
				return false
			end
		end
	end
	return count >= 1
end

function Lobby.Start(self: any, requesterId: number?, force: boolean?)
	if not self:CanStart(requesterId, force) then
		return
	end
	local participants = {}
	for _, uid in self.order do
		local e = self.info[uid]
		if e and #participants < Content.party.maxPlayers and (e.bot or isConnected(e.player)) then
			table.insert(participants, { player = e.player, heroId = e.hero, name = e.name, userId = uid, bot = e.bot })
		end
	end
	local run = Run.new(self.remotes, participants, os.time() % 100000)
	run.onEnded = function()
		self.resultsAt = os.clock() + Content.party.resultsSeconds
	end
	self.run = run
	self.phase = "Running"
	self.remotes.ev:FireAllClients("RunStart", { slots = run:SlotList(), late = false })
	self:Broadcast()
end

function Lobby._endRun(self: any)
	if self.run then
		self.run:Destroy()
		self.run = nil
	end
	self.phase = "Lobby"
	for _, e in self.info do
		e.ready = e.bot
		local player = e.player
		local char = player and player.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = LOBBY_SPEED
			end
			char:PivotTo(CFrame.new(math.random(-6, 6), 4, math.random(-6, 6)))
		end
	end
	self.remotes.ev:FireAllClients("ToLobby")
	self:Broadcast()
end

function Lobby.OnCommand(self: any, player: Player, kind: any, a: any, b: any, c: any)
	local uid = player.UserId
	local e = self.info[uid]
	if not e or type(kind) ~= "string" then
		return
	end
	if kind == "Hero" then
		if self.phase == "Lobby" and type(a) == "string" and Lookup.hero(Content, a) then
			e.hero = a
			self:Broadcast()
		end
	elseif kind == "Ready" then
		if self.phase == "Lobby" and type(a) == "boolean" and isConnected(player) then
			e.ready = a
			self:Broadcast()
		end
	elseif kind == "Start" then
		self:Start(uid, false)
	elseif kind == "Card" then
		local run = self.run
		local m = run and run.byUserId[uid]
		if run and m then
			run:Choose(m, a)
		end
	elseif kind == "Dbg" then
		Debug.handle(self, player, a, b, c)
	end
end

function Lobby.Step(self: any, dt: number)
	local run = self.run
	if not run then
		return
	end
	local t0 = os.clock()
	run:Step(math.min(dt, 0.1))
	if Debug.enabled() then
		self:_measure((os.clock() - t0) * 1000, run)
	end
	if run.phase == "Ended" and self.resultsAt > 0 and os.clock() >= self.resultsAt then
		self.resultsAt = 0
		self:_endRun()
	end
end

-- Studio-only: exposes server step cost as workspace attributes so MCP playtests can read them.
function Lobby._measure(self: any, ms: number, run: any)
	local st = self.stats
	if not st then
		st = { sum = 0, n = 0, max = 0, t = os.clock() }
		self.stats = st
	end
	st.sum += ms
	st.n += 1
	st.max = math.max(st.max, ms)
	if os.clock() - st.t >= 1 then
		workspace:SetAttribute("StepMsAvg", st.sum / st.n)
		workspace:SetAttribute("StepMsMax", st.max)
		workspace:SetAttribute("Enemies", run.enemies.alive)
		workspace:SetAttribute("RunTime", run.time)
		st.sum, st.n, st.max, st.t = 0, 0, 0, os.clock()
	end
end

function Lobby.Connect(self: any)
	self.remotes.cmd.OnServerEvent:Connect(function(player, kind, a, b, c)
		self:OnCommand(player, kind, a, b, c)
	end)
	Players.PlayerAdded:Connect(function(p)
		self:AddPlayer(p)
	end)
	Players.PlayerRemoving:Connect(function(p)
		self:RemovePlayer(p)
	end)
	for _, p in Players:GetPlayers() do
		self:AddPlayer(p)
	end
	RunService.Heartbeat:Connect(function(dt)
		self:Step(dt)
	end)
end

return Lobby
