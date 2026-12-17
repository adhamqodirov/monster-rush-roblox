--!nonstrict
-- Angled top-down camera (port of Unity CameraRig): smooth follow, look-ahead, shake, boss nudge.
local Util = require(script.Parent.Util)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Constants = require(Shared.Constants)
local S = Util.S

local Rig = {}
Rig.__index = Rig

function Rig.new(camera: Camera, start: Vector2)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = Constants.CAMERA_FOV
	return setmetatable({
		camera = camera,
		follow = start,
		lookAhead = Vector2.zero,
		nudgeTarget = Vector2.zero,
		nudge = 0,
		halfWidth = 6,
		up = 13,
		down = 9,
	}, Rig)
end

function Rig:Nudge(target: Vector2)
	self.nudgeTarget = target
	self.nudge = 1.8
end

function Rig:Update(hero: Vector2, input: Vector2, trauma: number, dt: number)
	local cam = self.camera
	self.lookAhead = self.lookAhead:Lerp(input * 1.3, 1 - math.exp(-2.5 * dt))
	self.follow = self.follow:Lerp(hero, 1 - math.exp(-9 * dt))
	local focus = self.follow + self.lookAhead
	if self.nudge > 0 then
		self.nudge = math.max(0, self.nudge - dt)
		local k = math.sin(math.clamp(self.nudge / 1.8, 0, 1) * math.pi)
		local d = self.nudgeTarget - focus
		if d.Magnitude > 5 then
			d = d.Unit * 5
		end
		focus += d * k
	end
	if trauma > 0 then
		local power = trauma * trauma * 0.55
		local t = os.clock() * 38
		focus += Vector2.new(math.noise(t, 0.3), math.noise(0.7, t)) * 2 * power
	end
	local fov = math.rad(Constants.CAMERA_FOV)
	local pitch = math.rad(Constants.CAMERA_PITCH)
	local vp = cam.ViewportSize
	local aspect = math.max(0.25, vp.X / math.max(1, vp.Y))
	local distance = math.clamp(Constants.CAMERA_VISIBLE_WIDTH * 0.5 / (math.tan(fov * 0.5) * aspect), 24, 46)
	local look = Vector3.new(0, -math.sin(pitch), -math.cos(pitch))
	local target = Vector3.new(focus.X * S, 0.8 * S, -(focus.Y + 0.7) * S)
	local pos = target - look * distance * S
	cam.CFrame = CFrame.lookAt(pos, target)
	local height = distance * math.sin(pitch)
	local centre = height / math.tan(pitch)
	self.halfWidth = distance * math.tan(fov * 0.5) * aspect
	self.up = height / math.tan(pitch - fov * 0.5) - centre
	self.down = centre - height / math.tan(pitch + fov * 0.5)
end

return Rig
