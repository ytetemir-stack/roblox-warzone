-- HitMarkers: хитмаркеры как в варзоне
--   синий крестик и синие цифры  — попал по броне
--   большой синий крестик + "БРОНЯ СЛОМАНА" — доломал броню
--   белый крестик и белые цифры  — попал по хп (брони нет)
--   жёлтый — хедшот, красный + "УБИТ" — убил
-- Под прицелом на секунду видна броня и хп того, в кого стреляешь.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local hitEvent = RS:WaitForChild("HitEvent")

local COLOR_ARMOR = Color3.fromRGB(110, 190, 255)
local COLOR_HEALTH = Color3.fromRGB(255, 255, 255)
local COLOR_HEAD = Color3.fromRGB(255, 215, 70)
local COLOR_KILL = Color3.fromRGB(255, 60, 60)
local PLATE_HP = 50

local gui = Instance.new("ScreenGui")
gui.Name = "HitMarkers"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10
gui.Parent = player:WaitForChild("PlayerGui")

---------------------------------------------------------------- крестик
local MARKER_TIME = 0.25
local markerT, markerColor, markerBig = 0, COLOR_HEALTH, false
local arms = {}
for _, a in { 45, 135, 225, 315 } do
	local r = math.rad(a)
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Size = UDim2.fromOffset(11, 3)
	bar.Rotation = a
	bar.BorderSizePixel = 0
	bar.BackgroundTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Transparency = 1
	stroke.Parent = bar
	bar.Parent = gui
	table.insert(arms, { bar = bar, stroke = stroke, dir = Vector2.new(math.cos(r), math.sin(r)) })
end

local function showMarker(color, big)
	markerT, markerColor, markerBig = MARKER_TIME, color, big
end

---------------------------------------------------------------- надпись под прицелом
local banner = Instance.new("TextLabel")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0.5, 60)
banner.Size = UDim2.fromOffset(300, 28)
banner.BackgroundTransparency = 1
banner.Font = Enum.Font.GothamBlack
banner.TextSize = 22
banner.TextStrokeTransparency = 0.3
banner.TextTransparency = 1
banner.TextStrokeTransparency = 1
banner.Parent = gui
local bannerScale = Instance.new("UIScale")
bannerScale.Parent = banner
local bannerToken = 0

local function showBanner(text, color)
	bannerToken += 1
	local token = bannerToken
	banner.Text = text
	banner.TextColor3 = color
	banner.TextTransparency = 0
	banner.TextStrokeTransparency = 0.3
	bannerScale.Scale = 1.5
	TweenService:Create(bannerScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(1.1, function()
		if token ~= bannerToken then return end
		TweenService:Create(banner, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
end

---------------------------------------------------------------- броня/хп цели под прицелом
local TARGET_W = 120
local target = Instance.new("Frame")
target.AnchorPoint = Vector2.new(0.5, 0)
target.Position = UDim2.new(0.5, 0, 0.5, 34)
target.Size = UDim2.fromOffset(TARGET_W, 16)
target.BackgroundTransparency = 1
target.Visible = false
target.Parent = gui

local function bar(x, y, w, h, color)
	local bg = Instance.new("Frame")
	bg.Position = UDim2.fromOffset(x, y)
	bg.Size = UDim2.fromOffset(w, h)
	bg.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	bg.BackgroundTransparency = 0.4
	bg.BorderSizePixel = 0
	bg.Parent = target
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = bg
	return fill
end

local SEG_GAP = 3
local SEG_W = (TARGET_W - SEG_GAP * 2) / 3
local targetArmor = {}
for i = 0, 2 do
	targetArmor[i + 1] = bar(i * (SEG_W + SEG_GAP), 0, SEG_W, 6, COLOR_ARMOR)
end
local targetHealth = bar(0, 9, TARGET_W, 4, COLOR_HEALTH)
local targetToken = 0

local function showTarget(info)
	targetToken += 1
	local token = targetToken
	local maxArmor = math.max(info.maxArmor, 1)
	local plates = math.max(1, math.floor(maxArmor / PLATE_HP + 0.5))
	for i, fill in targetArmor do
		fill.Parent.Visible = info.maxArmor > 0 and i <= plates
		fill.Size = UDim2.fromScale(math.clamp((info.armor - (i - 1) * PLATE_HP) / PLATE_HP, 0, 1), 1)
	end
	targetHealth.Size = UDim2.fromScale(math.clamp(info.health / math.max(info.maxHealth, 1), 0, 1), 1)
	target.Visible = true
	task.delay(1.5, function()
		if token == targetToken then target.Visible = false end
	end)
end

---------------------------------------------------------------- цифры урона в мире
local function damageNumber(pos, amount, color, sideOffset)
	if amount <= 0 then return end
	local att = Instance.new("Attachment")
	att.Parent = workspace.Terrain
	att.WorldPosition = pos
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(70, 26)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.StudsOffset = Vector3.new(sideOffset + (math.random() - 0.5) * 0.6, 0.8, 0)
	bb.Parent = att
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = tostring(math.floor(amount + 0.5))
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.2
	t.Parent = bb
	TweenService:Create(bb, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffset = bb.StudsOffset + Vector3.new(0, 2, 0),
	}):Play()
	TweenService:Create(t, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(att, 0.8)
end

---------------------------------------------------------------- обработка попадания
hitEvent.OnClientEvent:Connect(function(info)
	local fleshColor = info.head and COLOR_HEAD or COLOR_HEALTH

	if info.killed then
		showMarker(COLOR_KILL, true)
		showBanner("УБИТ", COLOR_KILL)
	elseif info.broke then
		showMarker(COLOR_ARMOR, true)
		showBanner("БРОНЯ СЛОМАНА", COLOR_ARMOR)
	elseif info.healthDamage > 0 then
		showMarker(fleshColor, info.head)
	else
		showMarker(COLOR_ARMOR, false)
	end

	damageNumber(info.pos, info.armorDamage, COLOR_ARMOR, -0.4)
	damageNumber(info.pos, info.healthDamage, fleshColor, 0.4)
	showTarget(info)
end)

RunService.RenderStepped:Connect(function(dt)
	markerT = math.max(0, markerT - dt)
	local k = markerT / MARKER_TIME -- 1 -> 0
	local dist = (markerBig and 14 or 10) + (markerBig and 8 or 4) * k
	for _, arm in arms do
		arm.bar.Position = UDim2.new(0.5, arm.dir.X * dist, 0.5, arm.dir.Y * dist)
		arm.bar.Size = UDim2.fromOffset(markerBig and 14 or 10, markerBig and 4 or 3)
		arm.bar.BackgroundColor3 = markerColor
		arm.bar.BackgroundTransparency = 1 - k
		arm.stroke.Transparency = 1 - k * 0.6
	end
end)
