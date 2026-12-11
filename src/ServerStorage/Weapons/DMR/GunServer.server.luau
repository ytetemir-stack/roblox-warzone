-- GunServer: проверка попадания и урон (на сервере, читерам не подделать).
-- Настройки — атрибуты оружия: Damage, HeadshotMult, RPM, Range.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local RS = game:GetService("ReplicatedStorage")
local Damage = require(game:GetService("ServerScriptService"):WaitForChild("Damage"))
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

local lastShot = {}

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
	if char:GetAttribute("DeployState") == "plane" then return end
	if not Zones.canShoot(player) then return end -- в лобби только в тире
	local hum = char:FindFirstChildOfClass("Humanoid")
	local head = char:FindFirstChild("Head")
	if not hum or not head or hum.Health <= 0 then return end
	if typeof(origin) ~= "Vector3" or typeof(target) ~= "Vector3" then return end
	-- выстрел должен идти из головы (камеры), а не откуда угодно
	if (origin - head.Position).Magnitude > 7 then origin = head.Position end

	local now = os.clock()
	if lastShot[player] and now - lastShot[player] < (60 / cfg("RPM", 600)) * 0.8 then return end
	lastShot[player] = now

	local offset = target - origin
	if offset.Magnitude < 0.01 then return end
	local direction = offset.Unit * cfg("Range", 500)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }

	local result = workspace:Raycast(origin, direction, params)
	local hitPos = result and result.Position or (origin + direction)

	if result then
		local model = result.Instance:FindFirstAncestorOfClass("Model")
		local victim = model and model:FindFirstChildOfClass("Humanoid")
		if victim and victim.Health > 0 then
			local isHead = result.Instance.Name == "Head"
			local dmg = cfg("Damage", 20)
			if isHead then dmg *= cfg("HeadshotMult", 2) end
			local info = Damage.apply(victim, dmg, player)
			if info then
				info.head = isHead
				info.pos = hitPos
				hitEvent:FireClient(player, info)
			end
		end
	end

	local muzzle = muzzlePos()
	drawTracer(muzzle, hitPos)
	-- звук и вспышка для остальных игроков
	shotFX:FireAllClients(player, muzzle, cfg("ShotSound", ""), cfg("SoundSpeed", 1))
end)

Players.PlayerRemoving:Connect(function(p)
	lastShot[p] = nil
end)
