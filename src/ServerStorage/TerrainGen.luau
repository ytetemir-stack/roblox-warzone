-- TerrainGen: зимний рельеф карты (только для редактора).
-- Карта ±600 студов, вокруг горы до ±800. Река с запада на восток не идёт — она течёт с севера на юг по x≈200.
local G = {}

G.HALF = 800             -- весь террейн
G.PLAY = 600             -- игровая зона
G.WATER_LEVEL = -3
G.FLOOR = -28

-- локации: центр, радиус ровной площадки, плавный переход, высота площадки
G.POIS = {
	{ name = "ГОРОД", x = 0, z = 0, r = 190, fall = 60, h = 0 },
	{ name = "СТАНЦИЯ", x = 360, z = 340, r = 120, fall = 50, h = 0 },
	{ name = "ДЕРЕВНЯ", x = -340, z = 320, r = 110, fall = 60, h = 4 },
	{ name = "РАДАР", x = 380, z = -340, r = 95, fall = 70, h = 30 },
	{ name = "ОЗЕРО", x = -330, z = -320, r = 0, fall = 0, h = 0 }, -- только подпись
}
G.LAKE = { x = -330, z = -320, r = 115 }

-- дороги: отрезки (x1, z1) -> (x2, z2)
G.ROADS = {
	{ -600, 0, 600, 0 },          -- главная запад-восток
	{ 0, -600, 0, 600 },          -- главная север-юг
	{ 0, 340, 300, 340 },         -- к станции
	{ -300, 320, 0, 320 },        -- к деревне
	{ 0, -330, 300, -330 },       -- к радару
}

function G.riverX(z)
	return 200 + 40 * math.sin(z / 130)
end

local function smoothstep(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
G.smoothstep = smoothstep

local function segDist(px, pz, x1, z1, x2, z2)
	local dx, dz = x2 - x1, z2 - z1
	local len2 = dx * dx + dz * dz
	local t = math.clamp(((px - x1) * dx + (pz - z1) * dz) / len2, 0, 1)
	local cx, cz = x1 + dx * t, z1 + dz * t
	return math.sqrt((px - cx) ^ 2 + (pz - cz) ^ 2)
end

-- высота, материал, есть ли вода над землёй
function G.sample(x, z)
	local n = math.noise
	-- холмы внутри карты
	local hills = 13 * n(x / 210 + 10.3, z / 210 + 4.7) + 6 * n(x / 75 + 3.1, z / 75 + 7.9) + 5
	hills = math.max(hills, -1)

	-- выравнивание под локации и дороги
	local bestW, target = 0, 0
	for _, p in G.POIS do
		if p.r > 0 then
			local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
			local w = 1 - smoothstep(p.r, p.r + p.fall, d)
			if w > bestW then bestW, target = w, p.h end
		end
	end
	local roadW = 0
	for _, r in G.ROADS do
		local d = segDist(x, z, r[1], r[2], r[3], r[4])
		roadW = math.max(roadW, 1 - smoothstep(14, 34, d))
	end
	if roadW > bestW then bestW, target = roadW, 0 end
	local h = hills * (1 - bestW) + target * bestW

	local mat = Enum.Material.Snow
	local water = false

	-- озеро (замёрзшее)
	local ld = math.sqrt((x - G.LAKE.x) ^ 2 + (z - G.LAKE.z) ^ 2)
	if ld < G.LAKE.r + 40 then
		local k = 1 - smoothstep(G.LAKE.r - 10, G.LAKE.r + 40, ld)
		h = h * (1 - k) + (-1.5) * k
		if ld < G.LAKE.r then mat = Enum.Material.Glacier end
	end

	-- река
	local rd = math.abs(x - G.riverX(z))
	if rd < 60 then
		local bed
		if rd < 24 then
			bed = -13 + (rd / 24) ^ 2 * 8
		else
			bed = -5 + smoothstep(24, 60, rd) * (h + 5)
		end
		if bed < h then
			h = bed
			if rd < 30 then mat = Enum.Material.Ground end
			if rd < 34 and h < G.WATER_LEVEL then water = true end
		end
	end

	-- горы по краям
	local edge = math.max(math.abs(x), math.abs(z)) * 0.7 + math.sqrt(x * x + z * z) * 0.3
	local mk = smoothstep(560, 760, edge)
	if mk > 0 then
		local mh = 170 + 110 * n(x / 230 + 1.7, z / 230 + 8.2) + 45 * n(x / 60, z / 60) + 15 * n(x / 18, z / 18)
		h = h + mk * math.max(mh, 40)
	end

	-- асфальт на дорогах
	if roadW > 0.75 and not water and mat == Enum.Material.Snow and h < 2 then
		mat = Enum.Material.Asphalt
	end
	return h, mat, water, mk
end

function G.writeChunk(T, cx0, cz0, size)
	local nx = size // 4
	local Hs, Ms, Ws, Ks = {}, {}, {}, {}
	local maxH = G.WATER_LEVEL
	for i = 0, nx + 1 do
		Hs[i], Ms[i], Ws[i], Ks[i] = {}, {}, {}, {}
		for k = 0, nx + 1 do
			local x = cx0 + (i - 1) * 4 + 2
			local z = cz0 + (k - 1) * 4 + 2
			local h, mat, water, mk = G.sample(x, z)
			Hs[i][k], Ms[i][k], Ws[i][k], Ks[i][k] = h, mat, water, mk
			if h > maxH then maxH = h end
		end
	end
	local y0 = G.FLOOR
	local y1 = math.ceil((maxH + 8) / 4) * 4
	local ny = (y1 - y0) // 4
	local mats, occ = table.create(nx), table.create(nx)
	for i = 1, nx do
		mats[i], occ[i] = table.create(ny), table.create(ny)
		for j = 1, ny do
			mats[i][j], occ[i][j] = table.create(nx), table.create(nx)
		end
		for k = 1, nx do
			local h, mat, water, mk = Hs[i][k], Ms[i][k], Ws[i][k], Ks[i][k]
			-- крутые склоны — камень
			local slope = math.max(math.abs(Hs[i + 1][k] - Hs[i - 1][k]), math.abs(Hs[i][k + 1] - Hs[i][k - 1])) / 8
			if slope > 0.9 and mat == Enum.Material.Snow then
				mat = (mk > 0.3) and Enum.Material.Rock or Enum.Material.Slate
			end
			for j = 1, ny do
				local vb = y0 + (j - 1) * 4
				local fill = math.clamp((h - vb) / 4, 0, 1)
				if fill > 0 then
					local deep = (h - vb) > 8
					mats[i][j][k] = deep and Enum.Material.Rock or mat
					occ[i][j][k] = fill
				elseif water and vb < G.WATER_LEVEL then
					mats[i][j][k] = Enum.Material.Water
					occ[i][j][k] = math.clamp((G.WATER_LEVEL - vb) / 4, 0, 1)
				else
					mats[i][j][k] = Enum.Material.Air
					occ[i][j][k] = 0
				end
			end
		end
	end
	T:WriteVoxels(Region3.new(Vector3.new(cx0, y0, cz0), Vector3.new(cx0 + size, y1, cz0 + size)), 4, mats, occ)
end

return G
