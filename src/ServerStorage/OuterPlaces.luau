-- OuterPlaces: ферма, заправка, упавший самолёт, горнолыжка и всё, что стоит вдоль дорог. Запускается только в редакторе.
-- Дополняет PlaceBuilder: require(OuterPlaces) возвращает его же, но с новыми моделями и местами.
-- PlaceBuilder.build("ФЕРМА") ставит место, PlaceBuilder.build("ДОРОГИ") — столбы, щиты и остановки.
-- Полы домов называются Floor, а сами дома — Barn, GasShop, PlaneBody, Lodge: по ним LootSpotBuilder раскладывает лут внутри.
local PlaceBuilder = require(script.Parent.PlaceBuilder)
local GunBuilder = require(script.Parent.GunBuilder)
local SHAPES, COLORS = GunBuilder.Shapes, GunBuilder.Colors
local T = PlaceBuilder.Tools
local box, circle, at, part, newModel, mesh, supply, glowLamp = T.box, T.circle, T.at, T.part, T.newModel, T.mesh, T.supply, T.glowLamp
local SNOW, WOOD, DARKWOOD = T.SNOW, T.WOOD, T.DARKWOOD
local M = Enum.Material

COLORS.hay, COLORS.hay2 = { 232, 190, 92 }, { 204, 156, 66 }
COLORS.soot = { 62, 58, 62 }
COLORS.barn = { 186, 56, 46 }

---------------------------------------------------------------- модели; x вперёд, y вверх, размеры в стадах
local function wheel(shapes, x, side, r, width, rim)
	table.insert(shapes, { "ex", "tire", width, 0.15, side, circle(x, r, r, 16) })
	table.insert(shapes, { "ex", rim or "light", width + 0.1, 0.02, side, circle(x, r, r * 0.55, 12) })
end

SHAPES.Tractor = {
	{ "ex", "green", 3.2, 0.3, 0, { 0.6, 3, 7.2, 3, 7.6, 3.6, 7.4, 6, 0.6, 6.6 } }, box("dark", 2.4, 0, 7.3, 3.4, 7.8, 5.6, 0.08), box("yellow", 3.26, 0, 1.2, 4.4, 7.3, 4.8, 0.02),
	box("dark", 2.6, 0, -5, 2.4, 7, 3.4, 0.1), box("green", 5, 0, -5, 3.3, 0.6, 5, 0.2),
	box("window", 4.2, 0, -4.2, 5, 0.3, 9.2, 0.1), box("green", 5, 0, -4.8, 9.2, 0.9, 9.9, 0.2), box("snow", 4.6, 0, -4.5, 9.8, 0.6, 10.3, 0.2),
	{ "turn", "dark", { 6.2, 0.28, 9.4, 0.28, 9.5, 0.4, 9.9, 0.4, 9.95, 0.01 }, 1, 0 },
	box("yellow", 0.7, 1.1, 7.5, 5, 7.9, 5.7, 0.06), box("yellow", 0.7, -1.1, 7.5, 5, 7.9, 5.7, 0.06),
}
for _, s in { -2.2, 2.2 } do table.insert(SHAPES.Tractor, box("green", 0.4, s, -4.4, 5, -4, 9.3, 0.04)) end
for _, s in { -3.2, 3.2 } do
	wheel(SHAPES.Tractor, -2.6, s, 2.9, 1.6, "yellow")
	wheel(SHAPES.Tractor, 5.6, s * 0.86, 1.7, 1, "yellow")
	table.insert(SHAPES.Tractor, { "ex", "green", 1.9, 0.1, s, { -5.8, 4.6, -5, 6, -3.4, 6.5, -1.4, 6.3, 0.2, 5, 0, 4.7, -1.6, 5.9, -3.4, 6.1, -4.8, 5.6, -5.5, 4.4 } })
end
-- труба стоит на капоте, а не в середине трактора
SHAPES.Tractor[9] = box("dark", 0.55, 0, 4.4, 6, 4.95, 9.6, 0.1)

SHAPES.HayRoll = { { "ex", "hay", 5, 0.35, 0, circle(0, 2.7, 2.8, 20) }, { "ex", "hay2", 5.06, 0, 0, circle(0, 2.7, 1.9, 16) }, { "ex", "hay", 5.1, 0, 0, circle(0, 2.7, 1.2, 12) },
	{ "ex", "hay2", 0.4, 0, 1.4, circle(0, 2.7, 2.86, 20) }, { "ex", "hay2", 0.4, 0, -1.4, circle(0, 2.7, 2.86, 20) },
	{ "ex", "snow", 4.4, 0.15, 0, { -1.7, 4.9, 1.6, 5, 0.9, 5.7, -0.9, 5.8 } } }

SHAPES.HayStack = {}
for row = 0, 2 do -- тюки лесенкой: можно запрыгнуть
	for i = 0, 2 - row do
		for _, s in { -3.05, 0, 3.05 } do
			local x = -4.4 + i * 4.4
			table.insert(SHAPES.HayStack, box((i + row + (s == 0 and 1 or 0)) % 2 == 0 and "hay" or "hay2", 3, s, x - 2.15, row * 2.4, x + 2.15, 2.36 + row * 2.4, 0.22))
		end
	end
end
table.insert(SHAPES.HayStack, box("snow", 8.4, 0, -6.2, 7.1, -2.6, 7.5, 0.18))
table.insert(SHAPES.HayStack, box("snow", 8.2, 0, 2.5, 2.3, 6.2, 2.7, 0.18))

SHAPES.Silo = {
	{ "turn", "light", { 0, 6.4, 1.2, 6.4, 1.25, 6, 28, 6 }, 1, 0 }, { "turn", "barn", { 28, 6.3, 28.6, 6.3, 31.4, 4.6, 33, 2.2, 33.4, 0.01 }, 1, 0 },
	{ "turn", "snow", { 30.6, 5.4, 32.2, 4.3, 33.6, 2, 34, 0.01 }, 5, 0.06 }, box("dark", 0.9, 0, 5.8, 1, 6.5, 28.4, 0.1), box("barn", 2.8, 0, 5.7, 1.4, 6.3, 6, 0.1),
}
for i = 1, 5 do table.insert(SHAPES.Silo, { "turn", "mid", { i * 4.8, 6, i * 4.8 + 0.05, 6.16, i * 4.8 + 0.4, 6.16, i * 4.8 + 0.45, 6 }, 1, 0 }) end

-- колесо ветряка: лопасти в плоскости xy
SHAPES.WindWheel = { { "ex", "red2", 0.9, 0.1, 0, circle(0, 0, 0.9, 12) }, { "ex", "dark", 0.3, 0, 0.1, { 0, -0.2, 0.1, -0.2, 0.1, 0.2, 0, 0.2 } } }
for i = 0, 11 do
	table.insert(SHAPES.WindWheel, { "ex", i % 3 == 0 and "red2" or "white", 0.25, 0, 0, { -0.35, 0.8, 0.35, 0.8, 0.95, 6.4, -0.75, 6.4 }, roll = i / 12 * 2 * math.pi, around = 0 })
end

SHAPES.Trough = { box("wood", 3, 0, -4, 0.8, 4, 2.2, 0.1), box("ice", 2.5, 0, -3.7, 2, 3.7, 2.3, 0.02), box("wood2", 3.3, 0, -3.3, 0, -2.7, 2.45, 0.05), box("wood2", 3.3, 0, 2.7, 0, 3.3, 2.45, 0.05) }

-- фронтон амбара (ломаная крыша) и шале (острая); широкая сторона вдоль x
SHAPES.BarnGable = {
	{ "ex", "barn", 0.8, 0, 0, { -15.4, 0, 15.4, 0, 9, 7.6, 0, 11.2, -9, 7.6 } }, { "ex", "white", 1, 0, 0, { -2.6, 1.6, 2.6, 1.6, 2.6, 6.6, -2.6, 6.6 } }, { "ex", "barn", 1.1, 0, 0, { -2.1, 2.1, 2.1, 2.1, 2.1, 6.1, -2.1, 6.1 } },
	{ "ex", "white", 1.2, 0, 0, { -2.2, 1.9, -1.7, 1.9, 2.2, 6.3, 1.7, 6.3 } }, { "ex", "white", 1.2, 0, 0, { 1.7, 1.9, 2.2, 1.9, -1.7, 6.3, -2.2, 6.3 } },
}
SHAPES.LodgeGable = { { "ex", "wood", 0.8, 0, 0, { -13, 0, 13, 0, 0, 9 } }, { "ex", "cream", 1, 0, 0, circle(0, 3.4, 2, 16) }, { "ex", "window", 1.1, 0, 0, circle(0, 3.4, 1.6, 16) }, box("cream", 1.2, 0, -0.15, 1.8, 0.15, 5, 0), box("cream", 1.2, 0, -1.6, 3.25, 1.6, 3.55, 0) }

SHAPES.FuelPump = {
	box("mid", 2.6, 0, -1.4, 0, 1.4, 0.5, 0.05), box("red2", 2.2, 0, -1, 0.5, 1, 6.2, 0.2), box("white", 2.24, 0, -1.04, 2, 1.04, 3, 0.02), box("dark", 1.6, 0, -1.08, 4, 1.08, 5.6, 0.03), box("cyan", 1.2, 0, -1.12, 4.8, 1.12, 5.3, 0),
	box("white", 2.5, 0, -1.2, 6.2, 1.2, 7.2, 0.15), box("snow", 2.2, 0, -1, 7.1, 1, 7.5, 0.12), box("dark", 0.4, 1.35, -0.3, 2.6, 0.3, 4.6, 0.05), box("dark", 0.4, -1.35, -0.3, 2.6, 0.3, 4.6, 0.05),
}
SHAPES.TireStack = {}
for i = 0, 3 do
	local r = i == 2 and 1.75 or 1.85
	table.insert(SHAPES.TireStack, { "turn", "tire", { i * 1.1, r * 0.8, 0.15 + i * 1.1, r, 0.9 + i * 1.1, r, 1.05 + i * 1.1, r * 0.8, 1.06 + i * 1.1, r * 0.5 }, 1, 0 })
end
table.insert(SHAPES.TireStack, { "turn", "snow", { 4.3, 1.5, 4.6, 1.3, 4.8, 0.7, 4.85, 0.01 }, 3, 0.08 })

SHAPES.TankTruck = {
	box("dark", 4.6, 0, -13, 2.2, 13, 3, 0.1), { "ex", "blue", 7, 0.35, 0, { 6.6, 2.4, 13.2, 2.4, 13.4, 5.8, 12.4, 10, 6.6, 10.4 } }, { "ex", "window", 6, 0.05, 0, { 13.3, 6.2, 13.7, 6.2, 12.8, 9.4, 12.4, 9.4 } },
	{ "ex", "window", 7.08, 0.03, 0, { 9, 6.2, 12.6, 6.2, 11.8, 9.2, 9, 9.2 } }, box("white", 7.1, 0, 6.5, 4.4, 13.4, 5.1, 0.02), box("dark", 7.2, 0, 13.2, 2, 13.9, 3.2, 0.1),
	box("yellow", 1, 2.6, 13.2, 3.6, 13.65, 4.4, 0.08), box("yellow", 1, -2.6, 13.2, 3.6, 13.65, 4.4, 0.08), box("snow", 6, 0, 7, 10.2, 12, 10.8, 0.25),
	{ "cyl", "white", -13.4, 5.8, 6.9, 3.7, 3.7, 0.7, 0 }, { "cyl", "red2", -9.4, -7.6, 6.9, 3.76, 3.76, 0, 0 }, { "cyl", "red2", 0.2, 2, 6.9, 3.76, 3.76, 0, 0 },
	{ "ex", "snow", 3.6, 0.25, 0, { -12.4, 10.1, 5, 10.1, 4.4, 10.9, -11.8, 10.9 } }, box("dark", 1.6, 0, -4.4, 10.4, -2.8, 11.3, 0.1),
}
for _, x in { 10, -6.4, -10.6 } do for _, s in { -3, 3 } do wheel(SHAPES.TankTruck, x, s, 1.9, 1.3) end end

-- самолёт того же вида, что возит игроков, только крупнее и вдребезги
SHAPES.PlaneNose = {
	{ "body", "white", 0, 0, { 0, 6.3, 5, 6.1, 9, 5.1, 12, 3.6, 13.6, 2.2, 14.4, 0.02 } }, { "cyl", "orange", 0.6, 2.2, 0, 6.34, 6.3, 0, 0 }, { "body", "soot", 0, 0, { 11.8, 3.8, 13.6, 2.4, 14.5, 0.02 } },
	{ "ex", "window", 7, 0.1, 0, { 5.6, 2, 9.9, 1.6, 8.6, 4.6, 5.6, 5.8 } }, { "ex", "white", 0.5, 0.05, 0, { 5.4, 2, 10, 1.6, 8.7, 4.8, 5.4, 6 } }, { "ex", "snow", 5, 0.3, 0, { 0.4, 5.6, 5.2, 5.4, 4.8, 6.4, 0.6, 6.7 } },
}
SHAPES.PlaneTail = {
	{ "body", "white", 0, 0, { -20, 0.02, -19.6, 1.2, -12, 3.6, -5, 5.6, 0, 6.3 } }, { "cyl", "orange", -2.4, -0.8, 0, 6, 6.2, 0, 0 },
	{ "ex", "orange", 0.9, 0.2, 0, { -21.4, 15, -16.8, 15, -9, 4, -19.4, 1.6 } }, { "ex", "white", 1, 0.1, 0, { -21.5, 15.2, -16.4, 15.2, -17.8, 13, -21.1, 13 } },
	{ "slab", "orange", 1.6, 2.4, { -19.6, 0, -19.8, 13, -16.4, 13, -11, 0 }, 0.1 }, { "slab", "orange", 1.6, 2.4, { -11, 0, -13.4, -7, -15, -5.6, -16.2, -8, -18.9, -6.6, -19.6, 0 }, 0.1 },
}
SHAPES.PlaneWing = {
	{ "slab", "white", 0, 1.3, { -5, 0, -4.4, 26, 1.4, 26, 5, 0, 3, -1.4, 1, 0.4, -1.6, -1.8, -3, 0.2 }, 0.3 }, { "slab", "orange", -0.05, 1.36, { -4.4, 22, -4.3, 26.2, 1.4, 26.2, 2, 22 }, 0.2 },
	{ "cyl", "mid", -3, 8, -0.4, 2.1, 2.1, 0.5, 9 }, { "cyl", "yellow", 6.4, 7.2, -0.4, 2.16, 2.16, 0.05, 9 }, { "ex", "soot", 0.7, 0.05, 9, { 8, -0.9, 8.4, -0.9, 9.6, 3.6, 9.2, 3.8 } }, { "slab", "snow", 1.2, 1.8, { -3.6, 3, -3.2, 20, 0.6, 20, 2.8, 3 }, 0 },
}
SHAPES.PlaneEngine = {
	{ "cyl", "mid", -4, 3, 2.2, 1.9, 2.2, 0.4, 0 }, { "cyl", "yellow", 1.4, 2.2, 2.2, 2.26, 2.26, 0.05, 0 }, { "cyl", "soot", -4.4, -3.2, 2.2, 1.3, 1.8, 0.1, 0 }, { "cyl", "yellow", 2.9, 4.6, 2.2, 1, 0.4, 0.2, 0 },
	{ "ex", "dark", 0.7, 0.05, 0, { 3.4, 2.2, 3.9, 2.2, 4.2, 7, 3.7, 7.2 } }, { "ex", "dark", 5.4, 0.05, 1.6, { 3.4, 1.9, 3.8, 1.9, 3.8, 2.5, 3.4, 2.5 } }, { "ex", "snow", 2.4, 0.2, 0, { -3, 4, 1, 4.2, 0.6, 4.8, -2.6, 4.7 } },
}
SHAPES.PlaneSeats = {}
for _, s in { -1.25, 1.25 } do
	for _, b in { box("blue", 2.2, s, -1, 1.2, 1.2, 1.9, 0.2), box("blue", 2.2, s, -1.5, 1.4, -0.7, 5, 0.2), box("cream", 1.5, s, -1.6, 4.2, -0.6, 5.1, 0.12), box("mid", 0.3, s, -0.8, 0, 0.8, 1.3, 0.03) } do table.insert(SHAPES.PlaneSeats, b) end
end
table.insert(SHAPES.PlaneSeats, box("mid", 0.3, 0, -1, 2.6, 1, 2.9, 0.05))
SHAPES.Luggage = {
	box("red2", 3, 0, -1, 0, 1, 2.2, 0.2), box("orange", 2.6, 0.2, -0.9, 2.2, 0.9, 3.9, 0.2), box("dark", 0.9, 0.2, -0.2, 3.8, 0.2, 4.3, 0.05), box("blue", 1.2, 2.4, -1.2, 0, 1.4, 2.8, 0.2), box("dark", 1.24, 2.4, -0.5, 0, -0.2, 2.84, 0),
	box("yellow", 2.4, -0.4, 1.4, 0, 3, 1.4, 0.2), box("cream", 3.04, 0, -0.2, 0, 0.2, 2.24, 0),
}

SHAPES.Snowcat = {
	{ "ex", "red2", 6, 0.3, 0, { -2.6, 3.4, 6, 3.4, 6.6, 5, 5.4, 9.6, -2.2, 9.8 } }, { "ex", "window", 5.2, 0.05, 0, { 6.2, 5.6, 6.65, 5.6, 5.7, 9, 5.3, 9 } }, { "ex", "window", 6.08, 0.03, 0, { -1.6, 5.8, 5.2, 5.8, 4.6, 8.8, -1.6, 8.8 } },
	box("dark", 6.4, 0, -8, 2.6, 6.4, 3.5, 0.1), box("red2", 6, 0, -8, 3.4, -2.8, 4.4, 0.1), box("orange", 1.2, 0, 0, 9.8, 1.4, 10.5, 0.2), box("snow", 5, 0, -7.6, 4.3, -3.2, 5, 0.25),
	{ "ex", "yellow", 12, 0.05, 0, { 8.6, 0.2, 9.3, 0, 8.9, 1.8, 9.4, 3.8, 8.7, 3.6, 8.3, 1.8 } }, box("dark", 0.6, 1.8, 5.6, 1.6, 8.6, 2.2, 0.05), box("dark", 0.6, -1.8, 5.6, 1.6, 8.6, 2.2, 0.05),
}
for _, s in { -3.6, 3.6 } do
	table.insert(SHAPES.Snowcat, { "ex", "tire", 2.6, 0.1, s, { -8.4, 1.6, -7, 0, 5.4, 0, 7, 1.6, 5.8, 3, -7.4, 3 } })
	for _, x in { -6, -3, 0, 3, 5 } do table.insert(SHAPES.Snowcat, { "ex", "light", 2.7, 0, s, circle(x, 1.5, 0.95, 10) }) end
end

SHAPES.SkiRack = { box("wood2", 9, 0, -0.2, 3, 0.2, 3.5, 0.05), box("wood2", 0.4, 4.3, -1, 0, 1, 0.4, 0.05), box("wood2", 0.4, -4.3, -1, 0, 1, 0.4, 0.05), box("wood2", 0.4, 4.3, -0.2, 0, 0.2, 3.4, 0.05), box("wood2", 0.4, -4.3, -0.2, 0, 0.2, 3.4, 0.05) }
for i = 0, 7 do
	local color = ({ "red2", "cyan", "yellow", "orange" })[i // 2 % 4 + 1]
	table.insert(SHAPES.SkiRack, { "ex", color, 0.42, 0.03, -3.6 + i * 0.52 + (i // 2) * 0.5, { 0.9, 0, 1.1, 0, 0.35, 6, 0.6, 6.7, 0.4, 6.8, 0.1, 6 } })
end

SHAPES.SnowCannon = {
	{ "cyl", "yellow", -1.8, 2.6, 5, 1.7, 1.9, 0.15, 0 }, { "cyl", "dark", 2.5, 2.7, 5, 1.6, 1.6, 0, 0 }, { "cyl", "white", 2, 2.4, 5, 1.94, 1.94, 0, 0 }, { "cyl", "mid", -2.6, -1.6, 5, 0.9, 1.4, 0.2, 0 }, box("mid", 0.8, 0, -0.4, 0.8, 0.4, 3.6, 0.05),
	box("mid", 4.4, 0, -0.4, 0.4, 0.4, 1, 0.05), box("mid", 0.7, 0, -3.4, 0.4, 2.4, 1, 0.05), box("orange", 1.6, 1.8, -1.6, 1, -0.2, 2.8, 0.1),
}
wheel(SHAPES.SnowCannon, 0, 2.3, 1, 0.6)
wheel(SHAPES.SnowCannon, 0, -2.3, 1, 0.6)

SHAPES.SlalomRed = { { "turn", "red", { -1, 0.18, 7.4, 0.14, 7.45, 0.01 }, 1, 0 }, box("red", 5, 2.6, -0.06, 3.6, 0.06, 6.2, 0), box("white", 5.02, 2.6, -0.08, 4.6, 0.08, 5.2, 0), box("red", 0.3, 5.1, -0.15, -1, 0.15, 7.4, 0) }
SHAPES.SlalomBlue = { { "turn", "blue", { -1, 0.18, 7.4, 0.14, 7.45, 0.01 }, 1, 0 }, box("blue", 5, 2.6, -0.06, 3.6, 0.06, 6.2, 0), box("white", 5.02, 2.6, -0.08, 4.6, 0.08, 5.2, 0), box("blue", 0.3, 5.1, -0.15, -1, 0.15, 7.4, 0) }

SHAPES.LiftChair = {
	box("mid", 0.3, 0, -0.15, 2.4, 0.15, 9.6, 0.03), box("mid", 5.6, 0, -0.15, 2.4, 0.15, 2.7, 0.03), box("wood", 5.4, 0, -0.2, 0, 1.9, 0.35, 0.05), box("wood", 5.4, 0, -0.5, 0.3, -0.15, 2.6, 0.05), box("snow", 4.8, 0, 0, 0.3, 1.7, 0.6, 0.1),
	box("dark", 0.25, 2.75, -0.3, 0, 1.6, 1.3, 0.03), box("dark", 0.25, -2.75, -0.3, 0, 1.6, 1.3, 0.03),
}

SHAPES.Snowman = {
	{ "ball", "snow", 2.3, 0, 1.9, 0 }, { "ball", "snow", 1.65, 0, 4.9, 0 }, { "ball", "snow", 1.2, 0, 7.1, 0 }, { "cyl", "orange", 1, 2.5, 7.1, 0.28, 0.03, 0, 0 }, { "ball", "dark", 0.17, 1.05, 7.55, 0.42 }, { "ball", "dark", 0.17, 1.05, 7.55, -0.42 },
	{ "ball", "dark", 0.2, 1.6, 5.3, 0 }, { "ball", "dark", 0.2, 1.65, 4.6, 0 }, { "turn", "red2", { 5.9, 1.25, 5.95, 1.45, 6.4, 1.45, 6.45, 1.1 }, 1, 0 }, box("red2", 0.7, 0.8, 1.1, 4.2, 1.6, 6.2, 0.08),
	{ "turn", "dark", { 8, 1.6, 8.05, 1.7, 8.25, 1.7, 8.3, 1.05, 9.8, 1.1, 9.85, 0.01 }, 1, 0 }, { "turn", "red2", { 8.35, 1.1, 8.36, 1.14, 8.75, 1.15, 8.76, 1.1 }, 1, 0 }, box("wood2", 7.6, 0, -0.12, 5.4, 0.12, 5.7, 0.02),
}

SHAPES.PowerPole = {
	{ "turn", "wood2", { -1.5, 0.6, 26, 0.42, 26.05, 0.01 }, 1, 0 }, box("wood", 9, 0, -0.3, 23, 0.3, 23.7, 0.05), box("wood", 6, 0, -0.3, 20.4, 0.3, 21, 0.05), box("snow", 8.6, 0, -0.32, 23.7, 0.32, 24, 0.05),
}
for _, p in { { 4, 23.7 }, { -4, 23.7 }, { 2.6, 21 }, { -2.6, 21 } } do table.insert(SHAPES.PowerPole, box("cyan", 0.4, p[1], -0.2, p[2], 0.2, p[2] + 0.9, 0.08)) end

SHAPES.RoadArrow = { box("mid", 0.3, 0, -0.15, -0.5, 0.15, 9, 0.03), { "ex", "blue", 0.25, 0.03, 0.2, { -3.4, 6, 3, 6, 4.4, 7.2, 3, 8.4, -3.4, 8.4 } }, { "ex", "white", 0.3, 0, 0.2, { -2.6, 6.95, 1.8, 6.95, 1.8, 6.4, 3.4, 7.2, 1.8, 8, 1.8, 7.45, -2.6, 7.45 } }, { "ex", "snow", 0.5, 0.05, 0.2, { -3.4, 8.3, 3, 8.3, 2.8, 8.7, -3.2, 8.7 } } }
SHAPES.SnowDrift = { { "turn", "snow", { -1.2, 5.6, 0.4, 5, 1.8, 3.6, 2.8, 2, 3.2, 0.01 }, 3, 0.12 } }

local NAMES = {
	"Tractor", "HayRoll", "HayStack", "Silo", "WindWheel", "Trough", "BarnGable", "LodgeGable", "FuelPump", "TireStack", "TankTruck", "PlaneNose", "PlaneTail", "PlaneWing", "PlaneEngine",
	"PlaneSeats", "Luggage", "Snowcat", "SkiRack", "SnowCannon", "SlalomRed", "SlalomBlue", "LiftChair", "Snowman", "PowerPole", "RoadArrow", "SnowDrift",
}
PlaceBuilder.OuterNames = NAMES
for _, name in NAMES do table.insert(PlaceBuilder.Names, name) end
for _, name in { "Tractor", "HayStack", "PlaneTail", "PlaneWing", "PlaneEngine", "Snowcat", "SnowCannon", "Snowman", "TankTruck", "SkiRack", "RoadArrow" } do PlaceBuilder.Precise[name] = true end

---------------------------------------------------------------- постройки
local RED, WHITE, DARK, GLASS = Color3.fromRGB(186, 56, 46), Color3.fromRGB(236, 240, 246), Color3.fromRGB(60, 64, 76), Color3.fromRGB(116, 190, 226)
local CONCRETE, YELLOW, ORANGE, BLUE = Color3.fromRGB(150, 156, 168), Color3.fromRGB(255, 200, 48), Color3.fromRGB(255, 128, 36), Color3.fromRGB(44, 92, 206)

-- стена длиной length вдоль X с проёмами { центр, ширина, низ, верх }; cf — середина низа стены
local function wall(m, cf, length, height, thick, holes, color, material)
	local function solid(x0, x1, y0, y1)
		if x1 - x0 > 0.05 and y1 - y0 > 0.05 then part(m, "Wall", Vector3.new(x1 - x0, y1 - y0, thick), cf * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0), color, material) end
	end
	table.sort(holes, function(a, b) return a[1] < b[1] end)
	local x = -length / 2
	for _, h in holes do
		local x0, x1 = h[1] - h[2] / 2, h[1] + h[2] / 2
		solid(x, x0, 0, height)
		solid(x0, x1, 0, h[3])
		solid(x0, x1, h[4], height)
		x = x1
	end
	solid(x, length / 2, 0, height)
end

-- скат от (x0, y0) до (x1, y1) длиной length вдоль Z, сверху снег
local function slope(m, cf, x0, y0, x1, y1, length, color, material, snow)
	local along = Vector2.new(x1 - x0, y1 - y0)
	local tilt = cf * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0) * CFrame.Angles(0, 0, math.atan2(along.Y, along.X))
	local up = along.X > 0 and 1 or -1 -- у левого и правого скатов верх с разных сторон
	part(m, "Roof", Vector3.new(along.Magnitude + 0.4, 0.7, length), tilt, color, material)
	if snow then part(m, "RoofSnow", Vector3.new(along.Magnitude * 0.86, 0.5, length - 1.4), tilt * CFrame.new(along.Magnitude * 0.05, up * 0.55, 0), SNOW, M.Snow) end
end

local function ladder(m, cf, height)
	local l = part(m, "Ladder", Vector3.new(2, height, 2), cf * CFrame.new(0, height / 2, 0), DARKWOOD, M.Wood, "TrussPart")
	l.Style = Enum.Style.NoSupports
end

-- амбар 30×40: ворота с двух концов, сеновал с лестницей
local function barn(parent, cf)
	local m = newModel(parent, "Barn")
	part(m, "Floor", Vector3.new(30, 1.4, 40), cf * CFrame.new(0, -0.2, 0), WOOD, M.WoodPlanks)
	for _, z in { -20, 20 } do
		wall(m, cf * CFrame.new(0, 0.5, z), 30.8, 11.5, 0.8, { { 0, 12, 0, 9.6 } }, RED, M.WoodPlanks)
		mesh(m, "BarnGable", cf * CFrame.new(0, 12, z) * CFrame.Angles(0, math.rad(90), 0))
		for _, s in { -1, 1 } do -- распахнутые ворота с белым крестом
			local door = cf * CFrame.new(s * 6, 5.2, z) * CFrame.Angles(0, math.rad((z < 0 and s or -s) * -70), 0) * CFrame.new(s * 3, 0, 0)
			part(m, "Door", Vector3.new(6, 9.2, 0.5), door, RED, M.WoodPlanks)
			for _, tilt in { 1, -1 } do part(m, "Cross", Vector3.new(10.4, 0.6, 0.7), door * CFrame.Angles(0, 0, tilt * math.rad(56)), WHITE, M.WoodPlanks).CanCollide = false end
			part(m, "Trim", Vector3.new(0.8, 9.8, 1.2), cf * CFrame.new(s * 6.3, 5.4, z), WHITE, M.WoodPlanks)
		end
		part(m, "Trim", Vector3.new(13.4, 0.8, 1.2), cf * CFrame.new(0, 10.6, z), WHITE, M.WoodPlanks)
	end
	for _, s in { -1, 1 } do
		wall(m, cf * CFrame.new(s * 15, 0.5, 0) * CFrame.Angles(0, math.rad(90), 0), 39.2, 11.5, 0.8, { { -11, 4, 3.6, 7.4 }, { 0, 4, 3.6, 7.4 }, { 11, 4, 3.6, 7.4 } }, RED, M.WoodPlanks)
		for _, z in { -11, 0, 11 } do part(m, "Trim", Vector3.new(1.2, 0.5, 5), cf * CFrame.new(s * 15, 3.9, z), WHITE, M.WoodPlanks) end
		slope(m, cf, s * 16.4, 11, s * 9, 19.8, 43, DARK, M.WoodPlanks)
		slope(m, cf, s * 9.4, 19.6, 0, 23.4, 43, DARK, M.WoodPlanks, true)
		part(m, "Post", Vector3.new(1, 11, 1), cf * CFrame.new(s * 5, 6, 5), DARKWOOD, M.Wood)
	end
	-- сеновал над дальней половиной
	part(m, "Loft", Vector3.new(29, 0.8, 15), cf * CFrame.new(0, 11.6, 12), WOOD, M.WoodPlanks)
	part(m, "Rail", Vector3.new(18.9, 2.6, 0.5), cf * CFrame.new(4.95, 13.3, 4.8), DARKWOOD, M.WoodPlanks)
	part(m, "Rail", Vector3.new(3.9, 2.6, 0.5), cf * CFrame.new(-12.45, 13.3, 4.8), DARKWOOD, M.WoodPlanks)
	ladder(m, cf * CFrame.new(-7.5, 0.5, 3.3), 12) -- у стены мешает скат крыши
	mesh(m, "HayStack", cf * CFrame.new(7, 12, 14) * CFrame.Angles(0, math.rad(-90), 0))
	mesh(m, "HayStack", cf * CFrame.new(-9.4, 0.5, 13))
	mesh(m, "HayRoll", cf * CFrame.new(11, 0.5, -13) * CFrame.Angles(0, math.rad(90), 0))
	mesh(m, "HayRoll", cf * CFrame.new(11.4, 0.5, -6) * CFrame.Angles(0, math.rad(90), 0))
	mesh(m, "Trough", cf * CFrame.new(-12.4, 0.5, -10))
	glowLamp(m, cf * CFrame.new(0, 11, 0), 28)
	supply(m, cf * CFrame.new(-7, 12, 14))
	return m
end

local function windpump(parent, cf)
	local m = newModel(parent, "Windpump")
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local low, top = cf * Vector3.new(x * 4, -1, z * 4), cf * Vector3.new(x * 0.8, 36, z * 0.8)
			part(m, "Leg", Vector3.new(0.7, 0.7, (top - low).Magnitude), CFrame.lookAt((low + top) / 2, top), DARKWOOD, M.Wood)
		end
	end
	for _, y in { 8, 17, 26 } do
		local r = 4 - (y + 1) / 37 * 3.2
		for i = 0, 3 do part(m, "Tie", Vector3.new(r * 2, 0.5, 0.4), cf * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, y, r), WOOD, M.Wood) end
	end
	part(m, "Head", Vector3.new(1.8, 1.8, 5), cf * CFrame.new(0, 36.6, 0), DARK, M.Metal)
	local fan = mesh(m, "WindWheel", cf * CFrame.new(0, 36.6, -3))
	fan.CFrame = cf * CFrame.new(0, 36.6, -3) * CFrame.Angles(0, math.rad(90), 0)
	part(m, "Vane", Vector3.new(0.3, 4.4, 6), cf * CFrame.new(0, 36.8, 6), RED, M.WoodPlanks)
	return m
end

local function gasStation(parent, cf)
	part(parent, "Pad", Vector3.new(60, 1, 44), cf * CFrame.new(0, -0.3, 0), CONCRETE, M.Concrete)
	-- магазин у дальнего края
	local shop = newModel(parent, "GasShop")
	local s = cf * CFrame.new(-6, 0.2, 13)
	part(shop, "Floor", Vector3.new(32, 0.4, 17), s * CFrame.new(0, 0.1, 0), Color3.fromRGB(222, 226, 232), M.Concrete)
	wall(shop, s * CFrame.new(0, 0, -8.5), 32, 10, 0.8, { { -10.4, 7, 3, 7.6 }, { -1.6, 7, 3, 7.6 }, { 8.6, 6, 0, 8 } }, WHITE, M.Concrete)
	wall(shop, s * CFrame.new(0, 0, 8.5), 32, 10, 0.8, { { -11, 5, 0, 8 } }, WHITE, M.Concrete)
	for _, side in { -1, 1 } do wall(shop, s * CFrame.new(side * 15.6, 0, 0) * CFrame.Angles(0, math.rad(90), 0), 16.2, 10, 0.8, { { 0, 5, 4, 7.4 } }, WHITE, M.Concrete) end
	part(shop, "Roof", Vector3.new(34, 0.8, 19), s * CFrame.new(0, 10.4, 0), DARK, M.Concrete)
	part(shop, "RoofSnow", Vector3.new(32.6, 0.6, 17.6), s * CFrame.new(0, 11, 0), SNOW, M.Snow)
	for _, z in { -9.4, 9.4 } do part(shop, "Band", Vector3.new(34.2, 1.8, 0.5), s * CFrame.new(0, 10.6, z), RED, M.SmoothPlastic) end
	for _, x in { -3.6, 3.4 } do -- стеллажи с товаром
		part(shop, "Rack", Vector3.new(1.4, 4.6, 8), s * CFrame.new(x, 2.6, 0.8), DARK, M.Metal)
		for i = 0, 5 do part(shop, "Goods", Vector3.new(2, 1, 1), s * CFrame.new(x, 1.6 + i % 2 * 2, -2 + i // 2 * 2.6), ({ RED, YELLOW, BLUE, ORANGE })[i % 4 + 1]) end
	end
	part(shop, "Counter", Vector3.new(2.4, 3.4, 8), s * CFrame.new(11.6, 1.9, 3.4), WOOD, M.WoodPlanks)
	part(shop, "Till", Vector3.new(1.4, 1.2, 1.6), s * CFrame.new(11.6, 4.2, 2.4), DARK)
	part(shop, "Fridge", Vector3.new(7, 7, 2), s * CFrame.new(-0.6, 3.7, 7), DARK, M.Metal)
	part(shop, "Glass", Vector3.new(6.4, 6, 0.2), s * CFrame.new(-0.6, 3.8, 5.9), GLASS, M.Neon)
	glowLamp(shop, s * CFrame.new(-7, 9.9, 0), 22)
	glowLamp(shop, s * CFrame.new(8, 9.9, 0), 22)
	-- навес над колонками
	local canopy = newModel(parent, "GasCanopy")
	local c = cf * CFrame.new(0, 0.2, -9)
	for _, x in { -14, 14 } do
		part(canopy, "Post", Vector3.new(1.6, 15, 1.6), c * CFrame.new(x, 7.5, 0), WHITE, M.Metal)
		part(canopy, "Island", Vector3.new(4, 0.7, 13), c * CFrame.new(x, 0.35, 0), YELLOW, M.Concrete)
		for _, z in { -4.4, 4.4 } do mesh(canopy, "FuelPump", c * CFrame.new(x, 0.7, z) * CFrame.Angles(0, math.rad(90), 0)) end
		glowLamp(canopy, c * CFrame.new(x * 0.5, 14.6, 0), 26)
	end
	part(canopy, "Roof", Vector3.new(42, 1.6, 20), c * CFrame.new(0, 15.8, 0), WHITE, M.Metal)
	part(canopy, "Stripe", Vector3.new(42.4, 0.7, 20.4), c * CFrame.new(0, 15.8, 0), RED, M.SmoothPlastic)
	part(canopy, "RoofSnow", Vector3.new(40.6, 0.7, 18.6), c * CFrame.new(0, 16.9, 0), SNOW, M.Snow)
	return shop
end

-- кусок фюзеляжа длиной length вдоль Z: внутри можно ходить, окна настоящие
local function fuselage(parent, cf, length, door)
	local m = newModel(parent, "PlaneBody")
	part(m, "Floor", Vector3.new(11.6, 0.6, length), cf * CFrame.new(0, 1, 0), CONCRETE, M.Metal)
	for _, s in { -1, 1 } do
		local holes = {}
		for z = -length / 2 + 3, length / 2 - 2, 5 do
			if not (door == s and math.abs(z) < 5) then table.insert(holes, { z, 2, 3.4, 5.6 }) end
		end
		if door == s then table.insert(holes, { 0, 5.4, 0, 7 }) end
		-- у повёрнутой стены X смотрит вдоль −Z, проёмы симметричны
		wall(m, cf * CFrame.new(s * 6, 1.2, 0) * CFrame.Angles(0, math.rad(90), 0), length, 7.6, 0.6, holes, WHITE, M.SmoothPlastic)
		for _, half in { -1, 1 } do -- полоса прерывается у двери
			local from = door == s and 2.8 or 0
			part(m, "Stripe", Vector3.new(0.7, 0.9, length / 2 - from), cf * CFrame.new(s * 6.02, 3.6, half * (length / 2 + from) / 2), ORANGE)
		end
		slope(m, cf, s * 6.1, 8.6, s * 3.3, 12.2, length, WHITE, M.SmoothPlastic)
		part(m, "Belly", Vector3.new(4.6, 0.6, length), cf * CFrame.new(s * 4.3, -0.4, 0) * CFrame.Angles(0, 0, s * math.rad(38)), ORANGE, M.SmoothPlastic)
	end
	part(m, "Top", Vector3.new(7, 0.7, length), cf * CFrame.new(0, 12.3, 0), WHITE, M.SmoothPlastic)
	part(m, "TopSnow", Vector3.new(6, 0.7, length - 3), cf * CFrame.new(0, 12.9, 0), SNOW, M.Snow)
	for _, z in { -length / 2, length / 2 } do -- рваные края
		for i = 0, 5 do
			local a = math.rad(20 + i * 28)
			part(m, "Shard", Vector3.new(2, 0.4, 1.6 + i * 7 % 5 * 0.6), cf * CFrame.new(math.cos(a) * 6, 5.6 + math.sin(a) * 6.6, z) * CFrame.Angles(0, 0, a + math.pi / 2), i % 2 == 0 and DARK or WHITE, M.Metal).CanCollide = false
		end
	end
	return m
end

local function smoke(parent, position, size, rate)
	local p = part(parent, "SmokeSource", Vector3.one, CFrame.new(position), DARK)
	p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch = 1, false, false, false
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(70, 70, 78), Color3.fromRGB(150, 155, 165))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Rate, e.Speed, e.SpreadAngle = NumberRange.new(6, 9), rate, NumberRange.new(9, 12), Vector2.new(8, 8)
	e.RotSpeed, e.Rotation, e.Acceleration = NumberRange.new(-15, 15), NumberRange.new(0, 360), Vector3.new(1.2, 0, 0.5)
	e.Parent = p
end

local function fire(parent, cf)
	local p = mesh(parent, "Campfire", cf)
	p.Name = "Fire"
	p.Size *= 0.8
end

-- шале 36×26: два этажа, лестница внутри, балкон над входом
local function lodge(parent, cf)
	local m = newModel(parent, "Lodge")
	local cream = Color3.fromRGB(250, 226, 190)
	part(m, "Floor", Vector3.new(36, 2, 26), cf * CFrame.new(0, -0.4, 0), WOOD, M.WoodPlanks)
	local base = cf * CFrame.new(0, 0.6, 0)
	local lower = { -13, 13 }
	for _, z in lower do
		wall(m, base * CFrame.new(0, 0, z), 36.8, 10, 0.8, { { -11, 5, 3, 7 }, { 0, 6.4, 0, 8 }, { 11, 5, 3, 7 } }, cream, M.Concrete)
		wall(m, base * CFrame.new(0, 10, z), 36.8, 8, 0.8, z < 0 and { { -11, 5, 2.4, 6.4 }, { 0, 5, 0.6, 7.4 }, { 11, 5, 2.4, 6.4 } } or { { -11, 5, 2.4, 6.4 }, { 0, 5, 2.4, 6.4 }, { 11, 5, 2.4, 6.4 } }, WOOD, M.WoodPlanks)
	end
	for _, s in { -1, 1 } do
		local side = base * CFrame.new(s * 18, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
		wall(m, side, 25.2, 10, 0.8, s < 0 and {} or { { -6, 5, 3, 7 }, { 6, 5, 3, 7 } }, cream, M.Concrete)
		wall(m, side * CFrame.new(0, 10, 0), 25.2, 8, 0.8, { { -6, 5, 2.4, 6.4 }, { 6, 5, 2.4, 6.4 } }, WOOD, M.WoodPlanks)
		mesh(m, "LodgeGable", base * CFrame.new(s * 18, 18, 0))
		-- скаты спереди и сзади: повёрнуты на 90°, конёк вдоль X
		slope(m, base * CFrame.Angles(0, math.rad(90), 0), s * 16.4, 15.8, 0, 27.4, 43, RED, M.WoodPlanks, true)
	end
	-- второй этаж: слева проём под лестницу
	part(m, "Floor", Vector3.new(29.6, 0.6, 25.2), base * CFrame.new(2.8, 9.8, 0), WOOD, M.WoodPlanks)
	part(m, "Landing", Vector3.new(5.8, 0.6, 7), base * CFrame.new(-14.8, 9.8, -9), WOOD, M.WoodPlanks)
	local low, top = base * Vector3.new(-14.8, 0, 9.6), base * Vector3.new(-14.8, 10.1, -5.6)
	local ramp = CFrame.lookAt((low + top) / 2, top)
	part(m, "Stairs", Vector3.new(5, 0.6, (top - low).Magnitude), ramp * CFrame.new(0, -0.3, 0), DARKWOOD, M.WoodPlanks)
	for i = 1, 11 do part(m, "Step", Vector3.new(5, 0.25, 0.5), ramp * CFrame.new(0, 0.05, (i / 12 - 0.5) * (top - low).Magnitude), WOOD, M.WoodPlanks).CanCollide = false end
	part(m, "Rail", Vector3.new(0.4, 2.8, 15), base * CFrame.new(-11.8, 11.5, 3), DARKWOOD, M.WoodPlanks)
	-- балкон
	part(m, "Balcony", Vector3.new(26, 0.6, 6), base * CFrame.new(0, 9.8, -16.2), WOOD, M.WoodPlanks)
	part(m, "Rail", Vector3.new(26, 2.8, 0.4), base * CFrame.new(0, 11.5, -19), DARKWOOD, M.WoodPlanks)
	for _, s in { -1, 1 } do
		part(m, "Rail", Vector3.new(0.4, 2.8, 5.6), base * CFrame.new(s * 12.8, 11.5, -16.2), DARKWOOD, M.WoodPlanks)
		part(m, "Post", Vector3.new(0.9, 11, 0.9), base * CFrame.new(s * 12.4, 4.4, -18.6), DARKWOOD, M.Wood)
	end
	part(m, "Chimney", Vector3.new(4, 14, 4), base * CFrame.new(12, 25, 6), CONCRETE, M.Cobblestone)
	-- внутри: диваны у печки, полки, столы
	mesh(m, "Stove", base * CFrame.new(15, 0, -10) * CFrame.Angles(0, math.rad(90), 0))
	mesh(m, "SofaRed", base * CFrame.new(9, 0, -3) * CFrame.Angles(0, math.rad(180), 0))
	mesh(m, "SofaBlue", base * CFrame.new(9, 0, 9.6))
	mesh(m, "Rug", base * CFrame.new(10, 0, 3))
	mesh(m, "Table", base * CFrame.new(-6, 0, -7))
	mesh(m, "Shelf", base * CFrame.new(-5.6, 0, 11.4))
	for _, x in { 6, 14 } do mesh(m, "Bed", base * CFrame.new(x, 10.1, 7.6)) end
	mesh(m, "Dresser", base * CFrame.new(16, 10.1, -4) * CFrame.Angles(0, math.rad(90), 0))
	glowLamp(m, base * CFrame.new(0, 9.2, 0), 26)
	glowLamp(m, base * CFrame.new(3, 17.6, 0), 26)
	supply(m, base * CFrame.new(-2, 10.1, 6))
	return m
end

-- трамплин: разгон с горы и отрыв; cf — точка отрыва, прыгают в сторону −Z
local function skiJump(parent, cf)
	local m = newModel(parent, "SkiJump")
	local points = { { 0, 5 }, { 7, 4.4 }, { 14, 6 }, { 22, 10.4 }, { 31, 17 }, { 40, 24.4 } }
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local low, top = cf * Vector3.new(0, a[2], a[1]), cf * Vector3.new(0, b[2], b[1])
		local look = CFrame.lookAt((low + top) / 2, top)
		local length = (top - low).Magnitude + 0.3
		part(m, "Track", Vector3.new(9, 0.7, length), look, WOOD, M.WoodPlanks)
		part(m, "TrackSnow", Vector3.new(8, 0.3, length), look * CFrame.new(0, 0.45, 0), SNOW, M.Snow)
		for _, s in { -1, 1 } do
			part(m, "Side", Vector3.new(0.5, 1.8, length), look * CFrame.new(s * 4.5, 0.6, 0), i % 2 == 0 and RED or WHITE, M.WoodPlanks)
			local top2 = b[2] - 0.5
			part(m, "Post", Vector3.new(0.9, top2 + 8, 0.9), cf * CFrame.new(s * 4, top2 / 2 - 4, b[1]), DARKWOOD, M.Wood)
		end
	end
	part(m, "Top", Vector3.new(9, 0.8, 8), cf * CFrame.new(0, 24.2, 44), WOOD, M.WoodPlanks)
	for _, s in { -1, 1 } do part(m, "Rail", Vector3.new(0.4, 3, 8), cf * CFrame.new(s * 4.4, 26, 44), RED, M.WoodPlanks) end
	return m
end

-- щит у дороги: картинка из слов, без сеток
local function billboard(parent, cf, text, color)
	local m = newModel(parent, "Billboard")
	for _, x in { -7, 7 } do part(m, "Post", Vector3.new(1, 19, 1), cf * CFrame.new(x, 8.5, 0.8), DARK, M.Metal) end
	local board = part(m, "Board", Vector3.new(22, 9, 0.6), cf * CFrame.new(0, 13.6, 0), color, M.SmoothPlastic)
	part(m, "Frame", Vector3.new(23, 10, 0.4), cf * CFrame.new(0, 13.6, 0.4), WHITE, M.SmoothPlastic)
	part(m, "BoardSnow", Vector3.new(23.2, 0.7, 1.6), cf * CFrame.new(0, 18.9, 0.2), SNOW, M.Snow)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size, label.Position, label.BackgroundTransparency = UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), 1
	label.Font, label.TextScaled, label.Text = Enum.Font.GothamBlack, true, text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = gui
	return m
end

local function busStop(parent, cf)
	local m = newModel(parent, "BusStop")
	part(m, "Floor", Vector3.new(14, 0.6, 6), cf * CFrame.new(0, 0, 0), CONCRETE, M.Concrete)
	part(m, "Back", Vector3.new(14, 7.6, 0.4), cf * CFrame.new(0, 4, 2.7), GLASS, M.SmoothPlastic).Transparency = 0.35
	for _, s in { -1, 1 } do part(m, "Side", Vector3.new(0.5, 8, 5), cf * CFrame.new(s * 6.8, 4, 0.4), BLUE, M.Metal) end
	part(m, "Roof", Vector3.new(15, 0.6, 7), cf * CFrame.new(0, 8.3, 0), BLUE, M.Metal)
	part(m, "RoofSnow", Vector3.new(14.4, 0.6, 6.4), cf * CFrame.new(0, 8.9, 0), SNOW, M.Snow)
	part(m, "Bench", Vector3.new(9, 0.5, 1.8), cf * CFrame.new(0, 2, 1.6), WOOD, M.WoodPlanks)
	for _, x in { -3.6, 3.6 } do part(m, "Foot", Vector3.new(0.5, 1.8, 1.4), cf * CFrame.new(x, 1, 1.6), DARK, M.Metal) end
	return m
end

---------------------------------------------------------------- расстановка
local Places = PlaceBuilder.Places
local toward = T.toward

local function scenery(parent, name, cf)
	local p = game:GetService("ServerStorage").SceneryModels[name]:Clone()
	p.Anchored = true
	p.CFrame = cf * CFrame.new(0, p.Size.Y / 2, 0)
	p.Parent = parent
	return p
end

Places["ФЕРМА"] = function(f)
	local FX, FZ = -128, 244
	barn(f, at(FX - 22, FZ, 0, 0.2))
	mesh(f, "Silo", at(FX - 48, FZ + 12, 180), 0.5)
	mesh(f, "Silo", at(FX - 48, FZ - 4, 180), 0.5)
	windpump(f, at(FX + 30, FZ - 38, 30))
	mesh(f, "Tractor", at(FX + 8, FZ - 14, 200))
	-- поле: грядки из-под снега
	for i = 0, 5 do
		for j = 0, 3 do
			local x, z = FX + 12 + i * 5.2, FZ + 8 + j * 9
			local p = part(f, "Furrow", Vector3.new(2.6, 0.9, 9), CFrame.new(x, T.ground(x, z) + 0.05, z), Color3.fromRGB(120, 84, 62), M.Ground)
			p.CanCollide = false
		end
	end
	for _, p in { { FX + 2, FZ + 14, 10 }, { FX + 4, FZ + 34, 70 }, { FX - 28, FZ + 36, 0 }, { FX - 20, FZ + 38, 40 }, { FX - 2, FZ - 34, 90 }, { FX + 22, FZ - 14, 120 } } do mesh(f, "HayRoll", at(p[1], p[2], p[3]), 0.2) end
	mesh(f, "HayStack", at(FX - 48, FZ - 26, 30), 0.2)
	mesh(f, "HayStack", at(FX + 46, FZ - 14, 80), 0.2)
	mesh(f, "Trough", at(FX - 2, FZ + 4, 0))
	for i = 0, 2 do
		mesh(f, "Fence", at(FX + 14 + i * 12, FZ + 46, 90))
		mesh(f, "Fence", at(FX + 14 + i * 12, FZ + 1, 90))
		mesh(f, "Fence", at(FX + 48, FZ + 8 + i * 12, 0))
		mesh(f, "Fence", at(FX - 60, FZ - 20 + i * 12, 0))
	end
	mesh(f, "Snowman", at(FX + 28, FZ - 24, 200), 0.3)
	T.sign(f, at(FX - 18, FZ - 46, 0), "ФЕРМА")
	supply(f, at(FX + 16, FZ - 30))
end

Places["ЗАПРАВКА"] = function(f)
	local cx, cz, y = 386, -42, 2
	local cf = CFrame.new(cx, y, cz) * CFrame.Angles(0, math.pi, 0) -- колонками к дороге
	-- площадка: срезаем бугры и засыпаем ямы, повторный запуск ничего не меняет
	-- (снег, залитый по высоту 0, виден на высоте 2, как дорога рядом)
	workspace.Terrain:FillBlock(CFrame.new(cx, 12, cz), Vector3.new(68, 24, 52), M.Air)
	workspace.Terrain:FillBlock(CFrame.new(cx, -6, cz), Vector3.new(68, 12, 52), M.Snow)
	gasStation(f, cf)
	mesh(f, "TankTruck", cf * CFrame.new(-24, 0.2, -5) * CFrame.Angles(0, math.rad(8), 0))
	scenery(f, "CarYellow", cf * CFrame.new(8, 0.2, -9) * CFrame.Angles(0, math.rad(4), 0))
	scenery(f, "VanGreen", cf * CFrame.new(23, 0.2, 9) * CFrame.Angles(0, math.rad(-20), 0))
	for _, p in { { 14, 19 }, { 18, 18.4 }, { 27, -18 }, { -27, 14 }, { -27, 18.4 } } do mesh(f, "TireStack", cf * CFrame.new(p[1], 0.2, p[2])) end
	-- стела с ценами
	local totem = newModel(f, "Totem")
	local t = cf * CFrame.new(26, 0, -21)
	part(totem, "Base", Vector3.new(7, 22, 1.6), t * CFrame.new(0, 11, 0), RED, M.SmoothPlastic)
	part(totem, "Cap", Vector3.new(7.4, 0.7, 2), t * CFrame.new(0, 22.3, 0), SNOW, M.Snow)
	for i, line in { "GAS", "95  1.99", "92  1.79" } do
		local board = part(totem, "Board", Vector3.new(6, 3.4, 1.8), t * CFrame.new(0, 23 - i * 4.4, 0), i == 1 and YELLOW or DARK)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face, gui.SizingMode, gui.PixelsPerStud = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30
			gui.Parent = board
			local label = Instance.new("TextLabel")
			label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
			label.Font, label.TextScaled, label.Text = Enum.Font.GothamBlack, true, line
			label.TextColor3 = i == 1 and DARK or YELLOW
			label.Parent = gui
		end
	end
	supply(f, cf * CFrame.new(-14, 0.4, 15))
	supply(f, cf * CFrame.new(0, 0.2, -9))
end

Places["САМОЛЁТ"] = function(f)
	local cx, cz = -62, -452
	local y = T.ground(cx, cz)
	local back = CFrame.new(cx - 16, T.ground(cx - 16, cz + 4), cz + 4) * CFrame.Angles(0, math.rad(-75), 0) * CFrame.Angles(math.rad(-3), 0, 0)
	local front = CFrame.new(cx + 34, T.ground(cx + 34, cz - 20), cz - 20) * CFrame.Angles(0, math.rad(-122), 0) * CFrame.Angles(math.rad(1), 0, 0)
	fuselage(f, back, 34, 1)
	fuselage(f, front, 22, -1)
	-- у моделей нос смотрит в −Z; центр трубы на высоте 6.3
	local function round(name, cf, z)
		local p = mesh(f, name, cf)
		p.CFrame = cf * CFrame.new(0, 6.3, z)
		return p
	end
	round("PlaneNose", front, -11 - 7.2)
	local tail = round("PlaneTail", back, 17 + 10.2)
	tail.CFrame *= CFrame.new(0, tail.Size.Y / 2 - 6.3, 0)
	for z = -12, 12, 6 do
		for _, s in { -3.1, 3.1 } do
			if not (s > 0 and z == 0) then mesh(f, "PlaneSeats", back * CFrame.new(s, 1.3, z)) end
		end
	end
	mesh(f, "PlaneSeats", front * CFrame.new(3.1, 1.3, 5))
	mesh(f, "PlaneSeats", front * CFrame.new(3.1, 1.3, -1))
	-- крыло лежит рядом, второе воткнулось в снег
	mesh(f, "PlaneWing", at(cx - 34, cz + 34, 60, 1.6))
	local stuck = mesh(f, "PlaneWing", at(cx + 24, cz + 22, -30))
	stuck.CFrame = at(cx + 24, cz + 22, -30, 9) * CFrame.Angles(0, 0, math.rad(62))
	mesh(f, "PlaneEngine", at(cx + 2, cz + 38, 130), 0.8)
	mesh(f, "PlaneSeats", at(cx + 12, cz - 26, 160), 0.2)
	mesh(f, "PlaneSeats", at(cx - 2, cz - 34, 80), 0.2)
	for _, p in { { 12, 4, 20 }, { 20, -36, 80 }, { -6, 22, 130 }, { 44, 8, 200 }, { -44, -20, 60 } } do mesh(f, "Luggage", at(cx + p[1], cz + p[2], p[3]), 0.1) end
	-- выгоревшая борозда, по которой он ехал
	for i = 0, 9 do
		local x, z = cx - 14 + i * 5.6, cz + 3 - i * 1.9 + math.sin(i * 2) * 1.5
		local p = part(f, "Scorch", Vector3.new(9 + i % 3 * 2, 0.5, 11 + i % 2 * 4), CFrame.new(x, T.ground(x, z) - 0.05, z) * CFrame.Angles(0, i * 0.9, 0), i % 2 == 0 and Color3.fromRGB(74, 66, 66) or Color3.fromRGB(98, 82, 74), M.Ground)
		p.CanCollide = false
	end
	for _, p in { { -44, 6 }, { 8, 20 }, { 14, -14 }, { 58, -8 }, { -20, -22 }, { 30, 40 } } do mesh(f, "SnowDrift", at(cx + p[1], cz + p[2], p[1] * 7), 0.6) end
	for _, p in { { -18, 50, 20 }, { 60, 14, 100 } } do mesh(f, "LogPile", at(cx + p[1], cz + p[2], p[3])) end
	fire(f, at(cx + 6, cz + 2))
	fire(f, at(cx + 5, cz + 36))
	smoke(f, Vector3.new(cx + 7, y + 3, cz), 5, 5)
	smoke(f, Vector3.new(cx + 2, y + 4, cz + 38), 2.5, 4)
	supply(f, back * CFrame.new(0, 1.3, -3))
	supply(f, at(cx + 10, cz - 14))
end

Places["ГОРНОЛЫЖКА"] = function(f)
	local cx, cz = -424, 494
	lodge(f, at(cx, cz, 90, 0.8)) -- балконом к склону
	for _, p in { { -454, 474, 45 }, { -458, 486, 60 } } do mesh(f, "SkiRack", at(p[1], p[2], p[3])) end
	mesh(f, "Snowcat", at(-470, 516, 60), 0.2)
	mesh(f, "Snowcat", at(-392, 462, 200), 0.2)
	mesh(f, "Snowman", at(-446, 462, 100), 0.3)
	for _, p in { { -500, 462, 120 }, { -474, 438, 110 }, { -520, 500, 130 } } do mesh(f, "SnowCannon", at(p[1], p[2], p[3]), 0.3) end
	for i = 0, 6 do -- змейка вниз по склону
		local x, z = -480 - i * 12 + (i % 2) * 7, 452 + i * 3 - (i % 2) * 7
		mesh(f, i % 2 == 0 and "SlalomRed" or "SlalomBlue", at(x, z, 135), 1)
	end
	skiJump(f, at(-452, 548, 0) * CFrame.new(0, 1, -16))
	for _, p in { { -436, 460, 0 }, { -404, 526, 90 }, { -474, 494, 90 }, { -400, 474, 40 } } do mesh(f, "Woodpile", at(p[1], p[2], p[3])) end
	-- кресла на канатах подъёмника
	local n = 0
	for _, cable in workspace.Map.Buildings.SkiLift:GetChildren() do
		if cable.Name == "Cable" and cable.Position.Y < 60 then
			n += 1
			for _, t in { -0.28, 0.12 } do
				local pos = (cable.CFrame * CFrame.new(0, 0, t * cable.Size.Z)).Position
				local chair = mesh(f, "LiftChair", CFrame.new(pos.X, pos.Y - 9.4, pos.Z) * CFrame.Angles(0, math.rad(n % 2 == 0 and 135 or -45), 0))
				chair.Name = "LiftChair"
			end
		end
	end
	for _, p in { { -466, 468 }, { -404, 508 }, { -482, 530 } } do mesh(f, "SnowDrift", at(p[1], p[2], p[1]), 0.6) end
	T.sign(f, at(-400, 440, 20), "ГОРНОЛЫЖКА")
	supply(f, at(-464, 502))
end

-- столбы вдоль четырёх выездов из города, провода между соседними
Places["ДОРОГИ"] = function(f)
	local lines = {
		{ -560, -19, -180, -19 }, { 300, 19, 560, 19 }, { -19, -560, -19, -200 }, { 19, 190, 19, 560 },
	}
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { f, workspace.Map.LootSpots, workspace.Terrain }
	for _, l in lines do
		local from, to = Vector3.new(l[1], 0, l[2]), Vector3.new(l[3], 0, l[4])
		local dir, count = (to - from).Unit, math.floor((to - from).Magnitude / 45)
		local prev
		for i = 0, count do
			local p = from + dir * i * 45
			local base = CFrame.lookAt(Vector3.new(p.X, T.ground(p.X, p.Z), p.Z), Vector3.new(p.X, T.ground(p.X, p.Z), p.Z) + dir)
			if #workspace:GetPartBoundsInBox(base * CFrame.new(0, 13, 0), Vector3.new(3, 24, 3), params) > 0 then
				prev = nil -- мешает дом или дерево: столб пропускаем, провод тоже
				continue
			end
			mesh(f, "PowerPole", base, 1.5)
			if prev then
				for _, s in { -4, 4 } do
					local a, b = prev * Vector3.new(s, 24.4, 0), base * Vector3.new(s, 24.4, 0)
					local mid = (a + b) / 2 - Vector3.new(0, 1.6, 0) -- провис из двух отрезков
					for _, w in { { a, mid }, { mid, b } } do
						local wire = part(f, "Wire", Vector3.new(0.16, 0.16, (w[1] - w[2]).Magnitude), CFrame.lookAt((w[1] + w[2]) / 2, w[2]), DARK, M.SmoothPlastic)
						wire.CanCollide, wire.CanQuery, wire.CanTouch, wire.CastShadow = false, false, false, false
					end
				end
			end
			prev = base
		end
	end
	billboard(f, at(-250, 24, 40), "ЗИМНЯЯ РАСПРОДАЖА", RED)
	billboard(f, at(300, -22, 215), "ЗАПРАВКА 100 м", BLUE)
	billboard(f, at(-26, -300, 205), "ЛЕСОПИЛКА", Color3.fromRGB(74, 158, 88))
	billboard(f, at(28, 420, 25), "ГОРНОЛЫЖКА", ORANGE)
	busStop(f, at(-300, 19, 0))
	busStop(f, at(20, -250, 90))
	busStop(f, at(-20, 400, -90))
	for _, p in { { 17, -190, 90 }, { -17, 190, 270 }, { -190, 17, 0 }, { 262, -17, 180 } } do mesh(f, "RoadArrow", at(p[1], p[2], p[3]), 0.5) end
	-- брошенные машины и сугробы: укрытия на длинных прямых
	for _, c in { { "CarRed", -330, 4, 70 }, { "VanOrange", -480, -5, 110 }, { "CarBlue", 5, -390, 20 }, { "CarYellow", -5, 480, 160 }, { "VanGreen", 470, 5, 80 }, { "CarRed", 4, 270, -15 } } do scenery(f, c[1], at(c[2], c[3], c[4])).Name = "Wreck" end
	for _, p in { { -395, 11 }, { -340, -12 }, { -240, -11 }, { 520, -11 }, { 430, 12 }, { 11, -330 }, { 11, -520 }, { -11, 300 }, { 11, 450 }, { -11, 520 } } do mesh(f, "SnowDrift", at(p[1], p[2], p[1] + p[2]), 0.7) end
end

return PlaceBuilder
