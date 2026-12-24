-- ArmorServer: броня как в варзоне — 3 пластины по 50, вставка пластины на 4
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Progress = require(script.Parent:WaitForChild("Progress"))
local plateEvent = RS:WaitForChild("PlateEvent")

local PLATE_HP = 50
local MAX_PLATES_ON = 3      -- сколько пластин в броне
local START_PLATES = 2       -- пластин в кармане на старте
local INSERT_TIME = 1.2      -- секунд на вставку

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char)
		char:SetAttribute("MaxArmor", PLATE_HP * MAX_PLATES_ON)
		char:SetAttribute("Armor", PLATE_HP * MAX_PLATES_ON)
		char:SetAttribute("Plates", START_PLATES)
		char:SetAttribute("Grenades", 1) -- гранат на старте
		char:SetAttribute("Walls", workspace:GetAttribute("MatchMode") == "Rush" and 1 or 0) -- снежных стенок
		char:SetAttribute("Inserting", false)
	end)
end)

plateEvent.OnServerEvent:Connect(function(player)
	local char = player.Character
	if not char or char:GetAttribute("Inserting") then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	local plates = char:GetAttribute("Plates") or 0
	local armor = char:GetAttribute("Armor") or 0
	local maxArmor = char:GetAttribute("MaxArmor") or 0
	if plates <= 0 or armor >= maxArmor then return end

	char:SetAttribute("Inserting", true)
	task.wait(INSERT_TIME)
	if char.Parent and hum.Health > 0 then
		armor = char:GetAttribute("Armor") or 0
		local newArmor = math.min(maxArmor, (math.floor(armor / PLATE_HP) + 1) * PLATE_HP)
		char:SetAttribute("Armor", newArmor)
		char:SetAttribute("Plates", (char:GetAttribute("Plates") or 1) - 1)
		if player:GetAttribute("InMatch") then Progress.event(player, "plates", 1) end
	end
	char:SetAttribute("Inserting", false)
end)
