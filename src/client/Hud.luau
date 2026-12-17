--!nonstrict
-- All screens: in-run HUD, party lobby, level-up cards, results.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Loc = require(Shared.Loc)
local Content = require(Shared.Content)
local Lookup = require(Shared.Lookup)
local Ui = require(script.Parent.Ui)

local Hud = {}
Hud.__index = Hud

local BANNERS = { "banner.boss", "banner.swarm" }

local function fmtTime(t: number): string
	t = math.max(0, math.floor(t))
	return string.format("%d:%02d", t // 60, t % 60)
end

function Hud.new()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MonsterRushUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local self = setmetatable({ gui = gui, teamRows = {} }, Hud)
	self:_buildHud()
	return self
end

function Hud:_buildHud()
	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.Parent = self.gui
	self.hudRoot = root
	local _, xpFill = Ui.bar(
		root,
		UDim2.new(1, -24, 0, 14),
		UDim2.new(0.5, 0, 0, 10),
		Vector2.new(0.5, 0),
		Color3.fromRGB(110, 190, 255)
	)
	self.xpFill = xpFill
	self.levelLabel =
		Ui.label(root, "", UDim2.fromOffset(90, 28), UDim2.fromOffset(14, 28), nil, Color3.fromRGB(255, 226, 120))
	self.levelLabel.TextXAlignment = Enum.TextXAlignment.Left
	self.timeLabel = Ui.label(root, "0:00", UDim2.fromOffset(130, 40), UDim2.new(0.5, 0, 0, 26), Vector2.new(0.5, 0))
	self.scoreLabel = Ui.label(
		root,
		"",
		UDim2.fromOffset(180, 22),
		UDim2.new(0.5, 0, 0, 66),
		Vector2.new(0.5, 0),
		Color3.fromRGB(200, 190, 170)
	)
	self.goldLabel = Ui.label(
		root,
		"",
		UDim2.fromOffset(110, 28),
		UDim2.new(1, -14, 0, 28),
		Vector2.new(1, 0),
		Color3.fromRGB(255, 205, 70)
	)
	self.goldLabel.TextXAlignment = Enum.TextXAlignment.Right
	local hpBack, hpFill = Ui.bar(
		root,
		UDim2.fromOffset(300, 22),
		UDim2.new(0.5, 0, 1, -20),
		Vector2.new(0.5, 1),
		Color3.fromRGB(210, 55, 60)
	)
	self.hpFill = hpFill
	self.hpText = Ui.label(hpBack, "", UDim2.fromScale(1, 1))
	self.hpText.ZIndex = 3
	self.buildLabel =
		Ui.label(root, "", UDim2.fromOffset(220, 120), UDim2.fromOffset(14, 60), nil, Color3.fromRGB(230, 220, 200))
	self.buildLabel.TextScaled = false
	self.buildLabel.TextSize = 14
	self.buildLabel.TextXAlignment = Enum.TextXAlignment.Left
	self.buildLabel.TextYAlignment = Enum.TextYAlignment.Top
	-- party panel (teammates)
	local team = Instance.new("Frame")
	team.BackgroundTransparency = 1
	team.Size = UDim2.fromOffset(190, 120)
	team.Position = UDim2.new(1, -14, 0, 70)
	team.AnchorPoint = Vector2.new(1, 0)
	team.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.Parent = team
	self.team = team
	-- boss
	local bossBack, bossFill = Ui.bar(
		root,
		UDim2.fromOffset(360, 18),
		UDim2.new(0.5, 0, 0, 96),
		Vector2.new(0.5, 0),
		Color3.fromRGB(190, 60, 200)
	)
	bossBack.Visible = false
	self.bossBack, self.bossFill = bossBack, bossFill
	self.bossName = Ui.label(bossBack, "", UDim2.fromScale(1, 1))
	self.bossName.ZIndex = 3
	self.bossArrow = Ui.label(
		root,
		"▲",
		UDim2.fromOffset(44, 44),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(255, 80, 90)
	)
	self.bossArrow.Visible = false
	self.banner = Ui.label(
		root,
		"",
		UDim2.fromOffset(500, 70),
		UDim2.fromScale(0.5, 0.3),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(255, 120, 90)
	)
	self.banner.Font = Enum.Font.GothamBlack
	self.banner.Visible = false
	self.ghostLabel = Ui.label(
		root,
		"",
		UDim2.fromOffset(560, 70),
		UDim2.new(0.5, 0, 0.78, 0),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(150, 225, 255)
	)
	self.ghostLabel.Visible = false
	local vig = Instance.new("Frame")
	vig.Size = UDim2.fromScale(1, 1)
	vig.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
	vig.BackgroundTransparency = 1
	vig.BorderSizePixel = 0
	vig.ZIndex = 0
	vig.Parent = root
	local grad = Instance.new("UIGradient")
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.35, 1),
		NumberSequenceKeypoint.new(0.65, 1),
		NumberSequenceKeypoint.new(1, 0.55),
	})
	grad.Parent = vig
	self.vignette = vig
end

function Hud:ShowHud(v: boolean)
	self.hudRoot.Visible = v
end

local function teamRow(parent)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromOffset(190, 30)
	row.Parent = parent
	local name = Ui.label(row, "", UDim2.new(1, 0, 0, 16), UDim2.new(), nil, Color3.fromRGB(235, 225, 205))
	name.TextXAlignment = Enum.TextXAlignment.Right
	local back, fill = Ui.bar(row, UDim2.new(1, 0, 0, 9), UDim2.new(0, 0, 0, 19), nil, Color3.fromRGB(80, 200, 110))
	return { row = row, name = name, fill = fill }
end

-- me: server "Me" payload; players: replicated per-slot snapshot data; slots: slot -> info
function Hud:Update(me, time, kills, state, boss, bossPos, camera)
	local maxHp = math.max(1, me.maxHp)
	self.hpFill.Size = UDim2.fromScale(math.clamp(me.hp / maxHp, 0, 1), 1)
	self.hpText.Text = string.format("%d / %d", math.ceil(me.hp), math.floor(maxHp))
	self.xpFill.Size = UDim2.fromScale(math.clamp(me.xp / me.xpNext, 0, 1), 1)
	self.levelLabel.Text = Loc.get("hud.level", me.level)
	self.timeLabel.Text = fmtTime(time)
	self.scoreLabel.Text = Loc.get("hud.score", math.floor(time) * 1000 + me.kills)
	self.goldLabel.Text = tostring(me.gold) .. " G"
	local low = me.hp / maxHp < 0.3 and not me.ghost
	self.vignette.BackgroundTransparency = if low then 0.85 - 0.15 * math.sin(os.clock() * 6) else 1
	local lines = {}
	for _, w in Content.weapons do
		local lv = me.owned[w.id]
		if lv then
			table.insert(lines, Loc.get(w.nameKey) .. "  " .. Loc.get("card.level", lv))
		end
	end
	for _, p in Content.passives do
		local lv = me.owned[p.id]
		if lv then
			table.insert(lines, Loc.get(p.nameKey) .. "  " .. Loc.get("card.level", lv))
		end
	end
	self.buildLabel.Text = table.concat(lines, "\n")
	if me.ghost then
		self.ghostLabel.Text = Loc.get("hud.ghost")
			.. (
				if me.reviveT > 0
					then "\n" .. Loc.get("hud.reviving", math.floor(me.reviveT / me.reviveNeed * 100))
					else ""
			)
		self.ghostLabel.Visible = true
	else
		self.ghostLabel.Visible = false
	end
	-- teammates
	local n = 0
	for slot, info in state.slots do
		if slot ~= state.mySlot then
			n += 1
			local row = self.teamRows[n]
			if not row then
				row = teamRow(self.team)
				self.teamRows[n] = row
			end
			local pl = state.players[slot]
			row.row.Visible = true
			local down = pl and (pl.ghost or pl.left)
			row.name.Text = info.name .. (if down then "  [" .. Loc.get("hud.down") .. "]" else "")
			row.fill.Size = UDim2.fromScale(if pl then pl.hp01 else 1, 1)
		end
	end
	for i = n + 1, #self.teamRows do
		self.teamRows[i].row.Visible = false
	end
	-- boss bar + off-screen arrow
	if boss then
		self.bossBack.Visible = true
		self.bossFill.Size = UDim2.fromScale(math.clamp(boss.hp, 0, 1), 1)
		self.bossName.Text = Loc.get(if boss.def == 6 then "hud.boss.slime" else "hud.boss.necro")
		local vp = camera.ViewportSize
		local v, onScreen = camera:WorldToViewportPoint(bossPos)
		if onScreen and v.Z > 0 then
			self.bossArrow.Visible = false
		else
			local c = vp / 2
			local d = Vector2.new(v.X - c.X, v.Y - c.Y)
			if v.Z < 0 then
				d = -d
			end
			if d.Magnitude < 1 then
				d = Vector2.new(0, -1)
			end
			d = d.Unit
			local k = math.min(
				(vp.X / 2 - 40) / math.max(0.01, math.abs(d.X)),
				(vp.Y / 2 - 60) / math.max(0.01, math.abs(d.Y))
			)
			self.bossArrow.Position = UDim2.fromOffset(c.X + d.X * k, c.Y + d.Y * k)
			self.bossArrow.Rotation = math.deg(math.atan2(d.X, -d.Y))
			self.bossArrow.Visible = true
		end
	else
		self.bossBack.Visible = false
		self.bossArrow.Visible = false
	end
end

function Hud:Banner(id: number, seconds: number)
	self.banner.Text = Loc.get(BANNERS[id] or BANNERS[1])
	self.banner.Visible = true
	local token = (self.bannerToken or 0) + 1
	self.bannerToken = token
	task.delay(seconds, function()
		if self.bannerToken == token then
			self.banner.Visible = false
		end
	end)
end

function Hud:Hide(which: string)
	local f = self[which]
	if f then
		f:Destroy()
		self[which] = nil
	end
end

function Hud:_overlay(alpha: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BackgroundTransparency = alpha
	f.BorderSizePixel = 0
	f.Active = alpha < 1
	f.ZIndex = 20
	f.Parent = self.gui
	return f
end

-- ===== lobby =====

-- actions: onHero(id), onReady(bool), onStart(), onInvite(), onLang()
function Hud:ShowLobby(roster, myUserId: number, actions, status: string?)
	local scroll = self.lobbyScroll and self.lobbyScroll.CanvasPosition
	self:Hide("lobby")
	local f = self:_overlay(0.35)
	self.lobby = f
	local panel = Ui.panel(f, UDim2.fromScale(0.94, 0.94), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(640, 600)
	cap.Parent = panel
	local sc = Instance.new("ScrollingFrame")
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.Size = UDim2.fromScale(1, 1)
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.CanvasSize = UDim2.new()
	sc.ScrollBarThickness = 5
	sc.Parent = panel
	self.lobbyScroll = sc
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = sc
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = sc
	local order = 0
	local function add(inst, h)
		order += 1
		inst.LayoutOrder = order
		inst.Size = UDim2.new(0.92, 0, 0, h)
		inst.Parent = sc
		return inst
	end
	local function row(h)
		local fr = Instance.new("Frame")
		fr.BackgroundTransparency = 1
		return add(fr, h)
	end
	local me
	for _, m in roster.members do
		if m.userId == myUserId then
			me = m
		end
	end
	local title = Ui.label(sc, Loc.get("menu.title"), UDim2.new(), nil, nil, Color3.fromRGB(255, 205, 90))
	title.Font = Enum.Font.GothamBlack
	add(title, 46)
	add(Ui.label(sc, Loc.get("lobby.title"), UDim2.new(), nil, nil, Color3.fromRGB(220, 210, 190)), 24)
	-- roster
	for _, m in roster.members do
		local r = row(34)
		local nameText = m.name
		if m.userId == roster.hostId then
			nameText ..= "  [" .. Loc.get("lobby.host") .. "]"
		end
		local nm = Ui.label(
			r,
			nameText,
			UDim2.fromScale(0.5, 1),
			UDim2.new(),
			nil,
			if m.connected then Color3.new(1, 1, 1) else Color3.fromRGB(150, 150, 150)
		)
		nm.TextXAlignment = Enum.TextXAlignment.Left
		local hero = Lookup.hero(Content, m.hero)
		local hn = Ui.label(
			r,
			if m.connected then Loc.get(hero.nameKey) else Loc.get("lobby.loading"),
			UDim2.fromScale(0.3, 1),
			UDim2.fromScale(0.5, 0),
			nil,
			Color3.fromRGB(200, 190, 170)
		)
		local mark = if m.playing then "▶" elseif m.ready or m.userId == roster.hostId then "✔" else "…"
		local rd = Ui.label(
			r,
			mark,
			UDim2.fromScale(0.2, 1),
			UDim2.fromScale(0.8, 0),
			nil,
			if m.ready then Color3.fromRGB(110, 255, 140) else Color3.fromRGB(200, 200, 200)
		)
		hn.TextXAlignment = Enum.TextXAlignment.Left
	end
	local spectator = roster.phase == "Running"
	if spectator then
		local s = Ui.label(sc, Loc.get("lobby.spectate"), UDim2.new(), nil, nil, Color3.fromRGB(255, 200, 120))
		add(s, 44)
	else
		add(Ui.label(sc, Loc.get("lobby.hero"), UDim2.new(), nil, nil, Color3.fromRGB(220, 210, 190)), 22)
		local heroRow = row(74)
		local hl = Instance.new("UIListLayout")
		hl.FillDirection = Enum.FillDirection.Horizontal
		hl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		hl.Padding = UDim.new(0, 8)
		hl.Parent = heroRow
		for _, h in Content.heroes do
			local b = Ui.button(heroRow, Loc.get(h.nameKey), UDim2.new(0.31, 0, 1, 0), nil, nil, function()
				actions.onHero(h.id)
			end)
			if me and me.hero == h.id then
				b.BackgroundColor3 = Color3.fromRGB(60, 140, 80)
			end
		end
		local ready = me and me.ready
		local isHost = roster.hostId == myUserId
		local btnRow = row(62)
		local bl = Instance.new("UIListLayout")
		bl.FillDirection = Enum.FillDirection.Horizontal
		bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		bl.Padding = UDim.new(0, 8)
		bl.Parent = btnRow
		if not isHost then
			local rb = Ui.button(
				btnRow,
				Loc.get(if ready then "lobby.unready" else "lobby.ready"),
				UDim2.new(1, 0, 1, 0),
				nil,
				nil,
				function()
					actions.onReady(not ready)
				end
			)
			if ready then
				rb.BackgroundColor3 = Color3.fromRGB(60, 140, 80)
			end
		else
			local others, allReady = 0, true
			for _, m in roster.members do
				if m.userId ~= myUserId and m.connected then
					others += 1
					if not m.ready then
						allReady = false
					end
				end
			end
			local sb = Ui.button(btnRow, Loc.get("lobby.start"), UDim2.new(1, 0, 1, 0), nil, nil, function()
				actions.onStart()
			end)
			if not allReady then
				sb.BackgroundColor3 = Color3.fromRGB(90, 70, 50)
				sb.AutoButtonColor = false
			end
			self.lobbyStatus = (
				if others == 0 then Loc.get("lobby.solo") elseif allReady then "" else Loc.get("lobby.waitReady")
			)
		end
		if not isHost then
			self.lobbyStatus = Loc.get("lobby.waitHost")
		end
		local st = Ui.label(sc, status or self.lobbyStatus or "", UDim2.new(), nil, nil, Color3.fromRGB(255, 220, 140))
		add(st, 26)
	end
	local inv = Ui.button(sc, Loc.get("lobby.invite"), UDim2.new(), nil, nil, actions.onInvite)
	inv.BackgroundColor3 = Color3.fromRGB(50, 90, 150)
	add(inv, 52)
	local lang = Ui.button(sc, Loc.language == 1 and "EN / ru" or "en / RU", UDim2.new(), nil, nil, actions.onLang)
	lang.BackgroundColor3 = Color3.fromRGB(60, 50, 70)
	add(lang, 40)
	if scroll then
		sc.CanvasPosition = scroll
	end
end

-- ===== level-up (non-blocking in co-op) =====

function Hud:ShowCards(choices, onChoose: (number) -> ())
	self:Hide("cards")
	local f = self:_overlay(1)
	f.Active = false
	self.cards = f
	local t = Ui.label(
		f,
		Loc.get("levelup.title"),
		UDim2.fromScale(0.6, 0.08),
		UDim2.fromScale(0.5, 0.34),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(255, 220, 100)
	)
	t.Font = Enum.Font.GothamBlack
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(0.96, 0.4)
	row.Position = UDim2.fromScale(0.5, 0.7)
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Parent = f
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0.02, 0)
	layout.Parent = row
	for i, card in choices do
		local name, desc
		if card.kind == "Weapon" then
			local d = Lookup.weapon(Content, card.id)
			name, desc = Loc.get(d.nameKey), Loc.get(d.descKey)
		elseif card.kind == "Passive" then
			local d = Lookup.passive(Content, card.id)
			name, desc = Loc.get(d.nameKey), Loc.get(d.descKey)
		elseif card.kind == "Heal" then
			name, desc = Loc.get("card.heal"), Loc.get("card.heal.desc")
		else
			name, desc = Loc.get("card.gold"), Loc.get("card.gold.desc")
		end
		local p = Ui.panel(row, UDim2.fromScale(0.3, 1))
		p.LayoutOrder = i
		local cap = Instance.new("UISizeConstraint")
		cap.MaxSize = Vector2.new(260, 300)
		cap.Parent = p
		local tag = if card.newLevel == 1
			then Loc.get("card.new")
			elseif card.newLevel > 1 then Loc.get("card.level", card.newLevel)
			else ""
		Ui.label(
			p,
			tag,
			UDim2.fromScale(0.8, 0.14),
			UDim2.fromScale(0.5, 0.04),
			Vector2.new(0.5, 0),
			Color3.fromRGB(255, 205, 70)
		)
		Ui.label(p, name, UDim2.fromScale(0.9, 0.26), UDim2.fromScale(0.5, 0.2), Vector2.new(0.5, 0))
		local dl = Ui.label(
			p,
			desc,
			UDim2.fromScale(0.9, 0.44),
			UDim2.fromScale(0.5, 0.48),
			Vector2.new(0.5, 0),
			Color3.fromRGB(210, 200, 185)
		)
		dl.Font = Enum.Font.Gotham
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromScale(1, 1)
		b.BackgroundTransparency = 1
		b.Text = ""
		b.ZIndex = 5
		b.Parent = p
		b.Activated:Connect(function()
			onChoose(i)
		end)
	end
end

-- ===== results =====

function Hud:ShowResults(results, myUserId: number)
	self:Hide("result")
	local f = self:_overlay(0.4)
	self.result = f
	local won = results.victory
	local t = Ui.label(
		f,
		Loc.get(if won then "result.victory" else "result.defeat"),
		UDim2.fromScale(0.8, 0.14),
		UDim2.fromScale(0.5, 0.14),
		Vector2.new(0.5, 0.5),
		if won then Color3.fromRGB(255, 215, 90) else Color3.fromRGB(230, 80, 80)
	)
	t.Font = Enum.Font.GothamBlack
	local panel = Ui.panel(f, UDim2.fromScale(0.94, 0.58), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(640, 340)
	cap.Parent = panel
	Ui.label(
		panel,
		Loc.get("result.party") .. "   " .. fmtTime(results.time),
		UDim2.fromScale(0.9, 0.12),
		UDim2.fromScale(0.05, 0.03),
		nil,
		Color3.fromRGB(255, 220, 120)
	)
	local cols = { Loc.get("result.kills"), Loc.get("result.level"), Loc.get("result.damage"), Loc.get("result.gold") }
	for c = 1, 4 do
		local h = Ui.label(
			panel,
			cols[c],
			UDim2.fromScale(0.15, 0.08),
			UDim2.fromScale(0.35 + (c - 1) * 0.16, 0.17),
			nil,
			Color3.fromRGB(190, 180, 160)
		)
		h.TextXAlignment = Enum.TextXAlignment.Right
	end
	for i, m in results.members do
		local y = 0.26 + (i - 1) * 0.17
		local mine = m.userId == myUserId
		local who = Ui.label(
			panel,
			m.name .. "  (" .. Loc.get("hero." .. m.heroId) .. ")" .. (if m.alive then "" else "  †"),
			UDim2.fromScale(0.33, 0.12),
			UDim2.fromScale(0.03, y),
			nil,
			if mine then Color3.fromRGB(255, 220, 120) else Color3.new(1, 1, 1)
		)
		who.TextXAlignment = Enum.TextXAlignment.Left
		local vals = { m.kills, m.level, m.damage, m.gold }
		for c = 1, 4 do
			local v = Ui.label(
				panel,
				tostring(vals[c]),
				UDim2.fromScale(0.15, 0.12),
				UDim2.fromScale(0.35 + (c - 1) * 0.16, y),
				nil,
				Color3.fromRGB(255, 240, 200)
			)
			v.TextXAlignment = Enum.TextXAlignment.Right
		end
	end
	self.resultCountdown = Ui.label(
		f,
		"",
		UDim2.fromScale(0.6, 0.06),
		UDim2.fromScale(0.5, 0.88),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(220, 210, 190)
	)
end

function Hud:SetResultCountdown(seconds: number)
	if self.resultCountdown then
		self.resultCountdown.Text = Loc.get("result.back", math.max(0, math.ceil(seconds)))
	end
end

function Hud:SetSpectating(name: string?)
	if name then
		self.ghostLabel.Text = Loc.get("hud.spectating", name)
		self.ghostLabel.Visible = true
	end
end

return Hud
