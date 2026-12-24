-- VillageArt: украшает карту — сугробы у стен, рамы и ставни, сосульки, гирлянды, фонари, дым из труб, следы. Только в редакторе.
--   Дома не перестраивает: размеры берёт из их деталей (Floor или Base, SillSnow, RoofSnow, Chimney) и вешает украшения сверху.
--   Всё лежит в Map.Art.<место>, у каждого дома своя Model. Столкновения есть только у фонарных столбов: пули и игроки проходят как раньше.
-- VillageArt.model(name, toContent) — готовая сетка, лежат в ServerStorage.ArtModels.
-- VillageArt.dress(name, spec) — украсить место; повторный запуск сначала убирает прежнее. VillageArt.clear(name) — убрать.
-- VillageArt.shade(...) — оттенки снега и дорожки, VillageArt.look(name) — свет. Места и точки перечислены в VillageArtRun.
local GunBuilder = require(script.Parent.GunBuilder)
local SHAPES, COLORS = GunBuilder.Shapes, GunBuilder.Colors
local M = Enum.Material

local VillageArt = {}

COLORS.snow = { 240, 246, 255 }
COLORS.drift = { 222, 230, 244 }
COLORS.print = { 138, 160, 204 }
COLORS.icicle = { 196, 230, 255 }
COLORS.frame = { 246, 240, 226 }
COLORS.leaf = { 40, 122, 80 }

---------------------------------------------------------------- модели; x наружу от стены, y вверх, вбок — вдоль стены
local function box(color, width, side, x0, y0, x1, y1, bevel)
	return { "ex", color, width, bevel or 0, side, { x0, y0, x1, y0, x1, y1, x0, y1 } }
end

for i = 1, 3 do SHAPES["Drift" .. i] = { { "lump", "drift", 10, 3.6, 1.7, i } } end
SHAPES.Mound = { { "turn", "drift", { -0.3, 5, 0.25, 4.3, 0.8, 3.1, 1.2, 1.7, 1.35, 0.01 }, 3, 0.08 } }

-- окно с проёмом 5×4, низ проёма на высоте 0
local function window(paint)
	local shapes = { box("frame", 6.2, 0, -0.1, -0.5, 0.45, 0), box("frame", 6.6, 0, -0.1, 4, 0.5, 4.6), box("snow", 6.2, 0, 0, 4.55, 0.6, 4.9, 0.12) }
	for _, s in { -1, 1 } do
		table.insert(shapes, box("frame", 0.5, s * 2.75, -0.1, 0, 0.35, 4))
		table.insert(shapes, box(paint, 1.9, s * 4.05, 0, -0.2, 0.25, 4.2))
		for i = 0, 3 do table.insert(shapes, box(paint, 1.5, s * 4.05, 0.2, 0.15 + i, 0.4, 0.75 + i)) end
	end
	return shapes
end
SHAPES.WindowBlue, SHAPES.WindowRed, SHAPES.WindowGreen = window("blue"), window("red2"), window("leaf")

-- кромка снега на карнизе и сосульки: вдоль 10 стадов, верх на высоте 0
do
	local edge, icicles = { -5, 0.35, 5, 0.35 }, {}
	for i = 0, 12 do
		table.insert(edge, 5 - i * 10 / 12)
		table.insert(edge, -0.3 - 0.22 * math.sin(i * 2.1) - 0.14 * math.sin(i * 4.7))
	end
	SHAPES.SnowLip = { { "ex", "snow", 0.9, 0, 0, edge } }
	for i = 0, 11 do
		local x, long = -4.6 + i * 0.84 + 0.2 * math.sin(i * 4.1), 0.55 + 0.75 * math.abs(math.sin(i * 2.3))
		table.insert(icicles, { "ex", "icicle", 0.2, 0, 0, { x - 0.13, 0, x + 0.13, 0, x + 0.02, -long, x - 0.02, -long } })
	end
	SHAPES.Icicles = icicles
end

-- гирлянда: пролёт 10 стадов с провисом. Лампочки двумя деталями, чтобы мигали по очереди
local function sag(x) return -1.1 * (1 - (x / 5) ^ 2) end
SHAPES.GarlandWire, SHAPES.GarlandA, SHAPES.GarlandB = {}, {}, {}
for i = 0, 9 do
	local a, b = -5 + i, -4 + i
	table.insert(SHAPES.GarlandWire, { "ex", "dark", 0.07, 0, 0, { a, sag(a), b, sag(b), b, sag(b) + 0.07, a, sag(a) + 0.07 } })
	local x, y = a + 0.5, sag(a + 0.5)
	local paint = ({ "red", "yellow", "cyan", "orange" })[i // 2 % 4 + 1]
	table.insert(i % 2 == 0 and SHAPES.GarlandA or SHAPES.GarlandB, { "ex", paint, 0.36, 0.02, 0, { x - 0.16, y, x + 0.16, y, x + 0.24, y - 0.3, x, y - 0.6, x - 0.24, y - 0.3 } })
end

SHAPES.Wreath = { { "ring", "leaf", 0.85, 0.28, 0, 0, 0 }, box("red2", 0.7, 0, 0.1, -1.2, 0.45, -0.6, 0.06) }
SHAPES.Lantern = { box("dark", 0.2, 0, 0, 1.3, 1.1, 1.5), box("dark", 0.9, 0, 0.6, 0.95, 1.5, 1.15), box("dark", 0.8, 0, 0.65, -0.1, 1.45, 0.05), box("snow", 0.9, 0, 0.62, 1.15, 1.48, 1.4, 0.08) }

SHAPES.Footprints = {} -- цепочка из восьми следов, вдоль x
for i = 0, 7 do
	local x, side, oval = -5.6 + i * 1.6, i % 2 == 0 and 0.45 or -0.45, {}
	for k = 0, 7 do
		local a = k / 8 * 2 * math.pi
		table.insert(oval, x + math.cos(a) * 0.62)
		table.insert(oval, side + math.sin(a) * 0.34)
	end
	table.insert(SHAPES.Footprints, { "slab", "print", 0, 0.03, oval, 0 })
end

SHAPES.LampPost = {
	box("dark", 0.5, 0, -0.25, -0.5, 0.25, 11, 0.06), box("dark", 1, 0, -0.5, -0.5, 0.5, 0.9, 0.08), box("dark", 0.25, 0, 0, 10.2, 2.2, 10.5),
	box("dark", 1.1, 0, 1.4, 9.7, 2.5, 9.9), box("dark", 1.1, 0, 1.4, 8.3, 2.5, 8.5), box("snow", 1.2, 0, 1.35, 9.85, 2.55, 10.2, 0.12), box("snow", 0.8, 0, -0.4, 10.95, 0.4, 11.25, 0.1),
}

VillageArt.Names = { "Drift1", "Drift2", "Drift3", "Mound", "WindowBlue", "WindowRed", "WindowGreen", "SnowLip", "Icicles", "GarlandWire", "GarlandA", "GarlandB", "Wreath", "Lantern", "Footprints", "LampPost" }

function VillageArt.model(name, toContent)
	local model = GunBuilder.build(name, nil, toContent, Enum.CollisionFidelity.Box)
	local part, root = model.Body, model.Root
	part.Name = name
	part:SetAttribute("Center", part.Position - root.Position) -- середина сетки относительно нуля модели
	part.CastShadow = false
	if name == "GarlandA" or name == "GarlandB" then part.Material = M.Neon end
	part.Parent = nil
	model:Destroy()
	return part
end

---------------------------------------------------------------- расстановка
local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.FilterDescendantsInstances = { workspace.Terrain }

local function ground(p)
	local hit = workspace:Raycast(Vector3.new(p.X, 400, p.Z), Vector3.new(0, -600, 0), onlyTerrain)
	return Vector3.new(p.X, hit and hit.Position.Y or p.Y, p.Z), hit and hit.Normal or Vector3.yAxis
end

-- cf — нуль модели, её «вперёд» (x) смотрит в LookVector; stretch — растяжение по осям детали
local function put(parent, name, cf, stretch)
	local p = game:GetService("ServerStorage").ArtModels[name]:Clone()
	stretch = stretch or Vector3.one
	p.Size *= stretch
	p.CFrame = cf * CFrame.new(p:GetAttribute("Center") * stretch)
	p.Anchored = true
	p.Parent = parent
	return p
end

-- cf у точки p, вперёд смотрит на out (по горизонтали)
local function facing(p, out)
	return CFrame.lookAt(p, p + Vector3.new(out.X, 0, out.Z))
end

function VillageArt.clear(name)
	local art = workspace.Map:FindFirstChild("Art")
	local old = art and art:FindFirstChild(name)
	if old then old:Destroy() end
end

local function chimneySmoke(parent, chimney)
	local a = Instance.new("Part")
	a.Name, a.Anchored, a.Transparency, a.Size = "ChimneySmoke", true, 1, Vector3.one
	a.CanCollide, a.CanQuery, a.CanTouch, a.CastShadow = false, false, false, false
	a.CFrame = CFrame.new(chimney.Position + Vector3.new(0, chimney.Size.Y / 2 + 0.8, 0))
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(196, 186, 184), Color3.fromRGB(226, 226, 236))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 8) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Rate, e.Speed, e.SpreadAngle = NumberRange.new(5, 7), 4, NumberRange.new(3, 4.5), Vector2.new(6, 6)
	e.RotSpeed, e.Rotation, e.Acceleration = NumberRange.new(-12, 12), NumberRange.new(0, 360), Vector3.new(0.7, 0, 0.3)
	e.Parent = a
	a.Parent = parent
end

-- тёплый светящийся кубик; range — дальность света, без него только светится сам
local function glow(parent, cf, size, range)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.CFrame = "LanternGlow", true, size, cf
	p.Material, p.Color = M.Neon, Color3.fromRGB(255, 206, 120)
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	if range then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(255, 178, 92), range, 0.8, false
		light.Parent = p
	end
	p.Parent = parent
end

-- гирлянда от a до b: цепочка провисающих пролётов примерно по 10 стадов
local function garland(folder, a, b)
	local count = math.max(math.round((b - a).Magnitude / 10), 1)
	local stretch = Vector3.new(1, 1, (b - a).Magnitude / count / 10)
	for i = 1, count do
		local cf = CFrame.lookAt(a:Lerp(b, (i - 0.5) / count), b)
		for _, name in { "GarlandWire", "GarlandA", "GarlandB" } do put(folder, name, cf, stretch) end
	end
end

-- пол первого этажа: у двухэтажного дома деталей Floor несколько, нужна самая нижняя
local function baseOf(house)
	local base = house:FindFirstChild("Base")
	if base then return base end
	for _, p in house:GetChildren() do
		if p.Name == "Floor" and (not base or p.Position.Y < base.Position.Y) then base = p end
	end
	return base
end

-- кромка снега и сосульки вдоль края from — to; out — наружу от крыши
local function edge(folder, from, to, garlanded, out)
	local length = (to - from).Magnitude
	local pieces = math.max(math.round(length / 10), 1)
	for i = 1, pieces do
		local run = CFrame.lookAt(from:Lerp(to, (i - 0.5) / pieces), to) -- длинная ось модели вдоль края
		local stretch = Vector3.new(1, 1, length / pieces / 10)
		put(folder, "SnowLip", run, stretch)
		put(folder, "Icicles", run * CFrame.new(0, -0.3, 0), stretch)
	end
	if garlanded then
		local inside = Vector3.new(out.X, 0, out.Z).Unit * -0.5 - Vector3.yAxis * 0.7
		garland(folder, from + inside, to + inside)
	end
end

-- края одной снежной детали крыши: у ската только нижний, у плоской все четыре. front — куда смотрит вход
function VillageArt.roof(folder, p, garlanded, front)
	local cf, s = p.CFrame, p.Size / 2
	local axes = { { cf.RightVector, s.X, cf.LookVector, s.Z }, { cf.LookVector, s.Z, cf.RightVector, s.X } }
	for _, a in axes do
		if math.abs(a[1].Y) > 0.1 then
			local down = a[1].Y < 0 and a[1] or -a[1]
			local middle = cf.Position + down * a[2]
			edge(folder, middle - a[3] * a[4], middle + a[3] * a[4], garlanded, down)
			return
		end
	end
	for _, a in axes do
		for _, sign in { -1, 1 } do
			local out = a[1] * sign
			local middle = cf.Position + out * a[2]
			edge(folder, middle - a[3] * a[4], middle + a[3] * a[4], garlanded and front and out:Dot(front) > 0.9, out)
		end
	end
end

-- фонарь: столкновения только у самого столба, коробка всей сетки накрыла бы и пустоту под лампой
local function lamp(folder, cf)
	put(folder, "LampPost", cf)
	local pole = Instance.new("Part")
	pole.Name, pole.Anchored, pole.Transparency, pole.CanTouch, pole.CastShadow = "LampPole", true, 1, false, false
	pole.Size, pole.CFrame = Vector3.new(0.6, 11.5, 0.6), cf * CFrame.new(0, 5.25, 0)
	pole.Parent = folder
	glow(folder, cf * CFrame.new(0, 9.1, -1.95), Vector3.new(0.8, 1.2, 0.8), 30)
end

-- свободное место для фонаря сбоку от входа; nil, если там что-то стоит или земля неровная
local function lampSpot(cf, size)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { workspace.Terrain, workspace.Map.LootSpots }
	local foot = (cf * CFrame.new(0, -size.Y / 2, 0)).Position.Y
	for _, x in { -9, 9, -12, 12 } do
		local p = ground((cf * CFrame.new(x, 0, -size.Z / 2 - 6)).Position)
		if math.abs(p.Y - foot) < 2.5 and #workspace:GetPartBoundsInBox(CFrame.new(p + Vector3.yAxis * 7), Vector3.new(5, 11, 5), params) == 0 then return p end
	end
	return nil
end

-- украшает один дом: Model с деталями WinterBuilder (house, cabin, fishingHut)
local function dressHouse(place, house, index, rng, lamps)
	local floor = baseOf(house)
	if not floor then return end
	local folder = Instance.new("Model")
	folder.Name = house.Name
	local cf, size = floor.CFrame, floor.Size
	local cabin, hut = house.Name == "Cabin", house.Name == "FishingHut"
	local front = cf:VectorToWorldSpace(-Vector3.zAxis)
	local shutters = ({ "WindowBlue", "WindowRed", "WindowGreen" })[index % 3 + 1]
	local roofs, trims = {}, 0

	-- сугробы вдоль стен. Перед (−Z) со входом: середина свободна. Все сугробы ниже стада, иначе в них прячется лежащий игрок
	for _, side in { { Vector3.zAxis, size.Z, size.X, false }, { -Vector3.zAxis, size.Z, size.X, true }, { Vector3.xAxis, size.X, size.Z, false }, { -Vector3.xAxis, size.X, size.Z, false } } do
		local out, along, length = side[1], side[1]:Cross(Vector3.yAxis), side[3]
		local count = math.max(math.round(length / 8), 1)
		for i = 1, count do
			local long = length / count * (side[4] and 1.1 or 2) -- соседние перекрываются, у двери нет
			local reach = math.max(length / 2 + 0.8 - long / 2, 0) -- за угол дома не вылезаем
			local t = math.clamp((i - 0.5) / count * length - length / 2, -reach, reach)
			if not (side[4] and math.abs(t) < 8) then
				local p = ground((cf * CFrame.new(out * side[2] / 2 + along * t)).Position)
				if math.abs(p.Y - cf.Y) < 4 then
					put(folder, "Drift" .. rng:NextInteger(1, 3), facing(p - Vector3.yAxis * 0.1, cf:VectorToWorldSpace(out)), Vector3.new(long / 10, rng:NextNumber(0.25, 0.4), rng:NextNumber(0.8, 1.25)))
				end
			end
		end
	end

	for _, p in house:GetDescendants() do
		if p.Name == "SillSnow" then
			-- подоконник шире стены на 0.4: рама встаёт на наружную сторону
			local out = p.CFrame.LookVector
			if out:Dot(p.Position - cf.Position) < 0 then out = -out end
			put(folder, shutters, facing(p.Position + out * (p.Size.Z / 2 - 0.2), out), Vector3.new(p.Size.X / 5, hut and 0.5 or 1, 1))
		elseif p.Name == "Chimney" then
			chimneySmoke(folder, p)
		elseif p.Name == "RoofSnow" then
			table.insert(roofs, p)
		elseif p.Name == "Trim" then
			trims += 1
		end
	end
	for _, p in roofs do VillageArt.roof(folder, p, true, front) end

	-- вход: венок и фонарь сбоку; свет даёт уличный фонарь, а если ему нет места, то настенный
	if not hut then
		local door = cf * CFrame.new(4.2, 7.2, -size.Z / 2 + (cabin and 1 or 0))
		local spot = lamps and lampSpot(cf, size)
		if spot then lamp(folder, facing(spot, front)) end
		put(folder, "Lantern", facing(door.Position, front))
		put(folder, "Wreath", facing((door * CFrame.new(-4.2, 3, 0)).Position, front) * CFrame.Angles(math.rad(-90), 0, 0))
		glow(folder, facing(door.Position, front) * CFrame.new(0, 0.5, -1.05), Vector3.new(0.6, 0.85, 0.6), not spot and 20 or nil)
	end

	-- угловые доски темнее стен: дом перестаёт быть гладкой коробкой. У house по четыре детали Trim на этаж
	local height = cabin and 10 or trims / 4 * 12
	if not hut and height > 0 then
		local wall = house:FindFirstChild("Wall")
		local w, d = size.X / 2 - (cabin and 1 or 0), size.Z / 2 - (cabin and 1 or 0)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local post = Instance.new("Part")
				post.Name, post.Anchored, post.Material, post.Size = "Corner", true, M.Wood, Vector3.new(1.5, height, 1.5)
				post.Color = wall.Color:Lerp(Color3.fromRGB(120, 70, 44), 0.7)
				post.CFrame = cf * CFrame.new(x * (w - 0.2), size.Y / 2 + height / 2, z * (d - 0.2)) -- внутрь комнаты доска не торчит
				post.CanCollide, post.CanQuery, post.CanTouch, post.CastShadow = false, false, false, false
				post.Parent = folder
			end
		end
	end
	folder.Parent = place
end

-- многоэтажка (Apartment): опорная точка модели стоит в середине здания, стены толщиной 1, окна каждые 10 стадов по высоте
local function dressApartment(place, house, rng)
	local folder = Instance.new("Model")
	folder.Name = house.Name
	local _, box = house:GetBoundingBox()
	local w, d, top = 27, 7, box.Y / 2 -- половины длины и глубины стен
	local cf = house:GetPivot() * CFrame.new(0, 0, 1.9) -- козырёк сдвигает опорную точку вперёд от середины стен
	local wall = house.Interior:FindFirstChild("Wall")
	local function board(size, offset, color, material)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Material, p.Color, p.Size, p.CFrame = "Board", true, material, color, size, cf * offset
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Parent = folder
	end
	local dark = wall.Color:Lerp(Color3.fromRGB(70, 66, 100), 0.55)
	for _, x in { -1, 1 } do
		for _, zs in { -1, 1 } do board(Vector3.new(1.6, box.Y - 1, 1.6), CFrame.new(x * (w - 0.15), 0.3, zs * (d - 0.15)), dark, M.SmoothPlastic) end
	end
	-- снежные подоконники одной полосой на этаж; у входа внизу полосы нет
	for f = 0, 4 do
		for _, zs in { -1, 1 } do
			if f > 0 or zs == 1 then board(Vector3.new(w * 2 - 1.2, 0.4, 0.8), CFrame.new(0, -23.2 + f * 10, zs * (d + 0.3)), Color3.fromRGB(240, 246, 255), M.SmoothPlastic) end
		end
	end
	for _, side in { { Vector3.zAxis, d, w, 1 }, { -Vector3.zAxis, d, w, 2 }, { Vector3.xAxis, w, d, 1 }, { -Vector3.xAxis, w, d, 1 } } do
		local out, along = side[1], side[1]:Cross(Vector3.yAxis)
		local worldOut = cf:VectorToWorldSpace(out)
		local roofEdge = out * side[2] + Vector3.yAxis * top
		edge(folder, (cf * CFrame.new(roofEdge - along * side[3])).Position, (cf * CFrame.new(roofEdge + along * side[3])).Position, false, worldOut)
		local count = math.round(side[3] * 2 / 11)
		for i = 1, count do
			local t = ((i - 0.5) / count * 2 - 1) * side[3]
			if side[4] == 1 or math.abs(t) > 9 then
				local p = ground((cf * CFrame.new(out * side[2] + along * t)).Position)
				put(folder, "Drift" .. rng:NextInteger(1, 3), facing(p - Vector3.yAxis * 0.1, worldOut), Vector3.new(1.6, rng:NextNumber(0.3, 0.4), rng:NextNumber(0.9, 1.3)))
			end
		end
	end
	local canopy = house:FindFirstChild("CanopySnow")
	if canopy then VillageArt.roof(folder, canopy, true, cf.LookVector) end
	-- лампы внутри светят сквозь стены: при прежней яркости фасад белел и окна пропадали
	for _, l in house:GetDescendants() do
		if l:IsA("PointLight") and l.Parent.Name == "Lamp" then l.Brightness = 0.6 end
	end
	folder.Parent = place
end

-- следы от двери к середине деревни
local function trail(folder, from, to, rng)
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local steps = math.floor(flat.Magnitude / 13)
	local dir, bend = flat.Unit, rng:NextNumber(-7, 7)
	local side = dir:Cross(Vector3.yAxis)
	for i = 0, steps - 1 do
		local t = (i + 0.5) / steps
		local p, normal = ground(from + flat * t + side * math.sin(t * math.pi) * bend)
		local forward = (dir + side * math.cos(t * math.pi) * bend * math.pi / flat.Magnitude)
		forward = (forward - normal * forward:Dot(normal)).Unit
		put(folder, "Footprints", CFrame.lookAt(p + normal * 0.03, p + normal * 0.03 + forward, normal))
	end
end

---------------------------------------------------------------- оттенки снега
-- Свои слоты рельефа: протоптанная дорожка, голубоватый и тёплый снег. Форма земли не меняется, только цвет.
local SHADES = { [40] = Color3.fromRGB(180, 194, 222), [41] = Color3.fromRGB(196, 212, 242), [42] = Color3.fromRGB(236, 236, 238) }
local PATH, COOL, WARM = 40, 41, 42

-- перекрашивает квадрат земли; pick(x, z) возвращает слот или nil (обычный снег). Форма земли не меняется
local SNOW_SLOT
local function paint(low, high, pick)
	local terrain = workspace.Terrain
	local region = Region3.new(low, high):ExpandToGrid(4)
	local origin = region.CFrame.Position - region.Size / 2
	local voxels = terrain:ReadVoxelChannels(region, 4, { "SolidMaterial", "SolidMaterialIndex", "SolidOccupancy" })
	local index, material, size = voxels.SolidMaterialIndex, voxels.SolidMaterial, voxels.Size
	local changed = false
	for x = 1, size.X do
		for z = 1, size.Z do
			local slot
			for y = 1, size.Y do
				local now = index[x][y][z]
				if material[x][y][z] == M.Snow then SNOW_SLOT = now end
				if SNOW_SLOT and (now == SNOW_SLOT or SHADES[now]) then
					slot = slot or pick(origin.X + x * 4 - 2, origin.Z + z * 4 - 2) or SNOW_SLOT
					if slot ~= now then
						index[x][y][z] = slot
						changed = true
					end
				end
			end
		end
	end
	if changed then terrain:WriteVoxelChannels(region, 4, { SolidMaterialIndex = index, SolidOccupancy = voxels.SolidOccupancy }) end
end

-- оттенки снега на квадрате карты. paths — дорожки { от, до }, yards — вытоптанные круги { середина, радиус }
function VillageArt.shade(low, high, paths, yards)
	for slot, tint in SHADES do workspace.Terrain:SetMaterialSlot(slot, M.Snow, "CartoonSnow", tint) end
	local flat = Vector3.new(1, 0, 1)
	for x = low.X, high.X - 1, 128 do
		for z = low.Z, high.Z - 1, 128 do
			paint(Vector3.new(x, low.Y, z), Vector3.new(math.min(x + 128, high.X), high.Y, math.min(z + 128, high.Z)), function(px, pz)
				local p = Vector3.new(px, 0, pz)
				for _, y in yards do
					if (p - y[1] * flat).Magnitude < y[2] then return PATH end
				end
				for _, way in paths do
					local a = way[1] * flat
					local line = way[2] * flat - a
					local t = math.clamp((p - a):Dot(line) / line:Dot(line), 0, 1)
					if (a + line * t - p).Magnitude < 3.4 then return PATH end
				end
				local n = math.noise(px / 34, pz / 34, 7)
				return n > 0.16 and COOL or n < -0.16 and WARM or nil
			end)
			task.wait()
		end
	end
end

---------------------------------------------------------------- свет
-- Свет общий на всю карту, поэтому look только меняет его в редакторе. Прежние значения лежат в атрибутах, look("old") вернёт их.
local LOOKS = {
	warm = {
		Lighting = { ClockTime = 15.4, Brightness = 2.9, ExposureCompensation = -0.45, Ambient = Color3.fromRGB(104, 108, 136), OutdoorAmbient = Color3.fromRGB(128, 138, 176), ColorShift_Top = Color3.fromRGB(64, 34, 4), ShadowSoftness = 0.2 },
		Atmosphere = { Color = Color3.fromRGB(255, 226, 206), Decay = Color3.fromRGB(150, 172, 226), Haze = 1.1, Glare = 0.25 },
		BloomEffect = { Intensity = 0.35, Size = 28, Threshold = 1.8 },
		SunRaysEffect = { Intensity = 0.07, Spread = 0.6 },
		ColorCorrectionEffect = { Brightness = 0, Contrast = 0.1, Saturation = 0.12, TintColor = Color3.fromRGB(255, 250, 244) },
	},
}

function VillageArt.look(name)
	local lighting = game:GetService("Lighting")
	for class, props in LOOKS.warm do
		local object = class == "Lighting" and lighting or lighting:FindFirstChildOfClass(class)
		for key, value in props do
			local saved = "Old" .. key
			if object:GetAttribute(saved) == nil then object:SetAttribute(saved, object[key]) end
			if name == "old" then
				object[key] = object:GetAttribute(saved)
				object:SetAttribute(saved, nil)
			else
				object[key] = LOOKS[name][class][key]
			end
		end
	end
end

---------------------------------------------------------------- место целиком
-- spec: houses — дома; center — куда ведут следы от дверей (может не быть); autoLamps — ставить ли фонарь у каждого дома;
--   lamps — точки фонарей { x, z }; top и strings — верхушка ёлки и концы гирлянд от неё; mounds — точки сугробов { x, z };
--   apartments — многоэтажки; skirts — предметы, вокруг которых намело снега; roofs — отдельные снежные детали крыш
function VillageArt.dress(name, spec)
	VillageArt.clear(name)
	local rng = Random.new(2027)
	local art = workspace.Map:FindFirstChild("Art") or Instance.new("Folder")
	art.Name = "Art"
	art.Parent = workspace.Map
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = art
	local function group(groupName)
		local m = Instance.new("Model")
		m.Name = groupName
		m.Parent = folder
		return m
	end
	for i, house in spec.houses or {} do
		dressHouse(folder, house, i, rng, spec.autoLamps)
		local floor = baseOf(house)
		if floor and spec.center then
			local door = (floor.CFrame * CFrame.new(0, 0, -floor.Size.Z / 2 - 3)).Position
			local way = spec.center - door
			trail(group("Trail"), door, way.Magnitude > 90 and door + way.Unit * 60 or spec.center, rng)
		end
		if i % 6 == 0 then task.wait() end
	end
	for _, house in spec.apartments or {} do dressApartment(folder, house, rng) end
	for _, l in spec.lamps or {} do
		local p = ground(Vector3.new(l[1], 0, l[2]))
		lamp(group("Lamp"), facing(p, spec.center - p))
	end
	for _, e in spec.strings or {} do garland(group("String"), spec.top, e) end
	for _, m in spec.mounds or {} do
		put(group("Mound"), "Mound", CFrame.new(ground(Vector3.new(m[1], 0, m[2]))) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Vector3.new(rng:NextNumber(0.8, 1.6), rng:NextNumber(0.35, 0.55), rng:NextNumber(0.6, 1)))
	end
	for _, p in spec.skirts or {} do
		local look = p.CFrame.LookVector
		put(group("Skirt"), "Mound", facing(ground(p.Position), look), Vector3.new(p.Size.X * 0.13 + 0.15, rng:NextNumber(0.35, 0.55), p.Size.Z * 0.13 + 0.15))
	end
	for _, p in spec.roofs or {} do VillageArt.roof(group("Roof"), p, true) end
	return folder
end

return VillageArt
