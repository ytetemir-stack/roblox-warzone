-- VillageArt: украшает деревню — сугробы у стен, рамы и ставни, сосульки, гирлянды, дым из труб, следы. Только в редакторе.
--   Дома не перестраивает: размеры берёт из их деталей (Floor или Base, SillSnow, RoofSnow, Chimney) и вешает украшения сверху.
--   Всё лежит в Map.Art.<место>, без столкновений и без теней: пули и игроки проходят как раньше.
-- VillageArt.model(name, toContent) — готовая сетка, лежат в ServerStorage.ArtModels.
-- VillageArt.dress(houses, center, name) — украсить дома; повторный запуск сначала убирает прежнее. VillageArt.clear(name) — убрать.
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
	return { "ex", color, width, bevel or 0.02, side, { x0, y0, x1, y0, x1, y1, x0, y1 } }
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
	SHAPES.SnowLip = { { "ex", "snow", 0.9, 0.02, 0, edge } }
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

-- украшает один дом: Model с деталями WinterBuilder.house или cabin
local function dressHouse(folder, house, index, rng)
	local floor = baseOf(house)
	if not floor then return end
	local cf, size = floor.CFrame, floor.Size
	local shutters = ({ "WindowBlue", "WindowRed", "WindowGreen" })[index % 3 + 1]

	-- сугробы вдоль стен. Перед (−Z) со входом: середина свободна
	for _, side in { { Vector3.zAxis, size.Z, size.X, false }, { -Vector3.zAxis, size.Z, size.X, true }, { Vector3.xAxis, size.X, size.Z, false }, { -Vector3.xAxis, size.X, size.Z, false } } do
		local out, along, length = side[1], side[1]:Cross(Vector3.yAxis), side[3]
		local count = math.max(math.round(length / 8), 1)
		for i = 1, count do
			local long = length / count * (side[4] and 1.1 or 2) -- соседние перекрываются, у двери нет
			local reach = math.max(length / 2 + 0.8 - long / 2, 0) -- за угол дома не вылезаем
			local t = math.clamp((i - 0.5) / count * length - length / 2, -reach, reach)
			if not (side[4] and math.abs(t) < 8) then
				local p = ground((cf * CFrame.new(out * side[2] / 2 + along * t)).Position)
				local tall = rng:NextNumber(0.55, 1)
				put(folder, "Drift" .. rng:NextInteger(1, 3), facing(p - Vector3.yAxis * 0.1, cf:VectorToWorldSpace(out)), Vector3.new(long / 10, tall, rng:NextNumber(0.8, 1.25)))
			end
		end
	end

	for _, p in house:GetDescendants() do
		if p.Name == "SillSnow" then
			-- подоконник шире стены на 0.4: рама встаёт на наружную сторону
			local out = p.CFrame.LookVector
			if out:Dot(p.Position - cf.Position) < 0 then out = -out end
			put(folder, shutters, facing(p.Position + out * (p.Size.Z / 2 - 0.2), out), Vector3.new(p.Size.X / 5, 1, 1))
		elseif p.Name == "Chimney" then
			chimneySmoke(folder, p)
		elseif p.Name == "RoofSnow" and math.abs(p.CFrame.RightVector.Y) > 0.1 then
			-- скат: X идёт вдоль уклона, Z — вдоль конька
			local down = p.CFrame.RightVector.Y < 0 and 1 or -1
			local eave = p.CFrame * CFrame.new(down * p.Size.X / 2, 0, 0)
			local out = p.CFrame.RightVector * down
			local pieces = math.max(math.round(p.Size.Z / 10), 1)
			for i = 1, pieces do
				local q = (eave * CFrame.new(0, 0, (i - 0.5) / pieces * p.Size.Z - p.Size.Z / 2)).Position
				local run = CFrame.lookAt(q, q + p.CFrame.LookVector) -- длинная ось модели вдоль конька
				local stretch = Vector3.new(1, 1, p.Size.Z / pieces / 10)
				put(folder, "SnowLip", run, stretch)
				put(folder, "Icicles", run * CFrame.new(0, -0.3, 0), stretch)
			end
			local inside = Vector3.new(out.X, 0, out.Z).Unit * -0.5 - Vector3.yAxis * 0.7
			garland(folder, (eave * CFrame.new(0, 0, -p.Size.Z / 2)).Position + inside, (eave * CFrame.new(0, 0, p.Size.Z / 2)).Position + inside)
		end
	end

	-- вход: венок и фонарь сбоку, тёплый свет
	local front = cf:VectorToWorldSpace(-Vector3.zAxis)
	local door = cf * CFrame.new(4.2, 7.2, -size.Z / 2 + (house.Name == "Cabin" and 1 or 0))
	put(folder, "Lantern", facing(door.Position, front))
	put(folder, "Wreath", facing((door * CFrame.new(-4.2, 3, 0)).Position, front) * CFrame.Angles(math.rad(-90), 0, 0))
	glow(folder, facing(door.Position, front) * CFrame.new(0, 0.5, -1.05), Vector3.new(0.6, 0.85, 0.6), 20)

	-- угловые доски темнее стен: дом перестаёт быть гладкой коробкой
	local wall = house:FindFirstChild("Wall")
	local cabin = house.Name == "Cabin"
	local w, d = size.X / 2 - (cabin and 1 or 0), size.Z / 2 - (cabin and 1 or 0)
	local height = cabin and 10 or 24
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local post = Instance.new("Part")
			post.Name, post.Anchored, post.Material, post.Size = "Corner", true, M.Wood, Vector3.new(1.5, height, 1.5)
			post.Color = wall.Color:Lerp(Color3.fromRGB(120, 70, 44), 0.7)
			post.CFrame = cf * CFrame.new(x * (w - 0.5), size.Y / 2 + height / 2, z * (d - 0.5))
			post.CanCollide, post.CanQuery, post.CanTouch, post.CastShadow = false, false, false, false
			post.Parent = folder
		end
	end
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

-- pick(x, z) возвращает слот или nil (обычный снег)
local function paint(center, radius, pick)
	local terrain = workspace.Terrain
	for slot, tint in SHADES do terrain:SetMaterialSlot(slot, M.Snow, "CartoonSnow", tint) end
	local low, high = center - Vector3.new(radius, 24, radius), center + Vector3.new(radius, 24, radius)
	local region = Region3.new(low, high):ExpandToGrid(4)
	local origin = region.CFrame.Position - region.Size / 2
	local voxels = terrain:ReadVoxelChannels(region, 4, { "SolidMaterial", "SolidMaterialIndex", "SolidOccupancy" })
	local index, material, size = voxels.SolidMaterialIndex, voxels.SolidMaterial, voxels.Size
	local snow
	for x = 1, size.X do
		for y = 1, size.Y do
			for z = 1, size.Z do
				if material[x][y][z] == M.Snow then snow = snow or index[x][y][z] end
			end
		end
	end
	assert(snow, "здесь нет снега")
	for x = 1, size.X do
		for z = 1, size.Z do
			local slot = pick(origin.X + x * 4 - 2, origin.Z + z * 4 - 2) or snow
			for y = 1, size.Y do
				local now = index[x][y][z]
				if now == snow or SHADES[now] then index[x][y][z] = slot end
			end
		end
	end
	terrain:WriteVoxelChannels(region, 4, { SolidMaterialIndex = index, SolidOccupancy = voxels.SolidOccupancy })
end

function VillageArt.unpaint(center, radius)
	paint(center, radius, function() return nil end)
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

---------------------------------------------------------------- вся деревня
-- lamps — точки фонарей { x, z }, strings — концы гирлянд от верхушки ёлки { x, y, z }, top — верхушка
function VillageArt.dress(houses, center, name, extra)
	VillageArt.clear(name)
	local rng = Random.new(2027)
	local art = workspace.Map:FindFirstChild("Art") or Instance.new("Folder")
	art.Name = "Art"
	art.Parent = workspace.Map
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = art
	for i, house in houses do
		dressHouse(folder, house, i, rng)
		local floor = baseOf(house)
		if floor then trail(folder, (floor.CFrame * CFrame.new(0, 0, -floor.Size.Z / 2 - 3)).Position, center, rng) end
	end
	for _, l in extra.lamps do
		local p = ground(Vector3.new(l[1], 0, l[2]))
		local cf = facing(p, center - p)
		put(folder, "LampPost", cf)
		-- столкновения только у самого столба: коробка всей сетки накрыла бы и пустоту под лампой
		local pole = Instance.new("Part")
		pole.Name, pole.Anchored, pole.Transparency, pole.CanTouch, pole.CastShadow = "LampPole", true, 1, false, false
		pole.Size, pole.CFrame = Vector3.new(0.6, 11.5, 0.6), cf * CFrame.new(0, 5.25, 0)
		pole.Parent = folder
		glow(folder, cf * CFrame.new(0, 9.1, -1.95), Vector3.new(0.8, 1.2, 0.8), 30)
	end
	for _, e in extra.strings do garland(folder, extra.top, e) end
	for _, m in extra.mounds do
		put(folder, "Mound", CFrame.new(ground(Vector3.new(m[1], 0, m[2]))) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Vector3.new(rng:NextNumber(0.8, 1.6), rng:NextNumber(0.6, 1.1), rng:NextNumber(0.6, 1)))
	end
	-- дорожки от дверей и круг у ёлки протоптаны, вокруг пятна холодного и тёплого снега
	local doors = {}
	for _, house in houses do
		local floor = baseOf(house)
		if floor then table.insert(doors, (floor.CFrame * CFrame.new(0, 0, -floor.Size.Z / 2 - 3)).Position) end
	end
	paint(center, 130, function(x, z)
		local p = Vector3.new(x, 0, z)
		local middle = Vector3.new(center.X, 0, center.Z)
		if (p - middle).Magnitude < 24 then return PATH end
		for _, door in doors do
			local a = Vector3.new(door.X, 0, door.Z)
			local line = middle - a
			local t = math.clamp((p - a):Dot(line) / line:Dot(line), 0, 1)
			if (a + line * t - p).Magnitude < 3.4 then return PATH end
		end
		if (p - middle).Magnitude > 120 then return nil end
		local n = math.noise(x / 34, z / 34, 7)
		return n > 0.16 and COOL or n < -0.16 and WARM or nil
	end)
	return folder
end

return VillageArt
