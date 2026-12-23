-- SpectateClient: кнопка «СМОТРЕТЬ БОЙ» в лобби и камера за бойцом, которого выбрал сервер (Spectate).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local Controls = require(RS:WaitForChild("Controls"))
local event = RS:WaitForChild("SpectateEvent")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local BG = Color3.fromRGB(14, 16, 20)
local BLUE = Color3.fromRGB(60, 125, 225)
local RED = Color3.fromRGB(150, 60, 55)

local gui = Instance.new("ScreenGui")
gui.Name = "SpectateUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 8
gui.Parent = player:WaitForChild("PlayerGui")
local phone = Controls.fitPhone(gui, 0.65)

-- кнопки стоят по бокам от кнопки ИГРАТЬ
local function button(side, color)
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(side > 0 and 0 or 1, 1)
	b.Position = phone and UDim2.new(0.5, side * 168, 1, -24) or UDim2.new(0.5, side * 160, 1, -140)
	b.Size = phone and UDim2.fromOffset(180, 64) or UDim2.fromOffset(230, 44)
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBlack
	b.TextSize = phone and 20 or 16
	b.TextWrapped = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Visible = false
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = b
	b.Parent = gui
	return b
end
local toggle, nextOne = button(1, BLUE), button(-1, BG)

local nameLabel = Instance.new("TextLabel")
nameLabel.AnchorPoint = Vector2.new(0.5, 1)
nameLabel.Position = UDim2.new(0.5, 0, 1, phone and -100 or -196)
nameLabel.Size = UDim2.fromOffset(420, 36)
nameLabel.BackgroundTransparency = 1
nameLabel.Font = Enum.Font.GothamBlack
nameLabel.TextSize = 22
nameLabel.TextColor3 = Color3.new(1, 1, 1)
nameLabel.TextStrokeTransparency = 0.3
nameLabel.Visible = false
nameLabel.Parent = gui

local function target()
	local value = player:FindFirstChild("SpectateTarget")
	return value and value.Value
end

local function canWatch()
	local state = workspace:GetAttribute("MatchState")
	return not player:GetAttribute("InMatch") and not player:GetAttribute("ShopOpen") and (state == "drop" or state == "live")
end
local function pressToggle()
	if player:GetAttribute("Spectating") then
		event:FireServer("stop")
	elseif canWatch() then
		event:FireServer("next")
	end
end
local function pressNext()
	if player:GetAttribute("Spectating") then event:FireServer("next") end
end
toggle.Activated:Connect(pressToggle)
nextOne.Activated:Connect(pressNext)
UIS.InputBegan:Connect(function(input)
	if UIS:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.V then pressToggle() end
	if input.KeyCode == Enum.KeyCode.B then pressNext() end
end)

local function key(name)
	return Controls.isTouch() and "" or "[" .. name .. "]  "
end

-- надпись меняем только на новую: если писать её каждый кадр, она затирает перевод
local said = {}
local function say(object, text)
	if said[object] == text then return end
	said[object] = text
	object.Text = text
end

RunService.RenderStepped:Connect(function()
	local char = target()
	local was = player:GetAttribute("Spectating") == true
	local now = char ~= nil and not player:GetAttribute("InMatch")
	if was ~= now then player:SetAttribute("Spectating", now) end
	-- модель далеко, поэтому сначала приходит ссылка, а человечек подгружается чуть позже
	local subject = now and char:FindFirstChildOfClass("Humanoid")
	if subject then
		camera.CameraSubject = subject
	elseif was and not now then
		local mine = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if mine then camera.CameraSubject = mine end
	end
	toggle.Visible = now or canWatch()
	toggle.BackgroundColor3 = now and RED or BLUE
	say(toggle, key("V") .. (now and "ХВАТИТ СМОТРЕТЬ" or "СМОТРЕТЬ БОЙ"))
	nextOne.Visible = now
	say(nextOne, key("B") .. "ДРУГОЙ БОЕЦ")
	nameLabel.Visible = subject and true or false
	if subject then
		local owner = Players:GetPlayerFromCharacter(char)
		say(nameLabel, "СМОТРИШЬ: " .. (owner and owner.DisplayName or subject.DisplayName))
	end
end)
