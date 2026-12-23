--!native
-- TextureBuilder: рисует чистые мультяшные текстуры для материалов карты. Запускать руками в Studio.
--   Картинки бесшовные и почти белые: цвет даёт сама деталь (Part.Color) или цвет материала рельефа.
--   Карт нормалей нет специально: именно они делали стены рябыми.
--   TextureBuilder.install() рисует всё, загружает на аккаунт и включает для всей карты.
local AssetService = game:GetService("AssetService")
local MaterialService = game:GetService("MaterialService")

local TextureBuilder = {}

local SIZE = 512
local FOLDER = "CartoonMaterials"

---------------------------------------------------------------- бесшовный шум
-- случайное число 0..1 для клетки; период по обеим осям
local function cell(x, y, period, seed)
	local r = Random.new((x % period) * 73856 + (y % period) * 19349 + seed * 83492)
	return r:NextNumber()
end
local function lattice(period, seed)
	local t = table.create(period * period)
	for y = 0, period - 1 do
		for x = 0, period - 1 do t[y * period + x + 1] = cell(x, y, period, seed) end
	end
	return function(u, v) -- u, v от 0 до 1
		local fx, fy = u * period, v * period
		local x0, y0 = math.floor(fx), math.floor(fy)
		local tx, ty = fx - x0, fy - y0
		tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
		local x1, y1 = (x0 + 1) % period, (y0 + 1) % period
		x0, y0 = x0 % period, y0 % period
		local a, b = t[y0 * period + x0 + 1], t[y0 * period + x1 + 1]
		local c, d = t[y1 * period + x0 + 1], t[y1 * period + x1 + 1]
		return (a + (b - a) * tx) * (1 - ty) + (c + (d - c) * tx) * ty
	end
end
-- мазки: шум сведён к нескольким ровным тонам с мягкой границей
local function steps(n, count, soft)
	local f = n * count
	local i = math.floor(f)
	local edge = math.clamp((f - i - (1 - soft)) / soft, 0, 1)
	return (i + edge) / count
end
-- ячейки Вороного: номер ближайшей точки и расстояние до границы с соседней
local function voronoi(period, seed)
	local px, py = {}, {}
	for y = 0, period - 1 do
		for x = 0, period - 1 do
			local i = y * period + x + 1
			px[i], py[i] = 0.15 + 0.7 * cell(x, y, period, seed), 0.15 + 0.7 * cell(x, y, period, seed + 1)
		end
	end
	return function(u, v)
		local fx, fy = u * period, v * period
		local cx, cy = math.floor(fx), math.floor(fy)
		local d1, d2, id, ox, oy = 9, 9, 0, 0, 0
		for y = cy - 1, cy + 1 do
			for x = cx - 1, cx + 1 do
				local i = (y % period) * period + (x % period) + 1
				local dx, dy = x + px[i] - fx, y + py[i] - fy
				local d = math.sqrt(dx * dx + dy * dy)
				if d < d1 then
					d1, d2, id, ox, oy = d, d1, i, dx, dy
				elseif d < d2 then
					d2 = d
				end
			end
		end
		return id, d2 - d1, ox, oy
	end
end

---------------------------------------------------------------- рисунки: (u, v) -> r, g, b
local PAINT = {}

function PAINT.Plaster()
	local big, small = lattice(4, 1), lattice(9, 2)
	return function(u, v)
		local k = 0.93 + 0.07 * steps(big(u, v) * 0.7 + small(u, v) * 0.3, 4, 0.25)
		return k, k, k
	end
end

function PAINT.Brick()
	local ROWS, COLS = 8, 4
	local wash = lattice(4, 5)
	return function(u, v)
		local row = math.floor(v * ROWS)
		local x = u * COLS + (row % 2) * 0.5
		local col = math.floor(x)
		-- расстояние до края кирпича в долях его высоты, углы скруглены
		local fx, fy = (x - col) * 2, v * ROWS - row
		local GAP, R = 0.06, 0.16
		local qx = math.abs(fx - 1) - (1 - GAP - R)
		local qy = math.abs(fy - 0.5) - (0.5 - GAP - R)
		local d = math.sqrt(math.max(qx, 0) ^ 2 + math.max(qy, 0) ^ 2) + math.min(math.max(qx, qy), 0) - R
		local k = 0.86 + 0.11 * cell(col % COLS, row, 64, 3) + 0.03 * wash(u, v)
		if fy < 0.24 then k += 0.05 end -- светлая верхняя грань
		if fy > 0.8 then k -= 0.06 end
		local mix = math.clamp(-d / 0.03, 0, 1)
		k = 0.78 + (math.min(k, 1) - 0.78) * mix
		return k, k, k
	end
end

-- доски лежат вдоль u
local function planks(count, seam, seed)
	local grain, wash = lattice(32, seed), lattice(5, seed + 1)
	return function(u, v)
		local i = math.floor(v * count)
		local f = v * count - i
		-- стык у каждого ряда в своём месте
		local joint = cell(i, 0, 64, seed + 2)
		local du = math.abs((u - joint + 0.5) % 1 - 0.5) * SIZE
		local tone = cell(i, 1, 64, seed + 3)
		local k = 0.88 + 0.1 * tone
		-- пара длинных волокон на доску
		local wave = f + 0.06 * math.sin(u * math.pi * 4 + i * 2.1) + 0.05 * wash(u, v)
		for g = 1, 2 do
			local at = 0.18 + 0.32 * g + 0.12 * (cell(i, g, 64, seed + 4) - 0.5)
			if math.abs(wave - at) < 0.022 and grain(u * 0.25, (i + g * 7) / 32) > 0.42 then k -= 0.07 end
		end
		if f < 0.1 then k += 0.05 end
		local edge = math.min(f, 1 - f) / seam
		if edge < 1 or du < 2.5 then k = 0.62 end
		return math.min(k, 1), math.min(k, 1), math.min(k, 1)
	end
end
function PAINT.Planks() return planks(6, 0.035, 11) end

function PAINT.Wood()
	local warp, tone = lattice(4, 21), lattice(3, 22)
	return function(u, v)
		local w = v + 0.05 * (warp(u, v) - 0.5)
		local n = (w * 7) % 1
		local k = 0.93 + 0.05 * steps(tone(u, v), 3, 0.3)
		if n < 0.12 then k -= 0.1 end
		if n > 0.55 and n < 0.6 then k -= 0.05 end
		return k, k, k
	end
end

function PAINT.Snow()
	local big, small = lattice(3, 31), lattice(8, 32)
	return function(u, v)
		local s = steps(big(u, v) * 0.75 + small(u, v) * 0.25, 4, 0.6)
		return 0.92 + 0.08 * s, 0.945 + 0.055 * s, 0.985 + 0.015 * s
	end
end

function PAINT.Rock()
	local big, small = voronoi(4, 41), voronoi(9, 43)
	return function(u, v)
		local id, edge, _, oy = big(u, v)
		local id2 = small(u, v)
		-- каждая грань освещена ровно, чуть светлее сверху
		local k = 0.8 + 0.14 * cell(id, 0, 64, 45) + 0.04 * cell(id2, 1, 64, 46) - 0.05 * math.clamp(-oy, -0.5, 0.5)
		if edge < 0.035 then k += 0.05 end
		k = math.min(k, 1)
		return k * 0.97, k * 0.985, k
	end
end

function PAINT.Stones()
	local stones = voronoi(6, 51)
	return function(u, v)
		local id, edge, _, oy = stones(u, v)
		local k = 0.84 + 0.12 * cell(id, 0, 64, 53) + 0.06 * math.clamp(oy, -0.5, 0.5)
		k = 0.6 + (math.min(k, 1) - 0.6) * math.clamp((edge - 0.07) / 0.05, 0, 1)
		return k, k, k
	end
end

function PAINT.Asphalt()
	local big, dots = lattice(4, 61), voronoi(22, 63)
	return function(u, v)
		local k = 0.93 + 0.05 * steps(big(u, v), 3, 0.3)
		local id, _, ox, oy = dots(u, v)
		if cell(id, 0, 512, 65) > 0.8 and ox * ox + oy * oy < 0.02 then k -= 0.035 end
		return k, k, k
	end
end

function PAINT.Ice()
	local big, cracks = lattice(3, 71), voronoi(3, 73)
	return function(u, v)
		local s = steps(big(u, v), 4, 0.5)
		local _, edge = cracks(u, v)
		if edge < 0.02 then return 1, 1, 1 end
		return 0.86 + 0.08 * s, 0.92 + 0.05 * s, 0.97 + 0.03 * s
	end
end

---------------------------------------------------------------- материалы карты
-- bases: какие материалы Роблокса заменяем, studs: сколько стадов занимает картинка
local MATERIALS = {
	{ paint = "Plaster", studs = 24, bases = { "Concrete", "Plaster" } },
	{ paint = "Brick", studs = 9, bases = { "Brick" } },
	{ paint = "Planks", studs = 12, bases = { "WoodPlanks" } },
	{ paint = "Wood", studs = 10, bases = { "Wood" } },
	{ paint = "Snow", studs = 48, bases = { "Snow" } },
	{ paint = "Rock", studs = 40, bases = { "Rock", "Slate", "Ground" } },
	{ paint = "Stones", studs = 14, bases = { "Cobblestone" } },
	{ paint = "Asphalt", studs = 28, bases = { "Asphalt" } },
	{ paint = "Ice", studs = 60, bases = { "Glacier", "Ice" } },
}

function TextureBuilder.draw(name)
	local paint = PAINT[name]()
	local pixels = buffer.create(SIZE * SIZE * 4)
	for y = 0, SIZE - 1 do
		for x = 0, SIZE - 1 do
			local r, g, b = paint((x + 0.5) / SIZE, (y + 0.5) / SIZE)
			local at = (y * SIZE + x) * 4
			buffer.writeu8(pixels, at, math.clamp(r, 0, 1) * 255)
			buffer.writeu8(pixels, at + 1, math.clamp(g, 0, 1) * 255)
			buffer.writeu8(pixels, at + 2, math.clamp(b, 0, 1) * 255)
			buffer.writeu8(pixels, at + 3, 255)
		end
		if y % 16 == 15 then task.wait() end -- не вешаем Studio
	end
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(SIZE, SIZE) })
	image:WritePixelsBuffer(Vector2.zero, image.Size, pixels)
	return image
end

-- ids: уже загруженные картинки { Plaster = "rbxassetid://…" }, чтобы не загружать их второй раз
function TextureBuilder.install(ids)
	ids = ids or {}
	local folder = MaterialService:FindFirstChild(FOLDER) or Instance.new("Folder")
	folder.Name = FOLDER
	folder.Parent = MaterialService
	for _, m in MATERIALS do
		if not ids[m.paint] then
			local result, id = AssetService:CreateAssetAsync(TextureBuilder.draw(m.paint), Enum.AssetType.Image, {
				Name = "WZ " .. m.paint, Description = "Cartoon texture for the map",
			})
			assert(result == Enum.CreateAssetResult.Success, m.paint .. ": " .. tostring(result))
			ids[m.paint] = "rbxassetid://" .. id
		end
		for _, base in m.bases do
			local name = "Cartoon" .. base
			local variant = folder:FindFirstChild(name) or Instance.new("MaterialVariant")
			variant.Name = name
			variant.BaseMaterial = Enum.Material[base]
			variant.StudsPerTile = m.studs
			if variant.ColorMap ~= ids[m.paint] then
				variant.ColorMap = ids[m.paint]
				task.wait(15) -- Роблокс пакует материал сам и чаще не принимает: смотри в Output ошибки TexturePack
			end
			variant.Parent = folder
			MaterialService:SetBaseMaterialOverride(Enum.Material[base], name)
		end
	end
	return ids
end

return TextureBuilder
