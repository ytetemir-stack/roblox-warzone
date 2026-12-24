-- Analytics: на каком шаге уходят новички. Смотреть в Creator Hub → Analytics → Funnels → Onboarding.
-- Считаются только те, кто зашёл впервые (ни одного сыгранного матча). В Studio события не отправляются.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local Profiles = require(script.Parent:WaitForChild("Profiles"))

local tracked = {}

local function track(player)
	local d = Profiles.get(player)
	if not d or d.matches > 0 or tracked[player] then return end
	tracked[player] = true

	local done = {}
	local function step(n, name)
		if done[n] then return end
		done[n] = true
		pcall(function() AnalyticsService:LogOnboardingFunnelStepEvent(player, n, name) end)
	end
	step(1, "Joined")
	player:GetAttributeChangedSignal("Queue"):Connect(function()
		if player:GetAttribute("Queue") then step(2, "Queued") end
	end)
	local matches = 0
	player:GetAttributeChangedSignal("InMatch"):Connect(function()
		if player:GetAttribute("InMatch") then
			matches += 1
			if matches == 1 then step(3, "MatchStarted") else step(7, "SecondMatch") end
		elseif matches > 0 then
			step(6, "MatchFinished")
		end
	end)
	player:GetAttributeChangedSignal("Kills"):Connect(function()
		if (player:GetAttribute("Kills") or 0) > 0 and player:GetAttribute("InMatch") then step(5, "FirstKill") end
	end)
	local function onChar(char)
		local function check()
			if char:GetAttribute("DeployState") == "landed" and player:GetAttribute("InMatch") then step(4, "Landed") end
		end
		char:GetAttributeChangedSignal("DeployState"):Connect(check)
		check() -- в «Зарубе» самолёта нет, персонаж сразу на земле
	end
	player.CharacterAdded:Connect(onChar)
	if player.Character then onChar(player.Character) end
end

Profiles.Loaded:Connect(track)
for _, p in Players:GetPlayers() do track(p) end
Players.PlayerRemoving:Connect(function(p) tracked[p] = nil end)
