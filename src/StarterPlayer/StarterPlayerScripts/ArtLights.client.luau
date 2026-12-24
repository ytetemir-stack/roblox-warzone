-- ArtLights: гирлянды в Map.Art мигают по очереди, пока игрок рядом.
-- На телефоне горят ровно, дыма из труб меньше, а украшения далёких домов не рисуются.
local RS = game:GetService("ReplicatedStorage")
local Controls = require(RS:WaitForChild("Controls"))
local art = workspace:WaitForChild("Map"):WaitForChild("Art", 30)
if not art then return end

if Controls.isTouch() then
	local HIDE, SHOW = 220, 200 -- прячем дальше HIDE, показываем ближе SHOW: без мигания на границе
	local function thin(d) if d:IsA("ParticleEmitter") then d.Rate *= 0.4 end end
	for _, d in art:GetDescendants() do thin(d) end
	art.DescendantAdded:Connect(thin)
	local hidden = {}
	while true do
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, place in art:GetChildren() do
			for _, group in place:GetChildren() do
				local hide = (group:GetPivot().Position - eye).Magnitude > (hidden[group] and SHOW or HIDE)
				if hide or hidden[group] then
					hidden[group] = hide or nil
					-- спрятанные обходим каждый раз: детали подгружаются не сразу
					for _, p in group:GetChildren() do
						if p:IsA("BasePart") then p.LocalTransparencyModifier = hide and 1 or 0 end
					end
				end
			end
		end
		for group in hidden do
			if not group.Parent then hidden[group] = nil end
		end
		task.wait(0.7)
	end
end

local NEAR = 180
local ON, OFF = Color3.new(1, 1, 1), Color3.fromRGB(95, 95, 95)
local step = 0
while true do
	step += 1
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, place in art:GetChildren() do
		for _, group in place:GetChildren() do
			if (group:GetPivot().Position - eye).Magnitude < NEAR then
				for _, p in group:GetChildren() do
					local first = p.Name == "GarlandA"
					if first or p.Name == "GarlandB" then p.Color = (step % 2 == 0) == first and ON or OFF end
				end
			end
		end
	end
	task.wait(0.9)
end
