-- LobbyZones: где в лобби можно стрелять (только тир). Общий для сервера и клиента.
local Zones = {}

local function rangeZone()
	local lobby = workspace:FindFirstChild("Lobby")
	local range = lobby and lobby:FindFirstChild("Range")
	return range and range:FindFirstChild("RangeZone")
end

-- точка внутри зоны стрельбы тира?
function Zones.inRange(pos)
	local z = rangeZone()
	if not z then return false end
	local p = z.CFrame:PointToObjectSpace(pos)
	local h = z.Size / 2
	return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z
end

function Zones.playerInRange(player)
	local c = player.Character
	local hrp = c and c:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and Zones.inRange(hrp.Position)
end

-- стрелять можно в матче везде, а в лобби — только в тире
function Zones.canShoot(player)
	if player:GetAttribute("InMatch") then return true end
	return Zones.playerInRange(player)
end

return Zones
