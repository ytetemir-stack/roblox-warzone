-- DeployClient: камера в самолёте, прыжок, свободное падение и парашют.
-- Пробел в самолёте — прыгнуть, Пробел в падении — открыть парашют.
-- Пробел на парашюте — оторвать его, ещё раз Пробел — раскрыть снова.
-- Парашют откроется сам, если падать слишком низко (после отрыва — у самой земли).
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local char = script.Parent
local hum = char:WaitForChild("Humanoid")
local hrp = char:WaitForChild("HumanoidRootPart")
local dropEvent = RS:WaitForChild("DropEvent")
local camera = workspace.CurrentCamera

local FREEFALL_SPEED = 90      -- скорость падения
local FREEFALL_STEER = 70      -- скорость полёта вбок в падении
local CHUTE_FALL = 20          -- скорость спуска на парашюте
local CHUTE_STEER = 40         -- скорость полёта вбок на парашюте
local AUTO_OPEN_HEIGHT = 90    -- на этой высоте над землёй парашют откроется сам
local RESCUE_HEIGHT = 45       -- то же, если парашют уже отрывали: можно падать дольше
local CUT_DELAY = 0.6          -- столько секунд после раскрытия парашют не оторвать, чтобы не сорвать его случайно
local MIN_CHUTE_HEIGHT = 12    -- с такой высоты можно раскрыть парашют, спрыгнув со здания

local gui = Instance.new("ScreenGui")
gui.Name = "DeployHint"
gui.ResetOnSpawn = true
local hint = Instance.new("TextLabel")
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 1, -140)
hint.Size = UDim2.fromOffset(500, 30)
hint.BackgroundTransparency = 1
hint.Font = Enum.Font.GothamBlack
hint.TextSize = 24
hint.TextColor3 = Color3.new(1, 1, 1)
hint.TextStrokeTransparency = 0.3
hint.Text = ""
hint.Parent = gui
-- надпись меняем только на новую: если писать её каждый кадр, она затирает перевод
local said = ""
local function say(text)
	if text == said then return end
	said = text
	hint.Text = text
end
gui.Parent = player:WaitForChild("PlayerGui")

local function state()
	return char:GetAttribute("DeployState")
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function heightAboveGround()
	rayParams.FilterDescendantsInstances = { char, workspace:FindFirstChild("Plane") }
	local r = workspace:Raycast(hrp.Position, Vector3.new(0, -3000, 0), rayParams)
	return r and (hrp.Position.Y - r.Position.Y) or math.huge
end

-- падаем с высоты пешком (спрыгнули с крыши) — можно раскрыть парашют
local function canChute()
	local s = state()
	if s ~= nil and s ~= "landed" then return false end
	if hum.Health <= 0 or char:GetAttribute("Mantling") then return false end
	if hum:GetState() ~= Enum.HumanoidStateType.Freefall then return false end
	return heightAboveGround() >= MIN_CHUTE_HEIGHT
end

local openedAt = 0      -- когда раскрыли парашют
local wasCut = false    -- уже отрывали в этом прыжке
local requested = nil   -- чтобы не слать одно и то же действие каждый кадр
char:GetAttributeChangedSignal("DeployState"):Connect(function()
	requested = nil
	local s = state()
	if s == "parachute" then openedAt = os.clock() end
	if s == "landed" or s == "plane" then wasCut = false end
end)
local function cutChute()
	if os.clock() - openedAt < CUT_DELAY then return end
	wasCut = true
	dropEvent:FireServer("cut")
end

UIS.InputBegan:Connect(function(input)
	if UIS:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.Space then
		local s = state()
		if s == "plane" then
			dropEvent:FireServer("jump")
		elseif s == "freefall" then
			dropEvent:FireServer("open")
		elseif s == "parachute" then
			cutChute()
		elseif canChute() then
			-- ждём кадр: если пробел уже ушёл на залезание на край — парашют не открываем
			task.defer(function()
				if canChute() then dropEvent:FireServer("open") end
			end)
		end
	end
end)

-- кнопка ПРЫГНУТЬ / ПАРАШЮТ на телефоне
local Controls = require(RS:WaitForChild("Controls"))
local deployTouch = Controls.on("deploy", function()
	local s = state()
	if s == "plane" then
		dropEvent:FireServer("jump")
	elseif s == "freefall" or canChute() then
		dropEvent:FireServer("open")
	elseif s == "parachute" then
		cutChute()
	end
end)
script.Destroying:Connect(function() deployTouch:Disconnect() end)

-- Камера от 3 лица в самолёте / падении / на парашюте: крутится мышкой, колесо — зум.
local DIST = { plane = 85, freefall = 16, parachute = 20 }
local SENS = 0.0045
local yaw, pitch = nil, math.rad(-15)
local curDist = nil
local zoomMul = 1
local active = false

-- на телефоне камеру в воздухе крутит палец (мышиного сдвига там нет)
local touchDelta = Vector2.zero
UIS.InputChanged:Connect(function(input, gp)
	if not gp and input.UserInputType == Enum.UserInputType.Touch then
		touchDelta += Vector2.new(input.Delta.X, input.Delta.Y)
	end
end)

local camRay = RaycastParams.new()
camRay.FilterType = Enum.RaycastFilterType.Exclude

local function isDeploy(s)
	return s == "plane" or s == "freefall" or s == "parachute"
end

-- в воздухе убираем дымку (только у себя), чтобы с самолёта было видно карту; у земли возвращаем как было
local atmo = game:GetService("Lighting"):FindFirstChildOfClass("Atmosphere")
if atmo and atmo:GetAttribute("BaseDensity") == nil then
	atmo:SetAttribute("BaseDensity", atmo.Density)
	atmo:SetAttribute("BaseHaze", atmo.Haze)
end
local skyAlpha = 0
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
RunService.RenderStepped:Connect(function(dt)
	if not atmo then return end
	-- слой облаков идёт ниже самолёта и закрывает карту — в воздухе прячем его у себя
	if clouds then clouds.Enabled = skyAlpha < 0.3 end
	local s = state()
	local target = 0
	if s == "plane" then
		target = 1
	elseif s == "freefall" or s == "parachute" then
		target = math.clamp((hrp.Position.Y - 60) / 200, 0, 1)
	end
	skyAlpha += (target - skyAlpha) * math.min(1, dt * 1.5)
	local bd, bh = atmo:GetAttribute("BaseDensity"), atmo:GetAttribute("BaseHaze")
	atmo.Density = bd + (0.03 - bd) * skyAlpha
	atmo.Haze = bh + (0 - bh) * skyAlpha
end)

UIS.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseWheel and isDeploy(state()) then
		zoomMul = math.clamp(zoomMul - input.Position.Z * 0.12, 0.5, 2.2)
	end
end)

local function showCharacter()
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			d.LocalTransparencyModifier = 0
		end
	end
end

local function onRender()
	local s = state()
	if not isDeploy(s) then
		if active then
			-- приземлились: обратно в первое лицо, смотрим туда же, куда смотрела камера
			active = false
			local head = char:FindFirstChild("Head")
			if head and yaw then
				camera.CFrame = CFrame.new(head.Position) * CFrame.fromEulerAnglesYXZ(0, yaw, 0)
			end
			camera.CameraType = Enum.CameraType.Custom
			camera.CameraSubject = hum
			yaw, curDist = nil, nil
			-- от первого лица своё тело снова прячем (иначе волосы/голова лезут в кадр)
			for _, d in char:GetDescendants() do
				if d:IsA("BasePart") and not d:FindFirstAncestorOfClass("Tool") then
					d.LocalTransparencyModifier = 1
				end
			end
		end
		local chute = canChute()
		if char:GetAttribute("CanChute") ~= chute then char:SetAttribute("CanChute", chute) end
		say(chute and not Controls.isTouch() and "[ПРОБЕЛ] ПАРАШЮТ" or "")
		touchDelta = Vector2.zero
		return
	end

	local target
	local plane = workspace:FindFirstChild("Plane")
	if s == "plane" then
		if not (plane and plane.PrimaryPart) then return end
		target = plane.PrimaryPart.Position + Vector3.new(0, 6, 0)
		if not yaw then
			local lv = plane.PrimaryPart.CFrame.LookVector
			yaw = math.atan2(-lv.X, -lv.Z) + math.rad(25)
			pitch = math.rad(-48)
		end
		say(Controls.isTouch() and "" or "[ПРОБЕЛ] ПРЫГНУТЬ   •   МЫШЬ — ОСМОТРЕТЬСЯ")
	else
		target = hrp.Position + Vector3.new(0, 2.5, 0)
		if not yaw then
			local lv = hrp.CFrame.LookVector
			yaw = math.atan2(-lv.X, -lv.Z)
			pitch = math.rad(-45)
		end
		say(Controls.isTouch() and "" or s == "freefall" and "[ПРОБЕЛ] ОТКРЫТЬ ПАРАШЮТ" or "[ПРОБЕЛ] ОТОРВАТЬ ПАРАШЮТ")
		showCharacter()
	end
	active = true

	camera.CameraType = Enum.CameraType.Scriptable
	UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
	local d = Controls.isTouch() and touchDelta or UIS:GetMouseDelta()
	touchDelta = Vector2.zero
	yaw -= d.X * SENS
	pitch = math.clamp(pitch - d.Y * SENS, math.rad(-80), math.rad(65))

	local want = DIST[s] * zoomMul
	curDist = curDist and (curDist + (want - curDist) * 0.08) or want

	local rot = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
	local dist = curDist
	camRay.FilterDescendantsInstances = { char, plane }
	local hit = workspace:Raycast(target, -rot.LookVector * dist, camRay)
	if hit then
		dist = math.max(1.5, (hit.Position - target).Magnitude - 1)
	end
	camera.CFrame = CFrame.new(target - rot.LookVector * dist) * rot
	camera.Focus = CFrame.new(target)
end

RunService:BindToRenderStep("DeployCamera", Enum.RenderPriority.Camera.Value + 2, onRender)
script.Destroying:Connect(function()
	pcall(function() RunService:UnbindFromRenderStep("DeployCamera") end)
end)
hum.Died:Connect(function()
	pcall(function() RunService:UnbindFromRenderStep("DeployCamera") end)
	if camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end
end)
-- на случай респавна с застрявшей камерой
if camera.CameraType == Enum.CameraType.Scriptable then
	camera.CameraType = Enum.CameraType.Custom
end
camera.CameraSubject = hum

RunService.Heartbeat:Connect(function()
	local s = state()
	if s ~= "freefall" and s ~= "parachute" then
		requested = nil
		return
	end

	if hum.FloorMaterial ~= Enum.Material.Air or hum:GetState() == Enum.HumanoidStateType.Swimming then
		if requested ~= "land" then
			requested = "land"
			dropEvent:FireServer("land")
		end
		return
	end

	if s == "freefall" and requested ~= "open" and heightAboveGround() < (wasCut and RESCUE_HEIGHT or AUTO_OPEN_HEIGHT) then
		requested = "open"
		dropEvent:FireServer("open")
	end

	local fall = (s == "freefall") and FREEFALL_SPEED or CHUTE_FALL
	local steer = (s == "freefall") and FREEFALL_STEER or CHUTE_STEER
	local move = hum.MoveDirection
	local v = hrp.AssemblyLinearVelocity
	hrp.AssemblyLinearVelocity = Vector3.new(move.X * steer, math.max(v.Y, -fall), move.Z * steer)
end)
