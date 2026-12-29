-- PlaneServer: самолёт летит над картой, игроки появляются в нём и прыгают (Пробел).
-- Состояния игрока (атрибут DeployState на персонаже):
--   plane     — сидит в самолёте
--   freefall  — свободное падение
--   parachute — летит на парашюте; его можно оторвать (снова freefall) и раскрыть ещё раз
--   landed    — на земле
-- Самолёт летит один раз за матч (когда MatchServer ставит MatchState = "drop").
-- В самолёт попадают только игроки с атрибутом DropPending (их ставит MatchServer), остальные — в лобби.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local dropEvent = RS:WaitForChild("DropEvent")
local Parachute = require(script.Parent:WaitForChild("Parachute"))
local RateLimit = require(script.Parent:WaitForChild("RateLimit"))

local HEIGHT = 380                              -- высота полёта
local ROUTE = 1470                              -- длина маршрута, середина — рядом с центром карты
local ROUTE_SPREAD = 200                        -- насколько далеко от центра карты может пройти маршрут
local SPEED = 70                                -- скорость самолёта (пролёт ~21 сек)
local CUT_LOW = 45                              -- если оторвать парашют ниже, это обычное падение с уроном
local EJECT_BEFORE_END = 250                    -- за столько до конца маршрута всех выкидывает (чтобы приземлились на карте)

-- каждый матч самолёт летит с новой стороны
local rng = Random.new()
local start, dir
local length = ROUTE
local function newRoute()
	local a = rng:NextNumber(0, 2 * math.pi)
	dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local side = Vector3.new(-dir.Z, 0, dir.X) * rng:NextNumber(-ROUTE_SPREAD, ROUTE_SPREAD)
	start = Vector3.new(0, HEIGHT, 0) + side - dir * ROUTE / 2
	workspace:SetAttribute("PlaneStart", start) -- карта игрока рисует по ним линию маршрута
	workspace:SetAttribute("PlaneFinish", start + dir * ROUTE)
end
newRoute()
local t0 = os.clock()
local flying = false
local PARK = CFrame.new(0, 5000, 0) -- когда матча нет, самолёт спрятан высоко в небе

workspace:GetAttributeChangedSignal("MatchState"):Connect(function()
	if workspace:GetAttribute("MatchState") == "drop" then
		t0 = os.clock()
		flying = true
	end
end)

---------------------------------------------------------------- модель самолёта
local plane = Instance.new("Model")
plane.Name = "Plane"
local function part(name, size, offset, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Material = Enum.Material.Metal
	p.Color = color or Color3.fromRGB(120, 125, 130)
	p.CFrame = CFrame.new(offset)
	p.Parent = plane
	return p
end
local body = part("Body", Vector3.new(9, 9, 44), Vector3.new(0, 0, 0))
local models = game:GetService("ServerStorage"):FindFirstChild("Models") -- красивые модели из GunBuilder
if models and models:FindFirstChild("Plane") then
	body.Transparency = 1
	local look = models.Plane:Clone()
	look.Name = "Look"
	look:PivotTo(CFrame.identity)
	look.Parent = plane
else
	part("Wings", Vector3.new(70, 1.5, 11), Vector3.new(0, -1, 2))
	part("TailWing", Vector3.new(22, 1, 6), Vector3.new(0, 2, 20))
	part("TailFin", Vector3.new(1, 10, 7), Vector3.new(0, 8, 20))
	part("Nose", Vector3.new(7, 7, 4), Vector3.new(0, 0, -24), Color3.fromRGB(60, 65, 70))
	for _, x in { -18, 18 } do
		part("Engine", Vector3.new(4, 4, 8), Vector3.new(x, -3, 0), Color3.fromRGB(50, 50, 55))
	end
end
plane.PrimaryPart = body
plane.Parent = workspace

---------------------------------------------------------------- пассажиры
local passengers = {}

local function planeCFrame(progress)
	local pos = start + dir * progress
	return CFrame.lookAt(pos, pos + dir)
end

local function eject(player)
	passengers[player] = nil
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	hrp.CFrame = body.CFrame * CFrame.new(0, -9, 0)
	hrp.Anchored = false
	pcall(function() hrp:SetNetworkOwner(player) end)
	hrp.AssemblyLinearVelocity = dir * SPEED * 0.4
	char:SetAttribute("DeployState", "freefall")
	player:SetAttribute("DropPending", false)
end

-- «второй шанс»: MatchServer назвал точку в небе, оттуда игрок прыгает заново
local function redeploy(player, hrp, char, point)
	player:SetAttribute("Redeploy", nil)
	hrp.Anchored = true
	hrp.CFrame = CFrame.new(point)
	task.wait(0.4) -- клиент успевает подгрузить место, над которым появился
	if not hrp.Parent then return end
	hrp.CFrame = CFrame.new(point)
	hrp.Anchored = false
	pcall(function() hrp:SetNetworkOwner(player) end)
	char:SetAttribute("DeployState", "freefall")
end

local function setupCharacter(player, char)
	local hrp = char:WaitForChild("HumanoidRootPart")
	local point = player:GetAttribute("Redeploy")
	if point then
		task.wait() -- даём персонажу появиться
		redeploy(player, hrp, char, point)
		return
	end
	if not (player:GetAttribute("DropPending") and flying) then
		player:SetAttribute("DropPending", false)
		char:SetAttribute("DeployState", "landed")
		return
	end
	task.wait() -- даём персонажу появиться
	hrp.Anchored = true
	char:SetAttribute("DeployState", "plane")
	passengers[player] = true
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char)
		setupCharacter(player, char)
	end)
end)
for _, player in Players:GetPlayers() do
	if player.Character then task.spawn(setupCharacter, player, player.Character) end
	player.CharacterAdded:Connect(function(char) setupCharacter(player, char) end)
end
Players.PlayerRemoving:Connect(function(p) passengers[p] = nil end)

RunService.Heartbeat:Connect(function()
	if not flying then
		if plane:GetPivot() ~= PARK then plane:PivotTo(PARK) end
		return
	end
	local progress = (os.clock() - t0) * SPEED
	if progress >= length then
		flying = false
		for player in passengers do eject(player) end
		newRoute() -- сразу на следующий матч
		return
	end
	local cf = planeCFrame(progress)
	plane:PivotTo(cf)
	local nearEnd = progress > length - EJECT_BEFORE_END
	plane:SetAttribute("LastCall", nearEnd) -- боты тоже больше не ждут
	-- в конце маршрута всех выкидывает автоматически
	for player in passengers do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then
			passengers[player] = nil
		elseif nearEnd then
			eject(player)
		else
			hrp.CFrame = cf
		end
	end
end)

---------------------------------------------------------------- прыжок / парашют / приземление
local function openChute(player, char)
	char:SetAttribute("DeployState", "parachute")
	Parachute.attach(char, player:GetAttribute("Chute"))
end

local function heightOf(char, hrp)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local r = workspace:Raycast(hrp.Position, Vector3.new(0, -2000, 0), params)
	return r and (hrp.Position.Y - r.Position.Y) or math.huge
end

-- Каждое раскрытие собирает купол, каждый отрыв оставляет его в воздухе. Ограничены только эти два действия:
-- автораскрытие и приземление клиент шлёт один раз, терять их нельзя
local mayCut, mayReopen = RateLimit.new(1, 3), RateLimit.new(1, 3)

dropEvent.OnServerEvent:Connect(function(player, action)
	local char = player.Character
	if not char then return end
	local state = char:GetAttribute("DeployState")

	if action == "jump" and state == "plane" and passengers[player] then
		eject(player)
	elseif action == "open" and state == "freefall" then
		openChute(player, char)
	elseif action == "cut" and state == "parachute" then
		if not mayCut(player) then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		Parachute.detach(char, true)
		char:SetAttribute("DeployState", heightOf(char, hrp) > CUT_LOW and "freefall" or "landed")
	elseif action == "open" and (state == "landed" or state == nil) then
		-- парашют при прыжке со здания/обрыва: проверяем, что игрок действительно высоко над землёй
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 and not char:GetAttribute("Mantling") then
			if mayReopen(player) and heightOf(char, hrp) >= 9 then openChute(player, char) end
		end
	elseif action == "land" and (state == "freefall" or state == "parachute") then
		char:SetAttribute("DeployState", "landed")
		Parachute.detach(char)
	end
end)
