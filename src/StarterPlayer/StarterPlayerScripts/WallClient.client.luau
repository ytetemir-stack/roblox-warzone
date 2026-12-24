-- WallClient: снежная стенка на клавишу T или кнопку СТЕНКА. Ставит сервер (Walls), здесь только просьба и ответ «нет места».
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local Controls = require(RS:WaitForChild("Controls"))
local wallEvent = RS:WaitForChild("WallEvent")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "WallHint"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local hint = Instance.new("TextLabel")
hint.AnchorPoint = Vector2.new(0.5, 0.5)
hint.Position = UDim2.fromScale(0.5, 0.62)
hint.Size = UDim2.fromOffset(300, 34)
hint.BackgroundColor3 = Color3.fromRGB(14, 16, 20)
hint.BackgroundTransparency = 0.25
hint.Font = Enum.Font.GothamBlack
hint.TextSize = 17
hint.TextColor3 = Color3.fromRGB(255, 110, 95)
hint.Text = "ЗДЕСЬ СТЕНКА НЕ ВСТАНЕТ"
hint.Visible = false
hint.Parent = gui
Instance.new("UICorner").Parent = hint

local function place()
	local char = player.Character
	if player:GetAttribute("InMatch") and char and (char:GetAttribute("Walls") or 0) > 0 then
		wallEvent:FireServer(workspace.CurrentCamera.CFrame.LookVector)
	end
end
UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.T and not UIS:GetFocusedTextBox() then place() end
end)
Controls.on("wall", place)

local token = 0
wallEvent.OnClientEvent:Connect(function()
	token += 1
	local my = token
	hint.Visible = true
	task.wait(1.2)
	if token == my then hint.Visible = false end
end)
