--!strict
-- Collects one tick's worth of presentation events as flat number arrays and flushes them as a single batch.
-- Strides: hit 5 (id,x,y,amount,crit) | kill 4 (id,def,x,y) | fx 7 (kind,a..f) | pickup 5 (id,kind,x,y,value) | gone 2 (id,slot)
local Events = {}
Events.__index = Events

local MAX_HITS = 120

function Events.new()
	return setmetatable({ h = {}, hn = 0, k = {}, kn = 0, f = {}, fn = 0, p = {}, pn = 0, g = {}, gn = 0 }, Events)
end

function Events.Hit(self: any, id: number, x: number, y: number, amount: number, crit: boolean)
	if self.hn >= MAX_HITS * 5 then
		return
	end
	local h, n = self.h, self.hn
	h[n + 1], h[n + 2], h[n + 3], h[n + 4], h[n + 5] = id, x, y, amount, if crit then 1 else 0
	self.hn = n + 5
end

function Events.Kill(self: any, id: number, def: number, x: number, y: number)
	local k, n = self.k, self.kn
	k[n + 1], k[n + 2], k[n + 3], k[n + 4] = id, def, x, y
	self.kn = n + 4
end

function Events.Fx(self: any, kind: number, a: number?, b: number?, c: number?, d: number?, e: number?, f: number?)
	local t, n = self.f, self.fn
	t[n + 1], t[n + 2], t[n + 3], t[n + 4], t[n + 5], t[n + 6], t[n + 7] =
		kind, a or 0, b or 0, c or 0, d or 0, e or 0, f or 0
	self.fn = n + 7
end

function Events.Pickup(self: any, id: number, kind: number, x: number, y: number, value: number)
	local p, n = self.p, self.pn
	p[n + 1], p[n + 2], p[n + 3], p[n + 4], p[n + 5] = id, kind, x, y, value
	self.pn = n + 5
end

function Events.Gone(self: any, id: number, slot: number)
	local g, n = self.g, self.gn
	g[n + 1], g[n + 2] = id, slot
	self.gn = n + 2
end

local function slice(src: { number }, n: number): { number }
	return table.move(src, 1, n, 1, table.create(n))
end

-- Returns the batch table, or nil when nothing happened.
function Events.Flush(self: any): any?
	if self.hn + self.kn + self.fn + self.pn + self.gn == 0 then
		return nil
	end
	local batch = {
		h = if self.hn > 0 then slice(self.h, self.hn) else nil,
		k = if self.kn > 0 then slice(self.k, self.kn) else nil,
		f = if self.fn > 0 then slice(self.f, self.fn) else nil,
		p = if self.pn > 0 then slice(self.p, self.pn) else nil,
		g = if self.gn > 0 then slice(self.g, self.gn) else nil,
	}
	self.hn, self.kn, self.fn, self.pn, self.gn = 0, 0, 0, 0, 0
	return batch
end

return Events
