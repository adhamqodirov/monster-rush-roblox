--!nonstrict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Constants = require(Shared.Constants)
local S = Constants.STUDS_PER_UNIT

local Util = {}
Util.S = S

-- simulation (x, y) -> world; screen-up is world -Z.
function Util.toWorld(v: Vector2, h: number): Vector3
	return Vector3.new(v.X * S, h, -v.Y * S)
end

function Util.fromWorld(p: Vector3): Vector2
	return Vector2.new(p.X / S, -p.Z / S)
end

function Util.part(shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

return Util
