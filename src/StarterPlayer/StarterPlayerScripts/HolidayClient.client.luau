-- HolidayClient: новогодний ивент в лобби. Кнопка со снежинками открывает дорожку наград; в матче видны только прибавки.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local Track = require(RS:WaitForChild("HolidayTrack"))
local Catalog = require(RS:WaitForChild("ShopCatalog"))
local Controls = require(RS:WaitForChild("Controls"))
local player = Players.LocalPlayer
while not workspace:GetAttribute("HolidayEnds") do task.wait(0.2) end
if not Track.active() then return end

local ICE = Color3.fromRGB(150, 220, 255)
local GOLD = Color3.fromRGB(255, 200, 80)
local GREEN = Color3.fromRGB(120, 230, 140)
local BG = Color3.fromRGB(14, 16, 20)
local WHITE = Color3.new(1, 1, 1)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) make("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function text(parent, props)
	local t = make("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextColor3 = WHITE, TextSize = 16 }, parent)
	for k, v in props do t[k] = v end
	return t
end
-- снежинка из трёх перекрещённых палочек
local function flake(parent, position, size)
	for i = 0, 2 do
		local bar = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(size, math.max(2, size // 7)), Rotation = i * 60 + 30, BackgroundColor3 = ICE, BorderSizePixel = 0 }, parent)
		corner(bar, 2)
	end
end

local gui = make("ScreenGui", { Name = "HolidayUI", ResetOnSpawn = false, DisplayOrder = 12 }, player:WaitForChild("PlayerGui"))
local phone = Controls.fitPhone(gui, 0.75)
gui.IgnoreGuiInset = phone -- на маленьком экране дорожке нужна вся высота

---------------------------------------------------------------- кнопка в лобби
local open = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 1, -192), Size = UDim2.fromOffset(210, 40),
	BackgroundColor3 = Color3.fromRGB(28, 62, 96), Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = WHITE, Text = "",
}, gui)
corner(open, 8)
make("UIStroke", { Color = ICE, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, open)
flake(open, UDim2.new(0, 22, 0.5, 0), 20)
local openText = text(open, { Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -50, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
if phone then open.Position, open.Size = UDim2.new(1, -20, 0, 172), UDim2.fromOffset(182, 48) end -- под кнопкой приглашения

---------------------------------------------------------------- дорожка наград
local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(780, 372), BackgroundColor3 = BG, BackgroundTransparency = 0.06, Active = true, Visible = false }, gui)
corner(panel, 12)
make("UIStroke", { Color = ICE, Thickness = 2, Transparency = 0.3 }, panel)
if phone then panel.AnchorPoint, panel.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -4) end -- ниже кнопок Роблокса
flake(panel, UDim2.fromOffset(34, 32), 28)
text(panel, { Position = UDim2.fromOffset(60, 12), Size = UDim2.fromOffset(420, 40), TextSize = 26, TextColor3 = ICE, TextXAlignment = Enum.TextXAlignment.Left, Text = "НОВОГОДНИЙ ИВЕНТ" })
local timer = text(panel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -70, 0, 12), Size = UDim2.fromOffset(260, 40), TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })
local close = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = Color3.fromRGB(60, 64, 74), Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = WHITE, Text = "X" }, panel)
corner(close, 8)
text(panel, { Position = UDim2.fromOffset(20, 56), Size = UDim2.new(1, -40, 0, 20), Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(200, 208, 220), TextXAlignment = Enum.TextXAlignment.Left, Text = "Снежинки дают за матчи, убийства и подарки на карте. Награды приходят сами" })
local barBg = make("Frame", { Position = UDim2.fromOffset(20, 86), Size = UDim2.new(1, -40, 0, 10), BackgroundColor3 = Color3.fromRGB(50, 54, 64), BorderSizePixel = 0 }, panel)
corner(barBg, 5)
local barFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = ICE, BorderSizePixel = 0 }, barBg)
corner(barFill, 5)

local cards = {}
for i, reward in Track.REWARDS do
	local col, row = (i - 1) % 5, (i - 1) // 5
	local card = make("Frame", { Position = UDim2.fromOffset(20 + col * 149, 108 + row * 126), Size = UDim2.fromOffset(141, 118), BackgroundColor3 = Color3.fromRGB(30, 34, 42), BorderSizePixel = 0 }, panel)
	corner(card, 8)
	local stroke = make("UIStroke", { Color = ICE, Thickness = 2 }, card)
	local item = reward.kind and Catalog.find(reward.kind, reward.id)
	local icon = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = item and item.color or GOLD, BorderSizePixel = 0 }, card)
	corner(icon, reward.kind == "camo" and 8 or 19)
	if not item then text(icon, { Size = UDim2.fromScale(1, 1), TextSize = 20, TextColor3 = Color3.fromRGB(90, 60, 10), Text = "К" }) end
	text(card, { Position = UDim2.fromOffset(4, 50), Size = UDim2.new(1, -8, 0, 20), Text = item and item.name or "+" .. reward.credits })
	text(card, { Position = UDim2.fromOffset(4, 69), Size = UDim2.new(1, -8, 0, 18), Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(170, 178, 192), Text = item and (reward.kind == "camo" and "камуфляж" or "парашют") or "кредиты" })
	cards[i] = { frame = card, stroke = stroke, state = text(card, { Position = UDim2.fromOffset(4, 92), Size = UDim2.new(1, -8, 0, 20) }) }
end

local function refresh()
	local flakes, got = player:GetAttribute("Flakes") or 0, player:GetAttribute("FlakesGot") or 0
	openText.Text = string.format("%sСНЕЖИНКИ: %d", Controls.isTouch() and "" or "[N]  ", flakes)
	for i, card in cards do
		local need = Track.REWARDS[i].need
		card.state.Text = i <= got and "ПОЛУЧЕНО" or math.min(flakes, need) .. " / " .. need
		card.state.TextColor3 = i <= got and GREEN or i == got + 1 and ICE or Color3.fromRGB(150, 156, 170)
		card.stroke.Transparency = i == got + 1 and 0 or 1
		card.frame.BackgroundColor3 = i <= got and Color3.fromRGB(28, 50, 40) or Color3.fromRGB(30, 34, 42)
	end
	barFill.Size = UDim2.fromScale(math.clamp(flakes / Track.REWARDS[#Track.REWARDS].need, 0, 1), 1)
end
for _, a in { "Flakes", "FlakesGot" } do player:GetAttributeChangedSignal(a):Connect(refresh) end
refresh()

local function toggle()
	if open.Visible or panel.Visible then panel.Visible = not panel.Visible end
end
open.Activated:Connect(toggle)
close.Activated:Connect(toggle)
UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.N and not UIS:GetFocusedTextBox() then toggle() end
end)

---------------------------------------------------------------- прибавки: снежинки складываются, если собирать быстро
local gain = text(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, phone and 150 or 100), Size = UDim2.fromOffset(460, 34), BackgroundTransparency = 0.25, BackgroundColor3 = BG, TextSize = 18, TextColor3 = ICE, Visible = false })
corner(gain, 8)
local sum, token = 0, 0
RS:WaitForChild("HolidayEvent").OnClientEvent:Connect(function(kind, value)
	token += 1
	local my = token
	if kind == "reward" then
		local reward = Track.REWARDS[value]
		local item = reward.kind and Catalog.find(reward.kind, reward.id)
		gain.Text = item and string.format("НАГРАДА ИВЕНТА: %s", item.name) or string.format("НАГРАДА ИВЕНТА: +%d КРЕДИТОВ", reward.credits)
		sum = 0
	elseif kind == "held" then
		gain.Text = string.format("ПОДАРОК: %d СНЕЖИНОК В КОНЦЕ БОЯ", value)
	else
		sum += value
		gain.Text = string.format("+%d СНЕЖИНОК", sum)
	end
	gain.Visible = true
	task.wait(kind == "reward" and 4 or 2)
	if token == my then
		gain.Visible = false
		sum = 0
	end
end)

while Track.active() do
	timer.Text = Track.leftText()
	open.Visible = not player:GetAttribute("InMatch") and not player:GetAttribute("ShopOpen") and not player:GetAttribute("Spectating")
	if not open.Visible then panel.Visible = false end
	player:SetAttribute("HolidayOpen", panel.Visible)
	task.wait(0.2)
end
player:SetAttribute("HolidayOpen", false)
gui:Destroy()
