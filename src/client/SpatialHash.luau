--!nonstrict
-- Uniform grid hash over enemy ids. Cells are reused between frames (no per-frame allocation after warm-up).
local SpatialHash = {}
SpatialHash.__index = SpatialHash

function SpatialHash.new(cellSize: number)
	return setmetatable({ cell = cellSize, cells = {}, counts = {}, used = {}, usedN = 0 }, SpatialHash)
end

local function key(cx: number, cy: number): number
	return (cx + 512) * 1024 + (cy + 512)
end

function SpatialHash:Clear()
	local counts = self.counts
	for i = 1, self.usedN do
		counts[self.used[i]] = 0
	end
	self.usedN = 0
end

function SpatialHash:Insert(id: number, pos: Vector2)
	local cs = self.cell
	local k = key(math.floor(pos.X / cs), math.floor(pos.Y / cs))
	local arr = self.cells[k]
	if not arr then
		arr = {}
		self.cells[k] = arr
		self.counts[k] = 0
	end
	local n = self.counts[k]
	if n == 0 then
		self.usedN += 1
		self.used[self.usedN] = k
	end
	n += 1
	arr[n] = id
	self.counts[k] = n
end

-- Fills `out` with ids in cells overlapping the circle; returns the count.
function SpatialHash:Query(pos: Vector2, radius: number, out: { number }): number
	local cs = self.cell
	local x0, x1 = math.floor((pos.X - radius) / cs), math.floor((pos.X + radius) / cs)
	local y0, y1 = math.floor((pos.Y - radius) / cs), math.floor((pos.Y + radius) / cs)
	local n, max = 0, #out
	for cx = x0, x1 do
		for cy = y0, y1 do
			local k = key(cx, cy)
			local arr = self.cells[k]
			if arr then
				for i = 1, self.counts[k] do
					if n >= max then
						return n
					end
					n += 1
					out[n] = arr[i]
				end
			end
		end
	end
	return n
end

return SpatialHash
