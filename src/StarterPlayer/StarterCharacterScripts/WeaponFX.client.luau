-- WeaponFX: оружие и руки у камеры (вьюмодель), как в варзоне.
--   ПКМ — прицеливание через прицел (зум, у винтовки — оптика на весь экран)
--   отдача, разброс-прицел от бедра, покачивание при ходьбе, наклон при беге и перезарядке, вспышка, звук
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local char = script.Parent
local hum = char:WaitForChild("Humanoid")
local camera = workspace.CurrentCamera
local gunModels = RS:WaitForChild("GunModels")
local Catalog = require(RS:WaitForChild("ShopCatalog"))
local SoundMix = require(RS:WaitForChild("SoundMix"))

local BASE_FOV = 70
-- поза от бедра по умолчанию; у каждого ствола можно задать свою атрибутами HipPos / HipRot (градусы) и VMScale
local HIP_POS = Vector3.new(0.5, -0.4, 0)
local HIP_ROT = Vector3.new(0, 3, -4)
local FOREARM = 1.35 -- длина рукава от запястья -- от бедра (сдвиг от позы прицеливания)
local SLEEVE = Color3.fromRGB(62, 66, 52)
local GLOVE = Color3.fromRGB(28, 28, 30)

camera.FieldOfView = BASE_FOV

---------------------------------------------------------------- интерфейс: прицел-крестик и оптика
local gui = Instance.new("ScreenGui")
gui.Name = "WeaponUI"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = true
gui.DisplayOrder = 5

local cross = Instance.new("Frame")
cross.AnchorPoint = Vector2.new(0.5, 0.5)
cross.Position = UDim2.fromScale(0.5, 0.5)
cross.Size = UDim2.fromOffset(1, 1)
cross.BackgroundTransparency = 1
cross.Parent = gui
local bars = {}
for i, d in { Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) } do
	local b = Instance.new("Frame")
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = (d.X == 0) and UDim2.fromOffset(2, 8) or UDim2.fromOffset(8, 2)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BorderSizePixel = 0
	local st = Instance.new("UIStroke")
	st.Color = Color3.new(0, 0, 0)
	st.Transparency = 0.5
	st.Parent = b
	b.Parent = cross
	bars[i] = { frame = b, dir = d }
end
local centerDot = Instance.new("Frame")
centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
centerDot.Position = UDim2.fromScale(0.5, 0.5)
centerDot.Size = UDim2.fromOffset(2, 2)
centerDot.BackgroundColor3 = Color3.new(1, 1, 1)
centerDot.BorderSizePixel = 0
centerDot.Parent = cross

-- оптика: чёрное вокруг круга + сетка
local scopeUI = Instance.new("Frame")
scopeUI.Size = UDim2.fromScale(1, 1)
scopeUI.BackgroundTransparency = 1
scopeUI.Visible = false
scopeUI.Parent = gui
local lens = Instance.new("Frame")
lens.AnchorPoint = Vector2.new(0.5, 0.5)
lens.Position = UDim2.fromScale(0.5, 0.5)
lens.Size = UDim2.fromScale(0.82, 0.82)
lens.SizeConstraint = Enum.SizeConstraint.RelativeYY
lens.BackgroundTransparency = 1
lens.Parent = scopeUI
local lc = Instance.new("UICorner")
lc.CornerRadius = UDim.new(0.5, 0)
lc.Parent = lens
local ls = Instance.new("UIStroke")
ls.Color = Color3.new(0, 0, 0)
ls.Thickness = 2000
ls.Parent = lens
local ls2 = Instance.new("Frame") -- тонкое кольцо по краю линзы
ls2.Size = UDim2.fromScale(1, 1)
ls2.BackgroundTransparency = 1
ls2.Parent = lens
local lc2 = Instance.new("UICorner")
lc2.CornerRadius = UDim.new(0.5, 0)
lc2.Parent = ls2
local st2 = Instance.new("UIStroke")
st2.Color = Color3.fromRGB(20, 20, 20)
st2.Thickness = 10
st2.Parent = ls2
for _, l in { { UDim2.fromScale(1, 0), UDim2.new(1, 0, 0, 1) }, { UDim2.fromScale(0, 1), UDim2.new(0, 1, 1, 0) } } do
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = l[2]
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.Parent = lens
end
local scopeDot = Instance.new("Frame")
scopeDot.AnchorPoint = Vector2.new(0.5, 0.5)
scopeDot.Position = UDim2.fromScale(0.5, 0.5)
scopeDot.Size = UDim2.fromOffset(4, 4)
scopeDot.BackgroundColor3 = Color3.fromRGB(255, 40, 40)
scopeDot.BorderSizePixel = 0
scopeDot.Parent = lens
gui.Parent = player:WaitForChild("PlayerGui")

---------------------------------------------------------------- руки
local arms = Instance.new("Model")
arms.Name = "ViewArms"
local function armPart(name, size, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = arms
	return p
end
local function sleevePart(name, size)
	local p = armPart(name, size, SLEEVE, Enum.Material.Fabric)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local sleeveR = sleevePart("SleeveR", Vector3.new(FOREARM, 0.25, 0.25))
local sleeveL = sleevePart("SleeveL", Vector3.new(FOREARM, 0.25, 0.25))
local cuffR = armPart("CuffR", Vector3.new(0.14, 0.29, 0.29), GLOVE, Enum.Material.Fabric)
local cuffL = armPart("CuffL", Vector3.new(0.14, 0.29, 0.29), GLOVE, Enum.Material.Fabric)
cuffR.Shape = Enum.PartType.Cylinder
cuffL.Shape = Enum.PartType.Cylinder
local gloveR = armPart("GloveR", Vector3.new(0.24, 0.21, 0.4), GLOVE, Enum.Material.Fabric)
local gloveL = armPart("GloveL", Vector3.new(0.24, 0.21, 0.4), GLOVE, Enum.Material.Fabric)

-- видно только предплечье: рукав идёт от запястья назад в сторону плеча и уходит за нижний край экрана
local function placeArm(sleeve, cuff, glove, shoulder, grip)
	local dir = grip - shoulder
	local len = dir.Magnitude
	if len < 0.01 then return end
	local unit = dir / len
	local wrist = grip - unit * 0.2
	local elbow = wrist - unit * FOREARM
	sleeve.CFrame = CFrame.lookAt((elbow + wrist) / 2, wrist) * CFrame.Angles(0, math.pi / 2, 0)
	cuff.CFrame = CFrame.lookAt(wrist, wrist + unit) * CFrame.Angles(0, math.pi / 2, 0)
	glove.CFrame = CFrame.lookAt(grip, grip + unit)
end

---------------------------------------------------------------- состояние
local tool, vm, root, aimAtt, rGrip, lGrip, muzzleAtt
local flashPart, flashLight
local adsAlpha, sprintAlpha, reloadAlpha, equipAlpha = 0, 0, 0, 0
local aiming = false
local kickBack, kickPitch = 0, 0
local camKick = Vector2.zero
local bobT = 0
local sway = Vector2.zero
local lastAmmo = nil
local ammoConn

local function cfg(name, default)
	if not tool then return default end
	local v = tool:GetAttribute(name)
	if v == nil then return default end
	return v
end

local function playShot()
	local snd = Instance.new("Sound")
	snd.SoundId = cfg("ShotSound", "")
	snd.PlaybackSpeed = cfg("SoundSpeed", 1) * (0.95 + math.random() * 0.1)
	snd.Volume = SoundMix.OWN_SHOT
	snd.SoundGroup = SoundMix.group("OwnShots")
	snd.Parent = camera
	snd:Play()
	Debris:AddItem(snd, 3)
end

local function onShot()
	local ads = adsAlpha
	local up = cfg("RecoilUp", 1) * (1 - 0.35 * ads)
	local side = cfg("RecoilSide", 0.3) * (1 - 0.35 * ads)
	camKick += Vector2.new(up, (math.random() - 0.5) * 2 * side)
	kickBack = math.min(kickBack + 0.12, 0.3)
	kickPitch = math.min(kickPitch + 2.5, 8)
	playShot()
	if flashPart then
		flashPart.Transparency = 0.1
		flashLight.Enabled = true
		flashPart.CFrame = muzzleAtt.WorldCFrame * CFrame.Angles(0, 0, math.random() * 6.28)
		task.delay(0.045, function()
			if flashPart then
				flashPart.Transparency = 1
				flashLight.Enabled = false
			end
		end)
	end
end

local function clearVM()
	if ammoConn then ammoConn:Disconnect() ammoConn = nil end
	if vm then vm:Destroy() end
	vm, root, aimAtt, rGrip, lGrip, muzzleAtt, flashPart, flashLight = nil
	arms.Parent = nil
	tool = nil
	aiming = false
	player:SetAttribute("ADS", 0)
end

-- увеличить модель ствола во вьюмодели (детали, меши и точки крепления)
local function scaleModel(model, s)
	local pivot = model:GetPivot()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = pivot:ToObjectSpace(d.CFrame)
			d.Size = d.Size * s
			d.CFrame = pivot * (CFrame.new(rel.Position * s) * rel.Rotation)
		elseif d:IsA("SpecialMesh") then
			if d.MeshType == Enum.MeshType.FileMesh then d.Scale = d.Scale * s end
			d.Offset = d.Offset * s
		elseif d:IsA("Attachment") then
			d.Position = d.Position * s
		end
	end
end

local function setupVM(t)
	clearVM()
	local model = gunModels:FindFirstChild(t.Name)
	if not model then return end
	tool = t
	vm = model:Clone()
	vm.Name = "ViewModel"
	for _, p in vm:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
		end
	end
	local sc = t:GetAttribute("VMScale")
	if sc and sc ~= 1 then scaleModel(vm, sc) end
	Catalog.applyCamo(vm, player:GetAttribute("Camo"))
	root = vm.Root
	aimAtt, rGrip, lGrip, muzzleAtt = root.Aim, root.RightGrip, root.LeftGrip, root.Muzzle
	flashPart = Instance.new("Part")
	flashPart.Name = "Flash"
	flashPart.Size = Vector3.new(0.35, 0.35, 0.6)
	flashPart.Material = Enum.Material.Neon
	flashPart.Color = Color3.fromRGB(255, 200, 110)
	flashPart.Transparency = 1
	flashPart.Anchored = true
	flashPart.CanCollide = false
	flashPart.CanQuery = false
	flashPart.CastShadow = false
	flashPart.Parent = vm
	flashLight = Instance.new("PointLight")
	flashLight.Color = Color3.fromRGB(255, 190, 110)
	flashLight.Range = 10
	flashLight.Brightness = 3
	flashLight.Enabled = false
	flashLight.Parent = flashPart
	vm.Parent = camera
	arms.Parent = camera
	equipAlpha = 0
	lastAmmo = t:GetAttribute("Ammo")
	ammoConn = t:GetAttributeChangedSignal("Ammo"):Connect(function()
		local a = t:GetAttribute("Ammo")
		if lastAmmo and a and a < lastAmmo then onShot() end
		lastAmmo = a
	end)
end

char.ChildAdded:Connect(function(c)
	if c:IsA("Tool") and c:GetAttribute("IsWeapon") then setupVM(c) end
end)
char.ChildRemoved:Connect(function(c)
	if c == tool then clearVM() end
end)
local existing = char:FindFirstChildOfClass("Tool")
if existing and existing:GetAttribute("IsWeapon") then setupVM(existing) end
-- сменил камуфляж в магазине — сразу перекрашиваем ствол в руках
player:GetAttributeChangedSignal("Camo"):Connect(function()
	local t = tool
	if t and t.Parent == char then setupVM(t) end
end)

UIS.InputBegan:Connect(function(input, gp)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then aiming = true end
end)
UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then aiming = false end
end)
-- на телефоне прицел включается и выключается нажатием
local aimTouch = require(game:GetService("ReplicatedStorage"):WaitForChild("Controls")).on("aim", function() aiming = not aiming end)
script.Destroying:Connect(function() aimTouch:Disconnect() end)

local function approach(a, b, speed, dt)
	return a + (b - a) * math.min(1, dt * speed)
end

---------------------------------------------------------------- каждый кадр после камеры
RunService:BindToRenderStep("WeaponFX", Enum.RenderPriority.Camera.Value + 1, function(dt)
	UIS.MouseIconEnabled = false
	local state = char:GetAttribute("DeployState")
	local busy = state == "plane" or state == "freefall" or state == "parachute" or hum.Health <= 0
	local sprinting = char:GetAttribute("Sprinting") == true
	local reloading = tool and tool:GetAttribute("Reloading") == true
	local wantAds = (aiming or player:GetAttribute("DebugADS") == true) and tool ~= nil and not sprinting and not busy and not char:GetAttribute("Mantling")

	adsAlpha = approach(adsAlpha, wantAds and 1 or 0, wantAds and 11 or 14, dt)
	sprintAlpha = approach(sprintAlpha, sprinting and 1 or 0, 9, dt)
	reloadAlpha = approach(reloadAlpha, reloading and 1 or 0, 8, dt)
	equipAlpha = approach(equipAlpha, 1, 7, dt)
	player:SetAttribute("ADS", math.floor(adsAlpha * 100 + 0.5) / 100)

	-- отдача камеры
	if camKick.Magnitude > 0.001 then
		local step = camKick * math.min(1, dt * 22)
		camera.CFrame = camera.CFrame * CFrame.Angles(math.rad(step.X), math.rad(step.Y), 0)
		camKick -= step
	end
	kickBack = approach(kickBack, 0, 14, dt)
	kickPitch = approach(kickPitch, 0, 12, dt)

	-- зум и чувствительность
	local aimFov = cfg("AimFOV", 60)
	camera.FieldOfView = BASE_FOV + (aimFov - BASE_FOV) * adsAlpha
	UIS.MouseDeltaSensitivity = 1 + (aimFov / BASE_FOV - 1) * adsAlpha

	-- прицел-крестик: шире, если двигаешься; прячется в прицеле
	local moving = hum.MoveDirection.Magnitude > 0.1
	local spread = cfg("HipSpread", 3) + (moving and 1.2 or 0)
	local gap = 6 + spread * 5
	for _, b in bars do
		b.frame.Position = UDim2.fromOffset(b.dir.X * gap, b.dir.Y * gap)
	end
	cross.Visible = tool ~= nil and adsAlpha < 0.4 and sprintAlpha < 0.5 and not busy
	local scoped = tool ~= nil and cfg("Scope", false) and adsAlpha > 0.85
	scopeUI.Visible = scoped

	local root = char:FindFirstChild("HumanoidRootPart") -- при возрождении приходит чуть позже персонажа
	if not vm or not root then return end
	if busy or scoped then
		vm.Parent = nil
		arms.Parent = nil
		return
	end
	vm.Parent = camera
	arms.Parent = camera

	-- покачивание при ходьбе
	local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
	local onGround = hum.FloorMaterial ~= Enum.Material.Air
	if onGround and speed > 1 then bobT += dt * math.clamp(speed, 0, 24) * 0.55 end
	local bobAmp = (onGround and math.clamp(speed / 16, 0, 1.4) or 0) * (1 - 0.85 * adsAlpha)
	local bob = CFrame.new(math.sin(bobT) * 0.035 * bobAmp, -math.abs(math.cos(bobT)) * 0.04 * bobAmp, 0)

	-- инерция от мыши
	local md = UIS:GetMouseDelta()
	sway = sway:Lerp(Vector2.new(math.clamp(-md.X * 0.004, -0.12, 0.12), math.clamp(md.Y * 0.004, -0.12, 0.12)), math.min(1, dt * 10))
	local swayCF = CFrame.Angles(sway.Y * (1 - 0.7 * adsAlpha), sway.X * (1 - 0.7 * adsAlpha), sway.X * 0.6)

	local sprintCF = CFrame.new(0.15 * sprintAlpha, -0.25 * sprintAlpha, 0.05 * sprintAlpha) * CFrame.Angles(math.rad(-12) * sprintAlpha, math.rad(38) * sprintAlpha, math.rad(12) * sprintAlpha)
	local reloadCF = CFrame.new(0, -0.3 * reloadAlpha, 0) * CFrame.Angles(math.rad(-22) * reloadAlpha, math.rad(10) * reloadAlpha, math.rad(-28) * reloadAlpha)
	local e = 1 - equipAlpha
	local equipCF = CFrame.new(0, -0.9 * e, 0.2 * e) * CFrame.Angles(math.rad(-35) * e, 0, 0)
	local kickCF = CFrame.new(0, 0, kickBack) * CFrame.Angles(math.rad(kickPitch), 0, 0)

	-- точка прицела ставится перед камерой (со сдвигом от бедра), а повороты идут вокруг неё —
	-- так ствол видно сбоку, а не строго сзади
	local hp, hr = cfg("HipPos", HIP_POS), cfg("HipRot", HIP_ROT)
	local hipRot = CFrame.Angles(math.rad(hr.X), math.rad(hr.Y), math.rad(hr.Z))
	-- от бедра ствол дальше (HipDist), в прицеливании прицел поднимается вплотную к глазу (AimDist)
	local aimDist = cfg("AimDist", 0.65)
	local hipDist = cfg("HipDist", 1.3)
	local dist = hipDist + (aimDist - hipDist) * adsAlpha
	local place = CFrame.new(hp * (1 - adsAlpha)) * CFrame.new(0, 0, -dist)
	local rot = hipRot:Lerp(CFrame.identity, adsAlpha)
	vm:PivotTo(camera.CFrame * place * rot * equipCF * sprintCF * reloadCF * bob * swayCF * kickCF * aimAtt.CFrame:Inverse())

	-- руки от плеч за кадром к рукояткам
	local cam = camera.CFrame
	-- плечи шире и выше — руки заходят из нижних углов, а не торчат снизу по центру
	placeArm(sleeveR, cuffR, gloveR, (cam * CFrame.new(1.5, -1.7, 0.6)).Position, rGrip.WorldPosition)
	placeArm(sleeveL, cuffL, gloveL, (cam * CFrame.new(-1.4, -1.7, 0.4)).Position, lGrip.WorldPosition)
end)

hum.Died:Connect(function()
	clearVM()
	camera.FieldOfView = BASE_FOV
	UIS.MouseDeltaSensitivity = 1
end)
