-- HUD в стиле варзона:
--   сверху по центру  — компас и курс
--   справа сверху     — убийства и сколько игроков живо
--   слева внизу       — карточка игрока: аватар, ник, броня (3 пластины), хп, стамина
--   по центру внизу   — пластины [4] и полоска вставки
--   справа внизу      — патроны, оружие [1]/[2] (и колесо мыши), гранаты [G]
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local char = script.Parent
local hum = char:WaitForChild("Humanoid")
local backpack = player:WaitForChild("Backpack")
local plateEvent = RS:WaitForChild("PlateEvent")
local grenadeEvent = RS:WaitForChild("GrenadeEvent")
local camera = workspace.CurrentCamera

-- прячем стандартные полоску хп и хотбар Роблокса
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)

local PLATE_HP = 50
local INSERT_TIME = 1.2
local WHITE = Color3.fromRGB(235, 235, 235)
local DIM = Color3.fromRGB(140, 140, 140)
local ARMOR = Color3.fromRGB(120, 190, 255)
local LOW = Color3.fromRGB(255, 80, 70)
local GOLD = Color3.fromRGB(255, 215, 70)
local DARK = Color3.fromRGB(10, 12, 16)
local FONT = Enum.Font.GothamBold
local FONT_NUM = Enum.Font.Oswald

---------------------------------------------------------------- помощники
local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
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
	t.Font = FONT
	t.TextColor3 = WHITE
	t.TextStrokeTransparency = 0.6
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function keyChip(parent, key, pos)
	local f = frame(parent, {
		Size = UDim2.fromOffset(18, 18),
		Position = pos,
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.05,
	})
	corner(f, 3)
	label(f, {
		Size = UDim2.fromScale(1, 1),
		Text = key,
		TextColor3 = DARK,
		TextSize = 12,
		TextStrokeTransparency = 1,
		Font = Enum.Font.GothamBlack,
	})
	return f
end

local function bar(parent, x, y, w, h, color)
	local bg = frame(parent, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.35,
	})
	local fill = frame(bg, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
	})
	return bg, fill
end

---------------------------------------------------------------- карточка игрока (слева внизу)
local card = frame(gui, {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 24, 1, -24),
	Size = UDim2.fromOffset(340, 70),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.35,
})
local cardFade = Instance.new("UIGradient")
cardFade.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.7, 0.4),
	NumberSequenceKeypoint.new(1, 1),
})
cardFade.Parent = card

local avatar = Instance.new("ImageLabel")
avatar.Position = UDim2.fromOffset(6, 6)
avatar.Size = UDim2.fromOffset(58, 58)
avatar.BackgroundColor3 = Color3.fromRGB(40, 45, 55)
avatar.BorderSizePixel = 0
avatar.Parent = card
task.spawn(function()
	local ok, img = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	end)
	if ok then avatar.Image = img end
end)

local levelLabel = label(card, {
	Position = UDim2.fromOffset(68, 5),
	Size = UDim2.fromOffset(24, 20),
	Text = "1",
	TextColor3 = GOLD,
	Font = FONT_NUM,
	TextSize = 18,
})
label(card, {
	Position = UDim2.fromOffset(94, 5),
	Size = UDim2.fromOffset(230, 20),
	Text = player.DisplayName,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left,
})

local BAR_W = 250
local SEG_GAP = 4
local SEG_W = (BAR_W - SEG_GAP * 2) / 3
local armorFills = {}
for i = 0, 2 do
	local _, fill = bar(card, 72 + i * (SEG_W + SEG_GAP), 32, SEG_W, 7, ARMOR)
	armorFills[i + 1] = fill
end
local _, hpFill = bar(card, 72, 43, BAR_W, 6, WHITE)
local staminaBg, staminaFill = bar(card, 72, 54, BAR_W, 3, Color3.fromRGB(255, 210, 90))

---------------------------------------------------------------- пластины (по центру внизу)
local equip = frame(gui, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -30),
	Size = UDim2.fromOffset(52, 52),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.4,
})
corner(equip, 4)
-- значок пластины
local plateIcon = frame(equip, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.45, 0.45),
	Size = UDim2.fromOffset(20, 26),
	BackgroundColor3 = ARMOR,
})
corner(plateIcon, 5)
local plateCount = label(equip, {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -3, 1, 0),
	Size = UDim2.fromOffset(24, 20),
	Text = "0",
	Font = FONT_NUM,
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextStrokeTransparency = 0.2,
})
keyChip(equip, "4", UDim2.new(0.5, -9, 1, 4))

-- полоска вставки пластины
local insertBox = frame(gui, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -110),
	Size = UDim2.fromOffset(220, 26),
	BackgroundTransparency = 1,
	Visible = false,
})
label(insertBox, {
	Size = UDim2.fromOffset(220, 16),
	Text = "ВСТАВКА ПЛАСТИНЫ",
	TextSize = 13,
	TextStrokeTransparency = 0.3,
})
local _, insertFill = bar(insertBox, 0, 20, 220, 4, ARMOR)

---------------------------------------------------------------- оружие (справа внизу)
local wp = frame(gui, {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -24),
	Size = UDim2.fromOffset(320, 112),
	BackgroundTransparency = 1,
})
local ammoLabel = label(wp, {
	Size = UDim2.fromOffset(320, 48),
	Text = "",
	RichText = true,
	Font = FONT_NUM,
	TextSize = 44,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextStrokeTransparency = 0.4,
})
local weaponName = label(wp, {
	Position = UDim2.fromOffset(0, 46),
	Size = UDim2.fromOffset(320, 18),
	Text = "",
	TextSize = 14,
	TextColor3 = Color3.fromRGB(200, 200, 200),
	TextXAlignment = Enum.TextXAlignment.Right,
})

local function slotBox(x, w, key)
	local box = frame(wp, {
		Position = UDim2.fromOffset(x, 74),
		Size = UDim2.fromOffset(w, 34),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.45,
	})
	corner(box, 4)
	local stroke = Instance.new("UIStroke")
	stroke.Color = WHITE
	stroke.Thickness = 1
	stroke.Transparency = 1
	stroke.Parent = box
	keyChip(box, key, UDim2.fromOffset(6, 8))
	local text = label(box, {
		Position = UDim2.fromOffset(28, 0),
		Size = UDim2.new(1, -32, 1, 0),
		Text = "",
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	return { box = box, stroke = stroke, text = text }
end

local grenadeSlot = slotBox(28, 60, "G")
local wallSlot = slotBox(-38, 60, "T") -- снежные стенки
local slots = {
	slotBox(94, 110, "1"),
	slotBox(210, 110, "2"),
}

---------------------------------------------------------------- компас (сверху)
local COMPASS_W = 560
local PX_PER_DEG = 4
local compass = Instance.new("CanvasGroup")
compass.AnchorPoint = Vector2.new(0.5, 0)
compass.Position = UDim2.new(0.5, 0, 0, 14)
compass.Size = UDim2.fromOffset(COMPASS_W, 28)
compass.BackgroundTransparency = 1
compass.Parent = gui
local compassFade = Instance.new("UIGradient")
compassFade.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.18, 0),
	NumberSequenceKeypoint.new(0.82, 0),
	NumberSequenceKeypoint.new(1, 1),
})
compassFade.Parent = compass

local strip = frame(compass, {
	Size = UDim2.fromOffset(PX_PER_DEG * 720, 28),
	BackgroundTransparency = 1,
})
local CARDINAL = { [0] = "N", [45] = "NE", [90] = "E", [135] = "SE", [180] = "S", [225] = "SW", [270] = "W", [315] = "NW" }
for deg = -180, 540, 15 do
	local x = (deg + 180) * PX_PER_DEG
	local d = deg % 360
	local name = CARDINAL[d]
	frame(strip, {
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(name and 2 or 1, name and 8 or 5),
		BackgroundColor3 = name and WHITE or DIM,
	})
	label(strip, {
		Position = UDim2.fromOffset(x - 20, 10),
		Size = UDim2.fromOffset(40, 16),
		Text = name or tostring(d),
		TextSize = name and 15 or 11,
		TextColor3 = name and WHITE or DIM,
		Font = name and FONT or FONT_NUM,
	})
end
local compassMark = frame(gui, { -- метка центра
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(2, 10),
	BackgroundColor3 = GOLD,
})
local headingBox = label(gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 46),
	Size = UDim2.fromOffset(90, 20),
	Text = "",
	Font = FONT_NUM,
	TextSize = 16,
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.5,
})
local headingStroke = Instance.new("UIStroke")
headingStroke.Color = WHITE
headingStroke.Transparency = 0.5
headingStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
headingStroke.Parent = headingBox
local DIRS = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }

---------------------------------------------------------------- убийства и живые (справа сверху)
local killsLabel = label(gui, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 14),
	Size = UDim2.fromOffset(260, 30),
	RichText = true,
	Text = "",
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextStrokeTransparency = 0.4,
})
local aliveLabel = label(gui, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 44),
	Size = UDim2.fromOffset(260, 18),
	Text = "",
	TextSize = 13,
	TextColor3 = Color3.fromRGB(190, 190, 190),
	TextXAlignment = Enum.TextXAlignment.Right,
})

---------------------------------------------------------------- красная вспышка при уроне
local flash = frame(gui, {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(200, 0, 0),
	BackgroundTransparency = 1,
	ZIndex = 0,
})

gui.Parent = player:WaitForChild("PlayerGui")

---------------------------------------------------------------- оружие: список и переключение
local function weapons()
	local list = {}
	for _, container in { char, backpack } do
		for _, t in container:GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("IsWeapon") then
				table.insert(list, t)
			end
		end
	end
	table.sort(list, function(a, b)
		return (a:GetAttribute("Slot") or 99) < (b:GetAttribute("Slot") or 99)
	end)
	return list
end

-- в лобби оружие достаётся только в тире, в остальном лобби все ходят без оружия
local Zones = require(game:GetService("ReplicatedStorage"):WaitForChild("LobbyZones"))
local function armsAllowed()
	return player:GetAttribute("InMatch") == true or Zones.playerInRange(player)
end

local function equipSlot(i)
	if not armsAllowed() then return end
	local t = weapons()[i]
	if t and t.Parent ~= char and hum.Health > 0 then
		hum:EquipTool(t)
	end
end

local function cycle(step)
	local list = weapons()
	if #list == 0 then return end
	local current = 0
	for i, t in list do
		if t.Parent == char then current = i end
	end
	equipSlot((current - 1 + step) % #list + 1)
end

UIS.InputBegan:Connect(function(input)
	if UIS:GetFocusedTextBox() then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.One then
		equipSlot(1)
	elseif k == Enum.KeyCode.Two then
		equipSlot(2)
	elseif k == Enum.KeyCode.Four then
		plateEvent:FireServer()
	elseif k == Enum.KeyCode.G then
		grenadeEvent:FireServer(camera.CFrame.LookVector)
	end
end)

UIS.InputChanged:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		cycle(input.Position.Z > 0 and -1 or 1)
	end
end)

-- кнопки на телефоне
local Controls = require(RS:WaitForChild("Controls"))
local touch = {
	Controls.on("swap", function() cycle(1) end),
	Controls.on("plate", function() plateEvent:FireServer() end),
	Controls.on("grenade", function() grenadeEvent:FireServer(camera.CFrame.LookVector) end),
}
script.Destroying:Connect(function()
	for _, c in touch do c:Disconnect() end
end)
-- экран телефона маленький, а углы снизу заняты джойстиком и кнопками: уменьшаем HUD и убираем его из-под пальцев
if Controls.isTouch() then
	wp.AnchorPoint = Vector2.new(1, 0)
	if Controls.fitPhone(gui, 0.65) then
		card.Position = UDim2.new(0, 250, 1, -8) -- между джойстиком и кнопками
		wp.Position = UDim2.new(1, -175, 0, 10)  -- левее счётчика убийств, над кнопками
	else
		card.AnchorPoint, card.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -8)
		wp.Position = UDim2.new(1, -24, 0, 66)
	end
	insertBox.Position = UDim2.new(0.5, 0, 1, -100)
end

-- как только оказался на земле, достаём основное оружие
local function autoEquip()
	if char:GetAttribute("DeployState") == "landed" and player:GetAttribute("InMatch") and not char:FindFirstChildOfClass("Tool") then
		task.wait(0.2)
		equipSlot(1)
	end
end
char:GetAttributeChangedSignal("DeployState"):Connect(autoEquip)
task.delay(1, autoEquip)

---------------------------------------------------------------- обновление каждый кадр
local lastHealth = hum.Health
local lastArmor = char:GetAttribute("Armor") or 0
local insertStart = nil
local aliveTimer = 0

-- в лобби боевые приборы не нужны: остаются только патроны и оружие, и то в тире
local shownInMatch = nil
local function showCombat(inMatch)
	wp.Visible = armsAllowed()
	grenadeSlot.box.Visible = inMatch and not Controls.isTouch() -- там число гранат стоит на кнопке
	wallSlot.box.Visible = grenadeSlot.box.Visible and (char:GetAttribute("Walls") or 0) > 0
	if inMatch == shownInMatch then return end
	shownInMatch = inMatch
	for _, part in { card, compass, compassMark, headingBox, killsLabel, aliveLabel } do part.Visible = inMatch end
	-- на телефоне число пластин и так видно по броне, а вставляет их кнопка БРОНЯ
	equip.Visible = inMatch and not Controls.isTouch()
	-- стандартный список игроков в матче закрывает счётчик убийств
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not inMatch) end)
end

RunService.RenderStepped:Connect(function(dt)
	showCombat(player:GetAttribute("InMatch") == true)
	levelLabel.Text = tostring(player:GetAttribute("Level") or 1)

	-- броня / хп / стамина
	local armor = char:GetAttribute("Armor") or 0
	for i, fill in armorFills do
		fill.Size = UDim2.fromScale(math.clamp((armor - (i - 1) * PLATE_HP) / PLATE_HP, 0, 1), 1)
	end
	local hp = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
	hpFill.Size = UDim2.fromScale(hp, 1)
	hpFill.BackgroundColor3 = hp < 0.35 and LOW or WHITE

	local stamina = char:GetAttribute("Stamina") or 100
	local staminaMax = char:GetAttribute("StaminaMax") or 100
	staminaFill.Size = UDim2.fromScale(stamina / staminaMax, 1)
	staminaFill.BackgroundColor3 = char:GetAttribute("Exhausted") and LOW or Color3.fromRGB(255, 210, 90)
	staminaBg.Visible = stamina < staminaMax

	-- пластины и вставка
	plateCount.Text = tostring(char:GetAttribute("Plates") or 0)
	if char:GetAttribute("Inserting") then
		insertStart = insertStart or os.clock()
		insertBox.Visible = true
		insertFill.Size = UDim2.fromScale(math.clamp((os.clock() - insertStart) / INSERT_TIME, 0, 1), 1)
	else
		insertStart = nil
		insertBox.Visible = false
	end

	-- оружие
	local list = weapons()
	local equipped = char:FindFirstChildOfClass("Tool")
	if equipped and equipped:GetAttribute("IsWeapon") then
		local mag = equipped:GetAttribute("MagSize") or 0
		local ammo = equipped:GetAttribute("Ammo") or mag
		local reserve = equipped:GetAttribute("Reserve") or 0
		if equipped:GetAttribute("Reloading") then
			ammoLabel.Text = '<font size="26">ПЕРЕЗАРЯДКА</font>'
		else
			local ammoColor = (ammo <= mag * 0.2) and "#ff5046" or "#ebebeb"
			ammoLabel.Text = string.format('<font color="%s">%d</font> <font size="24" color="#8c8c8c">%03d</font>', ammoColor, ammo, reserve)
		end
		weaponName.Text = equipped:GetAttribute("DisplayName") or equipped.Name
	else
		ammoLabel.Text = ""
		weaponName.Text = ""
	end
	for i, slot in slots do
		local t = list[i]
		slot.box.Visible = t ~= nil and not Controls.isTouch() -- на телефоне ствол меняет кнопка СМЕНА
		if t then
			local active = t.Parent == char
			slot.text.Text = t:GetAttribute("DisplayName") or t.Name
			slot.text.TextColor3 = active and WHITE or DIM
			slot.stroke.Transparency = active and 0.3 or 1
			slot.box.BackgroundTransparency = active and 0.25 or 0.5
		end
	end
	grenadeSlot.text.Text = string.format("%02d", char:GetAttribute("Grenades") or 0)
	grenadeSlot.text.Font = FONT_NUM
	grenadeSlot.text.TextSize = 18
	wallSlot.text.Text = string.format("%02d", char:GetAttribute("Walls") or 0)
	wallSlot.text.Font = FONT_NUM
	wallSlot.text.TextSize = 18

	-- компас
	local look = camera.CFrame.LookVector
	local heading = math.deg(math.atan2(look.X, -look.Z)) % 360
	strip.Position = UDim2.fromOffset(COMPASS_W / 2 - (heading + 180) * PX_PER_DEG, 0)
	headingBox.Text = DIRS[math.floor((heading + 22.5) / 45) % 8 + 1] .. " " .. math.floor(heading + 0.5) % 360

	-- убийства и живые
	killsLabel.Text = string.format('<font face="Oswald" size="24">%d</font>   УБИЙСТВА', player:GetAttribute("Kills") or 0)
	aliveTimer -= dt
	if aliveTimer <= 0 then
		aliveTimer = 0.5
		if player:GetAttribute("InMatch") and workspace:GetAttribute("MatchMode") ~= "Rush" then -- в «Зарубе» вместо этого таблица лучших
			local alive = workspace:GetAttribute("PlayersAlive") or 0
			local squads = workspace:GetAttribute("SquadsAlive") or 0
			if (player:GetAttribute("SquadSize") or 1) > 1 then
				aliveLabel.Text = string.format("ИГРОКОВ: %d  ·  ОТРЯДОВ: %d", alive, squads)
			else
				aliveLabel.Text = "ИГРОКОВ В ЖИВЫХ: " .. alive
			end
		else
			aliveLabel.Text = ""
		end
	end

	-- вспышка при уроне
	if hum.Health < lastHealth or armor < lastArmor then
		flash.BackgroundTransparency = 0.75
	end
	lastHealth = hum.Health
	lastArmor = armor
	flash.BackgroundTransparency = math.min(1, flash.BackgroundTransparency + dt * 2)
end)
