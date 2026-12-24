-- ShotSounds: звук выстрелов других игроков (свой звук играет WeaponFX без задержки).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local Zones = require(RS:WaitForChild("LobbyZones"))
local SoundMix = require(RS:WaitForChild("SoundMix"))

local MAX_SHOTS = 6 -- больше чужих выстрелов разом не звучит: остаются ближние
local playing = {} -- { att, pos }

local function distance(pos) return (workspace.CurrentCamera.CFrame.Position - pos).Magnitude end
-- освобождает место под новый выстрел; false, если он дальше всех, кто уже звучит
local function makeRoom(pos)
	for i = #playing, 1, -1 do
		if not playing[i].att.Parent then table.remove(playing, i) end
	end
	if #playing < MAX_SHOTS then return true end
	local far = 1
	for i, shot in playing do
		if distance(shot.pos) > distance(playing[far].pos) then far = i end
	end
	if distance(pos) > distance(playing[far].pos) then return false end
	table.remove(playing, far).att:Destroy()
	return true
end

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
	if typeof(pos) ~= "Vector3" or not audible(shooter, pos) or not makeRoom(pos) then return end
	local att = Instance.new("Attachment")
	att.Parent = workspace.Terrain
	att.WorldPosition = pos
	local snd = Instance.new("Sound")
	snd.SoundId = soundId
	snd.PlaybackSpeed = (speed or 1) * (0.95 + math.random() * 0.1)
	snd.Volume = SoundMix.OTHER_SHOT
	snd.SoundGroup = SoundMix.group("OtherShots")
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance = 15
	snd.RollOffMaxDistance = 600
	snd.Parent = att
	snd:Play()
	table.insert(playing, { att = att, pos = pos })
	snd.Ended:Once(function() att:Destroy() end)
	Debris:AddItem(att, 4)
end)
