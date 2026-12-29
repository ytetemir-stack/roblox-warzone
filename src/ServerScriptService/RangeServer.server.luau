-- RangeServer: тир в лобби. На стойке можно взять любой ствол (E), в зоне тира патроны бесконечные.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local RateLimit = require(script.Parent:WaitForChild("RateLimit"))
local Zones = require(RS:WaitForChild("LobbyZones"))
local rangeEvent = RS:WaitForChild("RangeEvent")
local ammoEvent = RS:WaitForChild("AmmoEvent")
local weapons = SS:WaitForChild("Weapons")
local rack = workspace:WaitForChild("Lobby"):WaitForChild("Range"):WaitForChild("Rack")

local function weaponTools(player)
	local list = {}
	for _, container in { player.Character, player:FindFirstChild("Backpack") } do
		if container then
			for _, t in container:GetChildren() do
				if t:IsA("Tool") and t:GetAttribute("IsWeapon") then table.insert(list, t) end
			end
		end
	end
	return list
end

local function refill(player)
	for _, t in weaponTools(player) do
		ammoEvent:FireClient(player, t, 9999)
	end
end

local function nearStand(player, id)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	for _, s in rack:GetChildren() do
		if s.Name == "Stand" and s:GetAttribute("GunId") == id then
			return (s.Position - hrp.Position).Magnitude < 10
		end
	end
	return false
end

local mayTake = RateLimit.new(3, 4)

rangeEvent.OnServerEvent:Connect(function(player, action, id)
	if action ~= "take" or typeof(id) ~= "string" then return end
	if player:GetAttribute("InMatch") then return end
	local template = weapons:FindFirstChild(id)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChild("Backpack")
	if not (template and hum and backpack) or hum.Health <= 0 then return end
	if not nearStand(player, id) or not mayTake(player) then return end

	-- такой ствол уже есть — просто берём его в руки и добиваем патроны
	for _, t in weaponTools(player) do
		if t.Name == id then
			hum:EquipTool(t)
			ammoEvent:FireClient(player, t, 9999)
			return
		end
	end

	-- второй слот — под ствол из тира (пистолет остаётся в первом)
	hum:UnequipTools()
	for _, t in weaponTools(player) do
		if t.Name ~= "Pistol" then t:Destroy() end
	end
	local tool = template:Clone()
	tool:SetAttribute("Slot", id == "Pistol" and 1 or 2)
	tool:SetAttribute("RangeGun", true)
	tool.Parent = backpack
	hum:EquipTool(tool)
	task.delay(0.6, function()
		if tool.Parent then ammoEvent:FireClient(player, tool, 9999) end
	end)
end)

-- в лобби все ходят без оружия: вышел из тира — ствол убирается, зашёл — достаётся.
-- Пока стоишь в тире, запас патронов постоянно добивается.
local wasInRange = {}
Players.PlayerRemoving:Connect(function(p) wasInRange[p] = nil end)

local function preferredGun(player)
	local best
	for _, t in weaponTools(player) do
		if t:GetAttribute("RangeGun") then return t end
		best = best or t
	end
	return best
end

local refillTimer = 0
while true do
	task.wait(0.25)
	refillTimer -= 0.25
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not p:GetAttribute("InMatch") then
			local inRange = Zones.playerInRange(p)
			if not inRange then
				if char:FindFirstChildOfClass("Tool") then hum:UnequipTools() end
			elseif not wasInRange[p] and not char:FindFirstChildOfClass("Tool") then
				local gun = preferredGun(p)
				if gun then hum:EquipTool(gun) end
			end
			if inRange and refillTimer <= 0 then refill(p) end
			wasInRange[p] = inRange
		else
			wasInRange[p] = nil
		end
	end
	if refillTimer <= 0 then refillTimer = 2 end
end
