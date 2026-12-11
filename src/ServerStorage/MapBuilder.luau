-- MapBuilder: функции для постройки карты (дома, склады, деревья, укрытия, точки лута).
-- Используется только в редакторе, в игре не работает.
local B = {}
B.rng = Random.new(1337)

local function part(parent, size, cf, color, material, name)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Name = name or "Part"
	p.Parent = parent
	return p
end
B.part = part

-- стена: cf — центр низа стены, ось X вдоль стены; проём по центру (ширина, низ, верх)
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
	end
	if openTop < height then
		part(parent, Vector3.new(openW, height - openTop, thick), cf * CFrame.new(0, (openTop + height) / 2, 0), color, mat, "Wall")
	end
end
B.wall = wall

function B.lootSpot(folder, pos)
	local p = Instance.new("Part")
	p.Name = "LootSpot"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.Position = pos
	p.Parent = folder
end

-- данные для миникарты (невидимые)
function B.mapData(folder, name, size, cf)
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

-- дом: cf — центр пола, перед (дверь) смотрит в -Z
function B.house(parent, cf, w, d, floors, color, mat, loot)
	local m = Instance.new("Model")
	m.Name = "House"
	local H, T = 12, 1
	local floorColor = Color3.fromRGB(115, 95, 75)
	local roofColor = Color3.new(color.R * 0.55, color.G * 0.55, color.B * 0.55)
	part(m, Vector3.new(w, 1, d), cf * CFrame.new(0, 0.5, 0), floorColor, Enum.Material.WoodPlanks, "Floor")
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
		if f > 0 then
			-- перекрытие с дыркой под лестницу у правой стены
			part(m, Vector3.new(w - holeW - T, 1, d), base * CFrame.new(-(holeW + T) / 2, -0.5, 0), floorColor, Enum.Material.WoodPlanks, "Floor")
			local zHigh = zLow + run
			local stripLen = d / 2 - zHigh
			part(m, Vector3.new(holeW, 1, stripLen), base * CFrame.new(xs, -0.5, zHigh + stripLen / 2), floorColor, Enum.Material.WoodPlanks, "Floor")
			-- лестница-пандус с этажа ниже
			local low = (base * CFrame.new(xs, -H, zLow)).Position
			local high = (base * CFrame.new(xs, 0, zHigh)).Position
			local len = (high - low).Magnitude
			part(m, Vector3.new(holeW - 1, 1, len), CFrame.lookAt((low + high) / 2, high) * CFrame.new(0, -0.5, 0), Color3.fromRGB(90, 75, 60), Enum.Material.WoodPlanks, "Stairs")
		end
		if loot then
			B.lootSpot(loot, (base * CFrame.new(-w / 4, 1.5, -d / 6)).Position)
			B.lootSpot(loot, (base * CFrame.new(-w / 6, 1.5, d / 4)).Position)
		end
	end
	part(m, Vector3.new(w + 1, 1, d + 1), cf * CFrame.new(0, 1 + floors * H + 0.5, 0), roofColor, Enum.Material.Slate, "Roof")
	m.Parent = parent
	return m
end

-- склад: большой ангар с широкими воротами спереди (-Z)
function B.warehouse(parent, cf, w, d, h, color, loot)
	local m = Instance.new("Model")
	m.Name = "Warehouse"
	local T = 1.5
	local mat = Enum.Material.CorrodedMetal
	part(m, Vector3.new(w, 1, d), cf * CFrame.new(0, 0.5, 0), Color3.fromRGB(110, 110, 110), Enum.Material.Concrete, "Floor")
	local base = cf * CFrame.new(0, 1, 0)
	wall(m, base * CFrame.new(0, 0, -d / 2 + T / 2), w, h, T, color, mat, 16, 0, 13)
	wall(m, base * CFrame.new(0, 0, d / 2 - T / 2), w, h, T, color, mat, 8, 0, 10)
	local side = CFrame.Angles(0, math.rad(90), 0)
	wall(m, base * CFrame.new(-w / 2 + T / 2, 0, 0) * side, d - 2 * T, h, T, color, mat)
	wall(m, base * CFrame.new(w / 2 - T / 2, 0, 0) * side, d - 2 * T, h, T, color, mat)
	part(m, Vector3.new(w + 2, 1.5, d + 2), cf * CFrame.new(0, 1 + h + 0.75, 0), Color3.fromRGB(70, 75, 80), Enum.Material.Metal, "Roof")
	m.Parent = parent
	if loot then
		for _, off in { Vector3.new(-w / 3, 0, -d / 4), Vector3.new(w / 3, 0, -d / 4), Vector3.new(-w / 3, 0, d / 4), Vector3.new(w / 3, 0, d / 4) } do
			B.lootSpot(loot, (base * CFrame.new(off + Vector3.new(0, 1.5, 0))).Position)
		end
	end
	return m
end

local CONTAINER_COLORS = {
	Color3.fromRGB(160, 50, 40), Color3.fromRGB(40, 80, 150), Color3.fromRGB(50, 120, 60),
	Color3.fromRGB(190, 120, 40), Color3.fromRGB(110, 110, 115),
}
function B.container(parent, cf)
	local c = CONTAINER_COLORS[B.rng:NextInteger(1, #CONTAINER_COLORS)]
	return part(parent, Vector3.new(8, 8.5, 20), cf * CFrame.new(0, 4.25, 0), c, Enum.Material.CorrodedMetal, "Container")
end

function B.crate(parent, cf, s)
	s = s or 4
	return part(parent, Vector3.new(s, s, s), cf * CFrame.new(0, s / 2, 0), Color3.fromRGB(140, 105, 65), Enum.Material.WoodPlanks, "Crate")
end

function B.barrier(parent, cf)
	return part(parent, Vector3.new(10, 3, 1.5), cf * CFrame.new(0, 1.5, 0), Color3.fromRGB(165, 165, 160), Enum.Material.Concrete, "Barrier")
end

local CAR_COLORS = {
	Color3.fromRGB(150, 30, 30), Color3.fromRGB(30, 60, 120), Color3.fromRGB(200, 200, 200),
	Color3.fromRGB(30, 30, 30), Color3.fromRGB(80, 90, 60),
}
function B.car(parent, cf)
	local m = Instance.new("Model")
	m.Name = "Car"
	local c = CAR_COLORS[B.rng:NextInteger(1, #CAR_COLORS)]
	part(m, Vector3.new(6, 2.6, 12), cf * CFrame.new(0, 2.1, 0), c, Enum.Material.Metal, "Body")
	part(m, Vector3.new(5.6, 2.2, 6), cf * CFrame.new(0, 4.5, 0.5), Color3.fromRGB(40, 50, 60), Enum.Material.Glass, "Cabin")
	for _, x in { -2.6, 2.6 } do
		for _, z in { -3.8, 3.8 } do
			local wheel = part(m, Vector3.new(1, 2.4, 2.4), cf * CFrame.new(x, 1.2, z), Color3.fromRGB(20, 20, 20), Enum.Material.SmoothPlastic, "Wheel")
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	m.Parent = parent
	return m
end

function B.tree(parent, pos)
	local m = Instance.new("Model")
	m.Name = "Tree"
	local h = B.rng:NextNumber(10, 18)
	local trunk = part(m, Vector3.new(h, 1.8, 1.8), CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(95, 70, 45), Enum.Material.Wood, "Trunk")
	trunk.Shape = Enum.PartType.Cylinder
	local s = B.rng:NextNumber(9, 15)
	local g = B.rng:NextNumber(0.85, 1.1)
	local leaves = part(m, Vector3.new(s, s, s), CFrame.new(pos + Vector3.new(0, h + s * 0.25, 0)), Color3.fromRGB(math.floor(60 * g), math.floor(110 * g), math.floor(45 * g)), Enum.Material.Grass, "Leaves")
	leaves.Shape = Enum.PartType.Ball
	m.Parent = parent
	return m
end

function B.rock(parent, pos)
	local s = B.rng:NextNumber(3, 9)
	return part(parent, Vector3.new(s * B.rng:NextNumber(0.8, 1.6), s * 0.7, s), CFrame.new(pos + Vector3.new(0, s * 0.2, 0)) * CFrame.Angles(B.rng:NextNumber(-0.3, 0.3), B.rng:NextNumber(0, 6.28), B.rng:NextNumber(-0.3, 0.3)), Color3.fromRGB(115, 115, 110), Enum.Material.Slate, "Rock")
end

return B
