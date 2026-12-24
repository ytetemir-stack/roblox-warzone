-- Movement: бег (нажать Shift), присед (C / Ctrl), подкат (C или Ctrl на бегу), лёжа (Z), стамина
-- Бег включается нажатием Shift (как в Warzone) и выключается, когда остановился или кончилась стамина.
-- Так сделано, потому что Shift+C в Roblox не доходит до скрипта.
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local char = script.Parent
local hum = char:WaitForChild("Humanoid")
local hrp = char:WaitForChild("HumanoidRootPart")
local stanceEvent = RS:WaitForChild("StanceEvent")
local Controls = require(RS:WaitForChild("Controls"))

-- скорости
local SPEED = { stand = 14, sprint = 22, crouch = 8, prone = 4 }
-- насколько опускается камера
local CAM = { stand = 0, crouch = -0.95, slide = -1.8, prone = -2.6 }
-- подкат
local SLIDE_SPEED = 45
local SLIDE_END_SPEED = 12
local SLIDE_TIME = 0.8
local SLIDE_COOLDOWN = 1
-- стамина
local STAMINA_MAX = 100
local SPRINT_DRAIN = 18      -- в секунду на бегу
local SLIDE_COST = 25        -- за один подкат
local REGEN = 22             -- восстановление в секунду
local REGEN_DELAY = 1        -- пауза перед восстановлением
local EXHAUST_MIN = 25       -- после нуля бег снова доступен от этого значения

local DEFAULT_JUMP, NO_JUMP = hum.JumpHeight, 0.01
local stance = "stand"
local sprintOn = false
local slideDir = nil
local slideStart = 0
local lastSlide = -math.huge
local camY = 0
local stamina = STAMINA_MAX
local lastStaminaUse = -math.huge
local exhausted = false

char:SetAttribute("Stamina", stamina)
char:SetAttribute("StaminaMax", STAMINA_MAX)

local function isMoving()
	return hum.MoveDirection.Magnitude > 0.1
end

local function canSprint()
	return sprintOn and not exhausted and stance == "stand" and isMoving()
end

local function setStance(new)
	if stance == new then return end
	stance = new
	if new ~= "slide" then slideDir = nil end
	-- не ноль: при нуле Roblox прячет на телефоне кнопку прыжка, а ею встают
	hum.JumpHeight = (new == "stand") and DEFAULT_JUMP or NO_JUMP
	stanceEvent:FireServer(new)
end

local function startSlide()
	if not isMoving() then return end
	if os.clock() - lastSlide < SLIDE_COOLDOWN then return end
	if stamina < SLIDE_COST then return end
	if hum.FloorMaterial == Enum.Material.Air then return end
	lastSlide = os.clock()
	stamina -= SLIDE_COST
	lastStaminaUse = os.clock()
	local dir = hum.MoveDirection
	slideDir = Vector3.new(dir.X, 0, dir.Z).Unit
	slideStart = os.clock()
	setStance("slide")
end

local function onCrouchKey()
	if stance == "stand" and canSprint() then
		startSlide()
	elseif stance == "crouch" or stance == "slide" then
		setStance("stand")
	else
		setStance("crouch")
	end
end

local function toggleSprint()
	if stance == "crouch" or stance == "prone" then
		setStance("stand")
	end
	sprintOn = not sprintOn
end

-- Лечь можно только на землю: в воздухе лежачее тело касается её раньше, чем ноги её находят,
-- и игрок скользит в состоянии Freefall без управления. Поэтому в воздухе ждём приземления.
local PRONE_WAIT = 1.5      -- дольше просьбу лечь не помним
local PRONE_AIR_TIME = 0.25 -- столько лёжа без опоры, значит сполз с края: встаём до приземления
local proneUntil = 0
local lastGround = os.clock()

local function onGround()
	return hum.FloorMaterial ~= Enum.Material.Air and hum:GetState() == Enum.HumanoidStateType.Running
end

local function toggleProne()
	if stance == "prone" then
		setStance("stand")
	elseif onGround() then
		setStance("prone")
	else
		proneUntil = proneUntil > os.clock() and 0 or os.clock() + PRONE_WAIT
	end
end

local function updateProne()
	local now = os.clock()
	if onGround() then
		lastGround = now
		if proneUntil > now then setStance("prone") end
		proneUntil = 0
	elseif stance == "prone" and now - lastGround > PRONE_AIR_TIME then
		setStance("stand")
		proneUntil = now + PRONE_WAIT
	end
end

-- C опрашиваем каждый кадр (ниже в Heartbeat), так надёжнее, чем событие
-- gameProcessed не смотрим, проверяем только, не пишет ли игрок в чат
UIS.InputBegan:Connect(function(input)
	if UIS:GetFocusedTextBox() or hum.Health <= 0 then return end
	local key = input.KeyCode

	if key == Enum.KeyCode.LeftShift then
		toggleSprint()
	elseif key == Enum.KeyCode.LeftControl then
		onCrouchKey()
	elseif key == Enum.KeyCode.Z then
		toggleProne()
	end
end)

-- кнопки на телефоне (скрипт персонажа пересоздаётся после смерти, поэтому старые подписки снимаем)
local touch = {
	Controls.on("sprint", function() if hum.Health > 0 then toggleSprint() end end),
	Controls.on("crouch", function() if hum.Health > 0 then onCrouchKey() end end),
	Controls.on("prone", function() if hum.Health > 0 then toggleProne() end end),
	Controls.on("aim", function() sprintOn = false end),
}
script.Destroying:Connect(function()
	for _, c in touch do c:Disconnect() end
end)

UIS.JumpRequest:Connect(function()
	if stance == "crouch" or stance == "prone" then
		setStance("stand")
		-- то же нажатие не должно ещё и подбросить: только встаём
		hum.JumpHeight = NO_JUMP
		task.delay(0.35, function()
			if stance == "stand" then hum.JumpHeight = DEFAULT_JUMP end
		end)
	elseif stance == "slide" then
		setStance("stand")
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

local cWasDown = false
local lastMoveTime = 0

RunService.Heartbeat:Connect(function(dt)
	if hum.Health <= 0 then return end
	updateProne()

	-- клавиша C (присед / подкат)
	local cDown = UIS:IsKeyDown(Enum.KeyCode.C) and not UIS:GetFocusedTextBox()
	if cDown and not cWasDown then
		onCrouchKey()
	end
	cWasDown = cDown

	-- подкат
	if stance == "slide" and slideDir then
		local t = (os.clock() - slideStart) / SLIDE_TIME
		if t >= 1 then
			setStance("crouch")
		else
			local speed = SLIDE_SPEED + (SLIDE_END_SPEED - SLIDE_SPEED) * t
			local v = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = Vector3.new(slideDir.X * speed, v.Y, slideDir.Z * speed)
		end
	end

	-- бег выключается, если остановился (и Shift не зажат), кончилась стамина или сменил позу
	if isMoving() then lastMoveTime = os.clock() end
	local stopped = os.clock() - lastMoveTime > 0.3 and not UIS:IsKeyDown(Enum.KeyCode.LeftShift)
	local me = game:GetService("Players").LocalPlayer
	local ads = me:GetAttribute("ADS") or 0
	if sprintOn and (stopped or exhausted or stance ~= "stand" or me:GetAttribute("Firing") or ads > 0.3) then
		sprintOn = false
	end

	-- стамина
	local sprinting = canSprint()
	char:SetAttribute("Sprinting", sprinting)
	if sprinting then
		stamina = math.max(0, stamina - SPRINT_DRAIN * dt)
		lastStaminaUse = os.clock()
		if stamina <= 0 then exhausted = true end
	elseif os.clock() - lastStaminaUse >= REGEN_DELAY then
		stamina = math.min(STAMINA_MAX, stamina + REGEN * dt)
	end
	-- в лобби стамина бесконечная
	if not me:GetAttribute("InMatch") then
		stamina = STAMINA_MAX
		exhausted = false
	end
	if exhausted and stamina >= EXHAUST_MIN then exhausted = false end
	char:SetAttribute("Stamina", stamina)
	char:SetAttribute("Exhausted", exhausted)

	-- скорость
	if stance == "prone" then
		hum.WalkSpeed = SPEED.prone
	elseif stance == "crouch" or stance == "slide" then
		hum.WalkSpeed = SPEED.crouch
	elseif sprinting then
		hum.WalkSpeed = SPEED.sprint
	else
		hum.WalkSpeed = SPEED.stand
	end
	-- в прицеле идём медленнее
	hum.WalkSpeed *= (1 - 0.4 * ads)
end)

-- камера опускается вместе с телом; лёжа — ставим её точно в голову (тело лежит ниже и впереди),
-- иначе камера висит над спиной и видно свои руки снизу
local head = char:WaitForChild("Head")
local HEAD_FOCUS = Vector3.new(0, 1.5, 0) -- куда смотрит камера по умолчанию (над центром тела)
local camOffset = Vector3.zero

-- голова лежащего заходит в стену, а смотреть сквозь неё нельзя: останавливаем камеру перед стеной
local EYE_GAP = 0.6
local eyeParams = RaycastParams.new()
eyeParams.FilterDescendantsInstances = { char }
eyeParams.RespectCanCollide = true
local function beforeWall(eye)
	local hips = char:FindFirstChild("LowerTorso")
	if not hips then return eye end
	local way = eye - hips.Position
	local hit = workspace:Raycast(hips.Position, way + way.Unit * EYE_GAP, eyeParams)
	return hit and hips.Position + way.Unit * math.max(0, hit.Distance - EYE_GAP) or eye
end

RunService.RenderStepped:Connect(function(dt)
	local target
	if stance == "prone" then
		local eye = beforeWall(head.Position + hrp.CFrame:VectorToWorldSpace(Vector3.new(0, 0.2, -0.15)))
		target = hrp.CFrame:PointToObjectSpace(eye) - HEAD_FOCUS
	else
		target = Vector3.new(0, CAM[stance] or 0, 0)
	end
	camOffset = camOffset:Lerp(target, math.min(1, dt * 10))
	hum.CameraOffset = camOffset
end)
