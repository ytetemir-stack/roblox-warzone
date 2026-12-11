-- WinterBuilder: постройки для зимней карты (только для редактора).
local B = {}
B.rng = Random.new(777)
local SNOW = Color3.fromRGB(236, 241, 247)
B.SNOW = SNOW

local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { workspace.Terrain }

function B.ground(x, z)
	local r = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), terrainOnly)
	return r and r.Position.Y or 0, r and r.Material
end

local function part(parent, size, cf, color, material, name, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Name = name or "Part"
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end
B.part = part

local function wedge(parent, size, cf, color, material)
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material
	w.Parent = parent
	return w
end

local function hidden(folder, name, size, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = folder
	return p
end
B.hidden = hidden

-- приплюснутая сфера (сугробы, снежные шапки)
function B.blob(parent, size, cf, color, material, name)
	local p = part(parent, size, cf, color, material, name)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

function B.lootSpot(folder, pos)
	hidden(folder, "LootSpot", Vector3.new(1, 1, 1), CFrame.new(pos))
end

-- стена с проёмом по центру; cf — центр низа, ось X вдоль стены
local function wall(parent, cf, length, height, thick, color, mat, openW, openBottom, openTop)
	if not openW then
		part(parent, Vector3.new(length, height, thick), cf * CFrame.new(0, height / 2, 0), color, mat, "Wall")
		return
	end
	local side = (length - openW) / 2
	part(parent, Vector3.new(side, height, thick), cf * CFrame.new(-(openW / 2 + side / 2), height / 2, 0), color, mat, "Wall")
	part(parent, Vector3.new(side, height, thick), cf * CFrame.new(openW / 2 + side / 2, height / 2, 0), color, mat, "Wall")
	if openBottom > 0 then
		part(parent, Vector3.new(openW, openBottom, thick), cf * CFrame.new(0, openBottom / 2, 0), color, mat, "Wall")
		-- снег на подоконнике
		part(parent, Vector3.new(openW, 0.25, thick + 0.4), cf * CFrame.new(0, openBottom + 0.12, 0), SNOW, Enum.Material.Snow, "SillSnow")
	end
	if openTop < height then
		part(parent, Vector3.new(openW, height - openTop, thick), cf * CFrame.new(0, (openTop + height) / 2, 0), color, mat, "Wall")
	end
end
B.wall = wall

-- двускатная крыша со снегом; cf — центр верха стен, конёк вдоль Z
function B.gableRoof(parent, cf, w, d, roofH, color, endColor, endMat)
	local half = w / 2 + 1.2
	local slope = math.atan(roofH / (w / 2))
	local len = math.sqrt(half * half + (roofH * half / (w / 2)) ^ 2)
	for _, s in { 1, -1 } do
		local c = cf * CFrame.new(s * w / 4, roofH / 2, 0) * CFrame.Angles(0, 0, -s * slope)
		part(parent, Vector3.new(len, 0.8, d + 2.4), c * CFrame.new(0, 0.2, 0), color, Enum.Material.WoodPlanks, "Roof")
		part(parent, Vector3.new(len, 0.6, d + 2.6), c * CFrame.new(0, 0.85, 0), SNOW, Enum.Material.Snow, "RoofSnow")
	end
	-- фронтоны
	for _, zs in { 1, -1 } do
		for _, s in { 1, -1 } do
			wedge(parent, Vector3.new(0.8, roofH, w / 2), cf * CFrame.new(s * w / 4, roofH / 2, zs * (d / 2 - 0.4)) * CFrame.Angles(0, s * math.rad(-90), 0), endColor, endMat)
		end
	end
end

-- дом с входом (перед смотрит в -Z); roof = "flat" или "gable"
function B.house(parent, cf, w, d, floors, color, mat, loot, roof)
	local m = Instance.new("Model")
	m.Name = "House"
	local H, T = 12, 1
	local floorColor = Color3.fromRGB(115, 95, 75)
	part(m, Vector3.new(w, 1.5, d), cf * CFrame.new(0, 0.25, 0), floorColor, Enum.Material.WoodPlanks, "Floor")
	local holeW = 6
	local run = math.floor(d * 0.55)
	local xs = w / 2 - T - holeW / 2
	local zLow = -d / 2 + T + 2
	for f = 0, floors - 1 do
		local base = cf * CFrame.new(0, 1 + f * H, 0)
		if f == 0 then
			wall(m, base * CFrame.new(0, 0, -d / 2 + T / 2), w, H, T, color, mat, 6, 0, 8)
		else
			wall(m, base * CFrame.new(0, 0, -d / 2 + T / 2), w, H, T, color, mat, 5, 3.5, 7.5)
		end
		wall(m, base * CFrame.new(0, 0, d / 2 - T / 2), w, H, T, color, mat, 5, 3.5, 7.5)
		local side = CFrame.Angles(0, math.rad(90), 0)
		wall(m, base * CFrame.new(-w / 2 + T / 2, 0, 0) * side, d - 2 * T, H, T, color, mat, 5, 3.5, 7.5)
		wall(m, base * CFrame.new(w / 2 - T / 2, 0, 0) * side, d - 2 * T, H, T, color, mat, 5, 3.5, 7.5)
		-- полоса между этажами
		part(m, Vector3.new(w + 0.4, 0.6, d + 0.4), base * CFrame.new(0, H - 0.3, 0), Color3.new(color.R * 0.8, color.G * 0.8, color.B * 0.8), mat, "Trim")
		if f > 0 then
			part(m, Vector3.new(w - holeW - T, 1, d), base * CFrame.new(-(holeW + T) / 2, -0.5, 0), floorColor, Enum.Material.WoodPlanks, "Floor")
			local zHigh = zLow + run
			local stripLen = d / 2 - zHigh
			part(m, Vector3.new(holeW, 1, stripLen), base * CFrame.new(xs, -0.5, zHigh + stripLen / 2), floorColor, Enum.Material.WoodPlanks, "Floor")
			local low = (base * CFrame.new(xs, -H, zLow)).Position
			local high = (base * CFrame.new(xs, 0, zHigh)).Position
			part(m, Vector3.new(holeW - 1, 1, (high - low).Magnitude), CFrame.lookAt((low + high) / 2, high) * CFrame.new(0, -0.5, 0), Color3.fromRGB(90, 75, 60), Enum.Material.WoodPlanks, "Stairs")
		end
		if loot then
			B.lootSpot(loot, (base * CFrame.new(-w / 4, 1.5, -d / 6)).Position)
			B.lootSpot(loot, (base * CFrame.new(-w / 6, 1.5, d / 4)).Position)
		end
	end
	local topY = 1 + floors * H
	if roof == "gable" then
		B.gableRoof(m, cf * CFrame.new(0, topY, 0) * CFrame.Angles(0, math.rad(90), 0), d, w, math.min(w, d) * 0.35, Color3.fromRGB(95, 60, 45), color, mat)
	else
		part(m, Vector3.new(w + 1, 1, d + 1), cf * CFrame.new(0, topY + 0.5, 0), Color3.fromRGB(80, 80, 85), Enum.Material.Concrete, "Roof")
		part(m, Vector3.new(w + 0.6, 0.7, d + 0.6), cf * CFrame.new(0, topY + 1.35, 0), SNOW, Enum.Material.Snow, "RoofSnow")
	end
	-- труба
	part(m, Vector3.new(2, 5, 2), cf * CFrame.new(w / 3, topY + 3, d / 4), Color3.fromRGB(120, 70, 55), Enum.Material.Brick, "Chimney")
	part(m, Vector3.new(2.3, 0.5, 2.3), cf * CFrame.new(w / 3, topY + 5.6, d / 4), SNOW, Enum.Material.Snow, "ChimneySnow")
	m.Parent = parent
	return m
end

-- бревенчатый домик с двускатной крышей
function B.cabin(parent, cf, w, d, loot)
	local m = Instance.new("Model")
	m.Name = "Cabin"
	local H, T = 10, 1.2
	local logs = Color3.fromRGB(120, 80, 50)
	local mat = Enum.Material.Wood
	part(m, Vector3.new(w + 2, 1.5, d + 2), cf * CFrame.new(0, 0.25, 0), Color3.fromRGB(100, 100, 100), Enum.Material.Cobblestone, "Base")
	part(m, Vector3.new(w, 0.6, d), cf * CFrame.new(0, 1.2, 0), Color3.fromRGB(125, 95, 65), Enum.Material.WoodPlanks, "Floor")
	local base = cf * CFrame.new(0, 1, 0)
	wall(m, base * CFrame.new(0, 0, -d / 2 + T / 2), w, H, T, logs, mat, 5, 0, 7.5)
	wall(m, base * CFrame.new(0, 0, d / 2 - T / 2), w, H, T, logs, mat, 5, 3.5, 7)
	local side = CFrame.Angles(0, math.rad(90), 0)
	wall(m, base * CFrame.new(-w / 2 + T / 2, 0, 0) * side, d - 2 * T, H, T, logs, mat, 5, 3.5, 7)
	wall(m, base * CFrame.new(w / 2 - T / 2, 0, 0) * side, d - 2 * T, H, T, logs, mat, 5, 3.5, 7)
	B.gableRoof(m, cf * CFrame.new(0, 1 + H, 0) * CFrame.Angles(0, math.rad(90), 0), d, w, w * 0.4, Color3.fromRGB(70, 50, 40), logs, mat)
	part(m, Vector3.new(2.4, 9, 2.4), cf * CFrame.new(w / 2 - 3, 1 + H + 3, d / 4), Color3.fromRGB(110, 110, 110), Enum.Material.Cobblestone, "Chimney")
	-- крыльцо и навес
	part(m, Vector3.new(8, 0.8, 4), cf * CFrame.new(0, 0.6, -d / 2 - 2), Color3.fromRGB(110, 80, 55), Enum.Material.WoodPlanks, "Porch")
	if loot then
		B.lootSpot(loot, (cf * CFrame.new(-w / 4, 2.8, 0)).Position)
		B.lootSpot(loot, (cf * CFrame.new(w / 5, 2.8, d / 4)).Position)
	end
	m.Parent = parent
	return m
end

-- панельная пятиэтажка (внутрь не зайти, укрытие и ориентир)
function B.apartment(parent, cf, len, depth, floors, color)
	local m = Instance.new("Model")
	m.Name = "Apartment"
	local H = 10
	local height = floors * H
	part(m, Vector3.new(len, height, depth), cf * CFrame.new(0, height / 2, 0), color, Enum.Material.Concrete, "Block")
	-- швы панелей
	for f = 1, floors - 1 do
		part(m, Vector3.new(len + 0.3, 0.3, depth + 0.3), cf * CFrame.new(0, f * H, 0), Color3.new(color.R * 0.85, color.G * 0.85, color.B * 0.85), Enum.Material.Concrete, "Seam")
	end
	local glass = Color3.fromRGB(50, 60, 70)
	local cols = math.floor(len / 6)
	for _, zs in { -1, 1 } do
		for f = 0, floors - 1 do
			for c = 0, cols - 1 do
				local x = -len / 2 + 3 + c * 6
				if not (f == 0 and zs == -1 and math.abs(x) < 4) then
					local win = part(m, Vector3.new(3, 4.5, 0.4), cf * CFrame.new(x, f * H + 5, zs * (depth / 2 + 0.05)), glass, Enum.Material.Glass, "Window")
					win.Reflectance = 0.15
					part(m, Vector3.new(3.4, 0.3, 0.9), cf * CFrame.new(x, f * H + 2.6, zs * (depth / 2 + 0.3)), SNOW, Enum.Material.Snow, "SillSnow")
				end
			end
		end
	end
	-- подъезд
	part(m, Vector3.new(4, 7, 0.5), cf * CFrame.new(0, 3.5, -depth / 2 - 0.1), Color3.fromRGB(60, 45, 35), Enum.Material.Wood, "Door")
	part(m, Vector3.new(7, 0.6, 4), cf * CFrame.new(0, 8, -depth / 2 - 2), Color3.fromRGB(150, 150, 150), Enum.Material.Concrete, "Canopy")
	part(m, Vector3.new(7.2, 0.5, 4.2), cf * CFrame.new(0, 8.5, -depth / 2 - 2), SNOW, Enum.Material.Snow, "CanopySnow")
	-- крыша со снегом
	part(m, Vector3.new(len + 0.6, 1, depth + 0.6), cf * CFrame.new(0, height + 0.5, 0), SNOW, Enum.Material.Snow, "RoofSnow")
	m.Parent = parent
	return m
end

-- водонапорная башня
function B.waterTower(parent, pos)
	local m = Instance.new("Model")
	m.Name = "WaterTower"
	local metal = Color3.fromRGB(140, 85, 60)
	for _, o in { Vector3.new(7, 0, 7), Vector3.new(-7, 0, 7), Vector3.new(7, 0, -7), Vector3.new(-7, 0, -7) } do
		part(m, Vector3.new(1.4, 45, 1.4), CFrame.new(pos + o * 0.8 + Vector3.new(0, 22.5, 0)), metal, Enum.Material.Metal, "Leg")
	end
	for y = 10, 40, 15 do
		part(m, Vector3.new(12, 0.6, 0.6), CFrame.new(pos + Vector3.new(0, y, 5.6)), metal, Enum.Material.Metal, "Brace")
		part(m, Vector3.new(12, 0.6, 0.6), CFrame.new(pos + Vector3.new(0, y, -5.6)), metal, Enum.Material.Metal, "Brace")
		part(m, Vector3.new(0.6, 0.6, 12), CFrame.new(pos + Vector3.new(5.6, y, 0)), metal, Enum.Material.Metal, "Brace")
		part(m, Vector3.new(0.6, 0.6, 12), CFrame.new(pos + Vector3.new(-5.6, y, 0)), metal, Enum.Material.Metal, "Brace")
	end
	part(m, Vector3.new(16, 22, 22), CFrame.new(pos + Vector3.new(0, 55, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 160, 165), Enum.Material.CorrodedMetal, "Tank", Enum.PartType.Cylinder)
	B.blob(m, Vector3.new(21, 6, 21), CFrame.new(pos + Vector3.new(0, 66, 0)), SNOW, Enum.Material.Snow, "TankSnow")
	m.Parent = parent
	return m
end

-- решётчатая вышка с красно-белыми секциями
function B.latticeTower(parent, pos, height)
	local m = Instance.new("Model")
	m.Name = "RadioTower"
	local s = 5
	local seg = 12
	for i = 0, math.floor(height / seg) - 1 do
		local y = i * seg
		local col = (i % 2 == 0) and Color3.fromRGB(200, 40, 35) or Color3.fromRGB(235, 235, 235)
		for _, o in { Vector3.new(s, 0, s), Vector3.new(-s, 0, s), Vector3.new(s, 0, -s), Vector3.new(-s, 0, -s) } do
			part(m, Vector3.new(0.9, seg, 0.9), CFrame.new(pos + o + Vector3.new(0, y + seg / 2, 0)), col, Enum.Material.Metal, "Leg")
		end
		local diag = math.sqrt((2 * s) ^ 2 + seg ^ 2)
		local ang = math.atan(seg / (2 * s))
		for k = 0, 3 do
			local rot = CFrame.Angles(0, k * math.pi / 2, 0)
			part(m, Vector3.new(diag, 0.4, 0.4), CFrame.new(pos + Vector3.new(0, y + seg / 2, 0)) * rot * CFrame.new(0, 0, s) * CFrame.Angles(0, 0, ang), col, Enum.Material.Metal, "Brace")
		end
	end
	local top = pos + Vector3.new(0, math.floor(height / seg) * seg, 0)
	part(m, Vector3.new(0.6, 18, 0.6), CFrame.new(top + Vector3.new(0, 9, 0)), Color3.fromRGB(220, 220, 220), Enum.Material.Metal, "Antenna")
	local light = part(m, Vector3.new(1.4, 1.4, 1.4), CFrame.new(top + Vector3.new(0, 18.5, 0)), Color3.fromRGB(255, 40, 40), Enum.Material.Neon, "Beacon", Enum.PartType.Ball)
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255, 40, 40)
	pl.Range = 20
	pl.Parent = light
	m.Parent = parent
	return m
end

-- радар: башня + большой белый шар
function B.radar(parent, pos)
	local m = Instance.new("Model")
	m.Name = "Radar"
	part(m, Vector3.new(18, 20, 18), CFrame.new(pos + Vector3.new(0, 10, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 155, 160), Enum.Material.Concrete, "Base", Enum.PartType.Cylinder).Size = Vector3.new(20, 22, 22)
	part(m, Vector3.new(34, 34, 34), CFrame.new(pos + Vector3.new(0, 34, 0)), Color3.fromRGB(240, 242, 245), Enum.Material.SmoothPlastic, "Dome", Enum.PartType.Ball)
	part(m, Vector3.new(4, 7, 0.6), CFrame.new(pos + Vector3.new(0, 3.5, -11)), Color3.fromRGB(60, 60, 65), Enum.Material.Metal, "Door")
	m.Parent = parent
	return m
end

-- мост: x, z — центр, length вдоль оси моста, yaw — поворот
function B.bridge(parent, center, length, width, yaw)
	local m = Instance.new("Model")
	m.Name = "Bridge"
	local cf = CFrame.new(center) * CFrame.Angles(0, yaw, 0)
	part(m, Vector3.new(width, 2, length), cf * CFrame.new(0, -1, 0), Color3.fromRGB(130, 130, 132), Enum.Material.Concrete, "Deck")
	part(m, Vector3.new(width - 4, 0.15, length), cf * CFrame.new(0, 0.07, 0), Color3.fromRGB(80, 82, 88), Enum.Material.Asphalt, "Road")
	for _, s in { 1, -1 } do
		part(m, Vector3.new(1, 3.2, length), cf * CFrame.new(s * (width / 2 - 0.5), 1.6, 0), Color3.fromRGB(150, 150, 152), Enum.Material.Concrete, "Rail")
		part(m, Vector3.new(1.3, 0.4, length), cf * CFrame.new(s * (width / 2 - 0.5), 3.3, 0), SNOW, Enum.Material.Snow, "RailSnow")
	end
	for _, zz in { -length / 4, length / 4 } do
		part(m, Vector3.new(width - 6, 20, 4), cf * CFrame.new(0, -12, zz), Color3.fromRGB(115, 115, 118), Enum.Material.Concrete, "Pillar")
	end
	m.Parent = parent
	return m
end

-- рельсы от a до b (Vector3 на земле)
function B.rails(parent, a, b)
	local m = Instance.new("Model")
	m.Name = "Rails"
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(a, b)
	for d = 2, len - 2, 4 do
		part(m, Vector3.new(8, 0.5, 1.2), cf * CFrame.new(0, 0.25, -d), Color3.fromRGB(85, 65, 50), Enum.Material.Wood, "Sleeper")
	end
	for _, x in { -2.5, 2.5 } do
		part(m, Vector3.new(0.4, 0.5, len), cf * CFrame.new(x, 0.75, -len / 2), Color3.fromRGB(110, 100, 95), Enum.Material.Metal, "Rail")
	end
	m.Parent = parent
	return m
end

-- товарный вагон
function B.wagon(parent, cf, color)
	local m = Instance.new("Model")
	m.Name = "Wagon"
	part(m, Vector3.new(9, 9, 30), cf * CFrame.new(0, 6.5, 0), color, Enum.Material.CorrodedMetal, "Body")
	part(m, Vector3.new(9.4, 0.5, 30.4), cf * CFrame.new(0, 11.25, 0), SNOW, Enum.Material.Snow, "RoofSnow")
	part(m, Vector3.new(4, 7, 0.3), cf * CFrame.new(0, 6, -4.6), Color3.new(color.R * 0.7, color.G * 0.7, color.B * 0.7), Enum.Material.Metal, "SideDoor").CFrame = cf * CFrame.new(4.6, 6, 0) * CFrame.Angles(0, math.rad(90), 0)
	for _, z in { -10, 10 } do
		part(m, Vector3.new(7, 2, 6), cf * CFrame.new(0, 1.5, z), Color3.fromRGB(35, 35, 35), Enum.Material.Metal, "Bogie")
	end
	m.Parent = parent
	return m
end

function B.container(parent, cf, color)
	local m = Instance.new("Model")
	m.Name = "Container"
	part(m, Vector3.new(8, 8.5, 20), cf * CFrame.new(0, 4.25, 0), color, Enum.Material.CorrodedMetal, "Body")
	part(m, Vector3.new(8.2, 0.4, 20.2), cf * CFrame.new(0, 8.7, 0), SNOW, Enum.Material.Snow, "RoofSnow")
	m.Parent = parent
	return m
end

function B.crate(parent, cf, s)
	s = s or 4
	part(parent, Vector3.new(s, s, s), cf * CFrame.new(0, s / 2, 0), Color3.fromRGB(140, 105, 65), Enum.Material.WoodPlanks, "Crate")
	part(parent, Vector3.new(s + 0.1, 0.3, s + 0.1), cf * CFrame.new(0, s + 0.1, 0), SNOW, Enum.Material.Snow, "CrateSnow")
end

function B.barrier(parent, cf)
	part(parent, Vector3.new(10, 3, 1.5), cf * CFrame.new(0, 1.5, 0), Color3.fromRGB(165, 165, 160), Enum.Material.Concrete, "Barrier")
	part(parent, Vector3.new(10.1, 0.3, 1.7), cf * CFrame.new(0, 3.1, 0), SNOW, Enum.Material.Snow, "BarrierSnow")
end

function B.fuelTank(parent, cf)
	part(parent, Vector3.new(26, 10, 10), cf * CFrame.new(0, 6, 0), Color3.fromRGB(200, 200, 195), Enum.Material.Metal, "FuelTank", Enum.PartType.Cylinder)
	for _, x in { -9, 9 } do
		part(parent, Vector3.new(2, 2, 8), cf * CFrame.new(x, 1, 0), Color3.fromRGB(90, 90, 90), Enum.Material.Concrete, "Stand")
	end
end

function B.snowPile(parent, pos, s)
	return B.blob(parent, Vector3.new(s * 1.6, s * 0.6, s), CFrame.new(pos) * CFrame.Angles(0, B.rng:NextNumber(0, 6.28), 0), SNOW, Enum.Material.Snow, "SnowPile")
end

function B.fishingHut(parent, cf, loot)
	local m = Instance.new("Model")
	m.Name = "FishingHut"
	local col = Color3.fromRGB(B.rng:NextInteger(120, 170), B.rng:NextInteger(60, 90), B.rng:NextInteger(40, 60))
	part(m, Vector3.new(8, 0.5, 8), cf * CFrame.new(0, 0.25, 0), Color3.fromRGB(110, 85, 60), Enum.Material.WoodPlanks, "Floor")
	local base = cf * CFrame.new(0, 0.5, 0)
	wall(m, base * CFrame.new(0, 0, -3.6), 8, 7, 0.8, col, Enum.Material.WoodPlanks, 3.5, 0, 6)
	wall(m, base * CFrame.new(0, 0, 3.6), 8, 7, 0.8, col, Enum.Material.WoodPlanks)
	wall(m, base * CFrame.new(-3.6, 0, 0) * CFrame.Angles(0, math.rad(90), 0), 6.4, 7, 0.8, col, Enum.Material.WoodPlanks, 2.5, 3, 5)
	wall(m, base * CFrame.new(3.6, 0, 0) * CFrame.Angles(0, math.rad(90), 0), 6.4, 7, 0.8, col, Enum.Material.WoodPlanks)
	part(m, Vector3.new(9, 0.6, 9), cf * CFrame.new(0, 7.8, 0), Color3.fromRGB(70, 60, 55), Enum.Material.CorrodedMetal, "Roof")
	part(m, Vector3.new(9.2, 0.6, 9.2), cf * CFrame.new(0, 8.4, 0), SNOW, Enum.Material.Snow, "RoofSnow")
	if loot then B.lootSpot(loot, (cf * CFrame.new(0, 2, 1)).Position) end
	m.Parent = parent
	return m
end

-- канатная дорога: опоры и тросы между точками
function B.skiLift(parent, points)
	local m = Instance.new("Model")
	m.Name = "SkiLift"
	local tops = {}
	for _, p in points do
		part(m, Vector3.new(1.6, 18, 1.6), CFrame.new(p + Vector3.new(0, 9, 0)), Color3.fromRGB(90, 95, 100), Enum.Material.Metal, "Pole")
		part(m, Vector3.new(10, 1, 1), CFrame.new(p + Vector3.new(0, 18, 0)), Color3.fromRGB(200, 60, 40), Enum.Material.Metal, "Crossbar")
		table.insert(tops, p + Vector3.new(0, 17.5, 0))
	end
	for i = 1, #tops - 1 do
		for _, x in { -4.5, 4.5 } do
			local a, b = tops[i] + Vector3.new(x, 0, 0), tops[i + 1] + Vector3.new(x, 0, 0)
			part(m, Vector3.new(0.25, 0.25, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), Color3.fromRGB(40, 40, 40), Enum.Material.Metal, "Cable")
		end
	end
	m.Parent = parent
	return m
end

-- готовая модель из ServerStorage.MapAssets
function B.asset(parent, name, pos, yaw, scale)
	local src = game:GetService("ServerStorage").MapAssets:FindFirstChild(name)
	if not src then return nil end
	local c = src:Clone()
	if scale and scale ~= 1 then c:ScaleTo(scale) end
	c:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw or 0, 0))
	c.Parent = parent
	return c
end

return B
