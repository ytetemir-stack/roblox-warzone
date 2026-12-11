-- LootClient: подбор лута на E. Берёт тот предмет, над которым сейчас висит подсказка «Подобрать».
local UIS = game:GetService("UserInputService")
local PPS = game:GetService("ProximityPromptService")
local RS = game:GetService("ReplicatedStorage")

local pickupEvent = RS:WaitForChild("PickupEvent")
local current = nil

PPS.PromptShown:Connect(function(prompt)
	local m = prompt.Parent and prompt.Parent.Parent
	if m and m.Name == "LootItem" then current = prompt end
end)
PPS.PromptHidden:Connect(function(prompt)
	if current == prompt then current = nil end
end)

UIS.InputBegan:Connect(function(input)
	if UIS:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.E and current and current.Parent then
		pickupEvent:FireServer(current.Parent.Parent)
	end
end)
