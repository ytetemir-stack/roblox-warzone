-- RankTags: ранг над головами игроков в лобби. В матче меток нет, чтобы никого не выдавать.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Ranks = require(RS:WaitForChild("Ranks"))

local folder = Instance.new("ScreenGui")
folder.Name = "RankTags"
folder.ResetOnSpawn = false
folder.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function watch(player)
	local tag = Instance.new("BillboardGui")
	tag.Name = player.Name
	tag.Size = UDim2.fromOffset(180, 22)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 3.1, 0)
	tag.MaxDistance = 70
	tag.LightInfluence = 0
	tag.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 16
	label.TextStrokeTransparency = 0.3
	label.Parent = tag
	tag.Parent = folder

	local function refresh()
		local points = player:GetAttribute("RankPoints")
		local head = player.Character and player.Character:FindFirstChild("Head")
		tag.Adornee = head
		tag.Enabled = head ~= nil and points ~= nil and not player:GetAttribute("InMatch")
		if not points then return end
		local rank = Ranks.of(points)
		label.Text = rank.name
		label.TextColor3 = rank.color
	end
	local function onCharacter(char)
		char:WaitForChild("Head", 10)
		refresh()
	end
	player.CharacterAdded:Connect(onCharacter)
	for _, a in { "RankPoints", "InMatch" } do player:GetAttributeChangedSignal(a):Connect(refresh) end
	if player.Character then task.spawn(onCharacter, player.Character) end
end

Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do watch(p) end
Players.PlayerRemoving:Connect(function(p)
	local tag = folder:FindFirstChild(p.Name)
	if tag then tag:Destroy() end
end)
