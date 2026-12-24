-- ArtLights: гирлянды в Map.Art мигают по очереди, пока игрок рядом.
-- На телефоне горят ровно, дыма из труб меньше, а украшения далёких домов не рисуются.
local RS = game:GetService("ReplicatedStorage")
local Controls = require(RS:WaitForChild("Controls"))
local art = workspace:WaitForChild("Map"):WaitForChild("Art", 30)
if not art then return end

if Controls.isTouch() then
	-- мелочь видна только вблизи, рамы и сугробы дальше; угловые доски и столбы не прячем: они дешёвые, без них дом меняется на глазах
	local SMALL, LARGE, SLACK = 90, 150, 12 -- SLACK: показываем чуть ближе, чем прячем, чтобы не мигало на границе
	local KIND = { Corner = 0, Board = 0, LampPost = 0, LampPole = 0, WindowBlue = 2, WindowRed = 2, WindowGreen = 2, Drift1 = 2, Drift2 = 2, Drift3 = 2, Mound = 2, LanternGlow = 2 }
	local function thin(d) if d:IsA("ParticleEmitter") then d.Rate *= 0.4 end end
	for _, d in art:GetDescendants() do thin(d) end
	art.DescendantAdded:Connect(thin)
	local level = {} -- 0 видно всё, 1 спрятана мелочь, 2 спрятаны и рамы с сугробами
	while true do
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, place in art:GetChildren() do
			for _, group in place:GetChildren() do
				local d, was = (group:GetPivot().Position - eye).Magnitude, level[group] or 0
				local now = d > LARGE - (was == 2 and SLACK or 0) and 2 or d > SMALL - (was >= 1 and SLACK or 0) and 1 or 0
				if now > 0 or was > 0 then
					level[group] = now > 0 and now or nil
					-- спрятанные обходим каждый раз: детали подгружаются не сразу
					for _, p in group:GetChildren() do
						local kind = KIND[p.Name] or 1
						if kind > 0 and p:IsA("BasePart") then p.LocalTransparencyModifier = now >= kind and 1 or 0 end
					end
				end
			end
		end
		for group in level do
			if not group.Parent then level[group] = nil end
		end
		task.wait(0.5)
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
