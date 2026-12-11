-- FallDamageServer: урон от падения. Клиент сообщает скорость удара о землю, сервер снимает хп.
-- Броня от падения не спасает (как в варзоне). С открытым парашютом урона нет.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local fallEvent = RS:WaitForChild("FallEvent")

local SAFE_SPEED = 85   -- до этой скорости удара урона нет (~18 блоков высоты)
local DAMAGE_PER = 1.6  -- урон за каждую единицу скорости сверх SAFE_SPEED
-- примерно: крыша многоэтажки (~26) — 25 урона, 40 блоков — ~65, с 55+ — смерть

local last = {}

fallEvent.OnServerEvent:Connect(function(player, speed)
	if typeof(speed) ~= "number" or speed ~= speed then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	if not player:GetAttribute("InMatch") then return end -- в лобби без урона от падения
	local ds = char:GetAttribute("DeployState")
	if ds == "plane" or ds == "freefall" or ds == "parachute" then return end
	if char:FindFirstChildOfClass("ForceField") then return end

	local now = os.clock()
	if last[player] and now - last[player] < 0.4 then return end
	last[player] = now

	speed = math.clamp(speed, 0, 400)
	if speed <= SAFE_SPEED then return end
	local dmg = (speed - SAFE_SPEED) * DAMAGE_PER
	hum.Health = math.max(0, hum.Health - dmg)
	char:SetAttribute("LastHit", os.clock())
end)

Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
