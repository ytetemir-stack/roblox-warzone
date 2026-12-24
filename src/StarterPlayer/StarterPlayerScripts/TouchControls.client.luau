-- TouchControls: экранные кнопки для телефона и планшета.
-- Кнопки — обычные рамки (Active = false), поэтому палец на «ОГОНЬ» одновременно крутит камеру.
-- Ходьба и прыжок — стандартные кнопки Роблокса.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Controls = require(RS:WaitForChild("Controls"))
local Zones = require(RS:WaitForChild("LobbyZones"))
local player = Players.LocalPlayer

local DARK = Color3.fromRGB(10, 12, 16)
local GOLD = Color3.fromRGB(255, 215, 70)

local gui = Instance.new("ScreenGui")
gui.Name = "TouchControls"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

-- отступы от правого нижнего угла; место над самим углом занято стандартной кнопкой прыжка
local function button(text, right, bottom, size, onPress)
	local f = Instance.new("Frame")
	f.Active = false
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.new(1, -right, 1, -bottom)
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundColor3 = DARK
	f.BackgroundTransparency = 0.45
	f.Visible = false
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(1, 1, 1)
	s.Transparency = 0.5
	s.Parent = f
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromScale(0.84, 0.5)
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Text = text
	t.Parent = f
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 15
	limit.Parent = t
	f.Parent = gui
	f.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and input.UserInputState == Enum.UserInputState.Begin then
			onPress(input)
		end
	end)
	return f, s, t
end

local function press(action)
	return function() Controls.press(action) end
end

---------------------------------------------------------------- огонь
local fireTouch, firingTool = nil, nil
local function stopFire()
	fireTouch = nil
	if firingTool then
		firingTool:Deactivate()
		firingTool = nil
	end
end
local function currentGun()
	local char = player.Character
	local t = char and char:FindFirstChildOfClass("Tool")
	return t and t:GetAttribute("IsWeapon") and t or nil
end
local fire = button("ОГОНЬ", 190, 120, 78, function(input)
	stopFire()
	firingTool = currentGun()
	fireTouch = input
	if firingTool then firingTool:Activate() end
end)
UIS.InputEnded:Connect(function(input)
	if input == fireTouch then stopFire() end
end)

---------------------------------------------------------------- остальные кнопки
local combat = {
	fire,
	(button("ПРИЦЕЛ", 60, 180, 60, press("aim"))),
	(button("ПЕРЕ-\nЗАРЯД", 130, 205, 52, press("reload"))),
	(button("СМЕНА", 200, 205, 52, press("swap"))),
}
local move = {
	(button("ПРИСЕД", 190, 45, 52, press("crouch"))),
	(button("ЛЕЧЬ", 246, 45, 46, press("prone"))),
}
local sprint, sprintStroke = button("БЕГ", 262, 108, 52, press("sprint"))
local plate = button("БРОНЯ", 60, 250, 52, press("plate"))
local grenade = button("ГРАНАТА", 130, 265, 52, press("grenade"))
local wall = button("СТЕНКА", 262, 170, 50, press("wall"))
local match = { plate, grenade }
-- сколько осталось: цифра в углу кнопки
local function badge(f)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.88, 0.14)
	t.Size = UDim2.fromOffset(18, 18)
	t.BackgroundColor3 = GOLD
	t.Font = Enum.Font.GothamBlack
	t.TextSize = 12
	t.TextColor3 = DARK
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = t
	t.Parent = f
	return t
end
local plateCount, grenadeCount, wallCount = badge(plate), badge(grenade), badge(wall)
local deploy, _, deployText = button("ПРЫГНУТЬ", 150, 130, 100, press("deploy"))

local function show(list, visible)
	for _, f in list do f.Visible = visible end
end

RunService.RenderStepped:Connect(function()
	local touch = Controls.isTouch()
	gui.Enabled = touch
	if not touch then
		if fireTouch then stopFire() end
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local alive = hum ~= nil and hum.Health > 0
	local state = char and char:GetAttribute("DeployState")
	local inAir = state == "plane" or state == "freefall" or state == "parachute"
	local canChute = char ~= nil and char:GetAttribute("CanChute") == true
	local inMatch = player:GetAttribute("InMatch") == true
	local gun = currentGun()
	-- иначе каждый тап по экрану (например, поворот камеры) был бы выстрелом
	if gun and not gun.ManualActivationOnly then gun.ManualActivationOnly = true end

	local ground = alive and not inAir
	show(combat, ground and gun ~= nil and Zones.canShoot(player))
	sprint.Visible = ground
	show(move, ground and (inMatch or gun ~= nil)) -- в лобби на этом месте кнопка ИГРАТЬ
	show(match, ground and inMatch)
	local walls = char and char:GetAttribute("Walls") or 0
	wall.Visible = ground and inMatch and walls > 0 -- нет стенок, нет и кнопки
	wallCount.Text = tostring(walls)
	if char then
		plateCount.Text = tostring(char:GetAttribute("Plates") or 0)
		grenadeCount.Text = tostring(char:GetAttribute("Grenades") or 0)
	end
	deploy.Visible = alive and (inAir or canChute)
	deployText.Text = state == "plane" and "ПРЫГНУТЬ" or state == "parachute" and "ОТОРВАТЬ" or "ПАРАШЮТ"
	if deploy.Visible then fire.Visible = false end
	sprintStroke.Color = char and char:GetAttribute("Sprinting") and GOLD or Color3.new(1, 1, 1)
	if fireTouch and not fire.Visible then stopFire() end
end)
