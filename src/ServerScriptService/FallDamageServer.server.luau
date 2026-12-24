-- FallDamageServer: урон от падения. Клиент сообщает скорость удара о землю, сервер снимает хп.
-- Броня от падения не спасает (как в варзоне). С открытым парашютом урона нет.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local fallEvent = RS:WaitForChild("FallEvent")

local SAFE_SPEED = 85   -- до этой скорости удара урона нет (~18 блоков высоты)
local DAMAGE_PER = 1.6  -- урон за каждую единицу скорости сверх SAFE_SPEED
-- примерно: крыша многоэтажки (~26) — 25 урона, 40 блоков — ~65, с 55+ — смерть

-- Клиенту не верим на слово: сервер сам следит за высотой. Если упал высоко, а отчёта нет, урон всё равно будет.
local STEP = 0.1        -- как часто смотрим высоту
local GROUND = 5        -- ближе этого под ногами опора
local GRACE = 0.8       -- сколько ждём отчёт клиента
local LENIENT = 12      -- запас на задержку сети: сервер видит высоту с опозданием

local last = {}         -- [player] = когда считали урон
local counted = {}      -- [player] = за какую скорость
local falls = {}        -- [player] = { char, top, air }

-- урон от падения сейчас возможен
local function canHurt(player, char, hum)
	if not char or not hum or hum.Health <= 0 or not player:GetAttribute("InMatch") then return false end
	local ds = char:GetAttribute("DeployState")
	return ds ~= "plane" and ds ~= "freefall" and ds ~= "parachute" and not char:FindFirstChildOfClass("ForceField")
end

-- already: скорость, за которую урон уже снят
local function hurt(char, hum, speed, already)
	hum.Health = math.max(0, hum.Health - (speed - already) * DAMAGE_PER)
	char:SetAttribute("LastHit", os.clock())
end

fallEvent.OnServerEvent:Connect(function(player, speed)
	if typeof(speed) ~= "number" or speed ~= speed then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not canHurt(player, char, hum) then return end

	local now = os.clock()
	if last[player] and now - last[player] < 0.4 then return end
	speed = math.clamp(speed, 0, 400)
	if speed <= SAFE_SPEED then return end
	last[player], counted[player] = now, speed
	hurt(char, hum, speed, SAFE_SPEED)
end)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function watch(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local fall = falls[player]
	if not root or not canHurt(player, char, hum) or not fall or fall.char ~= char then
		falls[player] = root and { char = char, top = root.Position.Y, air = false } or nil
		return
	end
	local y = root.Position.Y
	params.FilterDescendantsInstances = { char }
	local ground = workspace:Raycast(root.Position, Vector3.new(0, -GROUND, 0), params)
	local state = hum:GetState()
	local held = state == Enum.HumanoidStateType.Climbing or state == Enum.HumanoidStateType.Swimming
	if not ground and not held then
		fall.air = true
		fall.top = math.max(fall.top, y)
		return
	end
	local drop = fall.air and fall.top - y or 0
	fall.top, fall.air = y, false
	if held or ground.Material == Enum.Material.Water then return end
	local speed = math.sqrt(2 * workspace.Gravity * math.max(drop, 0)) - LENIENT
	if speed <= SAFE_SPEED then return end
	local landed = os.clock()
	task.delay(GRACE, function()
		-- клиент отчитался честно: добавлять нечего; занизил скорость: снимаем разницу
		local already = last[player] and last[player] > landed - GRACE and counted[player] or SAFE_SPEED
		if speed <= already then return end
		if player.Character ~= char or not canHurt(player, char, hum) then return end
		last[player], counted[player] = os.clock(), speed
		hurt(char, hum, speed, already)
	end)
end

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < STEP then return end
	elapsed = 0
	for _, player in Players:GetPlayers() do watch(player) end
end)

Players.PlayerRemoving:Connect(function(p)
	last[p] = nil
	counted[p] = nil
	falls[p] = nil
end)
