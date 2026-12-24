-- FarDetail: на телефоне прячет мебель в далёких домах. Издалека в окнах её почти не видно, а рисовать её дорого.
local RS = game:GetService("ReplicatedStorage")
local Controls = require(RS:WaitForChild("Controls"))
if not Controls.isTouch() then return end

local HIDE, SHOW = 170, 150 -- прячем дальше HIDE, показываем ближе SHOW: без мигания на границе
local buildings = workspace:WaitForChild("Map"):WaitForChild("Buildings")
local hidden = {} -- [папка Furniture] = спрятана

local function update(folder, eye)
	local first = folder:FindFirstChildWhichIsA("BasePart", true)
	if not first then return end
	local distance = (first.Position - eye).Magnitude
	local hide = distance > (hidden[folder] and SHOW or HIDE)
	if not hide and not hidden[folder] then return end
	hidden[folder] = hide or nil
	-- спрятанные обходим каждый раз: части дома подгружаются не сразу
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") then part.LocalTransparencyModifier = hide and 1 or 0 end
	end
end

while true do
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, house in buildings:GetChildren() do
		local folder = house:FindFirstChild("Furniture")
		if folder then update(folder, eye) end
	end
	for folder in hidden do
		if not folder.Parent then hidden[folder] = nil end
	end
	task.wait(0.5)
end
