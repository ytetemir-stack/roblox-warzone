-- Translate: если Роблокс у игрока не на русском, переводит на английский все надписи игры (словарь в Lang).
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RUSSIAN = { ru = true, be = true, uk = true, kk = true } -- этим игрокам русский понятнее
local locale = string.lower(string.sub(LocalizationService.RobloxLocaleId, 1, 2))
-- проверить английский в Studio: Workspace, атрибут TestEnglish = true
local forced = RunService:IsStudio() and workspace:GetAttribute("TestEnglish") == true
if RUSSIAN[locale] and not forced then return end

local Lang = require(RS:WaitForChild("Lang"))

local function follow(object, property)
	local function translate()
		local english = Lang.english(object[property])
		if english then object[property] = english end
	end
	object:GetPropertyChangedSignal(property):Connect(translate)
	translate()
end

local function check(object)
	if object:IsA("TextLabel") or object:IsA("TextButton") then
		follow(object, "Text")
	elseif object:IsA("ProximityPrompt") then
		follow(object, "ActionText")
		follow(object, "ObjectText")
	elseif object:IsA("Humanoid") and string.find(object.DisplayName, "^БОТ ") then -- ники живых игроков не трогаем
		follow(object, "DisplayName")
	end
end

for _, place in { workspace, Players.LocalPlayer:WaitForChild("PlayerGui") } do
	place.DescendantAdded:Connect(check)
	for _, object in place:GetDescendants() do check(object) end
end
