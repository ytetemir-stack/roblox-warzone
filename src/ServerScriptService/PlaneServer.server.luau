-- PlaneServer: самолёт летит над картой, игроки появляются в нём и прыгают (Пробел).
-- Состояния игрока (атрибут DeployState на персонаже):
--   plane     — сидит в самолёте
--   freefall  — свободное падение
--   parachute — летит на парашюте
--   landed    — на земле
-- Самолёт летит один раз за матч (когда MatchServer ставит MatchState = "drop").
-- В самолёт попадают только игроки с атрибутом DropPending (их ставит MatchServer), остальные — в лобби.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local dropEvent = RS:WaitForChild("DropEvent")
local Catalog = require(RS:WaitForChild("ShopCatalog"))

local HEIGHT = 380                              -- высота полёта
local START = Vector3.new(-700, HEIGHT, -230)   -- откуда летит (над краем карты)
local FINISH = Vector3.new(700, HEIGHT, 230)    -- куда летит
local SPEED = 70                                -- скорость самолёта (пролёт ~21 сек)
local EJECT_BEFORE_END = 250                    -- за столько до конца маршрута всех выкидывает (чтобы приземлились на карте)

local dir = (FINISH - START).Unit
local length = (FINISH - START).Magnitude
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
	local pos = START + dir * progress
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

local function setupCharacter(player, char)
	local hrp = char:WaitForChild("HumanoidRootPart")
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
		return
	end
	local cf = planeCFrame(progress)
	plane:PivotTo(cf)
	local nearEnd = progress > length - EJECT_BEFORE_END -- в конце маршрута всех выкидывает автоматически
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
local function addParachute(char)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp or char:FindFirstChild("Parachute") then return end
	local model = Instance.new("Model")
	model.Name = "Parachute"
	local dome = models and models:FindFirstChild("Canopy")
	local canopy = dome and dome.Body:Clone() or Instance.new("Part")
	canopy.Name = "Canopy"
	canopy.Anchored = false
	if not dome then canopy.Size = Vector3.new(12, 1.2, 9) end
	local owner = Players:GetPlayerFromCharacter(char)
	local look = Catalog.find("chute", owner and owner:GetAttribute("Chute") or "default") or Catalog.Chutes[1]
	canopy.Color = look.color
	canopy.Material = look.material
	canopy.CanCollide = false
	canopy.CanQuery = false
	canopy.Massless = true
	canopy.CFrame = hrp.CFrame * CFrame.new(0, 10, 0)
	canopy.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hrp
	weld.Part1 = canopy
	weld.Parent = canopy
	-- стропы
	for _, x in { -5, 5 } do
		local a0 = Instance.new("Attachment")
		a0.Position = dome and Vector3.new(math.sign(x) * canopy.Size.X * 0.44, -canopy.Size.Y * 0.35, 0) or Vector3.new(x, -0.6, 0)
		a0.Parent = canopy
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(x * 0.15, 1, 0)
		a1.Parent = hrp
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Width0 = 0.1
		beam.Width1 = 0.1
		beam.Color = ColorSequence.new(Color3.fromRGB(40, 40, 40))
		beam.FaceCamera = true
		beam.Parent = canopy
	end
	model.Parent = char
end

dropEvent.OnServerEvent:Connect(function(player, action)
	local char = player.Character
	if not char then return end
	local state = char:GetAttribute("DeployState")

	if action == "jump" and state == "plane" and passengers[player] then
		eject(player)
	elseif action == "open" and state == "freefall" then
		char:SetAttribute("DeployState", "parachute")
		addParachute(char)
	elseif action == "open" and (state == "landed" or state == nil) then
		-- парашют при прыжке со здания/обрыва: проверяем, что игрок действительно высоко над землёй
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 and not char:GetAttribute("Mantling") then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { char }
			local r = workspace:Raycast(hrp.Position, Vector3.new(0, -2000, 0), params)
			local h = r and (hrp.Position.Y - r.Position.Y) or math.huge
			if h >= 9 then
				char:SetAttribute("DeployState", "parachute")
				addParachute(char)
			end
		end
	elseif action == "land" and (state == "freefall" or state == "parachute") then
		char:SetAttribute("DeployState", "landed")
		local chute = char:FindFirstChild("Parachute")
		if chute then chute:Destroy() end
	end
end)
