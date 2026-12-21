-- Mantle: перелезание как в варзоне (Пробел у препятствия).
--   "up"      — залезть наверх (коробки, машины, контейнеры, сено)
--   "over"    — перемахнуть через тонкое (забор, бетонный блок)
--   "through" — пролезть в окно
-- Можно прыгнуть и держать Пробел — зацепишься за край в прыжке.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local char = script.Parent
local hum = char:WaitForChild("Humanoid")
local hrp = char:WaitForChild("HumanoidRootPart")
local camera = workspace.CurrentCamera

local MIN_HEIGHT = 1.6     -- ниже — просто перешагнёшь или перепрыгнешь
local MAX_HEIGHT = 9.5     -- выше не залезть (над ногами)
local REACH = 3.5          -- как близко надо подойти
local STAND_ROOM = 5.5     -- сколько места сверху нужно, чтобы встать
local MIN_GAP = 2.5        -- минимальный проём, чтобы пролезть (окно)

local mantling = false
local lastTry = 0

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function updateFilter()
	local ignore = { char }
	for _, n in { "Loot", "ZoneWall", "Plane" } do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(ignore, f) end
	end
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and m ~= char and m:FindFirstChildOfClass("Humanoid") then
			table.insert(ignore, m) -- другие игроки и манекены
		end
	end
	params.FilterDescendantsInstances = ignore
end

local function rootOffset()
	return hum.HipHeight + hrp.Size.Y / 2
end

local function canMantle()
	if mantling or hum.Health <= 0 then return false end
	local state = char:GetAttribute("DeployState")
	if state == "plane" or state == "freefall" or state == "parachute" then return false end
	if char:GetAttribute("Stance") == "prone" then return false end
	return true
end

local function findLedge()
	local look = camera.CFrame.LookVector
	local fwd = Vector3.new(look.X, 0, look.Z)
	if fwd.Magnitude < 0.1 then return nil end
	fwd = fwd.Unit
	updateFilter()
	local feet = hrp.Position.Y - rootOffset()

	-- 1) есть ли стенка прямо перед нами
	local hit
	for _, h in { 0.8, 2, 3.2, 4.4 } do
		local origin = Vector3.new(hrp.Position.X, feet + h, hrp.Position.Z)
		local r = workspace:Raycast(origin, fwd * REACH, params)
		if r and math.abs(r.Normal.Y) < 0.5 then
			hit = r
			break
		end
	end
	if not hit then return nil end

	-- 2) где у неё верх: луч сверху вниз чуть за передней гранью
	local probe = hit.Position + fwd * 0.6
	local top = workspace:Raycast(Vector3.new(probe.X, feet + MAX_HEIGHT + 0.5, probe.Z), Vector3.new(0, -(MAX_HEIGHT + 0.2), 0), params)
	if not top or top.Normal.Y < 0.7 then return nil end
	local height = top.Position.Y - feet
	if height < MIN_HEIGHT or height > MAX_HEIGHT then return nil end

	-- 3) сколько места над верхом
	local up = workspace:Raycast(top.Position + Vector3.new(0, 0.1, 0), Vector3.new(0, 8, 0), params)
	local room = up and (up.Position.Y - top.Position.Y) or 99
	if room < MIN_GAP then return nil end

	if room >= STAND_ROOM then
		-- есть ли куда встать сверху
		local landProbe = top.Position + fwd * 1.5
		local land = workspace:Raycast(Vector3.new(landProbe.X, top.Position.Y + 1, landProbe.Z), Vector3.new(0, -2.5, 0), params)
		if land and land.Normal.Y > 0.7 then
			return { kind = "up", top = Vector3.new(landProbe.X, land.Position.Y, landProbe.Z), edgeY = top.Position.Y, fwd = fwd }
		end
		return { kind = "over", top = top.Position, edgeY = top.Position.Y, fwd = fwd }
	end
	return { kind = "through", top = top.Position, edgeY = top.Position.Y, fwd = fwd }
end

local function moveTo(goal, duration)
	local start = hrp.CFrame
	local t = 0
	while t < duration do
		t += RunService.Heartbeat:Wait()
		local k = math.clamp(t / duration, 0, 1)
		k = 1 - (1 - k) * (1 - k) -- плавное замедление
		hrp.CFrame = start:Lerp(goal, k)
	end
	hrp.CFrame = goal
end

local function mantle(ledge)
	mantling = true
	char:SetAttribute("Mantling", true)
	local ro = rootOffset()
	local facing = CFrame.lookAt(Vector3.zero, ledge.fwd)
	local pos = hrp.Position
	local height = ledge.edgeY - (pos.Y - ro)

	hrp.Anchored = true
	hrp.AssemblyLinearVelocity = Vector3.zero

	-- подъём до края (в окно — пригнувшись)
	local liftY = ledge.edgeY + ((ledge.kind == "through") and ro * 0.45 or ro + 0.2)
	local riseTime = math.clamp(height / 18, 0.12, 0.4)
	moveTo(CFrame.new(pos.X, liftY, pos.Z) * facing, riseTime)

	-- вперёд: наверх / через препятствие / в окно
	local goal
	if ledge.kind == "up" then
		goal = ledge.top + Vector3.new(0, ro + 0.1, 0)
	else
		local p = ledge.top + ledge.fwd * 2.8
		goal = Vector3.new(p.X, liftY, p.Z)
	end
	moveTo(CFrame.new(goal) * facing, 0.2)

	hrp.Anchored = false
	hrp.AssemblyLinearVelocity = ledge.fwd * 4
	char:SetAttribute("Mantling", false)
	task.wait(0.15)
	mantling = false
end

local function tryMantle()
	if not canMantle() or os.clock() - lastTry < 0.2 then return false end
	lastTry = os.clock()
	local ledge = findLedge()
	if ledge then
		task.spawn(mantle, ledge)
		return true
	end
	return false
end

local Controls = require(game:GetService("ReplicatedStorage"):WaitForChild("Controls"))

-- Пробел у препятствия
UIS.InputBegan:Connect(function(input)
	if UIS:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.Space then
		tryMantle()
	end
end)

-- на телефоне — кнопка прыжка у препятствия
UIS.JumpRequest:Connect(function()
	if Controls.isTouch() then tryMantle() end
end)

-- держишь Пробел в прыжке — цепляемся за край
RunService.Heartbeat:Connect(function()
	if not mantling and hum.FloorMaterial == Enum.Material.Air and UIS:IsKeyDown(Enum.KeyCode.Space) then
		tryMantle()
	end
end)
