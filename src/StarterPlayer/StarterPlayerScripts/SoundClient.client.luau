-- SoundClient: раскладывает звуки по группам SoundMix и рисует настройку громкости.
-- Кнопка стоит справа от кнопок Roblox, на ПК ещё клавиша K: в матче мышка занята прицелом.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Controls = require(RS:WaitForChild("Controls"))
local SoundMix = require(RS:WaitForChild("SoundMix"))
local player = Players.LocalPlayer

workspace.DescendantAdded:Connect(SoundMix.sort)
for _, d in workspace:GetDescendants() do SoundMix.sort(d) end

local WHITE, DARK, GOLD = Color3.new(1, 1, 1), Color3.fromRGB(14, 16, 20), Color3.fromRGB(255, 200, 80)
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) make("UICorner", { CornerRadius = UDim.new(0, r) }, o) end

local gui = make("ScreenGui", { Name = "SoundUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30 }, player:WaitForChild("PlayerGui"))

-- щит под панелью: щелчок мимо неё закрывает панель и не доходит до оружия
local shield = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 0, Visible = false }, gui)

---------------------------------------------------------------- кнопка-динамик из простых фигур
local open = make("TextButton", { Size = UDim2.fromOffset(44, 44), BackgroundColor3 = DARK, BackgroundTransparency = 0.2, Text = "", AutoButtonColor = true }, gui)
corner(open, 22)
make("Frame", { Position = UDim2.fromOffset(9, 17), Size = UDim2.fromOffset(8, 10), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, open)
make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(18, 22), Size = UDim2.fromOffset(12, 12), Rotation = 45, BackgroundColor3 = WHITE, BorderSizePixel = 0 }, open)
local waves = {}
for i = 1, 2 do
	waves[i] = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(23 + i * 5, 22), Size = UDim2.fromOffset(2, 4 + i * 6), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, open)
end
local slash = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(32, 3), Rotation = 45, BackgroundColor3 = Color3.fromRGB(255, 95, 85), BorderSizePixel = 0 }, open)

---------------------------------------------------------------- панель
local panel = make("Frame", { Size = UDim2.fromOffset(280, 128), BackgroundColor3 = DARK, BackgroundTransparency = 0.08, Active = true, Visible = false }, gui)
corner(panel, 12)
-- Modal отпускает мышку, пока панель открыта
make("TextButton", { Modal = true, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, panel)
local title = make("TextLabel", { Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 28), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, panel)
local hit = make("TextButton", { Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -32, 0, 36), BackgroundTransparency = 1, Text = "" }, panel)
local bar = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 10), BackgroundColor3 = Color3.fromRGB(60, 64, 74), BorderSizePixel = 0 }, hit)
corner(bar, 5)
local fill = make("Frame", { BackgroundColor3 = GOLD, BorderSizePixel = 0 }, bar)
corner(fill, 5)
local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, bar)
corner(knob, 12)
local mute = make("TextButton", { Position = UDim2.fromOffset(16, 82), Size = UDim2.new(1, -32, 0, 36), BackgroundColor3 = Color3.fromRGB(60, 64, 74), Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = WHITE }, panel)
corner(mute, 8)

---------------------------------------------------------------- громкость
local volume, muted, touched = 1, false, false
local function refresh()
	SoundMix.set(volume, muted)
	title.Text = muted and "ЗВУК ВЫКЛЮЧЕН" or string.format("ГРОМКОСТЬ: %d%%", math.round(volume * 100))
	mute.Text = muted and "ВКЛЮЧИТЬ ЗВУК" or "БЕЗ ЗВУКА"
	fill.Size, knob.Position = UDim2.fromScale(volume, 1), UDim2.fromScale(volume, 0.5)
	fill.BackgroundTransparency = muted and 0.6 or 0
	local silent = muted or volume == 0
	slash.Visible = silent
	waves[1].Visible, waves[2].Visible = not silent, not silent and volume > 0.5
end

local function load()
	if touched or player:GetAttribute("Volume") == nil then return end -- свежий выбор важнее того, что догрузилось
	volume, muted = player:GetAttribute("Volume"), player:GetAttribute("Muted") == true
	refresh()
end
player:GetAttributeChangedSignal("Volume"):Connect(load)
refresh()
load()

local soundEvent = RS:WaitForChild("SoundEvent")
local function save()
	touched = true
	-- профиль ещё грузится: сервер пока не примет, дождёмся его
	while player:GetAttribute("Volume") == nil do task.wait(0.2) end
	soundEvent:FireServer(volume, muted)
end

local dragging = nil
local function drag(x)
	volume = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
	volume = math.round(volume * 20) / 20
	muted, touched = false, true
	refresh()
end
hit.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = input
		drag(input.Position.X)
	end
end)
UIS.InputChanged:Connect(function(input)
	if not dragging then return end
	if input == dragging or dragging.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement then drag(input.Position.X) end
end)
UIS.InputEnded:Connect(function(input)
	if dragging and (input == dragging or input.UserInputType == dragging.UserInputType) then
		dragging = nil
		save()
	end
end)
mute.Activated:Connect(function()
	muted = not muted
	if not muted and volume == 0 then volume = 0.5 end
	refresh()
	save()
end)

---------------------------------------------------------------- место и открытие
local function place()
	local free = GuiService.TopbarInset -- свободная полоса рядом с кнопками Roblox
	local x, y = free.Min.X + 8, math.max(free.Min.Y + (free.Height - 44) / 2, 4)
	open.Position = UDim2.fromOffset(x, y)
	panel.Position = UDim2.fromOffset(x, y + 52)
end
place()
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)

local function toggle()
	panel.Visible = not panel.Visible
	shield.Visible = panel.Visible
end
shield.Activated:Connect(toggle)
-- с оружием в руках курсор прячется каждый кадр, поверх панели он нужен
game:GetService("RunService"):BindToRenderStep("SoundMouse", Enum.RenderPriority.Camera.Value + 20, function()
	if panel.Visible then
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		UIS.MouseIconEnabled = true
	end
end)
open.Activated:Connect(toggle)
UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.K and not Controls.isTouch() and not UIS:GetFocusedTextBox() then toggle() end
end)
