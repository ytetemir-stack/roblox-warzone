-- ArtLights: гирлянды в Map.Art мигают по очереди, пока игрок рядом. На телефоне горят ровно, а дыма из труб меньше.
local RS = game:GetService("ReplicatedStorage")
local Controls = require(RS:WaitForChild("Controls"))
local art = workspace:WaitForChild("Map"):WaitForChild("Art", 30)
if not art then return end

if Controls.isTouch() then
	local function thin(d) if d:IsA("ParticleEmitter") then d.Rate *= 0.4 end end
	for _, d in art:GetDescendants() do thin(d) end
	art.DescendantAdded:Connect(thin)
	return
end

local NEAR = 180
local ON, OFF = Color3.new(1, 1, 1), Color3.fromRGB(95, 95, 95)
local step = 0
while true do
	step += 1
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, place in art:GetChildren() do
		for _, p in place:GetChildren() do
			local first = p.Name == "GarlandA"
			if (first or p.Name == "GarlandB") and (p.Position - eye).Magnitude < NEAR then
				p.Color = (step % 2 == 0) == first and ON or OFF
			end
		end
	end
	task.wait(0.9)
end
