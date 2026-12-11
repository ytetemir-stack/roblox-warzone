-- FallDamage: запоминаем скорость падения и при приземлении сообщаем серверу (урон считает FallDamageServer).
-- На парашюте, в самолёте, при падении в воду и при залезании урона нет.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local char = script.Parent
local hum = char:WaitForChild("Humanoid")
local hrp = char:WaitForChild("HumanoidRootPart")
local fallEvent = RS:WaitForChild("FallEvent")
local camera = workspace.CurrentCamera

local SAFE_SPEED = 85
local FS = Enum.HumanoidStateType

local peak = 0

local function exempt()
	local ds = char:GetAttribute("DeployState")
	return ds == "plane" or ds == "freefall" or ds == "parachute" or char:GetAttribute("Mantling") == true
end

RunService.Heartbeat:Connect(function()
	if exempt() then
		peak = 0
		return
	end
	local st = hum:GetState()
	if st == FS.Freefall then
		peak = math.max(peak, -hrp.AssemblyLinearVelocity.Y)
	elseif st == FS.Swimming or st == FS.Climbing or st == FS.Seated or st == FS.Dead then
		peak = 0
	end
end)

-- тряска камеры при жёстком приземлении (кивок вниз и обратно)
local shakeT, shakeAmp, prevOff = 0, 0, 0
RunService:BindToRenderStep("FallShake", Enum.RenderPriority.Camera.Value + 3, function(dt)
	if shakeAmp <= 0 then return end
	shakeT += dt
	local DUR = 0.35
	local off = 0
	if shakeT < DUR then
		off = -shakeAmp * math.sin(math.pi * shakeT / DUR)
	else
		shakeAmp = 0
	end
	local d = off - prevOff
	prevOff = off
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CFrame = camera.CFrame * CFrame.Angles(math.rad(d), 0, 0)
	end
end)
hum.Died:Connect(function()
	pcall(function() RunService:UnbindFromRenderStep("FallShake") end)
end)

hum.StateChanged:Connect(function(old, new)
	if old == FS.Freefall and new ~= FS.Freefall then
		local speed = peak
		peak = 0
		if new == FS.Swimming or new == FS.Dead or exempt() then return end
		if speed > SAFE_SPEED then
			fallEvent:FireServer(speed)
			shakeT, prevOff = 0, 0
			shakeAmp = math.clamp((speed - SAFE_SPEED) / 8, 3, 10)
		end
	end
end)
