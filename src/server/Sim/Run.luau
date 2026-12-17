--!strict
-- One co-op run, owned by the server: members, timer, wave director, enemies, projectiles, pickups, revive, results.
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared.Constants)
local Content = require(Shared.Content)
local Damage = require(Shared.Damage)
local Party = require(Shared.Party)
local Rng = require(Shared.Rng)
local RunSession = require(Shared.RunSession)
local Stats = require(Shared.Stats)
local WaveDirector = require(Shared.WaveDirector)
local Wire = require(Shared.Wire)

local Combat = require(script.Parent.Combat)
local Enemies = require(script.Parent.Enemies)
local Events = require(script.Parent.Events)
local Pickups = require(script.Parent.Pickups)

local C = Wire.Color
local FX = Wire.Fx
local S = Constants.STUDS_PER_UNIT

local Run = {}
Run.__index = Run

export type Participant = { player: Player?, heroId: string, name: string, userId: number, bot: boolean? }

local function tombFolder(): Folder
	local f = Workspace:FindFirstChild("Tombs")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Tombs"
		f.Parent = Workspace
	end
	return f :: Folder
end

function Run.new(remotes: { ev: RemoteEvent, snap: UnreliableRemoteEvent }, participants: { Participant }, seed: number)
	local self = setmetatable({
		remotes = remotes,
		members = {},
		byUserId = {},
		playerCount = #participants,
		rng = Rng.new(seed),
		waves = WaveDirector.new(Content),
		time = 0,
		phase = "Running",
		bossIntroLeft = 0,
		swarmActive = false,
		events = Events.new(),
		snapSeq = 0,
		snapAcc = 0,
		immortal = false,
		onEnded = nil :: (() -> ())?,
		results = nil :: any,
	}, Run)
	self.enemies = Enemies.new(self)
	self.combat = Combat.new(self)
	self.projectiles = self.combat
	self.pickups = Pickups.new(self)
	for i, p in participants do
		local session = RunSession.new(Content, nil, self.rng, p.heroId)
		local angle = (i - 1) / #participants * math.pi * 2
		local m = {
			slot = i,
			player = p.player,
			bot = p.bot == true,
			userId = p.userId,
			name = p.name,
			heroId = p.heroId,
			session = session,
			x = math.cos(angle) * 2,
			y = math.sin(angle) * 2,
			ghost = false,
			left = false,
			reviveT = 0,
			bodyX = 0,
			bodyY = 0,
			damage = 0,
			boltT = 0.3,
			arrowT = 0.3,
			lightningT = 0.5,
			auraT = 0.5,
			axeAngle = 0,
			axeCount = 0,
			auraRadius = 0,
			struck = {},
			hp01 = 1,
			dirty = true,
			meT = 0,
			botPick = 0.6,
			botAngle = angle,
			orig = {},
			tomb = nil :: any,
			hrp = nil :: any,
		}
		session.onState = function()
			m.dirty = true
			self:_applyStats(m)
		end
		table.insert(self.members, m)
		self.byUserId[p.userId] = m
		if p.player then
			self:_place(m)
		end
	end
	return self
end

-- ===== helpers used by the simulation modules =====

function Run.NearestMember(self: any, x: number, y: number): (any?, number)
	local best, bestD = nil, math.huge
	for _, m in self.members do
		if not m.ghost and not m.left then
			local dx, dy = m.x - x, m.y - y
			local d = dx * dx + dy * dy
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	return best, bestD
end

function Run.RandomAliveMember(self: any): any?
	local n = 0
	for _, m in self.members do
		if not m.ghost and not m.left then
			n += 1
		end
	end
	if n == 0 then
		return nil
	end
	local pick = math.random(1, n)
	for _, m in self.members do
		if not m.ghost and not m.left then
			pick -= 1
			if pick == 0 then
				return m
			end
		end
	end
	return nil
end

function Run.EdgePoint(self: any, cx: number, cy: number, angle: number, margin: number): (number, number)
	local P = Content.party
	local x, y = math.cos(angle), math.sin(angle)
	local toSide = if math.abs(x) > 0.001 then (P.spawnHalfWidth + margin) / math.abs(x) else math.huge
	local reach = if y >= 0 then P.spawnUp * 0.95 else P.spawnDown
	local toEnd = if math.abs(y) > 0.001 then (reach + margin) / math.abs(y) else math.huge
	local t = math.min(toSide, toEnd)
	local limit = P.maxUnits - 2
	return math.clamp(cx + x * t, -limit, limit), math.clamp(cy + y * t, -limit, limit)
end

function Run.RollDamage(self: any, m: any, base: number): (number, boolean)
	local st = m.session.stats
	return Damage.Outgoing(base, Stats.Get(st, "Might"), Stats.Get(st, "CritChance"), self.rng)
end

function Run.HurtMember(self: any, m: any, raw: number, _fromX: number, _fromY: number)
	if self.immortal or m.ghost or m.left or self.phase ~= "Running" then
		return
	end
	local session = m.session
	if session:TryDamageHero(raw) then
		local dmg = Damage.Incoming(raw, Stats.Get(session.stats, "Armor"))
		self.events:Fx(FX.HeroHurt, m.slot, m.x, m.y, dmg)
		m.dirty = true
		if session.state == "Death" then
			self:_onDeath(m)
		end
	end
end

function Run.OnBossKilled(self: any, bossNumber: number)
	for _, m in self.members do
		m.session.bossesKilled += 1
	end
	if bossNumber == #Content.bossTimes then
		self:End(true)
	end
end

-- ===== character plumbing =====

function Run._character(_self: any, m: any): Model?
	return if m.player then m.player.Character else nil
end

function Run._place(self: any, m: any)
	local char = self:_character(m)
	if char then
		char:PivotTo(CFrame.new(m.x * S, 4, -m.y * S))
	end
	self:_applyStats(m)
end

function Run._applyStats(self: any, m: any)
	local char = self:_character(m)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		local frozen = self.playerCount == 1 and m.session.state == "LevelUp"
		hum.UseJumpPower = true
		hum.JumpPower = 0
		hum.JumpHeight = 0
		hum.WalkSpeed = if frozen then 0 else Stats.Get(m.session.stats, "MoveSpeed") * S
	end
end

function Run._setGhostVisual(self: any, m: any, on: boolean)
	local char = self:_character(m)
	if not char then
		return
	end
	if on then
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				m.orig[d] = d.Transparency
				d.Transparency = 0.65
			end
		end
	else
		for part, t in m.orig do
			if part.Parent then
				part.Transparency = t
			end
		end
		table.clear(m.orig)
	end
end

function Run._makeTomb(self: any, m: any)
	local part = Instance.new("Part")
	part.Name = "Tomb_" .. m.slot
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(110, 220, 255)
	part.Size = Vector3.new(2.2, 4, 2.2)
	part.Transparency = 0.35
	part.CFrame = CFrame.new(m.bodyX * S, 2.2, -m.bodyY * S)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 50)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = m.name
	label.Parent = gui
	part.Parent = tombFolder()
	m.tomb = part
end

function Run._onDeath(self: any, m: any)
	if m.ghost then
		return
	end
	m.ghost = true
	m.reviveT = 0
	m.bodyX, m.bodyY = m.x, m.y
	m.dirty = true
	self.events:Fx(FX.Burst, m.x, m.y, 14, C.Blood, 5, 0.6)
	self.events:Fx(FX.Trauma, 0.5)
	if self.playerCount > 1 then
		self:_setGhostVisual(m, true)
		self:_makeTomb(m)
	end
	self:_checkDefeat()
end

function Run._checkDefeat(self: any)
	local flags = table.create(#self.members, false)
	for i, m in self.members do
		flags[i] = not m.ghost and not m.left
	end
	if Party.AllDown(flags) then
		self:End(false)
	end
end

function Run.PlayerLeft(self: any, player: Player)
	local m = self.byUserId[player.UserId]
	if not m or m.left then
		return
	end
	m.left = true
	if m.tomb then
		m.tomb:Destroy()
		m.tomb = nil
	end
	if self.phase == "Running" then
		self:_checkDefeat()
	end
end

-- ===== intents =====

function Run.Choose(self: any, m: any, index: any)
	if self.phase ~= "Running" or m.ghost or m.left then
		return
	end
	if type(index) ~= "number" or index % 1 ~= 0 then
		return
	end
	local session = m.session
	if session.state ~= "LevelUp" or index < 1 or index > #session.choices then
		return
	end
	session:Choose(index)
	if self.playerCount > 1 then
		session.invulnerableLeft = math.max(session.invulnerableLeft, Content.party.levelUpInvulnSeconds)
	end
	m.dirty = true
	self:_applyStats(m)
end

-- ===== simulation =====

function Run._updateMember(self: any, m: any, dt: number, frozen: boolean)
	-- position
	if m.player then
		local hrp = m.hrp
		if not hrp or not hrp.Parent then
			local char = m.player.Character
			hrp = char and char:FindFirstChild("HumanoidRootPart")
			m.hrp = hrp
			if hrp then
				self:_applyStats(m)
				if m.ghost then
					self:_setGhostVisual(m, true)
				end
			end
		end
		if hrp then
			local p = hrp.Position
			if p.Y < -20 then
				hrp.CFrame = CFrame.new(0, 4, 0)
				m.x, m.y = 0, 0
			else
				m.x, m.y = p.X / S, -p.Z / S
			end
		end
	elseif m.bot then
		m.botAngle += dt * 0.6
		m.x, m.y = math.cos(m.botAngle) * 5, math.sin(m.botAngle) * 5
	end
	local session = m.session
	if not m.ghost and not m.left and not frozen then
		session.invulnerableLeft = math.max(0, session.invulnerableLeft - dt)
		local regen = Stats.Get(session.stats, "Regen")
		local maxHp = session:MaxHp()
		if regen > 0 and session.hp < maxHp then
			session.hp = math.min(maxHp, session.hp + regen * dt)
		end
	end
	m.hp01 = if m.ghost or m.left then 0 else session.hp / session:MaxHp()
	if m.bot and session.state == "LevelUp" then
		m.botPick -= dt
		if m.botPick <= 0 then
			m.botPick = 0.6
			self:Choose(m, 1)
		end
	end
end

function Run._updateRevive(self: any, dt: number)
	if self.playerCount <= 1 then
		return
	end
	local P = Content.party
	for _, m in self.members do
		if m.ghost and not m.left then
			local helpers = 0
			for _, o in self.members do
				if not o.ghost and not o.left then
					local dx, dy = o.x - m.bodyX, o.y - m.bodyY
					if dx * dx + dy * dy <= P.reviveRadius * P.reviveRadius then
						helpers += 1
					end
				end
			end
			local progress, done = Party.ReviveStep(P, m.reviveT, dt, helpers)
			if progress ~= m.reviveT then
				m.reviveT = progress
				m.dirty = true
				if m.tomb then
					local label = m.tomb:FindFirstChild("BillboardGui")
					label = label and label:FindFirstChild("Label")
					if label then
						label.Text = string.format("%s  %d%%", m.name, math.floor(progress / P.reviveSeconds * 100))
					end
				end
			end
			if done then
				RunSession.Revive(m.session, P.reviveHpFraction, P.reviveInvulnSeconds)
				m.ghost = false
				m.reviveT = 0
				m.x, m.y = m.bodyX, m.bodyY
				self:_setGhostVisual(m, false)
				if m.tomb then
					m.tomb:Destroy()
					m.tomb = nil
				end
				self:_place(m)
				self.events:Fx(FX.Ring, m.bodyX, m.bodyY, 3, 0.7, C.Green)
				self.events:Fx(FX.Burst, m.bodyX, m.bodyY, 16, C.Green, 5, 0.6)
				m.dirty = true
			end
		end
	end
end

function Run.Step(self: any, dt: number)
	if self.phase ~= "Running" then
		return
	end
	local frozen = self.playerCount == 1 and self.members[1].session.state == "LevelUp"
	for _, m in self.members do
		self:_updateMember(m, dt, frozen)
		if m.session.state == "Death" and not m.ghost and not m.left then
			self:_onDeath(m)
		end
	end
	if self.phase ~= "Running" then
		return
	end
	if not frozen then
		local prev = self.time
		self.time += dt
		local boss = self.waves:BossDue(prev, self.time)
		if boss > 0 then
			self.bossIntroLeft = Constants.BOSS_INTRO_SECONDS
			self.events:Fx(FX.Banner, 1, Constants.BOSS_INTRO_SECONDS)
			self.enemies:SpawnBoss(boss)
		end
		if self.bossIntroLeft > 0 then
			self.bossIntroLeft -= dt
		end
		local swarm = self.waves:IsSwarm(self.time)
		if swarm and not self.swarmActive then
			self.events:Fx(FX.Banner, 2, 3)
		end
		self.swarmActive = swarm
		self.enemies:Update(dt, self.bossIntroLeft <= 0)
		self.combat:Update(dt)
		self.pickups:Update(dt)
		self:_updateRevive(dt)
		if self.time >= Content.runLengthSeconds and self.phase == "Running" then
			self:End(true)
		end
	end
	if self.phase ~= "Running" then
		return
	end
	for _, m in self.members do
		m.meT -= dt
		if m.dirty or m.meT <= 0 then
			m.meT = 0.2
			m.dirty = false
			self:_sendMe(m)
		end
	end
	self.snapAcc += dt
	if self.snapAcc >= 1 / Content.party.snapshotHz then
		self.snapAcc = 0
		self:_snapshot()
	end
end

-- ===== networking =====

function Run._sendMe(self: any, m: any)
	if not m.player then
		return
	end
	local s = m.session
	local choices = {}
	for i, c in s.choices do
		choices[i] = { kind = c.kind, id = c.id, newLevel = c.newLevel }
	end
	local owned = {}
	for id, lv in s.owned do
		owned[id] = lv
	end
	self.remotes.ev:FireClient(m.player, "Me", {
		slot = m.slot,
		hp = s.hp,
		maxHp = s:MaxHp(),
		xp = s.xp,
		xpNext = s:XpToNext(),
		level = s.level,
		gold = s.gold,
		kills = s.kills,
		state = s.state,
		ghost = m.ghost,
		reviveT = m.reviveT,
		reviveNeed = Content.party.reviveSeconds,
		owned = owned,
		choices = choices,
	})
end

function Run._snapshot(self: any)
	self.snapSeq += 1
	local seq = self.snapSeq
	local snap = self.remotes.snap
	snap:FireAllClients(Wire.packPlayers(self.members, seq, self.time))
	local E = self.enemies
	local n = E:BuildList()
	local step = Wire.MAX_ENEMIES
	for from = 1, n, step do
		snap:FireAllClients(Wire.packEnemies(E.items, E.list, from, math.min(n, from + step - 1), seq))
	end
	local cb = self.combat
	step = Wire.MAX_PROJECTILES
	for from = 1, cb.listN, step do
		snap:FireAllClients(Wire.packProjectiles(cb.items, cb.list, from, math.min(cb.listN, from + step - 1), seq))
	end
	local pk = self.pickups
	step = Wire.MAX_PICKUPS
	for from = 1, pk.movingN, step do
		snap:FireAllClients(Wire.packPickups(pk.items, pk.moving, from, math.min(pk.movingN, from + step - 1), seq))
	end
	self:FlushEvents()
end

function Run.FlushEvents(self: any)
	local batch = self.events:Flush()
	if batch then
		self.remotes.ev:FireAllClients("B", batch)
	end
end

function Run.SlotList(self: any): { any }
	local list = {}
	for i, m in self.members do
		list[i] = { slot = m.slot, userId = m.userId, name = m.name, heroId = m.heroId, bot = m.bot }
	end
	return list
end

-- Everything a client that joins mid-run needs to render the current pickups.
function Run.SendFull(self: any, player: Player)
	local flat, n = {}, 0
	for id, it in self.pickups.items do
		if it.alive then
			flat[n + 1], flat[n + 2], flat[n + 3], flat[n + 4], flat[n + 5] = id, it.kind, it.x, it.y, it.value
			n += 5
		end
	end
	self.remotes.ev:FireClient(player, "Full", { slots = self:SlotList(), p = flat })
end

function Run.End(self: any, victory: boolean)
	if self.phase ~= "Running" then
		return
	end
	self.phase = "Ended"
	local list = {}
	for i, m in self.members do
		list[i] = {
			slot = m.slot,
			userId = m.userId,
			name = m.name,
			heroId = m.heroId,
			kills = m.session.kills,
			level = m.session.level,
			damage = math.floor(m.damage),
			gold = m.session.gold,
			alive = not m.ghost and not m.left,
		}
	end
	self.results =
		{ victory = victory, time = self.time, members = list, bosses = self.members[1].session.bossesKilled }
	self:FlushEvents()
	self.remotes.ev:FireAllClients("Results", self.results)
	for _, m in self.members do
		if m.player and m.player.Parent then
			local char = m.player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = 0
			end
		end
	end
	if self.onEnded then
		self.onEnded()
	end
end

function Run.Destroy(self: any)
	self.phase = "Destroyed"
	for _, m in self.members do
		if m.tomb then
			m.tomb:Destroy()
			m.tomb = nil
		end
		self:_setGhostVisual(m, false)
	end
end

-- ===== debug (only wired up in Studio, see Debug.luau) =====

function Run.DebugSkipTo(self: any, seconds: number)
	self.time = seconds
end

return Run
