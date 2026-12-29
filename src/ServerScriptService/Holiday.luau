-- Holiday: серверная часть новогоднего ивента (настройки в ReplicatedStorage.HolidayTrack).
-- Снежинки лежат в профиле: holiday = { id, flakes, got }, клиент видит атрибуты Flakes и FlakesGot.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local Track = require(RS:WaitForChild("HolidayTrack"))
local Profiles = require(script.Parent:WaitForChild("Profiles"))

local TREE_PLACE = CFrame.new(-34, 100.4, 2244) -- в лобби, слева от дорожек к кругам

local event = Instance.new("RemoteEvent")
event.Name = "HolidayEvent" -- клиенту: ("flakes", сколько) или ("reward", номер награды)
event.Parent = RS
workspace:SetAttribute("HolidayEnds", Track.ENDS)

local Holiday = {}
Holiday.active = Track.active

local function dataOf(player)
	local d = Profiles.get(player)
	if not d then return nil end
	if type(d.holiday) ~= "table" or d.holiday.id ~= Track.ID then
		d.holiday = { id = Track.ID, flakes = 0, got = 0 }
	end
	local h = d.holiday
	h.flakes = Profiles.whole(h.flakes, 0)
	h.got = Profiles.whole(h.got, nil)
	if not h.got then -- запись испорчена: всё, на что хватало снежинок, считаем выданным
		h.got = 0
		while Track.REWARDS[h.got + 1] and h.flakes >= Track.REWARDS[h.got + 1].need do h.got += 1 end
	end
	return h
end

local function publish(player, h)
	player:SetAttribute("Flakes", h.flakes)
	player:SetAttribute("FlakesGot", h.got)
end

function Holiday.give(player, amount)
	local h = Track.active() and dataOf(player)
	if not h then return end
	h.flakes += amount
	event:FireClient(player, "flakes", amount)
	while Track.REWARDS[h.got + 1] and h.flakes >= Track.REWARDS[h.got + 1].need do
		h.got += 1
		local reward = Track.REWARDS[h.got]
		if reward.credits then
			Profiles.addCredits(player, reward.credits)
		else
			Profiles.own(player, reward.kind .. "_" .. reward.id)
		end
		event:FireClient(player, "reward", h.got)
	end
	publish(player, h)
end

-- подарок с карты. В «Зарубе» снежинки приходят вместе с наградой за бой, иначе можно собирать подарки и сразу выходить
local held = {} -- [player] = снежинки до конца боя
function Holiday.gift(player)
	if workspace:GetAttribute("MatchMode") ~= "Rush" then
		Holiday.give(player, Track.GIFT)
	elseif Track.active() then
		held[player] = (held[player] or 0) + Track.GIFT
		event:FireClient(player, "held", held[player])
	end
end

-- info: kills, botKills, won
function Holiday.matchDone(player, info)
	local kills = (info.kills - info.botKills) * Track.KILL + info.botKills * Track.BOT_KILL
	Holiday.give(player, Track.MATCH + math.min(kills, Track.KILLS_MAX) + (info.won and Track.WIN or 0) + (held[player] or 0))
	held[player] = nil
end

local function start(player)
	player:GetAttributeChangedSignal("InMatch"):Connect(function() held[player] = nil end)
	local h = dataOf(player)
	if h then publish(player, h) end
end
Profiles.Loaded:Connect(start)
for _, p in Players:GetPlayers() do start(p) end
Players.PlayerRemoving:Connect(function(p) held[p] = nil end)

---------------------------------------------------------------- ёлка в лобби
local function label(parent, y, size, color)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position, t.Size = UDim2.fromScale(0, y), UDim2.fromScale(1, 0.5)
	t.Font = Enum.Font.GothamBlack
	t.TextSize = size
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.3
	t.Parent = parent
	return t
end

local function plantTree()
	local models = SS:FindFirstChild("Models")
	local template = models and models:FindFirstChild("HolidayTree")
	if not template then return nil end
	local tree = template:Clone()
	tree:PivotTo(TREE_PLACE)
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromOffset(300, 56)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 14, 0)
	sign.MaxDistance = 140
	sign.LightInfluence = 0
	sign.AlwaysOnTop = true -- иначе надпись прячется в ветках
	label(sign, 0, 24, Color3.fromRGB(150, 220, 255)).Text = "ЗИМНИЙ ИВЕНТ"
	local timer = label(sign, 0.5, 18, Color3.new(1, 1, 1))
	sign.Parent = tree.PrimaryPart
	tree.Parent = workspace:WaitForChild("Lobby")
	return tree, timer
end

task.spawn(function()
	local tree, timer
	if Track.active() then tree, timer = plantTree() end
	while tree and Track.active() do
		timer.Text = Track.leftText()
		task.wait(20)
	end
	if tree then tree:Destroy() end
end)

return Holiday
