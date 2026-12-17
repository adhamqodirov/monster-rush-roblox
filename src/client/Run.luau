--!nonstrict
-- One run: owns the session and the simulation systems, drives them each frame.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Content = require(Shared.Content)
local Damage = require(Shared.Damage)
local Stats = require(Shared.Stats)
local Rng = require(Shared.Rng)
local RunSession = require(Shared.RunSession)
local Loc = require(Shared.Loc)
local Util = require(script.Parent.Util)
local Fx = require(script.Parent.Fx)
local CameraRig = require(script.Parent.CameraRig)
local Enemies = require(script.Parent.Enemies)
local Projectiles = require(script.Parent.Projectiles)
local Pickups = require(script.Parent.Pickups)
local Weapons = require(script.Parent.Weapons)

local Run = {}
Run.__index = Run

local S = Util.S

function Run.new(hud, heroId: string, profile, onFinished)
	local player = Players.LocalPlayer
	local seed = os.time() % 100000
	local self = setmetatable({}, Run)
	self.hud = hud
	self.onFinished = onFinished
	self.rng = Rng.new(seed)
	self.luaRng = Random.new(seed + 1)
	self.session = RunSession.new(Content, profile, self.rng, heroId)
	self.content = Content
	self.heroPos = Vector2.zero
	self.time = 0
	self.debug = false -- debug flags mark the run as not submittable
	self.folder = Instance.new("Folder")
	self.folder.Name = "RunFx"
	self.folder.Parent = workspace
	self.fx = Fx.new(self.folder, self.luaRng)
	self.rig = CameraRig.new(workspace.CurrentCamera, Vector2.zero)
	self.enemies = Enemies.new(self, self.folder)
	self.projectiles = Projectiles.new(self, self.folder)
	self.pickups = Pickups.new(self, self.folder)
	self.weapons = Weapons.new(self, self.folder)
	self.finished = false
	self.conns = {}

	local char = player.Character or player.CharacterAdded:Wait()
	self.hrp = char:WaitForChild("HumanoidRootPart")
	self.humanoid = char:WaitForChild("Humanoid")
	self.humanoid.UseJumpPower = true
	self.humanoid.JumpPower = 0
	self.humanoid.JumpHeight = 0
	self.humanoid.WalkSpeed = Stats.Get(self.session.stats, "MoveSpeed") * S
	char:PivotTo(CFrame.new(0, 4, 0))
	self.heroPos = Util.fromWorld(self.hrp.Position)
	self.rig.follow = self.heroPos

	local session = self.session
	session.onHeroHurt = function() end
	session.onBossDue = function(n)
		local pos = self.enemies:SpawnBoss(n)
		self.rig:Nudge(pos)
		hud:Banner(Loc.get("banner.boss"), 2.2)
	end
	session.onState = function(state)
		if state == "LevelUp" then
			self.humanoid.WalkSpeed = 0
			hud:ShowLevelUp(session, function(i)
				session:Choose(i)
			end)
		elseif state == "Playing" then
			hud:Hide("levelup")
			hud:Hide("pause")
			self.humanoid.WalkSpeed = Stats.Get(session.stats, "MoveSpeed") * S
		elseif state == "Paused" then
			self.humanoid.WalkSpeed = 0
			hud:ShowPause(function()
				session:Resume()
			end, function()
				self:Finish(true)
			end)
		elseif state == "Victory" or state == "Death" then
			self:Finish(false)
		end
	end
	hud.onPause = function()
		session:Pause()
	end
	hud:ShowHud(true)

	table.insert(
		self.conns,
		RunService.Heartbeat:Connect(function(dt)
			self:Step(math.min(dt, 0.1))
		end)
	)
	RunService:BindToRenderStep("MonsterRushCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		self:Render(dt)
	end)
	table.insert(self.conns, {
		Disconnect = function()
			RunService:UnbindFromRenderStep("MonsterRushCamera")
		end,
	})
	return self
end

function Run:EdgePoint(angle: number, margin: number): Vector2
	local x, y = math.cos(angle), math.sin(angle)
	local rig = self.rig
	local toSide = if math.abs(x) > 0.001 then (rig.halfWidth + margin) / math.abs(x) else math.huge
	local reach = if y >= 0 then rig.up * 0.95 else rig.down
	local toEnd = if math.abs(y) > 0.001 then (reach + margin) / math.abs(y) else math.huge
	return self.heroPos + Vector2.new(x, y) * math.min(toSide, toEnd)
end

function Run:IsVisible(p: Vector2, margin: number): boolean
	local dx, dy = p.X - self.heroPos.X, p.Y - self.heroPos.Y
	local rig = self.rig
	return math.abs(dx) < rig.halfWidth + margin and dy < rig.up + margin and dy > -rig.down - margin
end

function Run:RollDamage(base: number): (number, boolean)
	local st = self.session.stats
	return Damage.Outgoing(base, Stats.Get(st, "Might"), Stats.Get(st, "CritChance"), self.rng)
end

function Run:OnHeroHurt(damage: number, _from: Vector2)
	local armor = Stats.Get(self.session.stats, "Armor")
	self.fx:DamageNumber(self.heroPos, Damage.Incoming(damage, armor), false, true)
	self.fx:AddTrauma(0.35)
	self.fx:Burst(self.heroPos, 8, Color3.fromRGB(255, 70, 60), 4, 0.35, 0.5)
end

function Run:Step(dt: number)
	if self.finished then
		return
	end
	local session = self.session
	if self.hrp.Parent then
		self.heroPos = Util.fromWorld(self.hrp.Position)
		if self.hrp.Position.Y < -20 then
			self.hrp.CFrame = CFrame.new(0, 4, 0)
		end
	end
	self.fx:Update(dt)
	if self.fx.hitStop > 0 then
		self.fx.hitStop = math.max(0, self.fx.hitStop - dt)
		return
	end
	local before = session.state
	session:Tick(dt)
	local state = session.state
	if state == "Playing" or state == "BossIntro" or before == "Playing" then
		self.time = session.time
		self.enemies:Update(dt, state == "Playing")
		self.weapons:Update(dt)
		self.projectiles:Update(dt)
		self.pickups:Update(dt)
	end
	self.hud:Update(session, self)
end

function Run:Render(dt: number)
	local md = self.humanoid.MoveDirection
	self.rig:Update(self.heroPos, Vector2.new(md.X, -md.Z), self.fx.trauma, dt)
	local t = self.session.time
	self.enemies:Draw(t)
	self.projectiles:Draw()
	self.pickups:Draw(t)
	self.weapons:Draw(t)
end

function Run:Finish(quit: boolean)
	if self.finished then
		return
	end
	self.finished = true
	self.humanoid.WalkSpeed = 0
	self.weapons:Hide()
	local summary = self.session:Summary()
	self.onFinished(self, summary, quit)
end

function Run:Destroy()
	self.finished = true
	for _, c in self.conns do
		c:Disconnect()
	end
	self.hud:ShowHud(false)
	self.hud.onPause = nil
	self.folder:Destroy()
end

return Run
