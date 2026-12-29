-- GunServer: проверка попадания и урон (на сервере, читерам не подделать).
-- Настройки — атрибуты оружия: Damage, HeadshotMult, RPM, Range.
-- Дробовик: Pellets — сколько дробин в выстреле (Damage считается за каждую), PelletSpread — разлёт в градусах.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local RS = game:GetService("ReplicatedStorage")
local Damage = require(game:GetService("ServerScriptService"):WaitForChild("Damage"))
local Ammo = require(game:GetService("ServerScriptService"):WaitForChild("Ammo"))
local Walls = require(game:GetService("ServerScriptService"):WaitForChild("Walls"))
local Zones = require(game:GetService("ReplicatedStorage"):WaitForChild("LobbyZones"))
local hitEvent = RS:WaitForChild("HitEvent")
local shotFX = RS:WaitForChild("ShotFX")

local tool = script.Parent
local fire = tool:WaitForChild("Fire")
local handle = tool:WaitForChild("Handle")

local function cfg(name, default)
	local v = tool:GetAttribute(name)
	if v == nil then return default end
	return v
end

local function muzzlePos()
	local wm = tool:FindFirstChild("WorldModel")
	local root = wm and wm:FindFirstChild("Root")
	local m = root and root:FindFirstChild("Muzzle")
	return m and m.WorldPosition or handle.Position
end

local SLACK = 0.25 -- из-за плохой связи выстрелы приходят пачкой: настолько секунд вперёд темпа пускаем

local lastShot = {}
local nextShot = {} -- когда по темпу стрельбы положен следующий выстрел
local LATE = 0.8 -- на столько секунд мог опоздать последний выстрел магазина, но не больше половины перезарядки
local firstShot = {} -- когда начат магазин
local fired = {} -- сколько пуль ушло с последней перезарядки
local rng = Random.new()

local function drawTracer(from, to)
	local dist = (to - from).Magnitude
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 210, 120)
	p.Transparency = 0.3
	p.Size = Vector3.new(0.05, 0.05, dist)
	p.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -dist / 2)
	p.Parent = workspace
	Debris:AddItem(p, 0.04)
end

fire.OnServerEvent:Connect(function(player, origin, target)
	local char = player.Character
	if not char or tool.Parent ~= char then return end
	if char:FindFirstChildOfClass("Tool") ~= tool then return end -- клиент может взять в руки сразу два ствола, стреляет один
	if char:GetAttribute("DeployState") == "plane" then return end
	if not Zones.canShoot(player) then return end -- в лобби только в тире
	local hum = char:FindFirstChildOfClass("Humanoid")
	local head = char:FindFirstChild("Head")
	if not hum or not head or hum.Health <= 0 then return end
	if typeof(origin) ~= "Vector3" or typeof(target) ~= "Vector3" then return end
	if not (origin.Magnitude < 1e6 and target.Magnitude < 1e6) then return end -- NaN и бесконечность тоже не проходят
	-- выстрел должен идти из головы (камеры), а не откуда угодно
	if (origin - head.Position).Magnitude > 7 then origin = head.Position end
	local wall = RaycastParams.new()
	wall.FilterType = Enum.RaycastFilterType.Exclude
	wall.FilterDescendantsInstances = { char }
	if workspace:Raycast(head.Position, origin - head.Position, wall) then origin = head.Position end -- камера за стеной

	local now = os.clock()
	local due = math.max(nextShot[player] or 0, now)
	if due - now > SLACK then return end
	-- патроны считает клиент; здесь проверяем только, что без перезарядки не ушло больше магазина.
	-- Пауза почти в длину перезарядки значит, что она могла быть.
	-- Последние выстрелы могли опоздать из-за связи, поэтому паузу считаем с момента, когда при полном темпе магазин
	-- мог дойти до этого места: кто стреляет без остановки, ничего не выигрывает
	local reload = cfg("ReloadTime", 2)
	local paused = true
	if lastShot[player] then
		local earliest = firstShot[player] + (fired[player] - 1) * 60 / cfg("RPM", 600)
		local ended = math.min(lastShot[player], math.max(earliest, lastShot[player] - math.min(LATE, reload / 2)))
		paused = now - ended >= reload * 0.85
	end
	if paused then
		fired[player] = 0
		firstShot[player] = now
	end
	if fired[player] >= cfg("MagSize", 30) then return end
	if player:GetAttribute("InMatch") then -- в тире патроны бесконечные
		if Ammo.left(tool) <= 0 then return end
		Ammo.spend(tool)
	end
	fired[player] += 1
	lastShot[player] = now
	nextShot[player] = due + 60 / cfg("RPM", 600)

	local offset = target - origin
	if offset.Magnitude < 0.01 then return end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local muzzle = muzzlePos()
	local pellets = cfg("Pellets", 1)
	local hits = {} -- в кого попали: дробь по одному человеку складывается в один хитмаркер
	for _ = 1, pellets do
		local aim = CFrame.lookAt(Vector3.zero, offset)
		if pellets > 1 then
			local r = math.rad(cfg("PelletSpread", 4)) * math.sqrt(rng:NextNumber())
			local a = rng:NextNumber(0, 2 * math.pi)
			aim *= CFrame.Angles(math.cos(a) * r, math.sin(a) * r, 0)
		end
		local direction = aim.LookVector * cfg("Range", 500)
		local result = workspace:Raycast(origin, direction, params)
		local hitPos = result and result.Position or (origin + direction)
		local model = result and result.Instance:FindFirstAncestorOfClass("Model")
		local victim = model and model:FindFirstChildOfClass("Humanoid")
		if victim and victim.Health > 0 then
			local isHead = result.Instance.Name == "Head"
			local dmg = cfg("Damage", 20)
			if isHead then dmg *= cfg("HeadshotMult", 2) end
			local info = Damage.apply(victim, dmg, player)
			if info then
				info.head = isHead
				info.pos = hitPos
				local before = hits[victim]
				if before then
					info.armorDamage += before.armorDamage
					info.healthDamage += before.healthDamage
					info.head = isHead or before.head
					info.broke = info.broke or before.broke
				end
				hits[victim] = info
			end
		elseif result then
			Walls.hit(result.Instance, cfg("Damage", 20), hitPos)
		end
		drawTracer(muzzle, hitPos)
	end
	for _, info in hits do hitEvent:FireClient(player, info) end

	-- звук и вспышка для остальных игроков
	shotFX:FireAllClients(player, muzzle, cfg("ShotSound", ""), cfg("SoundSpeed", 1))
end)

Players.PlayerRemoving:Connect(function(p)
	lastShot[p] = nil
	nextShot[p] = nil
	fired[p] = nil
	firstShot[p] = nil
end)
