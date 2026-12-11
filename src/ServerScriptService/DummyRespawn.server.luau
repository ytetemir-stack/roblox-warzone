-- DummyRespawn: манекены для теста оживают через 3 сек после смерти с полной бронёй
local RESPAWN_TIME = 3

local templates = {}

local function watch(dummy, template)
	local hum = dummy:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	hum.Died:Connect(function()
		task.wait(RESPAWN_TIME)
		local new = template:Clone()
		new:SetAttribute("Armor", new:GetAttribute("MaxArmor") or 150)
		dummy:Destroy()
		new.Parent = workspace
		watch(new, template)
	end)
end

for _, d in workspace:GetChildren() do
	if d:IsA("Model") and d:GetAttribute("IsDummy") then
		local template = d:Clone()
		templates[d] = template
		watch(d, template)
	end
end
