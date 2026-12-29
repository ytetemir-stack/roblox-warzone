-- Spectate: наблюдение за боем из лобби. Клиент просит начать, сменить бойца или закончить, а сервер
--   выбирает живого бойца, подгружает игроку карту вокруг него и кладёт его модель в SpectateTarget.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Bots = require(script.Parent:WaitForChild("Bots"))
local RateLimit = require(script.Parent:WaitForChild("RateLimit"))

local event = Instance.new("RemoteEvent")
event.Name = "SpectateEvent"
event.Parent = RS

local watching = {} -- игрок -> модель бойца, за которым он смотрит

local function targetOf(player)
	local value = player:FindFirstChild("SpectateTarget")
	if not value then
		value = Instance.new("ObjectValue")
		value.Name = "SpectateTarget"
		value.Parent = player
	end
	return value
end

local function isAlive(char)
	local hum = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") ~= nil
end

-- живые люди идут первыми: за ними смотреть интереснее, чем за ботами
local function fighters()
	local list = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("InMatch") and isAlive(p.Character) then table.insert(list, p.Character) end
	end
	for _, char in Bots.characters() do
		if isAlive(char) then table.insert(list, char) end
	end
	return list
end

local function freeze(player, on)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then root.Anchored = on end
end

local function stop(player)
	if not watching[player] then return end
	watching[player] = nil
	targetOf(player).Value = nil
	player.ReplicationFocus = nil
	freeze(player, false)
end

local function watch(player, step)
	local state = workspace:GetAttribute("MatchState")
	local list = fighters()
	if player:GetAttribute("InMatch") or (state ~= "drop" and state ~= "live") or #list == 0 then
		stop(player)
		return
	end
	local i = table.find(list, watching[player]) or 0
	local char = list[(i - 1 + step) % #list + 1]
	watching[player] = char
	targetOf(player).Value = char
	player.ReplicationFocus = char.HumanoidRootPart
	freeze(player, true) -- пока человек смотрит бой, его персонаж не бродит по лобби
end

local maySwitch = RateLimit.new(4, 6)
event.OnServerEvent:Connect(function(player, action)
	if action == "next" then
		if not maySwitch(player) then return end
		watch(player, 1)
	elseif action == "stop" then
		stop(player)
	end
end)
Players.PlayerRemoving:Connect(function(player) watching[player] = nil end)

while true do
	task.wait(0.5)
	for player, char in table.clone(watching) do
		if player:GetAttribute("InMatch") or workspace:GetAttribute("MatchState") == "ended" then
			stop(player)
		elseif not isAlive(char) then
			watch(player, 1) -- бойца убили: показываем следующего
		end
	end
end
