--!strict
-- Uniform grid over scalar positions. Zero allocation after warm-up.
local Spatial = {}
Spatial.__index = Spatial

function Spatial.new(cell: number)
	return setmetatable({ cell = cell, buckets = {}, counts = {}, used = {}, usedN = 0 }, Spatial)
end

local function key(cx: number, cy: number): number
	return (cx + 2048) * 8192 + (cy + 2048)
end

function Spatial.Clear(self: any)
	local counts, used = self.counts, self.used
	for i = 1, self.usedN do
		counts[used[i]] = 0
	end
	self.usedN = 0
end

function Spatial.Insert(self: any, id: number, x: number, y: number)
	local c = self.cell
	local k = key(math.floor(x / c), math.floor(y / c))
	local b = self.buckets[k]
	if not b then
		b = {}
		self.buckets[k] = b
		self.counts[k] = 0
	end
	local n = self.counts[k]
	if n == 0 then
		self.usedN += 1
		self.used[self.usedN] = k
	end
	n += 1
	b[n] = id
	self.counts[k] = n
end

-- Writes candidate ids into `out` and returns how many.
function Spatial.Query(self: any, x: number, y: number, r: number, out: { number }): number
	local c = self.cell
	local buckets, counts = self.buckets, self.counts
	local n = 0
	for cx = math.floor((x - r) / c), math.floor((x + r) / c) do
		for cy = math.floor((y - r) / c), math.floor((y + r) / c) do
			local k = key(cx, cy)
			local cnt = counts[k]
			if cnt and cnt > 0 then
				local b = buckets[k]
				for i = 1, cnt do
					n += 1
					out[n] = b[i]
				end
			end
		end
	end
	return n
end

return Spatial
