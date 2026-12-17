--!strict
-- Studio-only test hooks. Never active in a published server: needs RunService:IsStudio() AND
-- the workspace attribute "PartyDebug" = true, which nothing in the shipped game sets.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Debug = {}

function Debug.enabled(): boolean
	return RunService:IsStudio() and Workspace:GetAttribute("PartyDebug") == true
end

-- ops: bot | forceStart | skip <seconds> | immortal <bool> | hurt <slot> <amount> | give <slot> <id> | clearEnemies
function Debug.handle(lobby: any, _player: Player, op: any, arg: any, arg2: any)
	if not Debug.enabled() then
		return
	end
	local run = lobby.run
	if op == "bot" then
		lobby:AddBot()
	elseif op == "forceStart" then
		lobby:Start(nil, true)
	elseif op == "skip" and run and type(arg) == "number" then
		run:DebugSkipTo(arg)
	elseif op == "immortal" and run then
		run.immortal = arg == true
	elseif op == "hurt" and run and type(arg) == "number" and type(arg2) == "number" then
		local m = run.members[arg]
		if m then
			m.session.invulnerableLeft = 0
			run:HurtMember(m, arg2, m.x, m.y)
		end
	elseif op == "give" and run and type(arg) == "number" and type(arg2) == "string" then
		local m = run.members[arg]
		if m then
			local lv = 5
			m.session.owned[arg2] = lv
			m.dirty = true
		end
	elseif op == "clearEnemies" and run then
		run.enemies:ClearAll()
	end
end

return Debug
