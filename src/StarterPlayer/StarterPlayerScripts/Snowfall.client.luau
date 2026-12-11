-- Snowfall: снег падает вокруг камеры. Только визуал, у каждого игрока свой.
local RunService = game:GetService("RunService")
local camera = workspace.CurrentCamera

local box = Instance.new("Part")
box.Name = "SnowfallEmitter"
box.Anchored = true
box.CanCollide = false
box.CanQuery = false
box.CanTouch = false
box.Transparency = 1
box.Size = Vector3.new(160, 1, 160)
box.Parent = camera

local function emitter(rate, size, speed)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(245, 248, 255))
	e.LightEmission = 0.2
	e.LightInfluence = 0.8
	e.Size = NumberSequence.new(size)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.1, 0.15),
		NumberSequenceKeypoint.new(0.85, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(5, 8)
	e.Rate = rate
	e.Speed = NumberRange.new(speed * 0.7, speed)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.SpreadAngle = Vector2.new(12, 12)
	e.Acceleration = Vector3.new(2, 0, 1)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Rotation = NumberRange.new(0, 360)
	e.Parent = box
	return e
end
emitter(450, 0.22, 9)   -- мелкие хлопья
emitter(120, 0.4, 7)    -- крупные хлопья

RunService.RenderStepped:Connect(function()
	box.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 45, 0))
end)
