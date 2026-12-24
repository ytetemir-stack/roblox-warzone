-- PlaceBuilder: предметы и постройки, которые отличают места карты друг от друга. Запускается только в редакторе.
--   деревня — рынок с большой ёлкой, станция — локомотив, кран и пустые контейнеры, радар — военный лагерь,
--   озеро — вмёрзший корабль, лесопилка и туристический лагерь — новые места в лесу. Ещё четыре места и дороги — в OuterPlaces.
-- PlaceBuilder.model(name, toContent) — готовая сетка (лежат в ServerStorage.PlaceModels).
-- PlaceBuilder.build("ДЕРЕВНЯ") расставляет место в Map.Places; повторный запуск сначала убирает прежнее.
local SceneryBuilder = require(script.Parent.SceneryBuilder)
local FurnitureBuilder = require(script.Parent.FurnitureBuilder)
local GunBuilder = require(script.Parent.GunBuilder)

local PlaceBuilder = {}
local SHAPES, COLORS = GunBuilder.Shapes, GunBuilder.Colors
COLORS.army, COLORS.army2 = { 104, 124, 82 }, { 76, 94, 62 }
COLORS.canvas = { 158, 150, 108 }
COLORS.sand = { 214, 190, 140 }
COLORS.ice, COLORS.ice2 = { 176, 222, 248 }, { 136, 196, 236 }
COLORS.deep = { 40, 84, 128 }
COLORS.cut = { 236, 196, 138 }

---------------------------------------------------------------- модели; x вперёд, y вверх, размеры в стадах
local function box(color, width, side, x0, y0, x1, y1, bevel)
	bevel = bevel or 0.1
	if bevel < 0.06 then bevel = 0.02 end -- у мелочи скругление не видно, а треугольников с ним втрое больше
	return { "ex", color, width, bevel, side, { x0, y0, x1, y0, x1, y1, x0, y1 } }
end

local function circle(x, y, r, points)
	local out = {}
	for i = 0, (points or 16) - 1 do
		local a = i / (points or 16) * 2 * math.pi
		table.insert(out, x + math.cos(a) * r)
		table.insert(out, y + math.sin(a) * r)
	end
	return out
end

-- бревно вдоль x: светлые спилы чуть торчат из коры
local function log(shapes, x0, x1, y, side, r)
	table.insert(shapes, { "cyl", "bark", x0, x1, y, r, r, 0, side })
	table.insert(shapes, { "cyl", "cut", x0 - 0.06, x1 + 0.06, y, r * 0.78, r * 0.78, 0, side })
end

local function stall(main)
	local shapes = {
		box("wood", 9, 0, 1, 0, 2.6, 3, 0.12), box("wood2", 9.4, 0, 0.8, 2.9, 2.9, 3.3, 0.08), box("wood2", 8.6, 0, -2.6, 0, -2.2, 6, 0.05),
		box("wood", 2.4, 2.6, -2.1, 0, -0.4, 1.7, 0.08), box("wood", 2.4, -2.9, -2.1, 0, -0.4, 1.4, 0.08),
	}
	for _, s in { -4.5, 4.5 } do
		table.insert(shapes, box("wood2", 0.4, s, -2.6, 0, -2.2, 9.2, 0.05))
		table.insert(shapes, box("wood2", 0.4, s, 2.2, 0, 2.6, 7.8, 0.05))
	end
	for i = 0, 5 do -- полосатый навес
		local color = i % 2 == 0 and main or "white"
		local side = -4.25 + i * 1.7
		table.insert(shapes, { "ex", color, 1.7, 0, side, { -3, 9.3, 3.6, 7.3, 3.6, 7.6, -3, 9.6 } })
		table.insert(shapes, { "ex", color, 1.7, 0, side, { 3.45, 6.7, 3.65, 6.7, 3.65, 7.6, 3.45, 7.6 } })
	end
	table.insert(shapes, { "ex", "snow", 9.6, 0.15, 0, { -2.9, 9.5, 1.4, 8.2, 0.8, 8.75, -2.6, 9.95 } })
	for i = 0, 6 do -- товар на прилавке
		local color = ({ "red2", "orange", "yellow", "green", "red2", "cyan", "orange" })[i + 1]
		table.insert(shapes, { "ball", color, 0.42, 1.5, 3.65, -3.6 + i * 1.2 })
		table.insert(shapes, { "ball", color, 0.42, 2.2, 3.65, -3.4 + i * 1.2 })
	end
	return shapes
end
SHAPES.StallRed, SHAPES.StallBlue, SHAPES.StallGreen = stall("red2"), stall("blue"), stall("green")

SHAPES.Well = {
	{ "turn", "grey", { 0, 2.8, 2.9, 2.6, 3.1, 2.8, 3.3, 2.7, 3.3, 1.9, 1.6, 1.8, 1.6, 0.01 }, 7, 0.02 }, { "turn", "deep", { 1.7, 1.85, 1.75, 0.01 }, 1, 0 },
	{ "turn", "snow", { 3.2, 2.75, 3.55, 2.6, 3.6, 2.1, 3.25, 2 }, 5, 0.04 },
	box("wood2", 0.5, 2.3, -0.25, 2.8, 0.25, 8.4, 0.05), box("wood2", 0.5, -2.3, -0.25, 2.8, 0.25, 8.4, 0.05), box("wood", 5, 0, -0.25, 5.4, 0.25, 5.9, 0.05),
	{ "ex", "red2", 6.6, 0.08, 0, { -3.4, 7, 0, 9.4, 3.4, 7, 3.3, 6.6, 0, 8.9, -3.3, 6.6 } }, { "ex", "snow", 6.2, 0.12, 0, { -2.9, 7.5, 0, 9.5, 2.9, 7.5, 0, 10 } },
	{ "turn", "mid", { 4, 0.45, 4.9, 0.6, 4.95, 0.01 }, 1, 0 },
}

SHAPES.Fence = { box("wood2", 0.25, 0.25, -6, 0.9, 6, 1.35, 0.04), box("wood2", 0.25, 0.25, -6, 2.5, 6, 2.95, 0.04) }
for i = 0, 9 do
	local x = -5.4 + i * 1.2
	table.insert(SHAPES.Fence, { "ex", "wood", 0.25, 0.02, 0, { x - 0.4, -0.6, x + 0.4, -0.6, x + 0.4, 3.4, x, 4, x - 0.4, 3.4 } })
	table.insert(SHAPES.Fence, { "ex", "snow", 0.36, 0.02, 0, { x - 0.42, 3.3, x, 3.9, x + 0.42, 3.3, x + 0.3, 3.85, x, 4.25, x - 0.3, 3.85 } })
end

local function pile(length, r, base, rows)
	local shapes, step = {}, r * 1.74
	for row = 0, rows - 1 do
		for i = 0, base - 1 - row do
			local shift = ((row * 5 + i * 3) % 4 - 1.5) * r * 0.25
			log(shapes, -length / 2 + shift, length / 2 + shift, r + row * step, (i - (base - 1 - row) / 2) * r * 2, r)
		end
	end
	local top = r * 2 + (rows - 1) * step
	table.insert(shapes, { "ex", "snow", (base - rows) * r * 2 + r * 1.3, 0.25, 0, { -length * 0.42, top - r * 0.35, length * 0.42, top - r * 0.35, length * 0.36, top + r * 0.35, -length * 0.38, top + r * 0.35 } })
	return shapes
end
SHAPES.Woodpile, SHAPES.LogPile = pile(5, 0.6, 7, 4), pile(18, 1.25, 5, 3)

SHAPES.PlankStack = {}
for i = 0, 5 do
	table.insert(SHAPES.PlankStack, box(i % 2 == 0 and "cut" or "wood", 5 - i % 2 * 0.3, 0, -6 + i % 3 * 0.2, 0.5 + i * 0.72, 6 - i % 2 * 0.3, 1.1 + i * 0.72, 0.05))
	for _, x in { -4, 0, 4 } do table.insert(SHAPES.PlankStack, box("wood2", 4.6, 0, x - 0.2, i * 0.72, x + 0.2, 0.55 + i * 0.72, 0.03)) end
end
table.insert(SHAPES.PlankStack, box("snow", 4.4, 0, -5.4, 4.6, 5.3, 5.1, 0.22))

SHAPES.Sleigh = {
	{ "ex", "red2", 4.6, 0.2, 0, { -4.4, 1.6, 3.4, 1.6, 4.6, 2.6, 5, 4, 4, 3.6, 3, 2.9, -2, 2.9, -3.2, 5.8, -4.6, 6 } },
	{ "ex", "yellow", 0.3, 0.06, 1.9, { -5, 0, 5, 0, 6.2, 1.2, 6, 1.6, 4.8, 0.4, -5, 0.4 } }, { "ex", "yellow", 0.3, 0.06, -1.9, { -5, 0, 5, 0, 6.2, 1.2, 6, 1.6, 4.8, 0.4, -5, 0.4 } },
	{ "turn", "red", { 2.6, 1.6, 3.6, 2, 5, 1.7, 5.9, 0.7, 6.4, 1, 6.5, 0.01 }, 4, 0.06 }, { "turn", "white", { 5.75, 0.75, 5.8, 0.9, 6.1, 0.9, 6.15, 0.7 }, 1, 0 },
	box("blue", 1.5, 1.2, 2, 2.8, 3.4, 4.2), box("yellow", 1.54, 1.2, 2.55, 2.8, 2.85, 4.24, 0.02), box("green", 1.3, -1.1, 2, 2.8, 3.2, 3.8), box("white", 1.34, -1.1, 2.45, 2.8, 2.75, 3.84, 0.02),
}
for _, x in { -3, 0, 3 } do for _, s in { -1.9, 1.9 } do table.insert(SHAPES.Sleigh, box("yellow", 0.25, s, x - 0.15, 0.3, x + 0.15, 1.7, 0.04)) end end

SHAPES.Locomotive = {
	box("dark", 7.6, 0, -17, 1.9, 17, 3.2, 0.15), box("red2", 6.6, 0, 3, 3.1, 15.6, 9, 0.5), box("red2", 6.6, 0, -16, 3.1, -6, 9, 0.5),
	box("red2", 8.4, 0, -6.4, 3.1, 3.4, 12.6, 0.4), box("white", 6.7, 0, 3, 4.6, 15.7, 5.5, 0.05), box("white", 6.7, 0, -16.1, 4.6, -6, 5.5, 0.05), box("white", 8.5, 0, -6.45, 4.6, 3.45, 5.5, 0.05),
	box("window", 3, 2, 3.3, 9.4, 3.55, 11.6, 0.05), box("window", 3, -2, 3.3, 9.4, 3.55, 11.6, 0.05), box("window", 3, 2, -6.55, 9.4, -6.3, 11.6, 0.05), box("window", 3, -2, -6.55, 9.4, -6.3, 11.6, 0.05),
	box("window", 8.55, 0, -4.9, 8.4, -1.9, 11.4, 0.05), box("window", 8.55, 0, -1, 8.4, 2, 11.4, 0.05),
	box("snow", 8.2, 0, -6.1, 12.5, 3.1, 13.2, 0.3), box("snow", 6, 0, 4, 8.9, 14.8, 9.5, 0.25), box("snow", 6, 0, -15.4, 8.9, -7, 9.5, 0.25),
	{ "cyl", "yellow", 15.4, 15.95, 7.4, 0.85, 0.8, 0.1, 0 }, { "cyl", "white", 15.8, 16.05, 7.4, 0.6, 0.6, 0.05, 0 },
	box("yellow", 8, 0, 16.6, 1.5, 17.4, 3.4, 0.1), box("yellow", 8, 0, -17.4, 1.5, -16.6, 3.4, 0.1),
	{ "cyl", "dark", 17.2, 18.2, 2.5, 0.35, 0.6, 0.08, 2.4 }, { "cyl", "dark", 17.2, 18.2, 2.5, 0.35, 0.6, 0.08, -2.4 },
	{ "cyl", "dark", -18.2, -17.2, 2.5, 0.6, 0.35, 0.08, 2.4 }, { "cyl", "dark", -18.2, -17.2, 2.5, 0.6, 0.35, 0.08, -2.4 },
	{ "turn", "dark", { 12.4, 0.6, 14, 0.6, 14.1, 0.8, 14.4, 0.8, 14.45, 0.4 }, 1, 0 },
}
for i = 0, 4 do for _, x in { 6, -14 } do table.insert(SHAPES.Locomotive, box("dark", 6.75, 0, x + i * 1.2, 6.2, x + 0.6 + i * 1.2, 8, 0.03)) end end
for _, x in { -13.5, -9.5, 9.5, 13.5 } do
	for _, s in { -2.9, 2.9 } do
		table.insert(SHAPES.Locomotive, { "ex", "tire", 0.8, 0.02, s, circle(x, 1.5, 1.5) })
		table.insert(SHAPES.Locomotive, { "ex", "light", 0.9, 0.02, s, circle(x, 1.5, 0.8) })
	end
end

SHAPES.ArmyTruck = {
	box("dark", 5, 0, -10, 2, 10, 2.8, 0.1), { "ex", "army", 7, 0.3, 0, { 3.4, 2.4, 10.4, 2.4, 10.6, 5.4, 7.4, 5.9, 6.6, 8.8, 3.4, 8.9 } },
	{ "ex", "window", 5.8, 0.05, 0, { 7.3, 6, 7.6, 6, 6.8, 8.4, 6.5, 8.4 } }, { "ex", "window", 7.08, 0.03, 0, { 4.2, 6, 6.8, 6, 6.2, 8.2, 4.2, 8.2 } },
	box("army2", 7.4, 0, -10.6, 2.6, 2.8, 4.6, 0.12), { "ex", "canvas", 7.2, 0.35, 0, { -10.4, 4.5, 2.6, 4.5, 2.6, 10, -10.4, 10 } },
	box("canvas", 7.4, 0, -10.6, 4.5, -10.2, 10.2, 0.05), box("canvas", 7.4, 0, -4.1, 4.5, -3.7, 10.2, 0.05), box("canvas", 7.4, 0, 2.3, 4.5, 2.7, 10.2, 0.05),
	box("snow", 6.6, 0, -10, 9.9, 2.2, 10.6, 0.3), box("snow", 5.8, 0, 3.8, 8.7, 6.3, 9.2, 0.2), { "ex", "snow", 5.6, 0.15, 0, { 7.9, 5.6, 10.2, 5.3, 9.8, 5.8, 8.1, 6.1 } },
	box("dark", 7.2, 0, 10.3, 2, 10.9, 3, 0.1), box("dark", 3, 0, 10.4, 3.3, 10.72, 4.8, 0.05), box("yellow", 1, 2.6, 10.4, 3.6, 10.75, 4.6, 0.08), box("yellow", 1, -2.6, 10.4, 3.6, 10.75, 4.6, 0.08),
}
for _, x in { 7.4, -3.6, -8 } do
	for _, s in { -3, 3 } do
		table.insert(SHAPES.ArmyTruck, { "ex", "tire", 1.3, 0.2, s, circle(x, 1.8, 1.8, 14) })
		table.insert(SHAPES.ArmyTruck, { "ex", "army2", 1.4, 0.02, s, circle(x, 1.8, 0.85) })
	end
end

SHAPES.Sandbags = {}
for row = 0, 3 do
	local count = 5 - row % 2
	for i = 0, count - 1 do
		local side = (i - (count - 1) / 2) * 2.3
		for _, x in row < 2 and { -0.65, 0.65 } or { 0 } do
			table.insert(SHAPES.Sandbags, box((i + row) % 2 == 0 and "sand" or "canvas", 2.26, side, x - 0.75, row * 0.92, x + 0.75, 0.96 + row * 0.92, 0.38))
		end
	end
end
table.insert(SHAPES.Sandbags, box("snow", 7.4, 0, -0.6, 3.55, 0.6, 3.95, 0.18))

SHAPES.Hedgehog = {
	box("mid", 7.2, 0, -0.9, 2.3, -0.1, 3.1, 0.05), box("mid", 7.2, 0, 0.1, 2.3, 0.9, 3.1, 0.05), box("mid", 0.8, 0, -3.4, 2.3, 3.4, 3.1, 0.05),
	box("snow", 0.7, 0, -3, 3, 3, 3.25, 0.05),
}
SHAPES.Hedgehog[1].roll, SHAPES.Hedgehog[1].around = 0.8, 2.7
SHAPES.Hedgehog[2].roll, SHAPES.Hedgehog[2].around = -0.8, 2.7

SHAPES.Helicopter = {
	{ "ex", "army", 6, 0.9, 0, { -5, 3, -4, 1.6, 6, 1.6, 8.4, 2.8, 8.6, 3.8, 6.4, 6.6, 4.6, 7.4, -4.4, 7.4, -6, 6 } },
	{ "ex", "window", 5, 0.4, 0, { 5.6, 3.9, 8.75, 3.7, 6.7, 6.7, 5, 7.1 } }, { "ex", "window", 6.12, 0.05, 0, { 2.6, 4, 5, 4, 4.6, 6.4, 2.6, 6.4 } },
	{ "ex", "dark", 6.12, 0.05, 0, { -3, 2.2, 1.8, 2.2, 1.8, 6.6, -3, 6.6 } }, { "ex", "white", 6.16, 0, 0, circle(-4.1, 4.8, 0.7) },
	{ "ex", "army", 1.8, 0.3, 0, { -17.4, 5.4, -5, 4, -5, 6.9, -17.4, 6.5 } }, { "ex", "army2", 0.5, 0.08, 0, { -18.8, 5.2, -16.4, 5.4, -17.4, 9.6, -19, 9.8 } },
	box("army2", 5.6, 0, -16.6, 5.8, -15.2, 6.1, 0.05), { "ex", "light", 0.12, 0, 0.5, { -21.2, 7.6, -14.8, 7.6, -14.8, 8.1, -21.2, 8.1 } },
	{ "turn", "dark", { 7.2, 1.2, 8, 0.8, 9.2, 0.35, 9.4, 0.8, 9.7, 0.6, 9.75, 0.01 }, 1, 0 },
	box("dark", 1.1, 0, -13.5, 9.35, 13.5, 9.55, 0.03), box("dark", 27, 0, -0.55, 9.35, 0.55, 9.55, 0.03),
	box("snow", 4.4, 0, -4, 7.2, 4, 7.9, 0.25), { "ex", "snow", 1.5, 0.12, 0, { -15, 6.2, -7, 6.6, -7.4, 7.1, -14.6, 6.7 } },
}
for _, s in { -2.8, 2.8 } do
	table.insert(SHAPES.Helicopter, { "ex", "dark", 0.4, 0.08, s, { -5.5, 0, 5.5, 0, 6.8, 0.9, 6.5, 1.2, 5.2, 0.4, -5.5, 0.4 } })
	for _, x in { -3, 3.4 } do table.insert(SHAPES.Helicopter, box("dark", 0.3, s * 0.92, x - 0.2, 0.2, x + 0.2, 2.2, 0.03)) end
end

SHAPES.Dish = {
	{ "turn", "grey", { 0, 3.4, 0.8, 3.4, 0.9, 2.2, 1.1, 1.1, 8.4, 0.9, 8.6, 1.5, 10.4, 1.5, 10.5, 0.01 }, 1, 0 },
	{ "turn", "white", { 9.8, 0.4, 10.2, 3, 11.4, 5.6, 13.2, 7.6, 13.4, 7.4, 11.8, 5.4, 10.6, 2.8, 10.3, 0.01 }, 1, 0 },
	{ "turn", "red", { 13, 7.65, 13.1, 7.8, 13.5, 7.8, 13.55, 7.4 }, 1, 0 }, { "turn", "mid", { 10.2, 0.25, 15.4, 0.2, 15.5, 0.8, 16.4, 0.6, 16.5, 0.01 }, 1, 0 },
}
for i = 2, 4 do SHAPES.Dish[i].roll, SHAPES.Dish[i].around = -0.85, 9.6 end

SHAPES.RowBoat = {
	{ "body", "blue", 0.5, 0, { -6, 0.1, -5.8, 1.2, -4.6, 2, -1, 2.5, 2, 2.4, 4.6, 1.5, 6.2, 0.1 } }, { "body", "white", 0.5, 0, { -1.4, 2.45, -1.35, 2.58, -0.1, 2.58, 0, 2.45 } },
	{ "ex", "wood2", 0.4, 0.08, 0, { -5.6, 1.4, -4.6, 2.3, -1, 2.85, 2, 2.75, 4.6, 1.9, 5.9, 0.8, 5.9, 1.3, 4.7, 2.4, 2, 3.25, -1, 3.35, -4.6, 2.8, -5.7, 1.8 } },
	{ "ex", "snow", 2.2, 0.2, 0, { -4, 2.1, 2.6, 2.5, 2.2, 3, -3.6, 2.9 } },
}

SHAPES.IceBlock = {
	{ "ex", "ice", 5.4, 0.25, 0, { -3.6, -0.5, 2.6, -0.5, 1.8, 4.4, -0.6, 6, -2.8, 4.6 } }, { "ex", "ice2", 4.2, 0.25, 1.6, { 0.6, -0.5, 4.8, -0.5, 4.2, 2.6, 2.4, 3.8, 1, 3 } },
	{ "ex", "ice2", 3.2, 0.2, -2.6, { -5, -0.5, -0.6, -0.5, -1.6, 2.4, -3.8, 3.2 } }, { "ex", "snow", 4.4, 0.2, 0, { -2.4, 4.6, 1.4, 4.4, -0.6, 6.3 } },
}

SHAPES.IceHole = {
	{ "turn", "snow", { -0.2, 3, 0.35, 2.6, 0.5, 2, 0.1, 1.7 }, 5, 0.08 }, { "turn", "deep", { 0, 1.9, 0.12, 1.9, 0.13, 0.01 }, 1, 0 },
	box("orange", 1.6, 0, -5, 1.5, -3.4, 1.9, 0.12), box("wood2", 0.25, 0.55, -4.8, 0, -4.5, 1.6, 0.03), box("wood2", 0.25, -0.55, -4.8, 0, -4.5, 1.6, 0.03), box("wood2", 0.25, 0.55, -3.9, 0, -3.6, 1.6, 0.03), box("wood2", 0.25, -0.55, -3.9, 0, -3.6, 1.6, 0.03),
	{ "ex", "yellow", 0.14, 0, 0, { -3, 0.3, -2.8, 0.2, 0.2, 3.4, 0.1, 3.5 } }, { "ex", "dark", 0.05, 0, 0, { 0.08, 0.1, 0.14, 0.1, 0.14, 3.4, 0.08, 3.4 } },
}

local function tent(main, stripe)
	return {
		{ "ex", main, 10, 0.12, 0, { -4.6, 0, 4.6, 0, 0.3, 6.4, -0.3, 6.4 } }, { "ex", stripe, 1.4, 0.05, 2.6, { -4.75, 0, 4.75, 0, 0.3, 6.6, -0.3, 6.6 } }, { "ex", stripe, 1.4, 0.05, -2.6, { -4.75, 0, 4.75, 0, 0.3, 6.6, -0.3, 6.6 } },
		{ "ex", "dark", 10.12, 0.02, 0, { -1.7, 0, 1.7, 0, 0, 4.4 } }, { "ex", "snow", 9.6, 0.15, 0, { -1.7, 4.5, 0, 6.3, 1.7, 4.5, 0.4, 6.9, -0.4, 6.9 } },
	}
end
SHAPES.TentOrange, SHAPES.TentCyan = tent("orange", "yellow"), tent("cyan", "white")

SHAPES.Campfire = {
	{ "turn", "orange", { 0.3, 0.9, 0.9, 1, 1.9, 0.6, 3, 0.02 }, 4, 0.18 }, { "turn", "yellow", { 0.3, 0.7, 0.8, 1.05, 1.3, 0.75, 2, 0.02 }, 5, 0.16 },
}
for i = 0, 8 do
	local a = i / 9 * 2 * math.pi
	table.insert(SHAPES.Campfire, { "ball", i % 2 == 0 and "grey" or "mid", 0.62, math.cos(a) * 2.2, 0.3, math.sin(a) * 2.2 })
end
log(SHAPES.Campfire, -1.7, 1.7, 0.45, 0.5, 0.3)
log(SHAPES.Campfire, -1.7, 1.7, 0.45, -0.5, 0.3)
SHAPES.LogSeat = {}
log(SHAPES.LogSeat, -3.6, 3.6, 0.95, 0, 0.95)
table.insert(SHAPES.LogSeat, box("snow", 1, 0, -3.1, 1.7, 1.2, 2.05, 0.15))

-- корпус корабля: палуба на высоте 7, нос приподнят
local HULL = { -29, -7, -27, -8, 10, -8, 20, -6.4, 27, -3, 31, 0, 27, 3, 20, 6.4, 10, 8, -27, 8, -29, 7 }
SHAPES.ShipHull = { { "slab", "red2", -1, 3, HULL, 1.2 }, { "slab", "white", 3, 3.7, HULL, 0 }, { "slab", "deep", 3.7, 6.7, HULL, 0 }, { "slab", "wood", 6.7, 7, HULL, 0.05 } }
SHAPES.ShipRim = {
	{ "slab", "deep", 6.6, 10.2, { 20, -6.4, 27, -3, 31, 0, 30.2, 0, 26.6, -2.3, 19.7, -5.7 }, 0 }, { "slab", "deep", 6.6, 10.2, { 31, 0, 27, 3, 20, 6.4, 19.7, 5.7, 26.6, 2.3, 30.2, 0 }, 0 },
	{ "slab", "white", 10.2, 10.6, { 20, -6.5, 27, -3.1, 31.2, 0, 30, 0, 26.6, -2.2, 19.7, -5.6 }, 0 }, { "slab", "white", 10.2, 10.6, { 31.2, 0, 27, 3.1, 20, 6.5, 19.7, 5.6, 26.6, 2.2, 30, 0 }, 0 },
	box("deep", 14.6, 0, -29, 6.6, -28.4, 9.6, 0.05),
}
for _, side in { -1, 1 } do -- борта с проходом для трапа
	for _, part in side > 0 and { { -27, 4 }, { 10, 10 } } or { { -27, -16 }, { -10, 10 } } do
		if part[2] > part[1] then
			table.insert(SHAPES.ShipRim, box("deep", 0.6, side * 7.7, part[1], 6.6, part[2], 9.6, 0.05))
			table.insert(SHAPES.ShipRim, box("white", 0.8, side * 7.7, part[1], 9.6, part[2], 10, 0.05))
		end
	end
	table.insert(SHAPES.ShipRim, { "slab", "deep", 6.6, 9.9, { 10, side * 8, 20, side * 6.4, 19.8, side * 5.8, 10, side * 7.4 }, 0 })
end

-- ящик снабжения: хороший лут, стоит только за городом
SHAPES.Crate = {
	box("orange", 4.6, 0, -1.6, 0.2, 1.6, 2.2, 0.15), box("orange", 4.8, 0, -1.75, 2.2, 1.75, 3.1, 0.25), box("dark", 5, 0, -1.8, 2.05, 1.8, 2.35, 0.05),
	box("dark", 0.5, 1.6, -1.85, 0, 1.85, 3.2, 0.08), box("dark", 0.5, -1.6, -1.85, 0, 1.85, 3.2, 0.08), box("yellow", 0.9, 0, 1.6, 1.7, 1.95, 2.7, 0.08),
	box("white", 1.8, 0, -0.35, 3, 0.35, 3.2, 0.04), box("white", 0.7, 0, -0.9, 3, 0.9, 3.2, 0.04),
}

PlaceBuilder.Names = {
	"StallRed", "StallBlue", "StallGreen", "Well", "Fence", "Woodpile", "LogPile", "PlankStack", "Sleigh", "Locomotive", "ArmyTruck", "Sandbags", "Hedgehog",
	"Helicopter", "Dish", "RowBoat", "IceBlock", "IceHole", "TentOrange", "TentCyan", "Campfire", "LogSeat", "ShipHull", "ShipRim", "Crate",
}
PlaceBuilder.Precise = { StallRed = true, StallBlue = true, StallGreen = true, Well = true, Helicopter = true, Dish = true, Hedgehog = true, Sleigh = true, ShipRim = true, Locomotive = true, ArmyTruck = true, IceBlock = true, IceHole = true }

function PlaceBuilder.model(name, toContent)
	local fidelity = PlaceBuilder.Precise[name] and Enum.CollisionFidelity.PreciseConvexDecomposition or Enum.CollisionFidelity.Hull
	local model = GunBuilder.build(name, nil, toContent, fidelity)
	local part = model.Body
	part.Name = name
	part.CanCollide, part.CanQuery, part.Massless = true, true, false
	part.Parent = nil
	model:Destroy()
	if name == "Campfire" then
		part.CanCollide = false
		local fire = Instance.new("PointLight")
		fire.Color, fire.Range, fire.Brightness, fire.Shadows = Color3.fromRGB(255, 160, 80), 30, 2, false
		fire.Parent = part
	end
	return part
end

---------------------------------------------------------------- расстановка
local SNOW, WOOD, DARKWOOD = Color3.fromRGB(236, 241, 247), Color3.fromRGB(178, 118, 70), Color3.fromRGB(120, 78, 50)
local M = Enum.Material

local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.FilterDescendantsInstances = { workspace.Terrain }

local function ground(x, z)
	return workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -600, 0), onlyTerrain).Position.Y
end

local function at(x, z, turn, up)
	return CFrame.new(x, ground(x, z) + (up or 0), z) * CFrame.Angles(0, math.rad(turn or 0), 0)
end

-- угол, при котором перёд предмета в (x, z) смотрит на точку (tx, tz)
local function toward(x, z, tx, tz) return math.deg(math.atan2(x - tx, z - tz)) end

local function part(parent, name, size, cf, color, material, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material or M.SmoothPlastic
	p.Parent = parent
	return p
end

local function newModel(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- готовая сетка: низ детали стоит на высоте cf
local function mesh(parent, name, cf, sink)
	local storage = game:GetService("ServerStorage")
	local p = (storage.PlaceModels:FindFirstChild(name) or storage.FurnitureModels:FindFirstChild(name)):Clone()
	p.CFrame = cf * CFrame.new(0, p.Size.Y / 2 - (sink or 0), 0)
	p.Anchored = true
	p.Parent = parent
	return p
end

-- место ящика снабжения: LootServer ставит его в начале матча
local function supply(parent, cf)
	local s = part(parent, "SupplySpot", Vector3.one, cf * CFrame.new(0, 1.5, 0), Color3.new(1, 1, 1))
	s.Transparency = 1
	s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = false, false, false, false
end

local function glowLamp(parent, cf, range)
	local p = part(parent, "Lamp", Vector3.new(1.2, 0.5, 1.2), cf, Color3.fromRGB(255, 214, 140), M.Neon)
	p.CanCollide = false
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 200, 130), range or 18, 1.2
	l.Parent = p
end

-- пустой контейнер: можно пройти насквозь
local function container(parent, cf, color)
	local m = newModel(parent, "OpenContainer")
	local dark = color:Lerp(Color3.new(), 0.25)
	part(m, "Floor", Vector3.new(9, 0.4, 20), cf * CFrame.new(0, 0.2, 0), Color3.fromRGB(120, 92, 66), M.WoodPlanks)
	part(m, "Roof", Vector3.new(9, 0.4, 20), cf * CFrame.new(0, 9, 0), color, M.Metal)
	part(m, "RoofSnow", Vector3.new(9.2, 0.4, 20.2), cf * CFrame.new(0, 9.4, 0), SNOW, M.Snow)
	for _, s in { -1, 1 } do
		part(m, "Wall", Vector3.new(0.4, 8.6, 20), cf * CFrame.new(s * 4.3, 4.7, 0), color, M.Metal)
		for z = -8, 8, 4 do part(m, "Rib", Vector3.new(0.3, 8.6, 0.8), cf * CFrame.new(s * 4.6, 4.7, z), dark, M.Metal) end
		-- распахнутые створки
		part(m, "Door", Vector3.new(4.2, 8.4, 0.3), cf * CFrame.new(s * 4.5, 4.7, -10) * CFrame.Angles(0, math.rad(s * -110), 0) * CFrame.new(s * 2.1, 0, 0), dark, M.Metal)
	end
	return m
end

-- армейская палатка: проход насквозь, внутри ящики и койки
local function armyTent(parent, cf)
	local m = newModel(parent, "ArmyTent")
	local canvas, dark = Color3.fromRGB(112, 124, 84), Color3.fromRGB(86, 96, 64)
	part(m, "Floor", Vector3.new(16, 0.4, 24), cf * CFrame.new(0, 0.2, 0), Color3.fromRGB(120, 100, 76), M.WoodPlanks)
	for _, s in { -1, 1 } do
		part(m, "Wall", Vector3.new(0.4, 6, 24), cf * CFrame.new(s * 8, 3.2, 0), canvas, M.Fabric)
		local slope = CFrame.new(s * 4.1, 8.3, 0) * CFrame.Angles(0, 0, s * -math.atan(4.4 / 8.2))
		part(m, "Roof", Vector3.new(9.8, 0.4, 25), cf * slope, canvas, M.Fabric)
		part(m, "RoofSnow", Vector3.new(7, 0.4, 24), cf * slope * CFrame.new(s * -1, 0.4, 0), SNOW, M.Snow)
		for _, z in { -11.8, 11.8 } do
			part(m, "Flap", Vector3.new(4.6, 6, 0.4), cf * CFrame.new(s * 5.7, 3.2, z), dark, M.Fabric)
			part(m, "Flap", Vector3.new(0.4, 4.4, 8), cf * CFrame.new(s * 4, 8.3, z) * CFrame.Angles(0, math.rad(s * -90), 0), dark, M.Fabric, "WedgePart")
		end
		part(m, "Cot", Vector3.new(3, 1.2, 7), cf * CFrame.new(s * 6, 1, 4), dark, M.Fabric)
		part(m, "Pillow", Vector3.new(2.4, 0.5, 1.4), cf * CFrame.new(s * 6, 1.8, 6.6), SNOW, M.Fabric)
	end
	glowLamp(m, cf * CFrame.new(0, 9.4, 0), 22)
	return m
end

-- вышка: лестница сзади, наверху площадка с бортиком и крышей
local function watchtower(parent, cf)
	local m = newModel(parent, "Watchtower")
	for _, x in { -4, 4 } do
		for _, z in { -4, 4 } do part(m, "Leg", Vector3.new(0.9, 27, 0.9), cf * CFrame.new(x, 13, z), DARKWOOD, M.Wood) end
	end
	for _, s in { -4, 4 } do
		for _, tilt in { 1, -1 } do
			part(m, "Brace", Vector3.new(0.4, 0.6, 16), cf * CFrame.new(s, 9, 0) * CFrame.Angles(tilt * math.rad(60), 0, 0), WOOD, M.Wood)
		end
	end
	part(m, "Floor", Vector3.new(11, 0.8, 11), cf * CFrame.new(0, 17, 0), WOOD, M.WoodPlanks)
	for _, side in { { 0, -5.2, 11, 0.5 }, { -5.2, 0, 0.5, 11 }, { 5.2, 0, 0.5, 11 }, { -3.7, 5.2, 3.6, 0.5 }, { 3.7, 5.2, 3.6, 0.5 } } do
		part(m, "Rail", Vector3.new(side[3], 3.2, side[4]), cf * CFrame.new(side[1], 19, side[2]), WOOD, M.WoodPlanks)
	end
	part(m, "Roof", Vector3.new(12.4, 0.6, 12.4), cf * CFrame.new(0, 26.6, 0), Color3.fromRGB(86, 96, 64), M.WoodPlanks)
	part(m, "RoofSnow", Vector3.new(12, 0.7, 12), cf * CFrame.new(0, 27.2, 0), SNOW, M.Snow)
	local ladder = part(m, "Ladder", Vector3.new(2, 18, 2), cf * CFrame.new(0, 9, 6.6), DARKWOOD, M.Wood, "TrussPart")
	ladder.Style = Enum.Style.NoSupports
	glowLamp(m, cf * CFrame.new(0, 26, 0), 26)
	return m
end

-- закрытый контейнер — гладкий блок (Body 8×8.5×20): добавляем рёбра, раму и створки. Рёбра без коллизии
function PlaceBuilder.dressContainer(container)
	local body = container:FindFirstChild("Body")
	if not body or container:FindFirstChild("Trim") then return end
	local trim = Instance.new("Model")
	trim.Name = "Trim"
	local size = body.Size
	local dark, light = body.Color:Lerp(Color3.new(), 0.35), body.Color:Lerp(Color3.new(1, 1, 1), 0.12)
	local function add(sx, sy, sz, x, y, z, color)
		local p = part(trim, "Trim", Vector3.new(sx, sy, sz), body.CFrame * CFrame.new(x, y, z), color, Enum.Material.SmoothPlastic)
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	end
	local w, h, l = size.X / 2, size.Y / 2, size.Z / 2
	for _, side in { -1, 1 } do
		for i = -4, 4 do add(0.3, size.Y - 1.4, 1, side * w, 0, i * 2, light) end
		for _, y in { -h + 0.35, h - 0.35 } do add(0.5, 0.7, size.Z + 0.3, side * w, y, 0, dark) end
		for _, z in { -l, l } do add(0.8, size.Y, 0.8, side * (w - 0.2), 0, z, dark) end
	end
	for _, z in { -l, l } do
		for _, y in { -h + 0.35, h - 0.35 } do add(size.X, 0.7, 0.5, 0, y, z, dark) end
	end
	-- створки: щель и четыре запорные штанги
	add(0.2, size.Y - 1.4, 0.1, 0, 0, l + 0.02, dark)
	for _, x in { -2.8, -1.2, 1.2, 2.8 } do add(0.2, size.Y - 1.4, 0.3, x, 0, l + 0.05, Color3.fromRGB(205, 212, 222)) end
	for _, x in { -2, 2 } do add(1.8, 0.25, 0.35, x, -0.6, l + 0.1, Color3.fromRGB(205, 212, 222)) end
	trim.Parent = container
end

-- козловой кран над контейнерами
local function crane(parent, cf)
	local m = newModel(parent, "Crane")
	local yellow, dark = Color3.fromRGB(250, 190, 40), Color3.fromRGB(60, 64, 76)
	for _, x in { -22, 22 } do
		for _, s in { -1, 1 } do
			part(m, "Leg", Vector3.new(1.6, 31, 1.6), cf * CFrame.new(x, 15, s * 5) * CFrame.Angles(s * math.rad(-9), 0, 0), yellow, M.Metal)
		end
		part(m, "Foot", Vector3.new(3, 2, 18), cf * CFrame.new(x, 1, 0), dark, M.Metal)
		part(m, "Tie", Vector3.new(1, 1, 8), cf * CFrame.new(x, 16, 0), yellow, M.Metal)
	end
	part(m, "Beam", Vector3.new(58, 2.6, 2), cf * CFrame.new(0, 31, -2.4), yellow, M.Metal)
	part(m, "Beam", Vector3.new(58, 2.6, 2), cf * CFrame.new(0, 31, 2.4), yellow, M.Metal)
	part(m, "BeamSnow", Vector3.new(57, 0.5, 6), cf * CFrame.new(0, 32.5, 0), SNOW, M.Snow)
	part(m, "Trolley", Vector3.new(6, 3, 8), cf * CFrame.new(5, 28.6, 0), dark, M.Metal)
	part(m, "Cabin", Vector3.new(5, 5, 5), cf * CFrame.new(-17, 26.6, 0), Color3.fromRGB(214, 58, 52), M.SmoothPlastic)
	part(m, "Glass", Vector3.new(5.1, 2.4, 5.1), cf * CFrame.new(-17, 27.2, 0), Color3.fromRGB(116, 190, 226), M.SmoothPlastic)
	for _, x in { 2.6, 7.4 } do
		for _, z in { -8, 8 } do
			local top, low = cf * Vector3.new(5, 27.2, z / 8 * 2), cf * Vector3.new(x, 22.6, z)
			part(m, "Rope", Vector3.new(0.2, 0.2, (top - low).Magnitude), CFrame.lookAt((top + low) / 2, low), dark, M.Metal)
		end
	end
	part(m, "Cargo", Vector3.new(8, 8.5, 20), cf * CFrame.new(5, 18.4, 0), Color3.fromRGB(38, 166, 190), M.CorrodedMetal)
	return m
end

-- навес лесопилки с пилой
local function sawmill(parent, cf)
	local m = newModel(parent, "Sawmill")
	part(m, "Floor", Vector3.new(38, 1, 22), cf * CFrame.new(0, 0.1, 0), WOOD, M.WoodPlanks)
	for _, x in { -18, 0, 18 } do
		for _, z in { -10, 10 } do part(m, "Post", Vector3.new(1.2, 13, 1.2), cf * CFrame.new(x, 6.5, z), DARKWOOD, M.Wood) end
	end
	for _, s in { -1, 1 } do
		local slope = CFrame.new(0, 15.6, s * 5.8) * CFrame.Angles(s * math.atan(5 / 11.6), 0, 0)
		part(m, "Roof", Vector3.new(42, 0.7, 13.4), cf * slope, Color3.fromRGB(170, 62, 48), M.WoodPlanks)
		part(m, "RoofSnow", Vector3.new(41, 0.6, 10), cf * slope * CFrame.new(0, 0.6, s * -1.2), SNOW, M.Snow)
	end
	part(m, "Wall", Vector3.new(16, 8, 0.8), cf * CFrame.new(-9.5, 4.6, 10), WOOD, M.WoodPlanks)
	part(m, "Wall", Vector3.new(0.8, 5, 12), cf * CFrame.new(18, 3, 4), WOOD, M.WoodPlanks)
	-- стол с диском и бревном
	part(m, "Table", Vector3.new(16, 3, 5), cf * CFrame.new(2, 2.1, -1), Color3.fromRGB(92, 100, 118), M.Metal)
	local blade = part(m, "Blade", Vector3.new(0.3, 5, 5), cf * CFrame.new(4, 4.2, -1) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(200, 208, 220), M.Metal)
	blade.Shape = Enum.PartType.Cylinder
	local trunk = part(m, "Trunk", Vector3.new(9, 2.2, 2.2), cf * CFrame.new(-1.6, 4.7, -1), Color3.fromRGB(122, 78, 52), M.Wood)
	trunk.Shape = Enum.PartType.Cylinder
	glowLamp(m, cf * CFrame.new(-8, 13, 0), 24)
	glowLamp(m, cf * CFrame.new(10, 13, 0), 24)
	return m
end

-- корабль: палуба, рубка с входом с кормы, мачта и два трапа со льда
local function ship(parent, cf)
	local m = newModel(parent, "Ship")
	local DECK = 7
	mesh(m, "ShipHull", cf * CFrame.new(0, 0, -1), 1)
	local rim = mesh(m, "ShipRim", cf)
	rim.CFrame = cf * CFrame.new(0, 6.6 + rim.Size.Y / 2, -1)
	local deck = cf * CFrame.new(0, DECK, 0)
	local white, red, glass = Color3.fromRGB(236, 240, 246), Color3.fromRGB(214, 58, 52), Color3.fromRGB(116, 190, 226)
	-- рубка: x −5..5, z 6..20 (корма в сторону +Z)
	local function wall(size, pos) part(m, "Wall", size, deck * CFrame.new(pos), white, M.WoodPlanks) end
	for _, s in { -1, 1 } do
		wall(Vector3.new(0.6, 3.6, 14), Vector3.new(s * 5, 1.8, 13))
		wall(Vector3.new(0.6, 2.4, 14), Vector3.new(s * 5, 7.8, 13))
		wall(Vector3.new(0.6, 3, 2), Vector3.new(s * 5, 5.1, 7))
		wall(Vector3.new(0.6, 3, 2), Vector3.new(s * 5, 5.1, 13))
		wall(Vector3.new(0.6, 3, 2), Vector3.new(s * 5, 5.1, 19))
		wall(Vector3.new(3, 9, 0.6), Vector3.new(s * 3.8, 4.5, 20))
	end
	wall(Vector3.new(4.6, 1.8, 0.6), Vector3.new(0, 8.1, 20))
	wall(Vector3.new(10.6, 3.6, 0.6), Vector3.new(0, 1.8, 6))
	wall(Vector3.new(10.6, 2.4, 0.6), Vector3.new(0, 7.8, 6))
	wall(Vector3.new(1.4, 3, 0.6), Vector3.new(0, 5.1, 6))
	part(m, "Roof", Vector3.new(12.4, 0.7, 16), deck * CFrame.new(0, 9.3, 13), red, M.WoodPlanks)
	part(m, "RoofSnow", Vector3.new(11.6, 0.6, 15.2), deck * CFrame.new(0, 9.9, 13), SNOW, M.Snow)
	local funnel = part(m, "Funnel", Vector3.new(7, 4, 4), deck * CFrame.new(0, 13, 15) * CFrame.Angles(0, 0, math.rad(90)), red, M.SmoothPlastic)
	funnel.Shape = Enum.PartType.Cylinder
	local band = part(m, "FunnelBand", Vector3.new(1.4, 4.2, 4.2), deck * CFrame.new(0, 14.6, 15) * CFrame.Angles(0, 0, math.rad(90)), white, M.SmoothPlastic)
	band.Shape = Enum.PartType.Cylinder
	part(m, "Wheel", Vector3.new(4, 1.4, 1.6), deck * CFrame.new(0, 2.6, 7.4), Color3.fromRGB(120, 78, 50), M.Wood)
	glowLamp(m, deck * CFrame.new(0, 8.8, 13), 20)
	-- мачта со стрелой и флажками
	part(m, "Mast", Vector3.new(1, 30, 1), deck * CFrame.new(0, 15, -8), DARKWOOD, M.Wood)
	part(m, "Boom", Vector3.new(0.7, 0.7, 18), deck * CFrame.new(0, 9, 0) * CFrame.Angles(math.rad(12), 0, 0), DARKWOOD, M.Wood)
	for i, color in { red, Color3.fromRGB(255, 200, 48), glass, red, Color3.fromRGB(74, 158, 88), Color3.fromRGB(255, 200, 48) } do
		part(m, "Flag", Vector3.new(0.15, 1.6, 1.8), deck * CFrame.new(0, 29 - i * 3, -8 - i * 3.2), color, M.Fabric).CanCollide = false
	end
	local a, b = deck * Vector3.new(0, 30, -8), deck * Vector3.new(0, 4, -29)
	part(m, "Rope", Vector3.new(0.2, 0.2, (a - b).Magnitude), CFrame.lookAt((a + b) / 2, b), Color3.fromRGB(60, 64, 76), M.Fabric).CanCollide = false
	-- укрытия на палубе
	for _, c in { { -4, -14, 4 }, { 3.6, -19, 3 }, { 4.4, 0, 3.6 }, { -5, 24, 3 } } do
		part(m, "Crate", Vector3.new(c[3], c[3], c[3]), deck * CFrame.new(c[1], c[3] / 2, c[2]) * CFrame.Angles(0, c[2], 0), WOOD, M.WoodPlanks)
	end
	-- трапы: правый у z = −7, левый у z = 13; проёмы оставлены в бортах модели ShipRim
	for _, t in { { 1, -7 }, { -1, 13 } } do
		local top, low = cf * Vector3.new(t[1] * 7.6, DECK, t[2]), cf * Vector3.new(t[1] * 22, -0.3, t[2])
		local dir = CFrame.lookAt((top + low) / 2, top)
		part(m, "Gangway", Vector3.new(4.6, 0.5, (top - low).Magnitude), dir * CFrame.new(0, -0.25, 0), WOOD, M.WoodPlanks)
	end
	return m
end

local function sign(parent, cf, text)
	local m = newModel(parent, "Sign")
	for _, x in { -5, 5 } do part(m, "Post", Vector3.new(0.6, 9, 0.6), cf * CFrame.new(x, 4.5, 0), DARKWOOD, M.Wood) end
	local board = part(m, "Board", Vector3.new(13, 3.4, 0.5), cf * CFrame.new(0, 8, 0), Color3.fromRGB(44, 92, 160), M.SmoothPlastic)
	part(m, "BoardSnow", Vector3.new(13.2, 0.5, 0.9), cf * CFrame.new(0, 9.9, 0), SNOW, M.Snow)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.SizingMode, gui.PixelsPerStud = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
		gui.Parent = board
		local label = Instance.new("TextLabel")
		label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		label.Font, label.TextScaled, label.Text = Enum.Font.GothamBlack, true, text
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Parent = gui
	end
end

local RED, BLUE, GREEN, ORANGE = Color3.fromRGB(200, 62, 52), Color3.fromRGB(52, 104, 190), Color3.fromRGB(74, 150, 96), Color3.fromRGB(236, 132, 48)

PlaceBuilder.Places = {
	["ДЕРЕВНЯ"] = function(f)
		local cx, cz = -334, 357
		local tree = mesh(f, "XmasTree", at(cx, cz))
		tree.Size *= 4.6
		tree.CFrame = at(cx, cz) * CFrame.new(0, tree.Size.Y / 2 - 0.2, 0)
		tree.Name = "BigTree"
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 210, 120), 45, 1.4
		light.Parent = tree
		for _, s in { { "StallRed", -366, 343 }, { "StallBlue", -369, 361 }, { "StallGreen", -301, 366 }, { "StallRed", -299, 347 }, { "StallBlue", -356, 379 } } do
			mesh(f, s[1], at(s[2], s[3], toward(s[2], s[3], cx, cz)))
		end
		mesh(f, "Well", at(-312, 384))
		mesh(f, "Sleigh", at(-316, 340, 70))
		for _, p in { { -384, 262, 0 }, { -283, 262, 90 }, { -281, 312, 0 }, { -379, 397, 0 }, { -253, 393, 0 }, { -395, 341, 90 }, { -347, 262, 90 } } do mesh(f, "Woodpile", at(p[1], p[2], p[3])) end
		-- заборы вдоль дворов
		for i = 0, 3 do
			mesh(f, "Fence", at(-296 + i * 12, 332, 90))
			mesh(f, "Fence", at(-382 - i * 12, 303, 90))
			mesh(f, "Fence", at(-322 + i * 12, 272, 90))
			mesh(f, "Fence", at(-300, 385 + i * 12, 0))
			mesh(f, "Fence", at(-372, 384 + i * 12, 0))
		end
		supply(f, at(-334, 343))
		supply(f, at(-372, 266))
	end,
	["СТАНЦИЯ"] = function(f)
		mesh(f, "Locomotive", CFrame.new(420, 3, 300))
		crane(f, at(336, 270, 0))
		container(f, at(318, 294, 0), ORANGE)
		container(f, at(352, 288, 0), GREEN)
		container(f, at(312, 254, 90), BLUE)
		container(f, at(356, 250, 0), RED)
		container(f, at(385, 262, 35), ORANGE)
		container(f, at(384, 432, 0), BLUE)
		container(f, at(350, 462, 90), GREEN)
		container(f, at(452, 380, 20), RED)
		sign(f, at(398, 312, 90), "СТАНЦИЯ")
		sign(f, at(398, 372, 90), "СТАНЦИЯ")
		for _, p in { { 372, 285, 20 }, { 340, 308, 0 }, { 388, 400, 60 }, { 350, 420, 0 }, { 312, 322, 90 }, { 445, 440, 0 } } do mesh(f, "PlankStack", at(p[1], p[2], p[3])) end
		for _, p in { { 360, 385, 0 }, { 345, 390, 40 }, { 300, 415, 90 }, { 400, 470, 0 } } do mesh(f, "Sandbags", at(p[1], p[2], p[3])) end
		supply(f, at(318, 294, 90, 0.4))
		supply(f, at(452, 380, 110, 0.4))
		supply(f, at(340, 270))
	end,
	["РАДАР"] = function(f)
		local pad = part(f, "Helipad", Vector3.new(0.5, 34, 34), at(380, -283) * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(96, 102, 116), M.Concrete)
		pad.Shape = Enum.PartType.Cylinder
		for _, h in { { -4, 0, 2, 14 }, { 4, 0, 2, 14 }, { 0, 0, 7, 2 } } do
			part(f, "PadMark", Vector3.new(h[3], 0.1, h[4]), at(380, -283, 0, 0.4) * CFrame.new(h[1], 0, h[2]), Color3.fromRGB(255, 200, 48))
		end
		mesh(f, "Helicopter", at(380, -283, 25, 0.35))
		armyTent(f, at(372, -408))
		armyTent(f, at(398, -410))
		watchtower(f, at(318, -302, -90))
		watchtower(f, at(450, -386, 0))
		watchtower(f, at(462, -290, 180))
		mesh(f, "Dish", at(455, -314, 40))
		mesh(f, "Dish", at(322, -400, -30))
		mesh(f, "ArmyTruck", at(322, -350, 80))
		mesh(f, "ArmyTruck", at(436, -372, 10))
		mesh(f, "ArmyTruck", at(352, -355, -20))
		for _, p in { { 304, -316, 90 }, { 304, -345, 90 }, { 392, -330, 0 }, { 406, -322, 60 }, { 384, -372, 90 }, { 420, -338, 20 }, { 385, -392, 0 }, { 432, -318, 0 }, { 356, -312, 0 }, { 345, -340, 90 }, { 412, -392, 60 } } do mesh(f, "Sandbags", at(p[1], p[2], p[3])) end
		for _, p in { { 290, -322, 20 }, { 283, -337, 60 }, { 278, -329, 0 }, { 375, -345, 40 }, { 430, -350, 10 } } do mesh(f, "Hedgehog", at(p[1], p[2], p[3])) end
		supply(f, at(372, -402, 0, 0.4))
		supply(f, at(318, -302, 0, 17.4))
		supply(f, at(380, -300))
	end,
	["ОЗЕРО"] = function(f)
		local cf = CFrame.new(-328, ground(-328, -322) + 0.2, -322) * CFrame.Angles(0, math.rad(55), 0)
		ship(f, cf)
		for i, p in { { -380, -330 }, { -290, -370 }, { -345, -365 }, { -310, -280 }, { -375, -285 }, { -260, -330 }, { -395, -355 }, { -330, -250 }, { -270, -265 }, { -292, -322 }, { -350, -300 }, { -255, -370 }, { -365, -385 } } do
			mesh(f, "IceBlock", at(p[1], p[2], i * 77), 0.3)
		end
		for i, p in { { -360, -332 }, { -398, -300 }, { -282, -355 }, { -276, -300 }, { -312, -248 }, { -342, -272 }, { -334, -398 } } do mesh(f, "IceHole", at(p[1], p[2], i * 50)) end
		for _, p in { { -248, -300, 20 }, { -250, -277, 70 }, { -238, -308, 100 }, { -385, -372, 30 } } do mesh(f, "RowBoat", at(p[1], p[2], p[3]), 2) end
		supply(f, cf * CFrame.new(0, 7, -21))
		supply(f, cf * CFrame.new(-2, 7, 11) * CFrame.Angles(0, math.rad(90), 0))
	end,
	["ЛЕСОПИЛКА"] = function(f)
		sawmill(f, at(103, -468, 0, 0.3))
		for _, p in { { 68, -490, 90 }, { 46, -495, 90 }, { 60, -470, 0 }, { 142, -468, 0 }, { 84, -424, 60 } } do mesh(f, "LogPile", at(p[1], p[2], p[3])) end
		for _, p in { { 84, -447, 0 }, { 96, -443, 0 }, { 106, -443, 90 }, { 152, -450, 20 }, { 74, -460, 90 }, { 40, -462, 0 } } do mesh(f, "PlankStack", at(p[1], p[2], p[3])) end
		for _, p in { { 44, -428, 0 }, { 72, -432, 90 } } do mesh(f, "Woodpile", at(p[1], p[2], p[3])) end
		mesh(f, "ArmyTruck", at(28, -480, 60)).Name = "Truck"
		sign(f, at(18, -452, 90), "ЛЕСОПИЛКА")
		supply(f, at(108, -462, 0, 0.9))
		supply(f, at(80, -474))
	end,
	["ЛАГЕРЬ"] = function(f)
		local cx, cz = -426, -56
		mesh(f, "Campfire", at(cx, cz))
		for i = 0, 3 do
			local a = math.rad(45 + i * 90)
			local x, z = cx + math.cos(a) * 7.5, cz + math.sin(a) * 7.5
			mesh(f, "LogSeat", at(x, z, toward(x, z, cx, cz) + 90))
		end
		for i, name in { "TentOrange", "TentCyan", "TentOrange", "TentCyan", "TentOrange" } do
			local a = math.rad(i * 62 - 150)
			local x, z = cx + math.cos(a) * 23, cz + math.sin(a) * 21
			mesh(f, name, at(x, z, toward(x, z, cx, cz) + 90))
		end
		for _, p in { { -448, -34, 30 }, { -406, -80, 0 } } do mesh(f, "LogPile", at(p[1], p[2], p[3])) end
		mesh(f, "Woodpile", at(-438, -76, 20))
		mesh(f, "RowBoat", at(-394, -28, 40), 2)
		sign(f, at(-420, -12, 0), "ЛАГЕРЬ")
		supply(f, at(-414, -64, 30))
	end,
}

-- ставит место заново и возвращает список чужих деталей, которые мешают (деревья, дома), чтобы поправить координаты
function PlaceBuilder.build(name)
	local map = workspace.Map
	local places = map:FindFirstChild("Places") or Instance.new("Folder")
	places.Name = "Places"
	places.Parent = map
	local old = places:FindFirstChild(name)
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = places
	PlaceBuilder.Places[name](folder)

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder, map.LootSpots, workspace.Terrain }
	local clashes = {}
	for _, p in folder:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide then
			for _, hit in workspace:GetPartBoundsInBox(p.CFrame, p.Size - Vector3.one * 0.6, params) do
				if hit.CanCollide then
					local top = hit
					while top.Parent and top.Parent ~= map and top.Parent.Parent ~= map and top.Parent.Parent ~= places do top = top.Parent end
					clashes[("%s(%d,%d) x %s(%d,%d)"):format(p.Name, p.Position.X, p.Position.Z, top.Name, hit.Position.X, hit.Position.Z)] = true
				end
			end
		end
	end
	return clashes
end

-- для OuterPlaces: там остальные места карты, собранные из тех же деталей
PlaceBuilder.Tools = {
	box = box, circle = circle, log = log, ground = ground, at = at, toward = toward, part = part, newModel = newModel, mesh = mesh,
	supply = supply, glowLamp = glowLamp, sign = sign, SNOW = SNOW, WOOD = WOOD, DARKWOOD = DARKWOOD,
}

return PlaceBuilder
