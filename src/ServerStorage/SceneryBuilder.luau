-- SceneryBuilder: мультяшные ёлки и машины для карты. Запускается только в редакторе; формы те же, что в GunBuilder.
-- SceneryBuilder.build("Pine", 16, toContent) — деталь шириной или длиной 16 стадов; готовые лежат в ServerStorage.SceneryModels.
-- SceneryBuilder.swap(old, template) ставит копию детали вместо старой модели карты.
local GunBuilder = require(script.Parent.GunBuilder)

local SceneryBuilder = {}
local SHAPES, COLORS = GunBuilder.Shapes, GunBuilder.Colors

COLORS.pine, COLORS.pine2 = { 46, 140, 96 }, { 34, 112, 84 }
COLORS.snow = { 240, 246, 255 }
COLORS.bark = { 122, 78, 52 }
COLORS.tire = { 40, 42, 52 }
COLORS.window = { 116, 190, 226 }

-- ёлка: tiers — ярусы { низ, верх, радиус }; снег лежит волнистой шапкой, из-под него видна хвоя
local function pine(trunk, tiers)
	local shapes = { { "turn", "bark", { -0.6, trunk * 1.25, 0.5, trunk, tiers[1][1] + 1, trunk * 0.8 }, 4, 0.06 } }
	for i, t in tiers do
		local low, high, r = t[1], t[2], t[3]
		local h = high - low
		table.insert(shapes, { "turn", i % 2 == 1 and "pine2" or "pine", { low + h * 0.14, r * 0.2, low, r * 0.94, low + h * 0.05, r, low + h * 0.55, r * 0.5 }, 5, 0.05 })
		table.insert(shapes, { "turn", "snow", { low + h * 0.3, r * 0.62, low + h * 0.3, r * 0.82, low + h * 0.37, r * 0.79, low + h * 0.6, r * 0.5, low + h * 0.97, r * 0.09, high, 0.01 }, 5, 0.12, h / r * 0.12 })
	end
	return shapes
end
SHAPES.Pine = pine(0.95, { { 4, 14, 8 }, { 9.5, 19, 6.4 }, { 15, 25, 4.6 } })
SHAPES.PineTall = pine(0.8, { { 4, 13, 6.2 }, { 9, 18, 5.3 }, { 14, 23, 4.3 }, { 19, 28, 3.3 }, { 24, 32, 2.2 } })

-- новогодняя ёлка для лобби: без снега, с шарами по краям ярусов, звездой и подарками под ней.
-- Одной сеткой не влезает в лимит Роблокса, поэтому шары отдельно: собери обе и сложи детали в одну модель
do
	local balls = {}
	local tree = { { "turn", "bark", { -0.6, 1.3, 0.5, 1.1, 6, 0.9 }, 4, 0.06 } }
	local paints = { "red", "yellow", "cyan", "orange", "white" }
	for i, t in { { 3.5, 12, 8 }, { 8.5, 16.5, 6.4 }, { 13, 21, 4.8 }, { 17.5, 26, 3.2 } } do
		local low, h, r = t[1], t[2] - t[1], t[3]
		table.insert(tree, { "turn", i % 2 == 1 and "pine2" or "pine", { low + h * 0.14, r * 0.2, low, r * 0.94, low + h * 0.05, r, low + h * 0.55, r * 0.5, t[2], 0.05 }, 5, 0.05 })
		local count = 11 - i * 2
		for k = 0, count - 1 do
			local a = (k + i * 0.4) / count * 2 * math.pi
			table.insert(balls, { "ball", paints[(k + i) % #paints + 1], 0.62, math.cos(a) * r * 0.97, low + h * 0.06, math.sin(a) * r * 0.97 })
			if k % 3 == 0 then
				local b = a + math.pi / count
				table.insert(balls, { "ball", paints[(k + i + 2) % #paints + 1], 0.45, math.cos(b) * r * 0.68, low + h * 0.42, math.sin(b) * r * 0.68 })
			end
		end
	end
	local star = {}
	for k = 0, 9 do
		local a, r = math.rad(90 + k * 36), k % 2 == 0 and 2 or 0.9
		table.insert(star, math.cos(a) * r)
		table.insert(star, 27.2 + math.sin(a) * r)
	end
	table.insert(tree, { "ex", "yellow", 0.6, 0.12, 0, star })
	for _, g in { { 5.6, 3, 1.5, "red2" }, { 4, -5, 1.9, "blue" }, { -5.5, 3.6, 1.7, "orange" }, { -3.6, -5.4, 1.3, "cyan" }, { 0.6, 6.6, 1.2, "yellow" } } do
		local x, side, s, paint = g[1], g[2], g[3], g[4]
		table.insert(tree, { "ex", paint, s * 2, 0.12, side, { x - s, 0, x + s, 0, x + s, s * 1.6, x - s, s * 1.6 } })
		table.insert(tree, { "ex", "white", s * 2.08, 0.04, side, { x - s * 0.2, 0, x + s * 0.2, 0, x + s * 0.2, s * 1.66, x - s * 0.2, s * 1.66 } })
		table.insert(tree, { "ex", "white", s * 0.4, 0.04, side, { x - s * 1.04, 0, x + s * 1.04, 0, x + s * 1.04, s * 1.66, x - s * 1.04, s * 1.66 } })
	end
	SHAPES.HolidayTree, SHAPES.HolidayBalls = tree, balls
end

local function circle(x, y, r)
	local out = {}
	for i = 0, 15 do
		local a = i / 16 * 2 * math.pi
		table.insert(out, x + math.cos(a) * r)
		table.insert(out, y + math.sin(a) * r)
	end
	return out
end

local function wheels(shapes, front, back, side)
	for _, x in { front, back } do
		table.insert(shapes, { "ex", "dark", side * 2 + 0.06, 0, 0, circle(x, 1.45, 1.75) })
		for _, s in { -side, side } do
			table.insert(shapes, { "ex", "tire", 1, 0.18, s, circle(x, 1.35, 1.35) })
			table.insert(shapes, { "ex", "light", 1.12, 0.06, s, circle(x, 1.35, 0.72) })
			table.insert(shapes, { "ex", "white", 1.2, 0.03, s, circle(x, 1.35, 0.25) })
		end
	end
	return shapes
end

local function sedan(paint)
	return wheels({
		{ "ex", paint, 6.6, 0.4, 0, { -8.3, 1.2, 8.2, 1.2, 8.5, 1.9, 8.2, 3, 4, 3.5, -5.6, 3.6, -8.2, 3.4, -8.5, 2.4 } },
		{ "ex", "window", 5.5, 0.15, 0, { -5.3, 3.3, 3.5, 3.3, 1.7, 5.4, -3.9, 5.4 } },
		{ "ex", paint, 5.7, 0.2, 0, { -4.3, 5.2, 2, 5.2, 1.7, 5.7, -3.9, 5.7 } },
		{ "ex", paint, 0.5, 0.05, 2.56, { 3.1, 3.4, 3.75, 3.4, 2, 5.35, 1.45, 5.35 } },
		{ "ex", paint, 0.5, 0.05, -2.56, { 3.1, 3.4, 3.75, 3.4, 2, 5.35, 1.45, 5.35 } },
		{ "ex", paint, 0.5, 0.05, 2.56, { -1.1, 3.4, -0.6, 3.4, -0.6, 5.35, -1.1, 5.35 } },
		{ "ex", paint, 0.5, 0.05, -2.56, { -1.1, 3.4, -0.6, 3.4, -0.6, 5.35, -1.1, 5.35 } },
		{ "ex", paint, 0.5, 0.05, 2.56, { -5.6, 3.4, -4.8, 3.4, -3.7, 5.35, -4.3, 5.35 } },
		{ "ex", paint, 0.5, 0.05, -2.56, { -5.6, 3.4, -4.8, 3.4, -3.7, 5.35, -4.3, 5.35 } },
		{ "ex", "snow", 5.4, 0.2, 0, { -4, 5.6, 1.6, 5.6, 1.1, 6.05, -1.5, 6.2, -3.6, 6 } },
		{ "ex", "snow", 5.6, 0.18, 0, { 4.3, 3.3, 7.6, 2.95, 7.2, 3.35, 4.9, 3.85 } },
		{ "ex", "snow", 5.4, 0.18, 0, { -7.9, 3.25, -6, 3.4, -6.1, 3.85, -7.6, 3.75 } },
		{ "ex", "light", 6.8, 0.14, 0, { 8.1, 1.15, 8.8, 1.15, 8.8, 1.75, 8.1, 1.75 } },
		{ "ex", "light", 6.8, 0.14, 0, { -8.8, 1.15, -8.1, 1.15, -8.1, 1.75, -8.8, 1.75 } },
		{ "ex", "dark", 2.8, 0.08, 0, { 8, 1.95, 8.55, 1.95, 8.45, 2.65, 8, 2.65 } },
		{ "ex", "yellow", 1.2, 0.1, 2.3, { 8, 1.95, 8.65, 1.95, 8.5, 2.75, 8, 2.75 } },
		{ "ex", "yellow", 1.2, 0.1, -2.3, { 8, 1.95, 8.65, 1.95, 8.5, 2.75, 8, 2.75 } },
		{ "ex", "red", 1.3, 0.1, 2.3, { -8.65, 2.2, -8, 2.2, -8, 2.9, -8.55, 2.9 } },
		{ "ex", "red", 1.3, 0.1, -2.3, { -8.65, 2.2, -8, 2.2, -8, 2.9, -8.55, 2.9 } },
		{ "ex", "dark", 6.66, 0, 0, { -0.9, 1.5, -0.8, 1.5, -0.8, 3.35, -0.9, 3.35 } },
		{ "ex", "light", 6.8, 0.05, 0, { 0, 2.8, 0.7, 2.8, 0.7, 3, 0, 3 } },
		{ "ex", "light", 6.8, 0.05, 0, { -3.4, 2.8, -2.7, 2.8, -2.7, 3, -3.4, 3 } },
	}, 5.1, -5.2, 3.0)
end

local function van(paint)
	return wheels({
		{ "ex", paint, 6.8, 0.45, 0, { -8.6, 1.2, 8.2, 1.2, 8.6, 1.9, 8.3, 3.5, 6, 4.1, 4.4, 6.9, -8.3, 7, -8.6, 6.4 } },
		{ "ex", "white", 6.86, 0.02, 0, { -8.4, 2.5, 8.3, 2.5, 8.25, 3.2, -8.4, 3.2 } },
		{ "ex", "window", 5.6, 0.05, 0, { 5.85, 4.1, 6.15, 4.1, 4.7, 6.6, 4.4, 6.6 } },
		{ "ex", "window", 6.9, 0.05, 0, { 1.6, 4, 5.2, 4, 4, 6.2, 1.6, 6.2 } },
		{ "ex", "window", 6.9, 0.05, 0, { -2.8, 4, 0.7, 4, 0.7, 6.2, -2.8, 6.2 } },
		{ "ex", "window", 6.9, 0.05, 0, { -7.4, 4, -3.7, 4, -3.7, 6.2, -7.4, 6.2 } },
		{ "ex", "snow", 6.3, 0.22, 0, { -8.1, 6.8, 4.2, 6.8, 3.7, 7.3, -2, 7.55, -7.7, 7.35 } },
		{ "ex", "snow", 5.6, 0.14, 0, { 6.3, 3.75, 8, 3.35, 7.7, 3.75, 6.5, 4.15 } },
		{ "ex", "light", 7, 0.14, 0, { 8.1, 1.15, 8.9, 1.15, 8.9, 1.8, 8.1, 1.8 } },
		{ "ex", "light", 7, 0.14, 0, { -8.9, 1.15, -8.2, 1.15, -8.2, 1.8, -8.9, 1.8 } },
		{ "ex", "yellow", 1.2, 0.1, 2.4, { 8, 2, 8.75, 2, 8.65, 2.95, 8, 2.95 } },
		{ "ex", "yellow", 1.2, 0.1, -2.4, { 8, 2, 8.75, 2, 8.65, 2.95, 8, 2.95 } },
		{ "ex", "red", 0.7, 0.1, 2.8, { -8.75, 2.2, -8.2, 2.2, -8.2, 3.6, -8.75, 3.6 } },
		{ "ex", "red", 0.7, 0.1, -2.8, { -8.75, 2.2, -8.2, 2.2, -8.2, 3.6, -8.75, 3.6 } },
		{ "ex", "dark", 6.88, 0, 0, { 1.1, 1.5, 1.2, 1.5, 1.2, 6.4, 1.1, 6.4 } },
		{ "ex", "light", 7, 0.05, 0, { 0.2, 3.4, 0.9, 3.4, 0.9, 3.6, 0.2, 3.6 } },
	}, 5.2, -5.4, 3.1)
end
SHAPES.CarRed, SHAPES.CarBlue, SHAPES.CarYellow = sedan("red2"), sedan("blue"), sedan("yellow")
SHAPES.VanGreen, SHAPES.VanOrange = van("green"), van("orange")

function SceneryBuilder.build(name, length, toContent)
	local fidelity = name:find("Pine") and Enum.CollisionFidelity.PreciseConvexDecomposition or Enum.CollisionFidelity.Hull
	local model = GunBuilder.build(name, length, toContent, fidelity)
	local part = model.Body
	part.Name = name
	part.CanCollide, part.CanQuery, part.Massless = true, true, false
	part.Parent = nil
	model:Destroy()
	return part
end

-- границы модели по осям мира
local function bounds(model)
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local cf, s = p.CFrame, p.Size / 2
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local half = Vector3.new(
				math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z,
				math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z,
				math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z)
			low, high = low:Min(cf.Position - half), high:Max(cf.Position + half)
		end
	end
	return low, high
end

-- turn — поворот вокруг вертикали; fit — подогнать высоту под старую модель (для ёлок)
function SceneryBuilder.swap(old, template, turn, fit)
	local low, high = bounds(old)
	local part = template:Clone()
	part.Name = old.Name
	if fit then part.Size *= (high.Y - low.Y) / part.Size.Y end
	part.CFrame = CFrame.new((low.X + high.X) / 2, low.Y + part.Size.Y / 2 - (fit and 0.3 or 0), (low.Z + high.Z) / 2) * CFrame.Angles(0, turn, 0)
	part.Anchored = true
	part.Parent = old.Parent
	old:Destroy()
	return part
end

return SceneryBuilder
