-- SoundSettings: громкость игрока лежит в профиле (sound = { volume, muted }), клиент видит атрибуты Volume и Muted.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Profiles = require(script.Parent:WaitForChild("Profiles"))

local event = Instance.new("RemoteEvent")
event.Name = "SoundEvent" -- клиент присылает (громкость 0..1, без звука)
event.Parent = RS

local function publish(player)
	local d = Profiles.get(player)
	if not d then return end
	if type(d.sound) ~= "table" then d.sound = { volume = 1, muted = false } end
	player:SetAttribute("Muted", d.sound.muted)
	player:SetAttribute("Volume", d.sound.volume)
end
Profiles.Loaded:Connect(publish)
for _, p in Players:GetPlayers() do publish(p) end

event.OnServerEvent:Connect(function(player, volume, muted)
	if type(volume) ~= "number" or volume ~= volume or type(muted) ~= "boolean" then return end
	local d = Profiles.get(player)
	if d then d.sound = { volume = math.clamp(volume, 0, 1), muted = muted } end -- в хранилище уйдёт вместе с профилем
end)
