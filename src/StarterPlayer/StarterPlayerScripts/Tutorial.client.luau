-- Tutorial: подсказки новичку в первые два матча. Показывает одну самую важную подсказку и убирает её,
-- как только человек это сделал. В лобби ещё ведёт светящейся дорожкой к кругу: первый матч «Заруба», второй Соло.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Controls = require(RS:WaitForChild("Controls"))

local player = Players.LocalPlayer
local TUTORIAL_MATCHES = 2
while player:GetAttribute("Matches") == nil do task.wait(0.5) end
if player:GetAttribute("Matches") >= TUTORIAL_MATCHES then return end

local gui = Instance.new("ScreenGui")
gui.Name = "Tutorial"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.fromScale(0.5, 0.26)
label.AutomaticSize = Enum.AutomaticSize.X
label.Size = UDim2.fromOffset(0, 38)
label.BackgroundColor3 = Color3.fromRGB(14, 16, 20)
label.BackgroundTransparency = 0.25
label.Font = Enum.Font.GothamBlack
label.TextColor3 = Color3.new(1, 1, 1)
label.TextSize = 19
label.Visible = false
label.Parent = gui
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
pad.Parent = label
local round = Instance.new("UICorner")
round.Parent = label
-- на телефоне в бою верх экрана занят картой, а справа кнопки: подсказка стоит под прицелом левее центра
local phone = Controls.fitPhone(gui, 0.65)
local LOBBY_PLACE = phone and UDim2.new(0.5, 0, 0, 66) or label.Position
local MATCH_PLACE = phone and UDim2.fromScale(0.4, 0.56) or label.Position

---------------------------------------------------------------- дорожка к кругу
local pads = workspace:WaitForChild("Lobby"):WaitForChild("Pads")
local zones = { Solo = pads:WaitForChild("Solo"):WaitForChild("Zone"), Rush = pads:WaitForChild("Rush"):WaitForChild("Zone") }
local COLORS = { Solo = Color3.fromRGB(70, 230, 130), Rush = Color3.fromRGB(255, 120, 60) }
local goal = Instance.new("Attachment")
goal.Parent = zones.Solo
local beam = Instance.new("Beam")
beam.Attachment1 = goal
beam.Width0, beam.Width1 = 1.5, 1.5
beam.Transparency = NumberSequence.new(0.35)
beam.LightEmission = 1
beam.FaceCamera = true
beam.Enabled = false
beam.Parent = zones.Solo

---------------------------------------------------------------- выбор подсказки
local slid, inserted, reminded = false, false, 0

local function weaponCount(char)
	local n = 0
	for _, box in { char, player:FindFirstChild("Backpack") } do
		for _, t in box:GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("IsWeapon") then n += 1 end
		end
	end
	return n
end

local function outside(root, centerName, radiusName)
	local c, r = workspace:GetAttribute(centerName), workspace:GetAttribute(radiusName)
	return c ~= nil and r ~= nil and (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(c.X, 0, c.Z)).Magnitude > r
end

local function currentHint(char, root)
	local touch = Controls.isTouch()
	if outside(root, "ZoneCenter", "ZoneRadius") then return "Ты в газе! Беги к кругу на миникарте" end
	if char:GetAttribute("Inserting") then inserted = true end
	if not inserted and (char:GetAttribute("Armor") or 0) <= 100 and (char:GetAttribute("Plates") or 0) > 0 then
		return touch and "Броня пробита: жми БРОНЯ" or "Броня пробита: жми 4, чтобы вставить пластину"
	end
	if workspace:GetAttribute("MatchMode") ~= "Rush" and weaponCount(char) < 2 then
		return touch and "Найди ствол получше и нажми на подсказку, чтобы взять" or "Найди ствол получше и возьми его на E"
	end
	if char:GetAttribute("Stance") == "slide" then slid = true end
	if not slid and reminded < 40 then
		reminded += 1
		return touch and "Жми БЕГ, а на бегу ПРИСЕД: будет подкат" or "Shift: бег, C на бегу: подкат"
	end
	if workspace:GetAttribute("ZoneState") == "shrink" and outside(root, "ZoneNextCenter", "ZoneNextRadius") then
		return "Зона сужается: беги в следующий круг"
	end
	return nil
end

while (player:GetAttribute("Matches") or 0) < TUTORIAL_MATCHES do
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hint, guide = nil, false
	if root then
		if not player:GetAttribute("InMatch") then
			if not player:GetAttribute("Queue") and not player:GetAttribute("ShopOpen") and workspace:GetAttribute("MatchState") == "lobby" then
				local mode = (player:GetAttribute("Matches") or 0) == 0 and "Rush" or "Solo"
				goal.Parent = zones[mode]
				beam.Color = ColorSequence.new(COLORS[mode])
				guide = true
				if mode == "Rush" then
					hint = Controls.isTouch() and "Нажми ИГРАТЬ или встань в оранжевый круг ЗАРУБА" or "Нажми F или встань в оранжевый круг ЗАРУБА, чтобы начать бой"
				else
					hint = Controls.isTouch() and "Нажми ИГРАТЬ или встань в зелёный круг СОЛО" or "Нажми F или встань в зелёный круг СОЛО, чтобы начать матч"
				end
			end
		elseif char:GetAttribute("DeployState") == "landed" and workspace:GetAttribute("MatchState") ~= "ended" then
			hint = currentHint(char, root)
		end
	end
	beam.Attachment0 = guide and root:FindFirstChild("RootRigAttachment") or nil
	beam.Enabled = beam.Attachment0 ~= nil
	label.Visible = hint ~= nil and not player:GetAttribute("HolidayOpen") and not player:GetAttribute("BannerOpen")
	label.Position = player:GetAttribute("InMatch") and MATCH_PLACE or LOBBY_PLACE
	label.Text = hint or ""
	task.wait(0.2)
end
gui:Destroy()
beam:Destroy()
goal:Destroy()
