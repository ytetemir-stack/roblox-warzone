-- ShotSounds: звук выстрелов других игроков (свой звук играет WeaponFX без задержки).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local Zones = require(RS:WaitForChild("LobbyZones"))

-- в лобби выстрелы слышно только в тире (и только тем, кто сам стоит в тире), в матче — только выстрелы матча
local function audible(shooter, pos)
	local meInMatch = player:GetAttribute("InMatch") == true
	local heInMatch = typeof(shooter) == "Instance" and shooter:GetAttribute("InMatch") == true
	if meInMatch then return heInMatch end
	if heInMatch then return false end
	return Zones.playerInRange(player) and Zones.inRange(pos)
end

RS:WaitForChild("ShotFX").OnClientEvent:Connect(function(shooter, pos, soundId, speed)
	if shooter == player or not soundId or soundId == "" then return end
	if typeof(pos) ~= "Vector3" or not audible(shooter, pos) then return end
	local att = Instance.new("Attachment")
	att.Parent = workspace.Terrain
	att.WorldPosition = pos
	local snd = Instance.new("Sound")
	snd.SoundId = soundId
	snd.PlaybackSpeed = (speed or 1) * (0.95 + math.random() * 0.1)
	snd.Volume = 1
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance = 15
	snd.RollOffMaxDistance = 600
	snd.Parent = att
	snd:Play()
	Debris:AddItem(att, 4)
end)
