--!nonstrict
-- Client side of the wire: receives snapshots/events, keeps the replicated run state, forwards intents.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Wire = require(Shared.Wire)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local ev = remotes:WaitForChild("Ev")
local cmd = remotes:WaitForChild("Cmd")
local snap = remotes:WaitForChild("Snap")

local Net = {}

Net.state = {
	phase = "Lobby", -- Lobby | Running | Results
	roster = nil,
	slots = {}, -- slot -> { slot, userId, name, heroId, bot }
	mySlot = 0,
	me = nil,
	time = 0,
	lastSeq = 0,
	players = {}, -- slot -> { ghost, left, hp01, axeCount, axeAngle, auraR }
	enemies = {}, -- id -> entity
	pickups = {}, -- id -> entity
	projSeq = -1,
	projN = 0,
	projT = 0,
	pkind = {},
	px = {},
	py = {},
	pspd = {},
	pdir = {},
	results = nil,
}
Net.handlers = {} -- roster, runStart, me, results, toLobby, batch, reset

local state = Net.state
local curSeq = 0

function Net.send(kind, a, b, c)
	cmd:FireServer(kind, a, b, c)
end

local function newer(a: number, b: number): boolean -- is seq a newer than b (16-bit wrap)
	return (a - b) % 65536 < 32768 and a ~= b
end

local function onPlayer(slot, ghost, left, hp01, axeCount, axeAngle, auraR)
	local p = state.players[slot]
	if not p then
		p = {}
		state.players[slot] = p
	end
	p.ghost, p.left, p.hp01, p.axeCount, p.axeAngle, p.auraR = ghost, left, hp01, axeCount, axeAngle, auraR
end

local function onEnemy(id, def, tele, x, y, hp, face, lift)
	local t = os.clock()
	local e = state.enemies[id]
	if not e then
		e = { def = def, ax = x, ay = y, bx = x, by = y, at = t, bt = t, flash = 0, phase = math.random() * 6 }
		state.enemies[id] = e
	elseif e.def ~= def then
		e.def, e.ax, e.ay, e.bx, e.by, e.at, e.bt = def, x, y, x, y, t, t
	else
		e.ax, e.ay, e.at = e.bx, e.by, e.bt
		e.bx, e.by, e.bt = x, y, t
	end
	e.hp, e.face, e.tele, e.lift, e.seq = hp, face, tele, lift, curSeq
end

local function onProjectile(kind, x, y, spd, dir)
	local n = state.projN + 1
	state.projN = n
	state.pkind[n], state.px[n], state.py[n], state.pspd[n], state.pdir[n] = kind, x, y, spd, dir
end

local function onPickupMove(id, x, y)
	local p = state.pickups[id]
	if p then
		p.tx, p.ty = x, y
	end
end

snap.OnClientEvent:Connect(function(b)
	if state.phase ~= "Running" then
		return
	end
	local kind = Wire.kind(b)
	local seq = buffer.readu16(b, 1)
	if kind == Wire.K_PLAYERS then
		local s, time = Wire.unpackPlayers(b, onPlayer)
		state.lastSeq, state.time = s, time
	elseif kind == Wire.K_ENEMIES then
		curSeq = seq
		Wire.unpackEnemies(b, onEnemy)
	elseif kind == Wire.K_PROJECTILES then
		if seq ~= state.projSeq then
			if state.projSeq >= 0 and not newer(seq, state.projSeq) then
				return
			end
			state.projSeq, state.projN, state.projT = seq, 0, os.clock()
		end
		Wire.unpackProjectiles(b, onProjectile)
	elseif kind == Wire.K_PICKUPS then
		Wire.unpackPickups(b, onPickupMove)
	end
end)

function Net.resetWorld()
	if Net.handlers.reset then
		Net.handlers.reset() -- release pooled parts while the tables still hold them
	end
	state.enemies = {}
	state.pickups = {}
	state.players = {}
	state.projN, state.projSeq = 0, -1
	state.time, state.lastSeq = 0, 0
	state.me = nil
	state.results = nil
end

ev.OnClientEvent:Connect(function(kind, payload)
	local h = Net.handlers
	if kind == "B" then
		if state.phase == "Running" and h.batch then
			h.batch(payload)
		end
	elseif kind == "Me" then
		state.me = payload
		state.mySlot = payload.slot
		if h.me then
			h.me(payload)
		end
	elseif kind == "Roster" then
		state.roster = payload
		if h.roster then
			h.roster(payload)
		end
	elseif kind == "RunStart" then
		Net.resetWorld()
		state.phase = "Running"
		state.slots = {}
		state.mySlot = 0
		local me = game:GetService("Players").LocalPlayer.UserId
		for _, s in payload.slots do
			state.slots[s.slot] = s
			if s.userId == me then
				state.mySlot = s.slot
			end
		end
		if h.runStart then
			h.runStart(payload)
		end
	elseif kind == "Full" then
		state.slots = {}
		local me = game:GetService("Players").LocalPlayer.UserId
		for _, s in payload.slots do
			state.slots[s.slot] = s
			if s.userId == me then
				state.mySlot = s.slot
			end
		end
		if h.batch then
			h.batch({ p = payload.p })
		end
	elseif kind == "Results" then
		state.phase = "Results"
		state.results = payload
		if h.results then
			h.results(payload)
		end
	elseif kind == "ToLobby" then
		state.phase = "Lobby"
		Net.resetWorld()
		if h.toLobby then
			h.toLobby()
		end
	end
end)

function Net.stale(e): boolean
	local d = (state.lastSeq - e.seq) % 65536
	return d > 3 and d < 32768
end

return Net
