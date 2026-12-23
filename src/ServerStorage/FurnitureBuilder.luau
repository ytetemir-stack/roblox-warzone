-- FurnitureBuilder: мультяшная мебель для домов. Запускается только в редакторе.
-- FurnitureBuilder.furnish(building, seed) расставляет готовые модели из ServerStorage.FurnitureModels вдоль стен,
-- не перекрывая двери, лестницы и точки лута. Повторный вызов сначала убирает прежнюю мебель этого дома.
local SceneryBuilder = require(script.Parent.SceneryBuilder)
local GunBuilder = require(script.Parent.GunBuilder)

local FurnitureBuilder = {}
local SHAPES, COLORS = GunBuilder.Shapes, GunBuilder.Colors
COLORS.cream = { 250, 226, 190 }
COLORS.pink = { 255, 140, 170 }
COLORS.glow = { 255, 176, 60 }

-- x смотрит от стены в комнату, y вверх, размеры в стадах
local function box(color, width, side, x0, y0, x1, y1, bevel)
	return { "ex", color, width, bevel or 0.12, side, { x0, y0, x1, y0, x1, y1, x0, y1 } }
end

local function sofa(main, soft)
	return {
		box(main, 7.6, 0, -1.7, 0.5, 1.7, 1.6), box(main, 7.6, 0, -1.8, 0.5, -0.8, 3.9, 0.35),
		box(main, 1.1, 3.6, -1.8, 0.4, 1.9, 2.6, 0.35), box(main, 1.1, -3.6, -1.8, 0.4, 1.9, 2.6, 0.35),
		box(soft, 2.95, 1.52, -0.8, 1.5, 1.85, 2.15, 0.22), box(soft, 2.95, -1.52, -0.8, 1.5, 1.85, 2.15, 0.22),
		box("wood2", 0.4, 3.5, 1.2, 0, 1.6, 0.6, 0.05), box("wood2", 0.4, -3.5, 1.2, 0, 1.6, 0.6, 0.05),
		box("wood2", 0.4, 3.5, -1.6, 0, -1.2, 0.6, 0.05), box("wood2", 0.4, -3.5, -1.6, 0, -1.2, 0.6, 0.05),
	}
end
SHAPES.SofaRed, SHAPES.SofaBlue = sofa("red2", "pink"), sofa("blue", "cyan")

SHAPES.Bed = {
	box("wood", 5.6, 0, -4.4, 0.4, 4.4, 1.2), box("wood", 5.8, 0, -4.7, 0, -4.2, 4, 0.2), box("wood", 5.8, 0, 4.2, 0, 4.6, 2.2, 0.15),
	box("white", 5.2, 0, -4.2, 1.1, 4.2, 1.9, 0.25), box("green", 5.6, 0, -1.6, 1, 4.25, 2.15, 0.25),
	box("cream", 5.64, 0, -1.9, 1.6, -0.9, 2.22, 0.12), box("white", 3.6, 0, -4, 1.8, -2.4, 2.5, 0.3),
}

SHAPES.Shelf = { box("wood2", 5, 0, -0.8, 0, -0.6, 7, 0.02), box("wood", 0.35, 2.4, -0.8, 0, 0.8, 7.1, 0.06), box("wood", 0.35, -2.4, -0.8, 0, 0.8, 7.1, 0.06) }
for i = 0, 3 do table.insert(SHAPES.Shelf, box("wood", 4.8, 0, -0.75, 0.2 + i * 2.2, 0.75, 0.5 + i * 2.2, 0.06)) end
for row = 0, 2 do -- книги
	local side = -2.05
	for i, color in { "red2", "blue", "yellow", "green", "orange", "cyan", "white", "pink" } do
		if (i * 3 + row * 5) % 7 ~= 0 then
			table.insert(SHAPES.Shelf, box(color, 0.4, side, -0.5, 0.5 + row * 2.2, 0.45, 1.75 + row * 2.2 + (i * 7 + row) % 4 * 0.1, 0.05))
		end
		side += 0.55
	end
end

SHAPES.Dresser = {
	box("wood", 5, 0, -1.1, 0.4, 1.1, 3.2), box("wood2", 5.3, 0, -1.2, 3.1, 1.25, 3.45, 0.08),
	box("cream", 2.2, 1.2, 1, 0.7, 1.22, 1.75, 0.06), box("cream", 2.2, -1.2, 1, 0.7, 1.22, 1.75, 0.06),
	box("cream", 2.2, 1.2, 1, 1.95, 1.22, 2.95, 0.06), box("cream", 2.2, -1.2, 1, 1.95, 1.22, 2.95, 0.06),
	box("yellow", 0.5, 1.2, 1.2, 1.15, 1.35, 1.35, 0.03), box("yellow", 0.5, -1.2, 1.2, 1.15, 1.35, 1.35, 0.03),
	box("yellow", 0.5, 1.2, 1.2, 2.35, 1.35, 2.55, 0.03), box("yellow", 0.5, -1.2, 1.2, 2.35, 1.35, 2.55, 0.03),
	box("wood2", 0.4, 2.1, 0.6, 0, 1, 0.5, 0.05), box("wood2", 0.4, -2.1, 0.6, 0, 1, 0.5, 0.05),
	box("wood2", 0.4, 2.1, -1, 0, -0.6, 0.5, 0.05), box("wood2", 0.4, -2.1, -1, 0, -0.6, 0.5, 0.05),
	{ "turn", "blue", { 3.4, 0.45, 3.5, 0.5, 3.6, 0.15, 4.5, 0.12 }, 1, 0 }, { "turn", "cream", { 4.4, 0.75, 4.42, 0.8, 5.5, 0.45, 5.52, 0.01 }, 1, 0 },
}

SHAPES.Table = {
	{ "turn", "wood", { 2.5, 0.1, 2.55, 2.1, 2.7, 2.25, 2.85, 2.2, 2.9, 0.01 }, 1, 0 },
	{ "turn", "wood2", { 0, 1.1, 0.2, 1, 0.45, 0.35, 2.2, 0.3, 2.6, 0.7 }, 1, 0 },
	{ "turn", "red2", { 2.88, 1.25, 2.93, 1.25, 2.94, 0.01 }, 8, 0.05 },
	{ "turn", "white", { 2.9, 0.3, 3.4, 0.34, 3.45, 0.26, 3.3, 0.01 }, 1, 0 },
}
for _, x in { -3.1, 3.1 } do -- табуретки
	table.insert(SHAPES.Table, box("orange", 1.7, 0, x - 0.85, 1.6, x + 0.85, 1.95, 0.15))
	for _, s in { -0.6, 0.6 } do
		table.insert(SHAPES.Table, box("wood2", 0.25, s, x - 0.7, 0, x - 0.45, 1.65, 0.04))
		table.insert(SHAPES.Table, box("wood2", 0.25, s, x + 0.45, 0, x + 0.7, 1.65, 0.04))
	end
end

SHAPES.Stove = {
	{ "turn", "dark", { 0.6, 0.9, 0.8, 1.35, 1.6, 1.55, 2.8, 1.45, 3.4, 1.05, 3.5, 0.5 }, 1, 0 },
	{ "turn", "mid", { 3.4, 0.45, 3.45, 0.5, 8, 0.5, 8.05, 0.01 }, 1, 0 }, { "turn", "light", { 5.4, 0.52, 5.42, 0.62, 5.6, 0.62, 5.62, 0.5 }, 1, 0 },
	{ "turn", "mid", { 0, 1.9, 0.15, 1.9, 0.2, 0.01 }, 1, 0 },
	box("mid", 1.9, 0, 1.2, 1.1, 1.62, 2.7, 0.1), box("glow", 1.4, 0, 1.5, 1.35, 1.68, 2.45, 0.06),
	box("mid", 0.14, 0.35, 1.55, 1.3, 1.74, 2.5, 0.02), box("mid", 0.14, -0.35, 1.55, 1.3, 1.74, 2.5, 0.02),
	box("dark", 0.35, 0.9, 0.5, 0.1, 0.85, 1, 0.04), box("dark", 0.35, -0.9, 0.5, 0.1, 0.85, 1, 0.04), box("dark", 0.35, 0, -1.1, 0.1, -0.75, 1, 0.04),
}

-- новогодняя ёлка с шарами и подарками
SHAPES.XmasTree = {
	{ "turn", "red2", { 0, 0.7, 0.05, 0.75, 0.9, 0.95, 0.95, 0.01 }, 1, 0 }, { "turn", "bark", { 0.8, 0.3, 2, 0.25 }, 1, 0 },
	{ "turn", "pine2", { 2, 0.5, 1.6, 2, 1.75, 2.1, 4.2, 0.6 }, 6, 0.05 }, { "turn", "pine", { 3.7, 0.4, 3.3, 1.6, 3.45, 1.7, 5.7, 0.45 }, 6, 0.05 },
	{ "turn", "pine2", { 5.2, 0.3, 4.9, 1.2, 5.05, 1.25, 7.2, 0.03 }, 6, 0.05 },
	{ "turn", "yellow", { 7, 0.02, 7.35, 0.42, 7.7, 0.02 }, 5, 0.45 },
	box("blue", 1.1, 1.3, 0.9, 0, 2, 1, 0.08), box("yellow", 1.14, 1.3, 1.35, 0, 1.55, 1.04, 0.02),
	box("orange", 1.3, -0.7, 1.3, 0, 2.3, 0.7, 0.08), box("white", 1.34, -0.7, 1.7, 0, 1.9, 0.74, 0.02),
}
for i, at in { { 2.35, 1.75 }, { 4.05, 1.32 }, { 5.6, 0.95 } } do
	for k = 0, 4 do
		local a = (k + i * 0.45) / 5 * 2 * math.pi
		local x, side = math.cos(a) * at[2], math.sin(a) * at[2]
		table.insert(SHAPES.XmasTree, { "cyl", ({ "red", "yellow", "cyan", "pink" })[(k + i) % 4 + 1], x - 0.2, x + 0.2, at[1], 0.2, 0.2, 0.13, side })
	end
end

SHAPES.Rug = {
	{ "turn", "red2", { 0, 3.6, 0.08, 3.6, 0.09, 0.01 }, 1, 0 }, { "turn", "cream", { 0.05, 2.9, 0.12, 2.9, 0.13, 0.01 }, 1, 0 },
	{ "turn", "red2", { 0.1, 2.3, 0.16, 2.3, 0.17, 0.01 }, 1, 0 }, { "turn", "yellow", { 0.14, 0.9, 0.2, 0.9, 0.21, 0.01 }, 5, 0.25 },
}

FurnitureBuilder.Names = { "SofaRed", "SofaBlue", "Bed", "Shelf", "Dresser", "Table", "Stove", "XmasTree", "Rug" }

function FurnitureBuilder.build(name, toContent)
	local part = SceneryBuilder.build(name, nil, toContent)
	part.CastShadow = false
	if name == "Rug" then part.CanCollide, part.CanQuery = false, false end
	if name == "Stove" then -- тёплый свет от огня
		local fire = Instance.new("PointLight")
		fire.Color, fire.Range, fire.Brightness, fire.Shadows = Color3.fromRGB(255, 170, 90), 16, 1.2, false
		fire.Parent = part
	end
	return part
end

---------------------------------------------------------------- расстановка
local DOOR_GAP, STAIRS_GAP, LOOT_GAP = 5, 5, 1.5

-- расстояние по горизонтали от точки до прямоугольника мебели; nil, если точка на другом этаже
local function gap(cf, size, point)
	local p = cf:PointToObjectSpace(point)
	if math.abs(p.Y) > size.Y / 2 + 4 then return nil end
	return Vector2.new(math.max(math.abs(p.X) - size.X / 2, 0), math.max(math.abs(p.Z) - size.Z / 2, 0)).Magnitude
end

function FurnitureBuilder.furnish(building, seed)
	local models = game:GetService("ServerStorage").FurnitureModels
	local old = building:FindFirstChild("Furniture")
	if old then old:Destroy() end
	local rng = Random.new(seed)
	local folder = Instance.new("Folder")
	folder.Name = "Furniture"
	folder.Parent = building

	local solid = RaycastParams.new()
	solid.FilterType = Enum.RaycastFilterType.Include
	solid.FilterDescendantsInstances = { building }
	local inside = OverlapParams.new()
	inside.FilterType = Enum.RaycastFilterType.Include
	inside.FilterDescendantsInstances = { building }

	local floors, walls = {}, {}
	for _, p in building:GetDescendants() do
		if p.Name == "Floor" then table.insert(floors, p) end
		if p.Name == "Wall" then table.insert(walls, p) end
	end
	table.sort(floors, function(a, b) return a.Position.Y < b.Position.Y end)
	local spots = {}
	for _, s in workspace.Map.LootSpots:GetChildren() do table.insert(spots, s.Position) end

	local count = 0
	for _, floor in floors do
		local top = floor.Position.Y + floor.Size.Y / 2
		-- дверь: перемычка есть, а под ней у пола пусто
		local doors = {}
		for _, w in walls do
			local bottom = w.Position.Y - w.Size.Y / 2
			if bottom - top > 4 and bottom - top < 9 then
				local at = Vector3.new(w.Position.X, top + 1.5, w.Position.Z)
				if #workspace:GetPartBoundsInBox(CFrame.new(at), Vector3.one * 0.4, inside) == 0 then table.insert(doors, at) end
			end
		end

		local function free(cf, size)
			for _, x in { -0.48, 0.48 } do -- все углы стоят на полу, а не над лестничным проёмом
				for _, z in { -0.48, 0.48 } do
					local under = workspace:Raycast(cf * Vector3.new(x * size.X, 0.5 - size.Y / 2, z * size.Z), Vector3.new(0, -1.2, 0), solid)
					if not under or under.Instance.Name ~= "Floor" then return false end
				end
			end
			if #workspace:GetPartBoundsInBox(cf, size - Vector3.new(0.1, 0.4, 0.1), inside) > 0 then return false end
			for _, d in doors do
				local g = gap(cf, size, d)
				if g and g < DOOR_GAP then return false end
			end
			for _, s in spots do
				local g = gap(cf, size, s)
				if g and g < LOOT_GAP then return false end
			end
			for _, s in workspace:GetPartBoundsInBox(cf, size + Vector3.new(STAIRS_GAP, 0, STAIRS_GAP) * 2, inside) do
				if s.Name == "Stairs" or s.Name == "Landing" then return false end
			end
			return true
		end

		local function put(name, cf)
			local part = models[name]:Clone()
			part.CFrame = cf
			part.Anchored = true
			part.Parent = folder
			count += 1
		end

		local function randomPoint()
			local x, z = floor.Size.X / 2 - 1.5, floor.Size.Z / 2 - 1.5
			return floor.CFrame * Vector3.new(rng:NextNumber(-x, x), floor.Size.Y / 2, rng:NextNumber(-z, z))
		end

		-- спинкой к ровной стене; окно закрывать можно только низкой мебелью, полке нужна глухая стена
		local function againstWall(name)
			local size = models[name].Size
			for _ = 1, 250 do
				local p = randomPoint()
				local yaw = floor.CFrame.Rotation * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0)
				local back = -yaw.LookVector
				local flat, distance = true, nil
				for _, side in { -0.5, 0, 0.5 } do
					local tall = size.Y > 6 and (side == 0 or name == "Shelf")
					for _, h in tall and { 1, 5 } or { 1 } do
						local hit = workspace:Raycast(p + Vector3.new(0, h, 0) + yaw.RightVector * side * size.X, back * 30, solid)
						if not hit or hit.Instance.Name ~= "Wall" or (distance and math.abs(hit.Distance - distance) > 0.2) then
							flat = false
							break
						end
						distance = distance or hit.Distance
					end
					if not flat then break end
				end
				if flat then
					local cf = CFrame.new(p + back * (distance - size.Z / 2 - 0.3) + Vector3.new(0, size.Y / 2, 0)) * yaw
					if free(cf, size) then
						put(name, cf)
						return true
					end
				end
			end
			return false
		end

		local function inMiddle(name, around)
			local size = models[name].Size
			for _ = 1, 150 do
				local cf = CFrame.new(randomPoint() + Vector3.new(0, size.Y / 2, 0)) * floor.CFrame.Rotation * CFrame.Angles(0, rng:NextInteger(0, 1) * math.pi / 2, 0)
				if free(cf, size + Vector3.new(around, 0, around)) then
					put(name, cf)
					return true
				end
			end
			return false
		end

		for _ = 1, math.clamp(math.round(floor.Size.X * floor.Size.Z / 450), 1, 3) do -- в длинных домах по нескольку наборов
			if top - floors[1].Position.Y < 3 then
				againstWall(rng:NextNumber() < 0.5 and "SofaRed" or "SofaBlue")
				againstWall("Stove")
				inMiddle("Table", 3)
				againstWall(rng:NextNumber() < 0.45 and "XmasTree" or "Shelf")
			else
				againstWall("Bed")
				againstWall(rng:NextNumber() < 0.5 and "Dresser" or "Shelf")
				if rng:NextNumber() < 0.3 then againstWall("XmasTree") end
			end
			inMiddle("Rug", 1)
		end
	end
	return count
end

return FurnitureBuilder
