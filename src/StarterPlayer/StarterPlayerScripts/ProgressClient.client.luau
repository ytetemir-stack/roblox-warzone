-- ProgressClient: уровень, ранг и задания в лобби слева, всплывашки за уровень, задание и вход.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Controls = require(RS:WaitForChild("Controls"))
local Ranks = require(RS:WaitForChild("Ranks"))
local player = Players.LocalPlayer

local GOLD = Color3.fromRGB(255, 200, 80)
local GREEN = Color3.fromRGB(120, 230, 140)
local BG = Color3.fromRGB(14, 16, 20)

local gui = Instance.new("ScreenGui")
gui.Name = "ProgressUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 9
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function text(parent, props)
	local t = make("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left }, parent)
	for k, v in props do t[k] = v end
	return t
end
local function corner(o, r) make("UICorner", { CornerRadius = UDim.new(0, r) }, o) end

---------------------------------------------------------------- панель
local panel = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 24, 0.5, 0), Size = UDim2.fromOffset(280, 264), BackgroundColor3 = BG, BackgroundTransparency = 0.25, Visible = false }, gui)
corner(panel, 8)
local phone = Controls.fitPhone(gui, 0.65)
if phone then -- между верхними кнопками и джойстиком, поэтому ниже и без лишних строк
	panel.Size = UDim2.fromOffset(280, 220)
	panel.AnchorPoint, panel.Position = Vector2.zero, UDim2.fromOffset(24, 60)
end
local levelLabel = text(panel, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 22), Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = GOLD })
local xpLabel = text(panel, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 22), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right })
local barBg = make("Frame", { Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -28, 0, 8), BackgroundColor3 = Color3.fromRGB(50, 52, 58), BorderSizePixel = 0 }, panel)
corner(barBg, 4)
local barFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, barBg)
corner(barFill, 4)
-- ранг: ромб цвета ранга, название и сколько очков до следующей ступени
local rankIcon = make("Frame", { Position = UDim2.fromOffset(18, 61), Size = UDim2.fromOffset(18, 18), Rotation = 45, BorderSizePixel = 0 }, panel)
corner(rankIcon, 4)
make("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.5, Thickness = 1.5 }, rankIcon)
local rankLabel = text(panel, { Position = UDim2.fromOffset(48, 59), Size = UDim2.new(1, -62, 0, 22), Font = Enum.Font.GothamBlack, TextSize = 18 })
local rankPoints = text(panel, { Position = UDim2.fromOffset(14, 59), Size = UDim2.new(1, -28, 0, 22), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right })
local rankBg = make("Frame", { Position = UDim2.fromOffset(48, 84), Size = UDim2.new(1, -62, 0, 5), BackgroundColor3 = Color3.fromRGB(50, 52, 58), BorderSizePixel = 0 }, panel)
corner(rankBg, 3)
local rankFill = make("Frame", { BorderSizePixel = 0 }, rankBg)
corner(rankFill, 3)
text(panel, { Visible = not phone, Position = UDim2.fromOffset(14, 102), Size = UDim2.new(1, -28, 0, 18), Font = Enum.Font.GothamBlack, TextSize = 13, Text = "ЗАДАНИЯ НА СЕГОДНЯ", TextColor3 = Color3.fromRGB(190, 195, 205) })
local rows = {}
for i = 1, 3 do
	local y = (phone and 56 or 82) + i * 42
	rows[i] = {
		name = text(panel, { Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 18) }),
		sub = text(panel, { Position = UDim2.fromOffset(14, y + 18), Size = UDim2.new(1, -28, 0, 16), TextSize = 13, TextColor3 = Color3.fromRGB(160, 166, 180) }),
	}
end
local streakLabel = text(panel, { Visible = not phone, Position = UDim2.fromOffset(14, 242), Size = UDim2.new(1, -28, 0, 16), TextSize = 13, TextColor3 = GOLD })

local function refresh()
	local level = player:GetAttribute("Level")
	panel.Visible = level ~= nil and not player:GetAttribute("InMatch") and not player:GetAttribute("ShopOpen") and not player:GetAttribute("Spectating")
	if not level then return end
	local xp, need = player:GetAttribute("XP") or 0, player:GetAttribute("XPNeed") or 1
	levelLabel.Text = "УРОВЕНЬ " .. level
	xpLabel.Text = xp .. " / " .. need
	barFill.Size = UDim2.fromScale(math.clamp(xp / need, 0, 1), 1)
	local rank = Ranks.of(player:GetAttribute("RankPoints") or 0)
	rankIcon.BackgroundColor3, rankFill.BackgroundColor3, rankLabel.TextColor3 = rank.color, rank.color, rank.color
	rankLabel.Text = rank.name
	rankPoints.Text = rank.need and rank.have .. " / " .. rank.need or tostring(rank.have)
	rankFill.Size = UDim2.fromScale(rank.need and rank.have / rank.need or 1, 1)
	streakLabel.Text = "Дней подряд: " .. (player:GetAttribute("Streak") or 1)
	local quests = HttpService:JSONDecode(player:GetAttribute("Quests") or "[]")
	for i, row in rows do
		local q = quests[i]
		row.name.Text = q and q.text or ""
		row.sub.Text = ""
		if q then
			local done = q.have >= q.need
			row.name.TextColor3 = done and GREEN or Color3.new(1, 1, 1)
			row.sub.Text = done and "Готово" or string.format("%d из %d  ·  +%d кредитов", q.have, q.need, q.credits)
		end
	end
end
for _, a in { "Level", "XP", "XPNeed", "RankPoints", "Streak", "Quests", "InMatch", "ShopOpen", "Spectating" } do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end
refresh()

---------------------------------------------------------------- всплывашки: показываются по очереди
local toast = text(gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -196), Size = UDim2.fromOffset(440, 40), BackgroundTransparency = 0.2, BackgroundColor3 = BG, Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Center, Visible = false })
corner(toast, 8)
local queue, showing = {}, false
local function push(message)
	table.insert(queue, message)
	if showing then return end
	showing = true
	while #queue > 0 do
		toast.Text = table.remove(queue, 1)
		toast.Visible = true
		task.wait(3)
		toast.Visible = false
		task.wait(0.2)
	end
	showing = false
end

RS:WaitForChild("ProgressEvent").OnClientEvent:Connect(function(kind, info)
	if kind == "level" then
		push(string.format("НОВЫЙ УРОВЕНЬ: %d  ·  +%d кредитов", info.level, info.credits))
	elseif kind == "rank" then
		push(string.format("НОВЫЙ РАНГ: %s  ·  +%d кредитов", Ranks.of(info.points).name, info.credits))
	elseif kind == "quest" then
		push(string.format("Задание «%s» готово  ·  +%d", info.text, info.credits))
	elseif kind == "login" then
		push(string.format("День %d подряд  ·  +%d кредитов", info.day, info.credits))
	end
end)
