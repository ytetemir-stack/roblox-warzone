-- KillFeed: лента убийств справа и надпись за серию («ДВОЙНОЕ УБИЙСТВО» и дальше).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local killFeed = RS:WaitForChild("KillFeed")

local SHOW = 5           -- сколько секунд висит строка
local MAX_ROWS = 4
local STREAK_TIME = 6    -- убийства с паузой не больше этой идут в одну серию
local STREAKS = { [2] = "ДВОЙНОЕ УБИЙСТВО", [3] = "ТРОЙНОЕ УБИЙСТВО", [4] = "ЧЕТВЕРНОЕ УБИЙСТВО" }
local GOLD = Color3.fromRGB(255, 200, 80)

local gui = Instance.new("ScreenGui")
gui.Name = "KillFeed"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local feed = Instance.new("Frame")
feed.AnchorPoint = Vector2.new(1, 0)
feed.Position = UDim2.new(1, -24, 0, 240)
feed.Size = UDim2.fromOffset(340, 120)
feed.BackgroundTransparency = 1
feed.Parent = gui
local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
layout.Padding = UDim.new(0, 4)
layout.Parent = feed

-- на телефоне справа кнопки, поэтому лента стоит рядом с миникартой
if require(RS:WaitForChild("Controls")).fitPhone(gui, 0.65) then
	feed.AnchorPoint = Vector2.zero
	feed.Position = UDim2.fromOffset(230, 210)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
end

local streakLabel = Instance.new("TextLabel")
streakLabel.AnchorPoint = Vector2.new(0.5, 0.5)
streakLabel.Position = UDim2.fromScale(0.5, 0.3)
streakLabel.Size = UDim2.fromOffset(600, 44)
streakLabel.BackgroundTransparency = 1
streakLabel.Font = Enum.Font.GothamBlack
streakLabel.TextSize = 34
streakLabel.TextColor3 = GOLD
streakLabel.TextStrokeTransparency = 0.3
streakLabel.Visible = false
streakLabel.Parent = gui

-- ник игрока идёт в надпись с разметкой, поэтому спецсимволы экранируем
local function escape(s)
	return (string.gsub(s, "[<>&]", { ["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;" }))
end

local rows, order = {}, 0
local function addRow(info)
	order += 1
	local mine = info.killerId == player.UserId or info.victimId == player.UserId
	local row = Instance.new("TextLabel")
	row.LayoutOrder = order
	row.AutomaticSize = Enum.AutomaticSize.X
	row.Size = UDim2.fromOffset(0, 24)
	row.BackgroundColor3 = mine and Color3.fromRGB(90, 66, 20) or Color3.fromRGB(14, 16, 20)
	row.BackgroundTransparency = 0.4
	row.Font = Enum.Font.GothamBold
	row.TextSize = 14
	row.TextColor3 = Color3.new(1, 1, 1)
	row.RichText = true
	row.Text = string.format('%s  <font color="#ff6e5a">►</font>  %s', escape(info.killer), escape(info.victim))
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = row
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = row
	row.Parent = feed
	table.insert(rows, row)
	if #rows > MAX_ROWS then table.remove(rows, 1):Destroy() end
	task.delay(SHOW, function()
		local i = table.find(rows, row)
		if not i then return end
		table.remove(rows, i)
		row:Destroy()
	end)
end

local streak, lastKill, token = 0, 0, 0
local function countStreak()
	local now = os.clock()
	streak = now - lastKill <= STREAK_TIME and streak + 1 or 1
	lastKill = now
	if streak < 2 then return end
	token += 1
	local my = token
	streakLabel.Text = STREAKS[streak] or "МЯСОРУБКА"
	streakLabel.TextSize = 50
	streakLabel.Visible = true
	TweenService:Create(streakLabel, TweenInfo.new(0.25, Enum.EasingStyle.Back), { TextSize = 34 }):Play()
	task.delay(1.8, function()
		if token == my then streakLabel.Visible = false end
	end)
end

killFeed.OnClientEvent:Connect(function(info)
	if not player:GetAttribute("InMatch") then return end -- в лобби чужой бой не показываем
	addRow(info)
	if info.killerId == player.UserId then countStreak() end
end)
