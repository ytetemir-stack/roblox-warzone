-- GunClient: стрельба, патроны, перезарядка (у игрока).
-- Настройки — атрибуты оружия: Damage, HeadshotMult, RPM, MagSize, ReserveAmmo, ReloadTime, Auto, Range,
-- HipSpread / AdsSpread (разброс от бедра / в прицеле, градусы).
-- Патроны пишутся в атрибуты Ammo / Reserve / Reloading — их показывает HUD и WeaponFX (отдача, вспышка, звук).
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local tool = script.Parent
local fire = tool:WaitForChild("Fire")
local Zones = require(game:GetService("ReplicatedStorage"):WaitForChild("LobbyZones"))
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local function cfg(name, default)
	local v = tool:GetAttribute(name)
	if v == nil then return default end
	return v
end

local MAG_SIZE = cfg("MagSize", 30)
local RPM = cfg("RPM", 600)
local RELOAD_TIME = cfg("ReloadTime", 2)
local AUTO = cfg("Auto", true)

local left = cfg("Left", MAG_SIZE + cfg("ReserveAmmo", MAG_SIZE * 4)) -- у поднятого с земли ствола патронов может быть меньше
local ammo = math.min(MAG_SIZE, left)
local reserve = left - ammo
local reloading = false
local reloadToken = 0
local holding = false
local lastShot = 0

local function sync()
	tool:SetAttribute("Ammo", ammo)
	tool:SetAttribute("Reserve", reserve)
	tool:SetAttribute("Reloading", reloading)
end
sync()

local function canShoot()
	local c = player.Character
	return c ~= nil and tool.Parent == c and c:GetAttribute("DeployState") ~= "plane" and not c:GetAttribute("Mantling")
end

local function reload()
	if reloading or ammo >= MAG_SIZE or reserve <= 0 then return end
	reloading = true
	reloadToken += 1
	local token = reloadToken
	sync()
	task.wait(RELOAD_TIME)
	if token ~= reloadToken then return end
	local take = math.min(MAG_SIZE - ammo, reserve)
	ammo += take
	reserve -= take
	reloading = false
	sync()
end

-- куда летит пуля: центр экрана + разброс (в прицеле почти ноль, на бегу больше)
local function aimPoint()
	local ads = player:GetAttribute("ADS") or 0
	local spread = cfg("HipSpread", 3) + (cfg("AdsSpread", 0.3) - cfg("HipSpread", 3)) * ads
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum and hum.MoveDirection.Magnitude > 0.1 then
		spread += 1.2 * (1 - ads)
	end
	local r = math.rad(spread) * math.sqrt(math.random())
	local a = math.random() * math.pi * 2
	local cf = camera.CFrame * CFrame.Angles(math.cos(a) * r, math.sin(a) * r, 0)
	return cf.Position, cf.Position + cf.LookVector * 1500
end

local function shoot()
	if reloading or not canShoot() then return end
	-- в лобби стрелять можно только в тире
	if not Zones.canShoot(player) then
		player:SetAttribute("NoShootHint", os.clock())
		return
	end
	if ammo <= 0 then
		task.spawn(reload)
		return
	end
	local now = os.clock()
	if now - lastShot < 60 / RPM then return end
	lastShot = now
	ammo -= 1
	sync()
	local origin, target = aimPoint()
	fire:FireServer(origin, target)
end

-- патроны из лута
game:GetService("ReplicatedStorage"):WaitForChild("AmmoEvent").OnClientEvent:Connect(function(target, amount)
	if target ~= tool then return end
	reserve = math.min(reserve + amount, cfg("ReserveAmmo", MAG_SIZE * 4) * 2)
	sync()
end)

tool.Unequipped:Connect(function()
	holding = false
	player:SetAttribute("Firing", false)
	if reloading then
		reloadToken += 1
		reloading = false
		sync()
	end
end)

tool.Activated:Connect(function()
	player:SetAttribute("Firing", true)
	if not AUTO then
		shoot()
		task.delay(0.15, function() if not holding then player:SetAttribute("Firing", false) end end)
		return
	end
	holding = true
	while holding and tool.Parent == player.Character do
		shoot()
		task.wait()
	end
end)

tool.Deactivated:Connect(function()
	holding = false
	player:SetAttribute("Firing", false)
end)

UIS.InputBegan:Connect(function(input)
	if UIS:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.R and tool.Parent == player.Character then
		reload()
	end
end)

-- кнопка перезарядки на телефоне
local reloadTouch = require(game:GetService("ReplicatedStorage"):WaitForChild("Controls")).on("reload", function()
	if tool.Parent == player.Character then reload() end
end)
script.Destroying:Connect(function() reloadTouch:Disconnect() end)
