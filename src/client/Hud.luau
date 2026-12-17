--!nonstrict
-- All screens: menu, HUD, level-up cards, pause, result. Text goes through Loc.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Loc = require(Shared.Loc)
local Content = require(Shared.Content)
local Lookup = require(Shared.Lookup)
local Ui = require(script.Parent.Ui)

local Hud = {}
Hud.__index = Hud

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
	local self = setmetatable({ gui = gui, cards = {} }, Hud)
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
	-- XP bar across the top
	local _, xpFill = Ui.bar(
		root,
		UDim2.new(1, -24, 0, 14),
		UDim2.new(0.5, 0, 0, 10),
		Vector2.new(0.5, 0),
		Color3.fromRGB(110, 190, 255)
	)
	self.xpFill = xpFill
	self.levelLabel =
		Ui.label(root, "", UDim2.fromOffset(90, 28), UDim2.new(0, 14, 0, 28), nil, Color3.fromRGB(255, 226, 120))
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
	-- HP bar bottom-center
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
	-- weapon / passive list (left)
	self.buildLabel =
		Ui.label(root, "", UDim2.fromOffset(220, 120), UDim2.new(0, 14, 0, 60), nil, Color3.fromRGB(230, 220, 200))
	self.buildLabel.TextScaled = false
	self.buildLabel.TextSize = 14
	self.buildLabel.TextXAlignment = Enum.TextXAlignment.Left
	self.buildLabel.TextYAlignment = Enum.TextYAlignment.Top
	-- boss bar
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
	-- banner
	self.banner = Ui.label(
		root,
		"",
		UDim2.fromOffset(500, 70),
		UDim2.new(0.5, 0, 0.3, 0),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(255, 120, 90)
	)
	self.banner.Font = Enum.Font.GothamBlack
	self.banner.Visible = false
	-- pause button
	Ui.button(root, "II", UDim2.fromOffset(44, 44), UDim2.new(1, -14, 0, 62), Vector2.new(1, 0), function()
		if self.onPause then
			self.onPause()
		end
	end)
	-- low-HP vignette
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

function Hud:Update(session, ctx)
	local maxHp = session:MaxHp()
	self.hpFill.Size = UDim2.fromScale(math.clamp(session.hp / maxHp, 0, 1), 1)
	self.hpText.Text = string.format("%d / %d", math.ceil(session.hp), math.floor(maxHp))
	self.xpFill.Size = UDim2.fromScale(math.clamp(session.xp / session:XpToNext(), 0, 1), 1)
	self.levelLabel.Text = Loc.get("hud.level", session.level)
	self.timeLabel.Text = fmtTime(session.time)
	self.scoreLabel.Text = Loc.get("hud.score", math.floor(session.time) * 1000 + session.kills)
	self.goldLabel.Text = tostring(session.gold) .. " G"
	local low = session.hp / maxHp < 0.3
	self.vignette.BackgroundTransparency = if low then 0.85 - 0.15 * math.sin(os.clock() * 6) else 1
	local lines = {}
	for _, w in Content.weapons do
		local lv = session.owned[w.id]
		if lv then
			table.insert(lines, Loc.get(w.nameKey) .. "  " .. Loc.get("card.level", lv))
		end
	end
	for _, p in Content.passives do
		local lv = session.owned[p.id]
		if lv then
			table.insert(lines, Loc.get(p.nameKey) .. "  " .. Loc.get("card.level", lv))
		end
	end
	self.buildLabel.Text = table.concat(lines, "\n")
	local boss = ctx.enemies.bossId
	if boss > 0 then
		local e = ctx.enemies.items[boss]
		self.bossBack.Visible = true
		self.bossFill.Size = UDim2.fromScale(math.clamp(e.hp / e.maxHp, 0, 1), 1)
		self.bossName.Text = Loc.get(if e.bossNumber == 1 then "hud.boss.slime" else "hud.boss.necro")
	else
		self.bossBack.Visible = false
	end
end

function Hud:Banner(text: string, seconds: number)
	self.banner.Text = text
	self.banner.Visible = true
	local token = (self.bannerToken or 0) + 1
	self.bannerToken = token
	task.delay(seconds, function()
		if self.bannerToken == token then
			self.banner.Visible = false
		end
	end)
end

function Hud:_overlay(): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BackgroundTransparency = 0.45
	f.BorderSizePixel = 0
	f.Active = true
	f.ZIndex = 20
	f.Parent = self.gui
	return f
end

function Hud:ShowMenu(onPlay: () -> ())
	self:Hide("menu")
	local f = self:_overlay()
	f.BackgroundTransparency = 0.25
	self.menu = f
	local title = Ui.label(
		f,
		Loc.get("menu.title"),
		UDim2.fromScale(0.8, 0.16),
		UDim2.fromScale(0.5, 0.2),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(255, 205, 90)
	)
	title.Font = Enum.Font.GothamBlack
	Ui.label(
		f,
		Loc.get("menu.subtitle"),
		UDim2.fromScale(0.5, 0.05),
		UDim2.fromScale(0.5, 0.32),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(220, 210, 190)
	)
	Ui.button(
		f,
		Loc.get("menu.play"),
		UDim2.fromOffset(260, 80),
		UDim2.fromScale(0.5, 0.52),
		Vector2.new(0.5, 0.5),
		onPlay
	)
	local lang = Ui.button(
		f,
		Loc.language == 1 and "EN / ru" or "en / RU",
		UDim2.fromOffset(160, 54),
		UDim2.fromScale(0.5, 0.68),
		Vector2.new(0.5, 0.5),
		function()
			Loc.setLanguage(if Loc.language == 1 then 2 else 1)
			self:ShowMenu(onPlay)
		end
	)
	lang.BackgroundColor3 = Color3.fromRGB(60, 50, 70)
end

function Hud:ShowLevelUp(session, onChoose: (number) -> ())
	self:Hide("levelup")
	local f = self:_overlay()
	self.levelup = f
	Ui.label(
		f,
		Loc.get("levelup.title"),
		UDim2.fromScale(0.8, 0.1),
		UDim2.fromScale(0.5, 0.12),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(255, 220, 100)
	).Font =
		Enum.Font.GothamBlack
	Ui.label(
		f,
		Loc.get("levelup.pick"),
		UDim2.fromScale(0.5, 0.04),
		UDim2.fromScale(0.5, 0.2),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(220, 210, 190)
	)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(0.94, 0.55)
	row.Position = UDim2.fromScale(0.5, 0.58)
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Parent = f
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0.02, 0)
	layout.Parent = row
	for i, card in session.choices do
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
		cap.MaxSize = Vector2.new(260, 360)
		cap.Parent = p
		local tag = if card.newLevel == 1
			then Loc.get("card.new")
			elseif card.newLevel > 1 then Loc.get("card.level", card.newLevel)
			else ""
		Ui.label(
			p,
			tag,
			UDim2.fromScale(0.8, 0.1),
			UDim2.fromScale(0.5, 0.07),
			Vector2.new(0.5, 0),
			Color3.fromRGB(255, 205, 70)
		)
		Ui.label(p, name, UDim2.fromScale(0.86, 0.2), UDim2.fromScale(0.5, 0.2), Vector2.new(0.5, 0))
		local dl = Ui.label(
			p,
			desc,
			UDim2.fromScale(0.86, 0.4),
			UDim2.fromScale(0.5, 0.42),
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

function Hud:ShowPause(onResume: () -> (), onQuit: () -> ())
	self:Hide("pause")
	local f = self:_overlay()
	self.pause = f
	Ui.label(f, Loc.get("pause.title"), UDim2.fromScale(0.6, 0.1), UDim2.fromScale(0.5, 0.3), Vector2.new(0.5, 0.5)).Font =
		Enum.Font.GothamBlack
	Ui.button(
		f,
		Loc.get("pause.resume"),
		UDim2.fromOffset(280, 70),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5),
		onResume
	)
	Ui.button(
		f,
		Loc.get("pause.quit"),
		UDim2.fromOffset(280, 60),
		UDim2.fromScale(0.5, 0.62),
		Vector2.new(0.5, 0.5),
		onQuit
	)
end

function Hud:ShowResult(session, onRetry: () -> (), onMenu: () -> ())
	self:Hide("result")
	local f = self:_overlay()
	self.result = f
	local won = session.state == "Victory"
	local t = Ui.label(
		f,
		Loc.get(if won then "result.victory" else "result.defeat"),
		UDim2.fromScale(0.8, 0.14),
		UDim2.fromScale(0.5, 0.2),
		Vector2.new(0.5, 0.5),
		if won then Color3.fromRGB(255, 215, 90) else Color3.fromRGB(230, 80, 80)
	)
	t.Font = Enum.Font.GothamBlack
	local p = Ui.panel(f, UDim2.fromOffset(320, 200), UDim2.fromScale(0.5, 0.45), Vector2.new(0.5, 0.5))
	local rows = {
		{ Loc.get("result.time"), fmtTime(session.time) },
		{ Loc.get("result.kills"), tostring(session.kills) },
		{ Loc.get("result.level"), tostring(session.level) },
		{ Loc.get("result.gold"), tostring(session.gold) },
	}
	for i, r in rows do
		local y = 0.06 + (i - 1) * 0.23
		Ui.label(p, r[1], UDim2.fromScale(0.5, 0.16), UDim2.fromScale(0.06, y)).TextXAlignment =
			Enum.TextXAlignment.Left
		Ui.label(
			p,
			r[2],
			UDim2.fromScale(0.36, 0.16),
			UDim2.fromScale(0.94, y),
			Vector2.new(1, 0),
			Color3.fromRGB(255, 220, 120)
		).TextXAlignment =
			Enum.TextXAlignment.Right
	end
	Ui.button(
		f,
		Loc.get("result.retry"),
		UDim2.fromOffset(260, 66),
		UDim2.fromScale(0.5, 0.68),
		Vector2.new(0.5, 0.5),
		onRetry
	)
	Ui.button(
		f,
		Loc.get("result.menu"),
		UDim2.fromOffset(260, 56),
		UDim2.fromScale(0.5, 0.79),
		Vector2.new(0.5, 0.5),
		onMenu
	)
end

function Hud:Hide(which: string)
	local f = self[which]
	if f then
		f:Destroy()
		self[which] = nil
	end
end

return Hud
