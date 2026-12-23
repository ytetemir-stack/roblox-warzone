-- RushClient: экран режима «ЗАРУБА»: таблица лучших, отсчёт до возрождения и выход в лобби (L или кнопка).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local Controls = require(RS:WaitForChild("Controls"))
local matchEvent = RS:WaitForChild("MatchEvent")
local player = Players.LocalPlayer

local GOLD = Color3.fromRGB(255, 200, 80)
local BG = Color3.fromRGB(14, 16, 20)
local ROW_HEIGHT = 24
local topRows = 5 -- сколько лучших показываем

local gui = Instance.new("ScreenGui")
gui.Name = "RushUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local function label(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextSize = 15
	for k, v in props do t[k] = v end
	t.Parent = parent
	return t
end
local function corner(o)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = o
end

---------------------------------------------------------------- таблица лучших
local board = Instance.new("Frame")
board.AnchorPoint = Vector2.new(1, 0)
board.Position = UDim2.new(1, -24, 0, 84)
board.Size = UDim2.fromOffset(230, 0)
board.AutomaticSize = Enum.AutomaticSize.Y
board.BackgroundColor3 = BG
board.BackgroundTransparency = 0.35
board.Parent = gui
corner(board)
local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = board

-- на телефоне справа кнопки, поэтому таблица стоит рядом с миникартой
if Controls.fitPhone(gui, 0.6) then
	board.AnchorPoint = Vector2.zero
	board.Position = UDim2.fromOffset(250, 99)
	board.Size = UDim2.fromOffset(200, 0)
	topRows = 3
end

local function redraw()
	for _, c in board:GetChildren() do
		if c:IsA("Frame") then c:Destroy() end
	end
	local ok, rows = pcall(HttpService.JSONDecode, HttpService, workspace:GetAttribute("RushTop") or "[]")
	if not ok then return end
	for i, e in rows do
		local mine = e.id == player.UserId
		if e.place <= topRows or mine then -- своя строка видна всегда
			local row = Instance.new("Frame")
			row.LayoutOrder = i
			row.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
			row.BackgroundTransparency = 1
			row.Parent = board
			local color = mine and GOLD or Color3.new(1, 1, 1)
			label(row, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -54, 1, 0), Text = e.place .. ". " .. e.name, TextColor3 = color,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
			label(row, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 40, 1, 0), Text = tostring(e.kills),
				TextColor3 = color, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Right })
		end
	end
end
workspace:GetAttributeChangedSignal("RushTop"):Connect(redraw)

---------------------------------------------------------------- выход
local function inRush()
	return player:GetAttribute("InMatch") == true and workspace:GetAttribute("MatchMode") == "Rush"
end
local function leave()
	if inRush() then matchEvent:FireServer("leave") end
end

local exit = Instance.new("TextButton")
exit.AnchorPoint = Vector2.new(0.5, 0)
exit.Position = UDim2.new(0.5, 0, 0, 84)
exit.Size = UDim2.fromOffset(170, 28)
exit.BackgroundColor3 = BG
exit.BackgroundTransparency = 0.35
exit.Font = Enum.Font.GothamBold
exit.TextSize = 14
exit.TextColor3 = Color3.fromRGB(220, 225, 235)
exit.Parent = gui
corner(exit)
exit.Activated:Connect(leave)

UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.L and not UIS:GetFocusedTextBox() then leave() end
end)

---------------------------------------------------------------- отсчёт до возрождения
local countdown = label(gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(500, 44),
	Font = Enum.Font.GothamBlack, TextSize = 32, TextStrokeTransparency = 0.3, Visible = false,
})
local token = 0
matchEvent.OnClientEvent:Connect(function(kind, info)
	if kind ~= "respawn" then return end
	token += 1
	local my = token
	countdown.Visible = true
	for left = info.seconds, 1, -1 do
		countdown.Text = "СНОВА В БОЙ ЧЕРЕЗ " .. left
		task.wait(1)
		if token ~= my then return end
	end
	countdown.Visible = false
end)
player.CharacterAdded:Connect(function()
	token += 1
	countdown.Visible = false
end)

local function refresh()
	gui.Enabled = inRush()
	exit.Text = Controls.isTouch() and "В ЛОББИ" or "[L]  В ЛОББИ"
	if gui.Enabled then redraw() end
end
player:GetAttributeChangedSignal("InMatch"):Connect(refresh)
workspace:GetAttributeChangedSignal("MatchMode"):Connect(refresh)
refresh()
