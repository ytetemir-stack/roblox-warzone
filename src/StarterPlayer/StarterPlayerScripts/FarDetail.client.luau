-- FarDetail: на телефоне прячет мебель в далёких домах. Издалека в окнах её почти не видно, а рисовать её дорого.
-- Пока игрок целится, видна вся: иначе он стреляет по врагу за невидимым шкафом, а пуля в шкаф упирается.
local RS = game:GetService("ReplicatedStorage")
local Controls = require(RS:WaitForChild("Controls"))
if not Controls.isTouch() then return end

local HIDE, SHOW = 120, 105 -- прячем дальше HIDE, показываем ближе SHOW: без мигания на границе
local AIM_FOV = 68 -- без прицела 70 (WeaponFX), в прицеле угол обзора меньше
local buildings = workspace:WaitForChild("Map"):WaitForChild("Buildings")
local hidden = {} -- [папка Furniture] = спрятана
local watched = {} -- папки, где уже ждём догружаемые детали

local function update(folder, eye, aiming)
	local first = folder:FindFirstChildWhichIsA("BasePart", true)
	if not first then return end
	local distance = (first.Position - eye).Magnitude
	local hide = not aiming and distance > (hidden[folder] and SHOW or HIDE)
	if hide == (hidden[folder] == true) then return end -- детали трогаем только при смене состояния
	hidden[folder] = hide or nil
	if not watched[folder] then
		watched[folder] = true
		-- части дома подгружаются не сразу: в спрятанном доме новые прячем сразу
		folder.DescendantAdded:Connect(function(part)
			if part:IsA("BasePart") then part.LocalTransparencyModifier = hidden[folder] and 1 or 0 end
		end)
	end
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") then part.LocalTransparencyModifier = hide and 1 or 0 end
	end
end

local camera = workspace.CurrentCamera
local function isAiming() return camera.FieldOfView < AIM_FOV end

while true do
	local eye, aiming = camera.CFrame.Position, isAiming()
	for _, house in buildings:GetChildren() do
		local folder = house:FindFirstChild("Furniture")
		if folder then update(folder, eye, aiming) end
	end
	for folder in watched do
		if not folder:IsDescendantOf(workspace) then hidden[folder], watched[folder] = nil, nil end
	end
	-- прицелился: возвращаем сразу, не дожидаясь очередного обхода
	local started = os.clock()
	repeat task.wait() until os.clock() - started > 0.5 or isAiming() ~= aiming
end
