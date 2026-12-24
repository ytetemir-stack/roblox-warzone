-- LobbyClient: интерфейс лобби и отряда.
--   статус очереди и отсчёт, кредиты, окно магазина (открывается, когда встаёшь в зону магазина),
--   экран начала матча и итогов, список отряда и метки над тиммейтами.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SocialService = game:GetService("SocialService")

local player = Players.LocalPlayer
local Catalog = require(RS:WaitForChild("ShopCatalog"))
local HolidayTrack = require(RS:WaitForChild("HolidayTrack"))
local Ranks = require(RS:WaitForChild("Ranks"))
local matchEvent = RS:WaitForChild("MatchEvent")
local shopRequest = RS:WaitForChild("ShopRequest")
local lobby = workspace:WaitForChild("Lobby")

local MODE_NAMES = { Solo = "СОЛО", Duo = "ДУО", Trio = "ТРИО", Rush = "ЗАРУБА" }
local MODE_COLORS = { Solo = Color3.fromRGB(70, 230, 130), Duo = Color3.fromRGB(70, 165, 255), Trio = Color3.fromRGB(190, 95, 255), Rush = Color3.fromRGB(255, 120, 60) }
local GOLD = Color3.fromRGB(255, 200, 80)
local BG = Color3.fromRGB(14, 16, 20)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o) end
local function text(parent, props)
	local t = new("TextLabel", {
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1),
		TextSize = 16, RichText = true,
	}, parent)
	for k, v in props do t[k] = v end
	return t
end

local gui = new("ScreenGui", { Name = "LobbyUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8 }, player:WaitForChild("PlayerGui"))

---------------------------------------------------------------- панель лобби (сверху)
local panel = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 72), Size = UDim2.fromOffset(620, 70),
	BackgroundColor3 = BG, BackgroundTransparency = 0.25,
}, gui)
corner(panel, 8)
new("UIStroke", { Color = GOLD, Transparency = 0.6, Thickness = 1 }, panel)
local panelTitle = text(panel, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 20), Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = GOLD, Text = "ЛОББИ" })
local panelStatus = text(panel, { Position = UDim2.fromOffset(10, 28), Size = UDim2.new(1, -20, 0, 34), TextSize = 22, Font = Enum.Font.GothamBlack, TextWrapped = true, Text = "" })

local credits = new("Frame", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 1, -96), Size = UDim2.fromOffset(210, 40),
	BackgroundColor3 = BG, BackgroundTransparency = 0.25,
}, gui)
corner(credits, 8)
local coin = new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = GOLD }, credits)
corner(coin, 10)
text(coin, { Size = UDim2.fromScale(1, 1), Text = "К", TextSize = 13, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(90, 60, 10) })
local creditsLabel = text(credits, { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -46, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 20, Font = Enum.Font.GothamBlack, Text = "0" })

-- позвать друга: стандартное окно приглашения Роблокса. Прибавку за игру с другом считает модуль Friends
local invite = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 1, -144), Size = UDim2.fromOffset(210, 40),
	BackgroundColor3 = Color3.fromRGB(60, 125, 225), Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = Color3.new(1, 1, 1),
	Text = "ПОЗВАТЬ ДРУГА: +20%",
}, gui)
corner(invite, 8)
local canInvite = false
task.spawn(function()
	local ok, yes = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	canInvite = ok and yes
end)
invite.Activated:Connect(function()
	pcall(SocialService.PromptGameInvite, SocialService, player)
end)

local hint = text(gui, {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), Size = UDim2.fromOffset(700, 22),
	TextSize = 15, TextColor3 = Color3.fromRGB(220, 225, 235), TextStrokeTransparency = 0.4,
	Text = "Слева — ОРУЖЕЙНИК и ТИР (стрелять можно только там)  ·  справа — ПАРАШЮТЫ и таблица лидеров",
})

---------------------------------------------------------------- тир: стойка с оружием и подсказки
local rangeEvent = RS:WaitForChild("RangeEvent")
local Zones = require(RS:WaitForChild("LobbyZones"))
local Controls = require(RS:WaitForChild("Controls"))
local GUN_NAMES = { Rifle = "АВТОМАТ", SMG = "ПП", DMR = "ВИНТОВКУ", Pistol = "ПИСТОЛЕТ", Shotgun = "ДРОБОВИК", Sniper = "СНАЙПЕРКУ", LMG = "ПУЛЕМЁТ" }
local stands = {}
local rackModel = lobby:WaitForChild("Range"):WaitForChild("Rack", 10)
if rackModel then
	for _, s in rackModel:GetChildren() do
		if s.Name == "Stand" then table.insert(stands, s) end
	end
end
local takePrompt = text(gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.fromOffset(340, 38),
	BackgroundTransparency = 0.25, BackgroundColor3 = BG, TextSize = 20, Font = Enum.Font.GothamBlack, Visible = false,
})
corner(takePrompt, 8)
local nearGun = nil
-- на телефоне по этой подсказке просто тапают
takePrompt.Active = true
takePrompt.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch and nearGun and not player:GetAttribute("InMatch") then
		rangeEvent:FireServer("take", nearGun)
	end
end)

local toast = text(gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, 0), Size = UDim2.fromOffset(460, 36),
	BackgroundTransparency = 0.25, BackgroundColor3 = BG, TextSize = 20, Font = Enum.Font.GothamBlack,
	TextColor3 = Color3.fromRGB(255, 110, 95), Text = "СТРЕЛЯТЬ МОЖНО ТОЛЬКО В ТИРЕ", Visible = false,
})
corner(toast, 8)
local toastToken = 0
player:GetAttributeChangedSignal("NoShootHint"):Connect(function()
	toastToken += 1
	local my = toastToken
	toast.Visible = true
	task.delay(1.4, function() if toastToken == my then toast.Visible = false end end)
end)

UIS.InputBegan:Connect(function(input)
	if UIS:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.E and nearGun and not player:GetAttribute("InMatch") then
		rangeEvent:FireServer("take", nearGun)
	end
end)

---------------------------------------------------------------- магазин
local shopZones = {}
for _, s in lobby:WaitForChild("Shops"):GetChildren() do
	local z = s:WaitForChild("Zone", 10)
	if z then table.insert(shopZones, { kind = (s.Name == "Chute") and "chute" or "camo", zone = z, radius = z:GetAttribute("Radius") or 7 }) end
end

local shop = new("Frame", {
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 24, 0.5, -10), Size = UDim2.fromOffset(440, 400),
	BackgroundColor3 = BG, BackgroundTransparency = 0.12, Visible = false,
}, gui)
corner(shop, 10)
local shopStroke = new("UIStroke", { Color = GOLD, Thickness = 2, Transparency = 0.2 }, shop)
local shopTitle = text(shop, { Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -36, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 26, Font = Enum.Font.GothamBlack, TextColor3 = GOLD })
local shopSub = text(shop, { Position = UDim2.fromOffset(18, 42), Size = UDim2.new(1, -36, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 14, TextColor3 = Color3.fromRGB(190, 195, 205) })
local shopMsg = text(shop, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -10), Size = UDim2.new(1, -36, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 16, Text = "" })
local list = new("ScrollingFrame", {
	Position = UDim2.fromOffset(14, 70), Size = UDim2.new(1, -28, 1, -110), BackgroundTransparency = 1,
	ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0,
}, shop)
new("UIGridLayout", { CellSize = UDim2.fromOffset(196, 92), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local shopKind = nil
local busy = false

local function ownedSet()
	local set = {}
	for k in string.gmatch(player:GetAttribute("Owned") or "", "[^,]+") do set[k] = true end
	return set
end

local function flash(msg, good)
	shopMsg.Text = msg
	shopMsg.TextColor3 = good and Color3.fromRGB(120, 230, 140) or Color3.fromRGB(255, 110, 100)
end

local function rebuildShop()
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	if not shopKind then return end
	local owned = ownedSet()
	local equipped = player:GetAttribute(shopKind == "chute" and "Chute" or "Camo") or "default"
	local money = player:GetAttribute("Credits") or 0
	for i, it in Catalog.list(shopKind) do
		local isOwned = Catalog.available(it, owned[shopKind .. "_" .. it.id], player:GetAttribute("Level") or 1)
		if it.holiday and not isOwned and not HolidayTrack.active() then continue end -- ивент кончился, получить уже нельзя
		local isEq = equipped == it.id
		local card = new("TextButton", {
			LayoutOrder = i, Text = "", AutoButtonColor = true,
			BackgroundColor3 = isEq and Color3.fromRGB(46, 52, 40) or Color3.fromRGB(30, 34, 42),
		}, list)
		corner(card, 8)
		new("UIStroke", { Color = isEq and GOLD or Color3.fromRGB(70, 76, 90), Thickness = isEq and 2 or 1 }, card)
		local sw = new("Frame", { Position = UDim2.fromOffset(10, 12), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = it.color or Color3.fromRGB(60, 62, 66) }, card)
		corner(sw, shopKind == "chute" and 21 or 6)
		if not it.color then
			text(sw, { Size = UDim2.fromScale(1, 1), Text = "—", TextSize = 18 })
		end
		text(card, { Position = UDim2.fromOffset(62, 10), Size = UDim2.new(1, -68, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextSize = 17, Text = it.name })
		local st
		if isEq then
			st = '<font color="#ffc850">ВЫБРАНО</font>'
		elseif isOwned then
			st = '<font color="#8ee69c">КУПЛЕНО — выбрать</font>'
		elseif it.holiday then
			st = '<font color="#96dcff">НАГРАДА ИВЕНТА</font>'
		elseif it.level then
			st = '<font color="#ff7a6e">УРОВЕНЬ ' .. it.level .. '</font>'
		else
			local col = money >= it.price and "#ffffff" or "#ff7a6e"
			st = string.format('<font color="%s">%d КРЕДИТОВ</font>', col, it.price)
		end
		text(card, { Position = UDim2.fromOffset(62, 34), Size = UDim2.new(1, -68, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 14, Text = st })
		text(card, { Position = UDim2.fromOffset(10, 62), Size = UDim2.new(1, -20, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 13,
			TextColor3 = Color3.fromRGB(160, 166, 180), Text = isEq and "сейчас на тебе" or (isOwned and "нажми, чтобы надеть" or it.level and "открывается за уровень" or it.holiday and "собирай снежинки" or "нажми, чтобы купить") })
		card.MouseButton1Click:Connect(function()
			if busy or isEq then return end
			busy = true
			local ok, msg = shopRequest:InvokeServer(isOwned and "equip" or "buy", shopKind, it.id)
			busy = false
			flash(msg or "", ok)
		end)
	end
end

local function openShop(kind)
	if shopKind == kind then return end
	shopKind = kind
	shop.Visible = kind ~= nil
	player:SetAttribute("ShopOpen", kind ~= nil) -- панель уровня уступает место
	if kind == "chute" then
		shopTitle.Text = "ПАРАШЮТЫ"
		shopSub.Text = "Цвет купола — виден всем при прыжке"
		shopStroke.Color = Color3.fromRGB(70, 215, 235)
		shopTitle.TextColor3 = Color3.fromRGB(70, 215, 235)
	elseif kind == "camo" then
		shopTitle.Text = "ОРУЖЕЙНИК"
		shopSub.Text = "Камуфляж на все стволы — в руках и у тебя на экране"
		shopStroke.Color = GOLD
		shopTitle.TextColor3 = GOLD
	end
	shopMsg.Text = ""
	rebuildShop()
end

for _, a in { "Owned", "Camo", "Chute", "Credits" } do
	player:GetAttributeChangedSignal(a):Connect(function()
		if shopKind then rebuildShop() end
	end)
end

---------------------------------------------------------------- камера: в лобби от 3-го лица, в тире и матче — от первого
local camMode = nil
player.CharacterAdded:Connect(function() camMode = nil end)
local function setCam(mode)
	if camMode == mode then return end
	camMode = mode
	if mode == "third" then
		player.CameraMaxZoomDistance = 18
		player.CameraMinZoomDistance = 9
		player.CameraMode = Enum.CameraMode.Classic
	else
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 128
	end
end

-- в магазине отпускаем мышку, чтобы можно было нажимать кнопки; от 3-го лица курсор тоже виден
RunService:BindToRenderStep("ShopMouse", Enum.RenderPriority.Camera.Value + 20, function()
	if shopKind then
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		UIS.MouseIconEnabled = true
	elseif camMode == "third" then
		UIS.MouseIconEnabled = true
	end
end)

---------------------------------------------------------------- баннеры: старт матча и итоги
local banner = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(640, 190),
	BackgroundColor3 = BG, BackgroundTransparency = 0.2, Visible = false,
}, gui)
corner(banner, 12)
local bannerStroke = new("UIStroke", { Color = GOLD, Thickness = 2 }, banner)
local bTitle = text(banner, { Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 64), Font = Enum.Font.GothamBlack, TextSize = 54, TextColor3 = GOLD })
local bLine1 = text(banner, { Position = UDim2.fromOffset(0, 86), Size = UDim2.new(1, 0, 0, 30), TextSize = 24, Font = Enum.Font.GothamBlack })
local bLine2 = text(banner, { Position = UDim2.fromOffset(0, 122), Size = UDim2.new(1, 0, 0, 26), TextSize = 20 })
local bLine3 = text(banner, { Position = UDim2.fromOffset(0, 152), Size = UDim2.new(1, 0, 0, 24), TextSize = 18, TextColor3 = GOLD })
local bRank = text(banner, { Position = UDim2.fromOffset(0, 180), Size = UDim2.new(1, 0, 0, 26), TextSize = 20, Font = Enum.Font.GothamBlack })
local bannerToken = 0

-- rank — { points, delta } после матча с рангом, под него баннер становится выше
local function showBanner(title, color, l1, l2, l3, seconds, rank)
	bannerToken += 1
	local my = bannerToken
	bTitle.Text = title
	bTitle.TextColor3 = color
	bannerStroke.Color = color
	bLine1.Text, bLine2.Text, bLine3.Text = l1 or "", l2 or "", l3 or ""
	bRank.Visible = rank ~= nil
	if rank then
		local now = Ranks.of(rank.points)
		bRank.TextColor3 = now.color
		bRank.Text = string.format("%s  ·  %s%d К РАНГУ", now.name, rank.delta < 0 and "−" or "+", math.abs(rank.delta))
	end
	banner.Visible = true
	player:SetAttribute("BannerOpen", true) -- подсказка новичку подождёт
	banner.Size = UDim2.fromOffset(560, 160)
	TweenService:Create(banner, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(640, rank and 220 or 190) }):Play()
	task.delay(seconds or 6, function()
		if bannerToken == my then
			banner.Visible = false
			player:SetAttribute("BannerOpen", false)
		end
	end)
end

matchEvent.OnClientEvent:Connect(function(kind, info)
	info = info or {}
	if kind == "start" and info.rush then
		showBanner("ЗАРУБА", MODE_COLORS.Rush, "КАЖДЫЙ САМ ЗА СЕБЯ", "Умер: через 3 секунды снова в бою", "Больше всех убийств за 5 минут — победа", 4)
	elseif kind == "result" and info.rush then
		local prize = (info.credits or 0) > 0 and "+" .. info.credits .. " КРЕДИТОВ  ·  +" .. (info.xp or 0) .. " ОПЫТА" or "Награда даётся от минуты в бою"
		showBanner(info.won and "ПОБЕДА!" or "ЗАРУБА ОКОНЧЕНА", info.won and GOLD or MODE_COLORS.Rush,
			"МЕСТО #" .. (info.placement or 1) .. " из " .. (info.squads or 1), "Убийств: " .. (info.kills or 0), prize, 7)
	elseif kind == "chance" then
		showBanner("ВТОРОЙ ШАНС", GOLD, "Сейчас снова прыгнешь с парашютом", "Ствол и броню найди заново", "Больше шансов не будет", 4)
	elseif kind == "start" then
		showBanner("МАТЧ НАЧИНАЕТСЯ", GOLD, info.mode or "", "Отрядов в матче: " .. tostring(info.squads or 1),
			Controls.isTouch() and "Жми ПРЫГНУТЬ, когда выбрал место" or "ПРОБЕЛ — прыгнуть из самолёта", 5)
	elseif kind == "result" then
		local place = info.placement and ("МЕСТО #" .. info.placement .. (info.squads and (" из " .. info.squads) or "")) or "ТВОЙ ОТРЯД ЕЩЁ В ИГРЕ"
		if info.won then
			showBanner("ПОБЕДА!", GOLD, "ПОСЛЕДНИЙ ЖИВОЙ ОТРЯД — " .. (info.mode or ""),
				"Убийств: " .. (info.kills or 0), "+" .. (info.credits or 0) .. " КРЕДИТОВ  ·  +" .. (info.xp or 0) .. " ОПЫТА", 8, info.rank)
		else
			showBanner("ТЫ ВЫБЫЛ", Color3.fromRGB(255, 95, 85), place,
				"Убийств: " .. (info.kills or 0), "+" .. (info.credits or 0) .. " КРЕДИТОВ  ·  +" .. (info.xp or 0) .. " ОПЫТА", 7, info.rank)
		end
	end
end)

---------------------------------------------------------------- кнопка ИГРАТЬ: очередь без похода к кругу
local lastMode = "Solo" -- в какой режим играл последним, в тот и зовём снова
local played = false
local function isNew() return player:GetAttribute("Matches") == 0 end
-- первый матч новичка: «Заруба», там сразу бой. После неё зовём уже в Соло
local function pickFirstMode() if isNew() and not played then lastMode = "Rush" end end
player:GetAttributeChangedSignal("Matches"):Connect(pickFirstMode)
pickFirstMode()
local play = new("TextButton", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -140), Size = UDim2.fromOffset(300, 44), Text = "",
	BackgroundColor3 = Color3.fromRGB(70, 200, 110), Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = Color3.new(1, 1, 1),
}, gui)
corner(play, 10)
local function pressPlay()
	if player:GetAttribute("Matches") == nil then return end -- профиль ещё грузится, режим для новичка не выбран
	if not player:GetAttribute("InMatch") then matchEvent:FireServer("play", lastMode) end
end
play.Activated:Connect(pressPlay)
UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.F and not UIS:GetFocusedTextBox() then pressPlay() end
end)
player:GetAttributeChangedSignal("InMatch"):Connect(function()
	if player:GetAttribute("InMatch") then
		lastMode = workspace:GetAttribute("MatchMode") or lastMode
		played = true
	elseif player:GetAttribute("Matches") == 1 and lastMode == "Rush" then
		lastMode, played = "Solo", false
	end
end)
player:GetAttributeChangedSignal("Queue"):Connect(function()
	lastMode = player:GetAttribute("Queue") or lastMode
end)
local function updatePlay()
	play.Visible = not player:GetAttribute("InMatch") and player:GetAttribute("Matches") ~= nil
	local queued = player:GetAttribute("Queue") ~= nil
	play.BackgroundColor3 = queued and Color3.fromRGB(150, 60, 55) or Color3.fromRGB(70, 200, 110)
	play.Text = (Controls.isTouch() and "" or "[F]  ") .. (queued and "ОТМЕНА" or (played and "ЕЩЁ РАЗ: " or "ИГРАТЬ: ") .. MODE_NAMES[lastMode])
end

---------------------------------------------------------------- отряд: список и метки над головами
local squadFrame = new("Frame", {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -150), Size = UDim2.fromOffset(300, 120),
	BackgroundTransparency = 1, Visible = false,
}, gui)
local squadList = new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom }, squadFrame)
local markers = new("Folder", { Name = "SquadMarkers" }, gui)
-- телефон: внизу джойстик и кнопки, поэтому всё переезжает наверх, а магазин открывается справа
local phone = Controls.fitPhone(gui, 0.65)
if phone then
	credits.Position = UDim2.new(1, -24, 0, 12)
	invite.Position, invite.Size = UDim2.new(1, -24, 0, 60), UDim2.fromOffset(210, 52)
	play.Position, play.Size, play.TextSize = UDim2.new(0.5, 0, 1, -24), UDim2.fromOffset(320, 64), 26
	shop.AnchorPoint, shop.Position = Vector2.new(1, 0.5), UDim2.new(1, -24, 0.5, 26)
	new("UIScale", { Scale = 1.2 }, shop)
	squadFrame.AnchorPoint, squadFrame.Position = Vector2.zero, UDim2.fromOffset(230, 92)
	squadList.VerticalAlignment = Enum.VerticalAlignment.Top
	takePrompt.Size = UDim2.fromOffset(240, 56) -- чтобы попасть пальцем
	hint.TextTransparency, hint.TextStrokeTransparency = 1, 1 -- про магазины говорят вывески
end
local mates = {} -- игроки, которые были со мной в отряде этого матча
local lastMatch = nil

local function updateSquad()
	local inMatch = player:GetAttribute("InMatch") == true
	local size = player:GetAttribute("SquadSize") or 1
	local mySquad = player:GetAttribute("Squad")
	local matchId = workspace:GetAttribute("MatchId")
	if lastMatch ~= matchId then
		mates = {}
		lastMatch = matchId
	end
	for _, c in squadFrame:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
	markers:ClearAllChildren()
	if not inMatch or size <= 1 or not mySquad then
		squadFrame.Visible = false
		return
	end
	squadFrame.Visible = true
	local color = MODE_COLORS[workspace:GetAttribute("MatchMode") or "Duo"] or Color3.fromRGB(70, 165, 255)
	for _, p in Players:GetPlayers() do
		if p ~= player and p:GetAttribute("InMatch") and p:GetAttribute("Squad") == mySquad then
			mates[p] = true
		end
	end
	local order = 0
	for p in mates do
		order += 1
		local alive = p.Parent ~= nil and p:GetAttribute("InMatch") == true
		local hum = alive and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		local hp = hum and math.clamp(hum.Health / hum.MaxHealth, 0, 1) or 0
		local row = new("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(280, 34), BackgroundColor3 = BG, BackgroundTransparency = 0.3 }, squadFrame)
		corner(row, 6)
		new("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = alive and color or Color3.fromRGB(90, 90, 95), BorderSizePixel = 0 }, row)
		text(row, { Position = UDim2.fromOffset(12, 2), Size = UDim2.new(1, -20, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15,
			Font = Enum.Font.GothamBlack, Text = p.DisplayName .. (alive and "" or '  <font color="#ff6e64">ВЫБЫЛ</font>'),
			TextColor3 = alive and Color3.new(1, 1, 1) or Color3.fromRGB(140, 140, 145) })
		local barBg = new("Frame", { Position = UDim2.fromOffset(12, 23), Size = UDim2.new(1, -24, 0, 5), BackgroundColor3 = Color3.fromRGB(50, 52, 58), BorderSizePixel = 0 }, row)
		new("Frame", { Size = UDim2.fromScale(hp, 1), BackgroundColor3 = Color3.fromRGB(235, 240, 245), BorderSizePixel = 0 }, barBg)

		-- метка над головой тиммейта (видна сквозь стены)
		local head = alive and p.Character and p.Character:FindFirstChild("Head")
		if head then
			local bb = new("BillboardGui", { Adornee = head, AlwaysOnTop = true, Size = UDim2.fromOffset(140, 40), StudsOffset = Vector3.new(0, 2.6, 0), LightInfluence = 0 }, markers)
			local d = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(12, 12), Rotation = 45, BackgroundColor3 = color, BorderSizePixel = 0 }, bb)
			new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.3 }, d)
			text(bb, { Size = UDim2.new(1, 0, 0, 18), TextSize = 14, Font = Enum.Font.GothamBlack, Text = p.DisplayName, TextColor3 = color, TextStrokeTransparency = 0.2 })
		end
	end
end

---------------------------------------------------------------- каждый кадр
local squadTimer = 0
RunService.RenderStepped:Connect(function(dt)
	local inMatch = player:GetAttribute("InMatch") == true
	local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if myHum and myHum.Health > 0 then
		setCam((not inMatch and not Zones.playerInRange(player)) and "third" or "first")
		-- от 3-го лица тело должно быть видно целиком: стандартная камера иногда оставляет его
		-- прозрачным после первого лица (были видны только руки), поэтому показываем сами
		if camMode == "third" then
			for _, d in player.Character:GetDescendants() do
				if (d:IsA("BasePart") or d:IsA("Decal")) and d.LocalTransparencyModifier ~= 0 then
					d.LocalTransparencyModifier = 0
				end
			end
		end
	end
	panel.Visible = not inMatch
	updatePlay()
	if phone and shopKind then panel.Visible, play.Visible = false, false end -- магазин занимает пол-экрана
	credits.Visible = not inMatch
	invite.Visible = canInvite and not inMatch and shopKind == nil
	hint.Visible = not inMatch and not player:GetAttribute("Spectating")
	creditsLabel.Text = tostring(player:GetAttribute("Credits") or 0) .. "  КРЕДИТОВ"

	if not inMatch then
		local state = workspace:GetAttribute("MatchState")
		local myQ = player:GetAttribute("Queue")
		local cm = workspace:GetAttribute("CountdownMode")
		local ce = workspace:GetAttribute("CountdownEnd")
		local now = workspace:GetServerTimeNow()
		local status
		if state == "live" and workspace:GetAttribute("MatchMode") == "Rush" then
			status = "Идёт ЗАРУБА: встань в её круг и сразу в бой"
			panelStatus.TextColor3 = MODE_COLORS.Rush
		elseif state ~= "lobby" then
			status = string.format("Идёт матч %s · отрядов в живых: %d", MODE_NAMES[workspace:GetAttribute("MatchMode") or ""] or "", workspace:GetAttribute("SquadsAlive") or 0)
			if myQ then status ..= "  ·  ты в очереди " .. MODE_NAMES[myQ] end
			panelStatus.TextColor3 = Color3.fromRGB(220, 225, 235)
		elseif myQ then
			if cm == myQ and ce then
				status = string.format("%s · СТАРТ ЧЕРЕЗ %d", MODE_NAMES[myQ], math.max(0, math.ceil(ce - now)))
			elseif cm then
				status = MODE_NAMES[myQ] .. " · сначала стартует " .. MODE_NAMES[cm]
			else
				status = "ТЫ В ОЧЕРЕДИ: " .. MODE_NAMES[myQ]
			end
			panelStatus.TextColor3 = MODE_COLORS[myQ]
		else
			status = "Встань в круг: СОЛО, ДУО, ТРИО или ЗАРУБА"
			panelStatus.TextColor3 = Color3.new(1, 1, 1)
		end
		panelStatus.Text = status
		local inRange = Zones.playerInRange(player)
		panelTitle.Text = inRange and 'ЛОББИ  ·  <font color="#ff6a55">ТИР — МОЖНО СТРЕЛЯТЬ</font>' or "ЛОББИ"

		-- рядом со стойкой тира?
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		nearGun = nil
		if root then
			local best = 5.5
			for _, s in stands do
				local d = (s.Position - root.Position).Magnitude
				if d < best then best, nearGun = d, s:GetAttribute("GunId") end
			end
		end
		takePrompt.Visible = nearGun ~= nil
		if nearGun then
			takePrompt.Text = (Controls.isTouch() and "" or '<font color="#ffc850">[E]</font>  ') .. "ВЗЯТЬ "  .. (GUN_NAMES[nearGun] or nearGun)
		end

		-- зоны магазинов
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local inShop = nil
		if hrp then
			for _, s in shopZones do
				local c = s.zone.Position
				if Vector2.new(hrp.Position.X - c.X, hrp.Position.Z - c.Z).Magnitude <= s.radius and math.abs(hrp.Position.Y - c.Y) < 10 then
					inShop = s.kind
				end
			end
		end
		openShop(inShop)
	else
		openShop(nil)
		nearGun = nil
		takePrompt.Visible = false
	end

	squadTimer -= dt
	if squadTimer <= 0 then
		squadTimer = 0.5
		updateSquad()
	end
end)
