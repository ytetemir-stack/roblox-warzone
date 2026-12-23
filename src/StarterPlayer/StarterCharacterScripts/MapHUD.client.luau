-- MapHUD: миникарта слева сверху (дома, дороги, зона, ты) и таймер зоны,
-- плюс предупреждение, если ты вне зоны.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local char = script.Parent
local root = char:WaitForChild("HumanoidRootPart")
local camera = workspace.CurrentCamera
local map = game:GetService("ReplicatedStorage"):WaitForChild("MinimapData") -- данные миникарты (не зависят от стриминга)

local HALF = 600            -- половина размера карты
local S = 0.6               -- пикселей на студ
local SIZE = 220            -- размер миникарты
local WHITE = Color3.fromRGB(235, 235, 235)
local DARK = Color3.fromRGB(10, 12, 16)
local GOLD = Color3.fromRGB(255, 215, 70)
local GAS = Color3.fromRGB(255, 140, 50)

local gui = Instance.new("ScreenGui")
gui.Name = "MapHUD"
gui.ResetOnSpawn = true
gui.IgnoreGuiInset = true

local function frame(parent, props)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	for k, v in props do f[k] = v end
	f.Parent = parent
	return f
end
local function label(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = WHITE
	t.TextStrokeTransparency = 0.5
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end
local function toCanvas(x, z)
	return (x + HALF) * S, (z + HALF) * S
end

---------------------------------------------------------------- рамка миникарты
local mini = frame(gui, {
	Position = UDim2.fromOffset(24, 24),
	Size = UDim2.fromOffset(SIZE, SIZE),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.2,
	ClipsDescendants = true,
})
local border = Instance.new("UIStroke")
border.Color = WHITE
border.Transparency = 0.4
border.Thickness = 1.5
border.Parent = mini

local canvas = frame(mini, {
	Size = UDim2.fromOffset(HALF * 2 * S, HALF * 2 * S),
	BackgroundColor3 = Color3.fromRGB(214, 221, 230),
})

-- дороги
for _, r in map:WaitForChild("Roads"):GetChildren() do
	local x, y = toCanvas(r.Position.X - r.Size.X / 2, r.Position.Z - r.Size.Z / 2)
	frame(canvas, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(math.max(r.Size.X * S, 2), math.max(r.Size.Z * S, 2)),
		BackgroundColor3 = Color3.fromRGB(125, 128, 135),
	})
end
-- деревья точками
for _, t in map:WaitForChild("Nature"):GetChildren() do
	local p = t:IsA("Model") and t:GetPivot().Position or (t:IsA("BasePart") and t.Position)
	if p then
		local x, y = toCanvas(p.X, p.Z)
		frame(canvas, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(4, 4),
			BackgroundColor3 = (t.Name == "Tree") and Color3.fromRGB(70, 100, 80) or Color3.fromRGB(150, 150, 155),
		})
	end
end
-- дома (прямоугольники по габаритам)
for _, b in map:WaitForChild("Buildings"):GetChildren() do
	local cf, size
	if b:IsA("Model") then cf, size = b:GetBoundingBox() else cf, size = b.CFrame, b.Size end
	local ex = math.abs(cf.RightVector.X) * size.X / 2 + math.abs(cf.LookVector.X) * size.Z / 2
	local ez = math.abs(cf.RightVector.Z) * size.X / 2 + math.abs(cf.LookVector.Z) * size.Z / 2
	local x, y = toCanvas(cf.Position.X - ex, cf.Position.Z - ez)
	frame(canvas, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(ex * 2 * S, ez * 2 * S),
		BackgroundColor3 = Color3.fromRGB(95, 92, 90),
	})
end
-- вода: река и замёрзшее озеро
local waterFolder = map:FindFirstChild("Water")
if waterFolder then
	for _, w in waterFolder:GetChildren() do
		local x, y = toCanvas(w.Position.X - w.Size.X / 2, w.Position.Z - w.Size.Z / 2)
		local f = frame(canvas, {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w.Size.X * S, w.Size.Z * S),
			BackgroundColor3 = (w.Name == "Lake") and Color3.fromRGB(150, 190, 215) or Color3.fromRGB(85, 125, 160),
		})
		if w.Name == "Lake" then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = f
		end
	end
end

-- названия мест
for _, poi in map:WaitForChild("POIs"):GetChildren() do
	local x, y = toCanvas(poi.Position.X, poi.Position.Z)
	label(canvas, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(120, 16),
		Text = poi.Name,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(25, 30, 40),
		TextStrokeColor3 = Color3.fromRGB(255, 255, 255),
		TextStrokeTransparency = 0.3,
	})
end

-- круги зоны (текущая — белая, следующая — голубая)
local function ring(color, thickness, transparency)
	local f = frame(canvas, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 3,
	})
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local st = Instance.new("UIStroke")
	st.Color = color
	st.Thickness = thickness
	st.Transparency = transparency
	st.Parent = f
	return f
end
local zoneRing = ring(Color3.fromRGB(255, 110, 60), 2, 0)
local nextRing = ring(Color3.fromRGB(120, 190, 255), 1.5, 0.2)

-- метка игрока по центру: точка + стрелка направления
local arrow = frame(mini, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(20, 20),
	BackgroundTransparency = 1,
	ZIndex = 5,
})
local dot = frame(arrow, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(8, 8),
	BackgroundColor3 = GOLD,
	ZIndex = 5,
})
local dc = Instance.new("UICorner")
dc.CornerRadius = UDim.new(0.5, 0)
dc.Parent = dot
frame(arrow, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 0.5, -3),
	Size = UDim2.fromOffset(3, 8),
	BackgroundColor3 = GOLD,
	ZIndex = 5,
})

---------------------------------------------------------------- таймер зоны и предупреждение
local zoneLabel = label(gui, {
	Position = UDim2.fromOffset(24, 24 + SIZE + 6),
	Size = UDim2.fromOffset(SIZE, 34),
	Text = "",
	RichText = true,
	TextSize = 13,
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.35,
})
local outsideTint = frame(gui, {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = GAS,
	BackgroundTransparency = 1,
	ZIndex = 0,
})
local outsideLabel = label(gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 80),
	Size = UDim2.fromOffset(500, 26),
	Text = "",
	TextSize = 20,
	Font = Enum.Font.GothamBlack,
	TextColor3 = Color3.fromRGB(255, 120, 60),
	TextStrokeTransparency = 0.2,
})

-- на телефоне карта меньше и ниже кнопок Роблокса
if require(game:GetService("ReplicatedStorage"):WaitForChild("Controls")).fitPhone(gui, 0.55) then
	mini.Position = UDim2.fromOffset(28, 108)
	zoneLabel.Position = UDim2.fromOffset(28, 108 + SIZE + 6)
	outsideLabel.Position = UDim2.new(0.5, 0, 0, 144)
end
gui.Parent = player:WaitForChild("PlayerGui")

local function fmt(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%d:%02d", sec // 60, sec % 60)
end

RunService.RenderStepped:Connect(function()
	-- в лобби карты и зоны нет
	local inMatch = player:GetAttribute("InMatch") == true
	gui.Enabled = inMatch
	if not inMatch then return end
	local p = root.Position
	local cx, cy = toCanvas(p.X, p.Z)
	canvas.Position = UDim2.fromOffset(SIZE / 2 - cx, SIZE / 2 - cy)

	local look = camera.CFrame.LookVector
	arrow.Rotation = math.deg(math.atan2(look.X, -look.Z))

	local center = workspace:GetAttribute("ZoneCenter")
	local radius = workspace:GetAttribute("ZoneRadius")
	if center and radius then
		local x, y = toCanvas(center.X, center.Z)
		zoneRing.Position = UDim2.fromOffset(x, y)
		zoneRing.Size = UDim2.fromOffset(radius * 2 * S, radius * 2 * S)
	end
	local nc = workspace:GetAttribute("ZoneNextCenter")
	local nr = workspace:GetAttribute("ZoneNextRadius")
	nextRing.Visible = nc ~= nil and nr ~= nil and nr > 0
	if nc and nr then
		local x, y = toCanvas(nc.X, nc.Z)
		nextRing.Position = UDim2.fromOffset(x, y)
		nextRing.Size = UDim2.fromOffset(nr * 2 * S, nr * 2 * S)
	end

	local state = workspace:GetAttribute("ZoneState")
	local left = (workspace:GetAttribute("ZoneEnd") or 0) - workspace:GetServerTimeNow()
	local phase = workspace:GetAttribute("ZonePhase") or 1
	if state == "wait" then
		zoneLabel.Text = string.format("ЗОНА %d  ·  СУЖЕНИЕ ЧЕРЕЗ <font color=\"#ffd746\">%s</font>", phase, fmt(left))
	elseif state == "shrink" then
		zoneLabel.Text = string.format("<font color=\"#ff8c32\">ЗОНА СУЖАЕТСЯ  %s</font>", fmt(left))
	elseif state == "hold" then
		local rushLeft = (workspace:GetAttribute("RushEnd") or 0) - workspace:GetServerTimeNow()
		zoneLabel.Text = string.format("ЗАРУБА  ·  ДО КОНЦА <font color=\"#ffd746\">%s</font>", fmt(rushLeft))
	elseif state == "done" then
		zoneLabel.Text = "ЗОНА ЗАКРЫЛАСЬ"
	else
		zoneLabel.Text = ""
	end

	local outside = false
	local inGame = char:GetAttribute("DeployState") ~= "plane"
	if center and radius and inGame then
		local d = (Vector2.new(p.X, p.Z) - Vector2.new(center.X, center.Z)).Magnitude
		outside = d > radius
		if outside then
			outsideLabel.Text = string.format("ВЫ В ГАЗЕ! ДО ЗОНЫ %d м", math.floor(d - radius))
		end
	end
	outsideLabel.Visible = outside
	outsideTint.BackgroundTransparency = outside and 0.82 or 1
end)
