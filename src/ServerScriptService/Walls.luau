-- Walls: снежная стенка. Предмет из лута, ставит перед игроком укрытие, которое ломают пули и гранаты.
-- Клиент (WallClient) просит через WallEvent, сервер сам решает, есть ли место. Сколько стенок в запасе — атрибут Walls персонажа.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local RateLimit = require(script.Parent:WaitForChild("RateLimit"))

local HP = 200
local LIFETIME = 30       -- сколько секунд стоит
local PER_PLAYER = 2      -- третья стенка убирает самую старую
local COOLDOWN = 0.8
local SIZE = Vector3.new(8, 5.4, 1.6)
local TRIES = { { 5.5, 0 }, { 5.5, -2.5 }, { 5.5, 2.5 }, { 4, 0 }, { 4, -3 }, { 4, 3 } } -- расстояние от игрока и сдвиг вбок: если мешает угол дома, стенка встанет рядом
local SINK = 0.8          -- насколько утоплена в землю, чтобы на склоне не было щели
local MAX_STEP = 5        -- насколько выше или ниже ног может быть земля

local event = Instance.new("RemoteEvent")
event.Name = "WallEvent" -- на сервер: куда смотрит игрок; клиенту: "fail", если места нет
event.Parent = RS
local folder = Instance.new("Folder")
folder.Name = "Walls"
folder.Parent = workspace

local Walls = {}
local placed = {} -- игрок -> его стенки, старые впереди
local lastPlace = {}
local mayTry = RateLimit.new(3, 3) -- поиск места дорогой, а неудачная попытка стенку не тратит

local function puff(position, amount)
	local at = Instance.new("Attachment")
	at.WorldPosition = position
	at.Parent = workspace.Terrain
	local snow = Instance.new("ParticleEmitter")
	snow.Color = ColorSequence.new(Color3.new(1, 1, 1))
	snow.Size = NumberSequence.new(0.7, 0)
	snow.Lifetime = NumberRange.new(0.4, 0.8)
	snow.Speed = NumberRange.new(5, 11)
	snow.SpreadAngle = Vector2.new(180, 180)
	snow.Acceleration = Vector3.new(0, -25, 0)
	snow.Rate = amount * 10 -- Emit сразу после создания до клиентов не доходит
	snow.Parent = at
	task.delay(0.1, function() snow.Enabled = false end)
	game:GetService("Debris"):AddItem(at, 1)
end

local function remove(wall)
	if not wall.Parent then return end
	puff(wall.Position, 40)
	wall:Destroy()
end

-- возвращает true, если попали в стенку
function Walls.hit(part, damage, position)
	if part.Parent ~= folder then return false end
	local hp = part:GetAttribute("HP") - damage
	part:SetAttribute("HP", hp)
	if hp <= 0 then
		remove(part)
	else
		part.Color = Color3.fromRGB(120, 140, 170):Lerp(Color3.new(1, 1, 1), hp / HP) -- чем слабее, тем темнее
		if position then puff(position, 6) end
	end
	return true
end

-- взрыв бьёт по стенкам сильнее, чем по людям: граната рядом ломает целую
function Walls.blast(position, radius, damage)
	for _, wall in folder:GetChildren() do
		local p = wall.CFrame:PointToObjectSpace(position)
		local half = wall.Size / 2
		local nearest = Vector3.new(math.clamp(p.X, -half.X, half.X), math.clamp(p.Y, -half.Y, half.Y), math.clamp(p.Z, -half.Z, half.Z))
		local distance = (p - nearest).Magnitude
		if distance < radius then Walls.hit(wall, damage * 1.6 * (1 - distance / radius)) end
	end
end

-- место для стенки или nil, если что-то мешает
local function tryPlace(char, root, look, ahead, aside)
	local forward = Vector3.new(look.X, 0, look.Z)
	if forward.Magnitude < 0.05 then forward = root.CFrame.LookVector * Vector3.new(1, 0, 1) end
	forward = forward.Unit
	local right = forward:Cross(Vector3.yAxis)
	local loot = workspace:FindFirstChild("Loot")
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.FilterDescendantsInstances = { char, loot }

	local spot = root.Position + forward * ahead + right * aside
	for _, side in { -SIZE.X / 2, 0, SIZE.X / 2 } do -- за стену дома или сквозь человека не ставим
		if workspace:Raycast(root.Position, spot + right * side - root.Position, rays) then return nil end
	end
	local ground = workspace:Raycast(spot + Vector3.new(0, 2, 0), Vector3.new(0, -MAX_STEP - 5, 0), rays)
	if not ground or ground.Material == Enum.Material.Water then return nil end
	if math.abs(ground.Position.Y - (root.Position.Y - 3)) > MAX_STEP then return nil end

	local cf = CFrame.lookAt(ground.Position, ground.Position + forward) * CFrame.new(0, SIZE.Y / 2 - SINK, 0)
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { loot }
	for _, part in workspace:GetPartBoundsInBox(cf * CFrame.new(0, SINK, 0), SIZE - Vector3.new(0.4, SINK * 2, 0), overlap) do
		if part.CanCollide or part:FindFirstAncestorOfClass("Model") and part:FindFirstAncestorOfClass("Model"):FindFirstChildOfClass("Humanoid") then return nil end
	end
	return cf
end

local function findPlace(char, root, look)
	for _, try in TRIES do
		local cf = tryPlace(char, root, look, try[1], try[2])
		if cf then return cf end
	end
	return nil
end

event.OnServerEvent:Connect(function(player, look)
	if typeof(look) ~= "Vector3" or look ~= look then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root) or hum.Health <= 0 or not player:GetAttribute("InMatch") or not char:GetAttribute("Fighter") then return end
	local state = char:GetAttribute("DeployState")
	if state ~= nil and state ~= "landed" then return end
	local count = char:GetAttribute("Walls") or 0
	if count <= 0 or lastPlace[player] and os.clock() - lastPlace[player] < COOLDOWN then return end
	if not mayTry(player) then return end
	local model = RS.LootModels:FindFirstChild("SnowWall")
	local cf = model and findPlace(char, root, look)
	if not cf then
		event:FireClient(player, "fail")
		return
	end
	lastPlace[player] = os.clock()
	char:SetAttribute("Walls", count - 1)

	local wall = Instance.new("Part")
	wall.Name = "SnowWall"
	wall.Size = SIZE
	wall.Anchored = true
	wall.Material = Enum.Material.Snow
	wall.Transparency = 1
	wall.CFrame = cf
	wall:SetAttribute("HP", HP)
	-- вид: раскрашенная сетка, вырастает из земли. Столкновения только у простого блока
	local look3d = model:FindFirstChildWhichIsA("MeshPart", true):Clone()
	look3d.Size = Vector3.new(SIZE.Z, SIZE.Y, SIZE.X)
	look3d.Anchored = true
	look3d.CanCollide, look3d.CanQuery, look3d.CanTouch = false, false, false
	local finish = cf * CFrame.Angles(0, math.rad(90), 0)
	look3d.CFrame = finish - Vector3.new(0, SIZE.Y, 0)
	wall:GetPropertyChangedSignal("Color"):Connect(function() look3d.Color = wall.Color end)
	look3d.Parent = wall
	wall.Parent = folder
	TweenService:Create(look3d, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = finish }):Play()
	puff(cf.Position, 25)

	local mine = placed[player] or {}
	placed[player] = mine
	table.insert(mine, wall)
	if #mine > PER_PLAYER then remove(table.remove(mine, 1)) end
	wall.Destroying:Connect(function()
		local i = table.find(mine, wall)
		if i then table.remove(mine, i) end
	end)
	task.delay(LIFETIME, remove, wall)
end)

Players.PlayerRemoving:Connect(function(p)
	placed[p] = nil
	lastPlace[p] = nil
end)
workspace:GetAttributeChangedSignal("MatchState"):Connect(function()
	if workspace:GetAttribute("MatchState") == "lobby" then folder:ClearAllChildren() end
end)

return Walls
