-- LootSpotBuilder: добавляет точки лута там, где их мало. Запускается только в редакторе.
--   дома        — не меньше BUILDING точек на каждом этаже
--   (дома стоят в Map.Buildings и в Map.Places)
--   места карты — не меньше POI точек вокруг каждого названного места, на улице
--   остальное   — не меньше WILD точек на каждую клетку 100×100, где можно ходить
-- Повторный запуск сначала убирает свои прежние точки (атрибут Auto), расставленные руками не трогает.
local LootSpotBuilder = {}

local BUILDING = { House = 3, Cabin = 3, Apartment = 3, FishingHut = 1, Barn = 5, GasShop = 4, PlaneBody = 3, Lodge = 5 }
local PLACES = { -- центр и сколько точек нужно вокруг
	{ at = Vector3.new(-340, 0, 320), count = 45 },
	{ at = Vector3.new(370, 0, 340), count = 45 },
	{ at = Vector3.new(380, 0, -340), count = 45 },
	{ at = Vector3.new(-330, 0, -320), count = 45 },
	{ at = Vector3.new(90, 0, -460), count = 25, radius = 80 },
	{ at = Vector3.new(-426, 0, -56), count = 20, radius = 70 },
	{ at = Vector3.new(-128, 0, 244), count = 22, radius = 75 },
	{ at = Vector3.new(386, 0, -42), count = 14, radius = 60 },
	{ at = Vector3.new(-62, 0, -452), count = 22, radius = 75 },
	{ at = Vector3.new(-440, 0, 490), count = 20, radius = 70 },
}
local PLACE_RADIUS = 120
local WILD = 2       -- такие точки помечены атрибутом Wild: боты туда не ходят
local EDGE = 600      -- дальше по обеим осям уже горы
local GAP = 12        -- минимум между точками на улице
local ROOM_GAP = 5    -- и внутри дома
local MAX_HEIGHT = 60 -- выше на улице не кладём

local function flat(v) return Vector3.new(v.X, 0, v.Z) end

function LootSpotBuilder.fill(seed)
	local map = workspace.Map
	local folder = map.LootSpots
	local rng = Random.new(seed)
	local positions = {}
	for _, s in folder:GetChildren() do
		if s:GetAttribute("Auto") then s:Destroy() else table.insert(positions, s.Position) end
	end

	local function far(pos, gap)
		for _, p in positions do
			if (p - pos).Magnitude < gap then return false end
		end
		return true
	end
	local function add(pos, wild)
		local s = Instance.new("Part")
		s.Name = "LootSpot"
		s.Size = Vector3.one
		s.Transparency = 1
		s.Anchored = true
		s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = false, false, false, false
		s.Position = pos
		s:SetAttribute("Auto", true)
		if wild then s:SetAttribute("Wild", true) end
		s.Parent = folder
		table.insert(positions, pos)
	end

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { folder }
	-- вокруг точки пусто: предмет не окажется в стене, мебели или дереве
	local function empty(pos)
		return #workspace:GetPartBoundsInBox(CFrame.new(pos), Vector3.new(3, 2, 3), overlap) == 0
	end

	local count = { building = 0, place = 0, wild = 0 }
	local houses = map.Buildings:GetChildren()
	for _, m in map.Places:GetDescendants() do
		if m:IsA("Model") then table.insert(houses, m) end
	end
	for _, b in houses do
		local want = BUILDING[b.Name]
		for _, floor in want and b:GetDescendants() or {} do
			if floor.Name == "Floor" and floor.Size.X * floor.Size.Z > 40 then
				local have = 0
				for _, p in positions do
					local d = floor.CFrame:PointToObjectSpace(p)
					if math.abs(d.X) < floor.Size.X / 2 and math.abs(d.Z) < floor.Size.Z / 2 and d.Y > 0 and d.Y < floor.Size.Y / 2 + 5 then have += 1 end
				end
				for _ = 1, 80 do
					if have >= want then break end
					local x, z = floor.Size.X / 2 - 2.5, floor.Size.Z / 2 - 2.5
					local pos = floor.CFrame * Vector3.new(rng:NextNumber(-x, x), floor.Size.Y / 2 + 1.5, rng:NextNumber(-z, z))
					if empty(pos) and far(pos, ROOM_GAP) then
						add(pos)
						have += 1
						count.building += 1
					end
				end
			end
		end
	end

	-- ровное сухое место под открытым небом
	local function ground(x, z)
		local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -600, 0))
		if not hit or hit.Instance ~= workspace.Terrain or hit.Material == Enum.Material.Water then return nil end
		if hit.Normal.Y < 0.92 or hit.Position.Y > MAX_HEIGHT then return nil end
		local pos = hit.Position + Vector3.new(0, 1.5, 0)
		return empty(pos + Vector3.new(0, 0.3, 0)) and far(pos, GAP) and pos or nil
	end

	for _, place in PLACES do
		local have, radius = 0, place.radius or PLACE_RADIUS
		for _, p in positions do
			if (flat(p) - place.at).Magnitude < radius then have += 1 end
		end
		for _ = 1, 600 do
			if have >= place.count then break end
			local a, r = rng:NextNumber(0, 2 * math.pi), radius * math.sqrt(rng:NextNumber())
			local pos = ground(place.at.X + math.cos(a) * r, place.at.Z + math.sin(a) * r)
			if pos then
				add(pos)
				have += 1
				count.place += 1
			end
		end
		task.wait()
	end

	for x = -EDGE, EDGE - 100, 100 do
		for z = -EDGE, EDGE - 100, 100 do
			local have = 0
			for _, p in positions do
				if p.X >= x and p.X < x + 100 and p.Z >= z and p.Z < z + 100 then have += 1 end
			end
			for _ = 1, 25 do
				if have >= WILD then break end
				local pos = ground(x + rng:NextNumber(0, 100), z + rng:NextNumber(0, 100))
				if pos then
					add(pos, true)
					have += 1
					count.wild += 1
				end
			end
		end
		task.wait()
	end
	return count
end

return LootSpotBuilder
