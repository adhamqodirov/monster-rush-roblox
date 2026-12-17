--!nonstrict
-- Sound effects through the Audio API (AudioPlayer -> Wire -> AudioDeviceOutput), pooled and rate limited.
-- All assets are free Pro Sound Effects library items from the Creator Store.
local SoundService = game:GetService("SoundService")

local SOUNDS = {
	hit = { id = "rbxassetid://9113225986", volume = 0.25, pool = 4, gap = 0.08, speed = 1.3 },
	kill = { id = "rbxassetid://9125869504", volume = 0.3, pool = 4, gap = 0.12, speed = 1.6 },
	hurt = { id = "rbxassetid://9125672726", volume = 0.5, pool = 2, gap = 0.2, speed = 1.0 },
	boss = { id = "rbxassetid://9125404320", volume = 0.9, pool = 1, gap = 1.0, speed = 0.8 },
}

local Sfx = {}
Sfx.__index = Sfx

function Sfx.new()
	local self = setmetatable({ pools = {}, last = {}, cursor = {} }, Sfx)
	local out = Instance.new("AudioDeviceOutput")
	out.Name = "MonsterRushOutput"
	out.Parent = SoundService
	for name, s in SOUNDS do
		local pool = {}
		for i = 1, s.pool do
			local p = Instance.new("AudioPlayer")
			p.AssetId = s.id
			p.Volume = s.volume
			p.Parent = SoundService
			local w = Instance.new("Wire")
			w.SourceInstance = p
			w.TargetInstance = out
			w.Parent = p
			pool[i] = p
		end
		self.pools[name] = pool
		self.last[name] = 0
		self.cursor[name] = 0
	end
	return self
end

function Sfx.Play(self, name: string, volumeScale: number?)
	local s = SOUNDS[name]
	local now = os.clock()
	if not s or now - self.last[name] < s.gap then
		return
	end
	self.last[name] = now
	local pool = self.pools[name]
	self.cursor[name] = self.cursor[name] % #pool + 1
	local p = pool[self.cursor[name]]
	p.Volume = s.volume * (volumeScale or 1)
	p.PlaybackSpeed = s.speed * (0.92 + math.random() * 0.16)
	p:Play()
end

-- true when every asset finished loading (for playtest verification)
function Sfx.AllReady(self): (boolean, string)
	for name, pool in self.pools do
		for _, p in pool do
			if not p.IsReady then
				return false, name
			end
		end
	end
	return true, ""
end

return Sfx
