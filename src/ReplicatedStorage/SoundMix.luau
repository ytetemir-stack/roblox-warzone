-- SoundMix: громкость всех звуков игры. Работает на клиенте: у каждого своя громкость.
-- Все звуки идут через группы, группы сходятся в общую Master. Её двигает ползунок (SoundClient).
local SoundService = game:GetService("SoundService")

local SoundMix = {}

SoundMix.OWN_SHOT = 0.27     -- свой выстрел
SoundMix.OTHER_SHOT = 0.16   -- чужой вплотную, дальше тише

local master = Instance.new("SoundGroup")
master.Name = "Master"
master.Volume = 1

-- прижимает пики: сколько бы ни стреляло рядом, громче порога почти не станет
local function compressor(group, threshold, ratio)
	local c = Instance.new("CompressorSoundEffect")
	c.Threshold, c.Ratio = threshold, ratio
	c.Attack, c.Release, c.GainMakeup = 0.005, 0.15, 0
	c.Parent = group
end

local groups = {}
local function group(name, volume)
	local g = Instance.new("SoundGroup")
	g.Name, g.Volume = name, volume
	g.Parent = master
	groups[name] = g
	return g
end
group("OwnShots", 1)
compressor(group("OtherShots", 1), -24, 6)
group("Steps", 0.4) -- шаги, прыжки, приземление
group("Wind", 0.15) -- свист при падении с самолёта: стандартный звук Roblox, без группы он громче выстрелов
group("Rest", 0.5)
compressor(master, -14, 4)
master.Parent = SoundService

function SoundMix.group(name) return groups[name] end

function SoundMix.set(volume, muted)
	master.Volume = muted and 0 or volume
end

-- стандартные звуки персонажа Roblox создаёт сам, поэтому раскладываем их по группам по имени
local STEPS = { Running = true, Jumping = true, Landing = true, GettingUp = true, Climbing = true, Swimming = true, Splash = true, Died = true }
function SoundMix.sort(sound)
	if not sound:IsA("Sound") or sound.SoundGroup then return end
	sound.SoundGroup = groups[sound.Name == "FreeFalling" and "Wind" or STEPS[sound.Name] and "Steps" or "Rest"]
end

return SoundMix
