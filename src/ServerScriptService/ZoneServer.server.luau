-- ZoneServer: сужающаяся зона (газ), как в варзоне.
-- Каждая фаза: ждём (wait), потом зона за shrink секунд сужается до radius.
-- Снаружи зоны газ бьёт по хп мимо брони (dps в секунду) и не даёт хп восстанавливаться.
-- Зона запускается в начале каждого матча (MatchState = "drop") и выключается после него.
-- Газ бьёт только игроков в матче (в лобби нет).
local Players = game:GetService("Players")

local MAP_HALF = 600
local START_RADIUS = 950
local PHASES = {
	{ wait = 60, shrink = 45, radius = 420, dps = 2 },
	{ wait = 40, shrink = 35, radius = 240, dps = 4 },
	{ wait = 30, shrink = 30, radius = 120, dps = 7 },
	{ wait = 25, shrink = 25, radius = 50, dps = 11 },
	{ wait = 15, shrink = 20, radius = 0, dps = 16 },
}
local SEGMENTS = 72
local WALL_HEIGHT = 900

local rng = Random.new()

---------------------------------------------------------------- стена зоны
local wall = workspace:FindFirstChild("ZoneWall") or Instance.new("Folder")
wall.Name = "ZoneWall"
wall:ClearAllChildren()
wall.Parent = workspace
local segs = {}
for i = 1, SEGMENTS do
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 120, 40)
	p.Transparency = 0.78
	p.Parent = wall
	segs[i] = p
end

local function drawWall(center, radius)
	local r = math.max(radius, 0.5)
	local segLen = 2 * math.pi * r / SEGMENTS * 1.04
	for i, p in segs do
		local a = (i - 0.5) / SEGMENTS * 2 * math.pi
		local pos = Vector3.new(center.X + math.cos(a) * r, WALL_HEIGHT / 2 - 50, center.Z + math.sin(a) * r)
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		p.Size = Vector3.new(segLen, WALL_HEIGHT, 0.4)
		p.CFrame = CFrame.fromMatrix(pos, tangent, Vector3.yAxis)
	end
end

local function setZone(center, radius)
	wall.Parent = workspace
	workspace:SetAttribute("ZoneCenter", center)
	workspace:SetAttribute("ZoneRadius", radius)
	drawWall(center, radius)
end

local function matchActive(id)
	local s = workspace:GetAttribute("MatchState")
	return (s == "drop" or s == "live") and workspace:GetAttribute("MatchId") == id
end

local function idle()
	wall.Parent = nil
	workspace:SetAttribute("ZoneState", "idle")
	workspace:SetAttribute("ZoneCenter", nil)
	workspace:SetAttribute("ZoneRadius", nil)
	workspace:SetAttribute("ZoneNextCenter", nil)
	workspace:SetAttribute("ZoneNextRadius", nil)
	workspace:SetAttribute("ZoneEnd", nil)
end

---------------------------------------------------------------- фазы
local function runZone(id)
	local center = Vector3.new(rng:NextNumber(-150, 150), 0, rng:NextNumber(-150, 150))
	local radius = START_RADIUS
	setZone(center, radius)
	for i, ph in PHASES do
		local nextR = ph.radius
		local ang = rng:NextNumber(0, 2 * math.pi)
		local off = rng:NextNumber(0, math.max(radius - nextR, 0) * 0.9)
		local nextC = center + Vector3.new(math.cos(ang) * off, 0, math.sin(ang) * off)
		local lim = math.max(MAP_HALF - nextR, 0)
		nextC = Vector3.new(math.clamp(nextC.X, -lim, lim), 0, math.clamp(nextC.Z, -lim, lim))

		workspace:SetAttribute("ZonePhase", i)
		workspace:SetAttribute("ZoneDPS", ph.dps)
		workspace:SetAttribute("ZoneNextCenter", nextC)
		workspace:SetAttribute("ZoneNextRadius", nextR)
		workspace:SetAttribute("ZoneState", "wait")
		workspace:SetAttribute("ZoneEnd", workspace:GetServerTimeNow() + ph.wait)
		local tw = os.clock()
		while os.clock() - tw < ph.wait do
			task.wait(0.5)
			if not matchActive(id) then return end
		end

		workspace:SetAttribute("ZoneState", "shrink")
		workspace:SetAttribute("ZoneEnd", workspace:GetServerTimeNow() + ph.shrink)
		local c0, r0, t0 = center, radius, os.clock()
		while true do
			local k = math.clamp((os.clock() - t0) / ph.shrink, 0, 1)
			center = c0:Lerp(nextC, k)
			radius = r0 + (nextR - r0) * k
			setZone(center, radius)
			if k >= 1 then break end
			task.wait(0.1)
			if not matchActive(id) then return end
		end
	end
	workspace:SetAttribute("ZoneState", "done")
end

---------------------------------------------------------------- урон газом
task.spawn(function()
	while true do
		task.wait(1)
		local center = workspace:GetAttribute("ZoneCenter")
		local radius = workspace:GetAttribute("ZoneRadius")
		local dps = workspace:GetAttribute("ZoneDPS") or 1
		if center and radius then
			for _, player in Players:GetPlayers() do
				local char = player.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if hum and root and hum.Health > 0 and player:GetAttribute("InMatch") and char:GetAttribute("DeployState") ~= "plane" then
					local d = (Vector2.new(root.Position.X, root.Position.Z) - Vector2.new(center.X, center.Z)).Magnitude
					if d > radius then
						hum.Health = math.max(0, hum.Health - dps)
						char:SetAttribute("LastHit", os.clock()) -- в газе хп не восстанавливается
					end
				end
			end
		end
	end
end)

idle()
workspace:GetAttributeChangedSignal("MatchState"):Connect(function()
	local s = workspace:GetAttribute("MatchState")
	if s == "drop" then
		task.spawn(runZone, workspace:GetAttribute("MatchId"))
	elseif s == "live" and workspace:GetAttribute("MatchMode") == "Rush" then
		-- «Заруба»: круг стоит на месте весь бой
		workspace:SetAttribute("ZoneDPS", 10)
		workspace:SetAttribute("ZoneState", "hold")
		setZone(workspace:GetAttribute("RushCenter"), workspace:GetAttribute("RushRadius"))
	elseif s == "lobby" then
		idle()
	end
end)
