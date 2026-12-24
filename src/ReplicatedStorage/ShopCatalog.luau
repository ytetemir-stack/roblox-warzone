-- ShopCatalog: что продаётся в лобби (камуфляжи стволов и цвета парашюта) и как это выглядит.
-- Общий для сервера и клиента.
local Catalog = {}

Catalog.Camos = {
	{ id = "default", name = "СТАНДАРТ", price = 0 },
	{ id = "arctic", name = "АРКТИКА", price = 300, color = Color3.fromRGB(222, 228, 234), material = Enum.Material.Fabric },
	{ id = "woodland", name = "ЛЕС", price = 300, color = Color3.fromRGB(72, 86, 56), material = Enum.Material.Fabric },
	{ id = "desert", name = "ПУСТЫНЯ", price = 300, color = Color3.fromRGB(186, 160, 116), material = Enum.Material.Fabric },
	{ id = "urban", name = "ГОРОД", price = 400, color = Color3.fromRGB(104, 110, 118), material = Enum.Material.Concrete },
	{ id = "cobalt", name = "КОБАЛЬТ", price = 800, color = Color3.fromRGB(38, 78, 168), material = Enum.Material.Metal },
	{ id = "crimson", name = "БАГРОВЫЙ", price = 800, color = Color3.fromRGB(140, 24, 30), material = Enum.Material.Metal },
	{ id = "ice", name = "ЛЁД", price = 1500, color = Color3.fromRGB(150, 210, 255), material = Enum.Material.Glass },
	{ id = "gold", name = "ЗОЛОТО", price = 2500, color = Color3.fromRGB(240, 185, 60), material = Enum.Material.Foil },
}

-- эти камуфляжи не продаются: открываются сами на нужном уровне
for _, it in {
	{ id = "mint", name = "МЯТА", price = 0, level = 3, color = Color3.fromRGB(120, 220, 180), material = Enum.Material.Metal },
	{ id = "sunset", name = "ЗАКАТ", price = 0, level = 6, color = Color3.fromRGB(255, 120, 70), material = Enum.Material.Metal },
	{ id = "violet", name = "ФИОЛЕТ", price = 0, level = 10, color = Color3.fromRGB(150, 70, 240), material = Enum.Material.Neon },
	{ id = "obsidian", name = "ОБСИДИАН", price = 0, level = 20, color = Color3.fromRGB(24, 20, 34), material = Enum.Material.Glass },
} do
	table.insert(Catalog.Camos, it)
end

-- награды новогоднего ивента (HolidayTrack): купить нельзя, после ивента остаются у тех, кто получил
for _, it in {
	{ id = "candy", name = "КАРАМЕЛЬ", price = 0, holiday = true, color = Color3.fromRGB(235, 45, 80), material = Enum.Material.Foil },
	{ id = "frost", name = "ИНЕЙ", price = 0, holiday = true, color = Color3.fromRGB(110, 225, 255), material = Enum.Material.Neon },
} do
	table.insert(Catalog.Camos, it)
end

Catalog.Chutes = {
	{ id = "default", name = "ХАКИ", price = 0, color = Color3.fromRGB(85, 95, 60), material = Enum.Material.Fabric },
	{ id = "white", name = "СНЕГ", price = 150, color = Color3.fromRGB(238, 240, 245), material = Enum.Material.Fabric },
	{ id = "red", name = "КРАСНЫЙ", price = 200, color = Color3.fromRGB(200, 40, 40), material = Enum.Material.Fabric },
	{ id = "blue", name = "СИНИЙ", price = 200, color = Color3.fromRGB(40, 90, 200), material = Enum.Material.Fabric },
	{ id = "black", name = "НОЧЬ", price = 250, color = Color3.fromRGB(25, 25, 30), material = Enum.Material.Fabric },
	{ id = "neon", name = "НЕОН", price = 600, color = Color3.fromRGB(120, 255, 90), material = Enum.Material.Neon },
	{ id = "holly", name = "ЁЛОЧНЫЙ", price = 0, holiday = true, color = Color3.fromRGB(30, 150, 85), material = Enum.Material.Foil },
	{ id = "gold", name = "ЗОЛОТОЙ", price = 1200, color = Color3.fromRGB(240, 185, 60), material = Enum.Material.Foil },
}

function Catalog.list(kind)
	return kind == "chute" and Catalog.Chutes or Catalog.Camos
end

-- можно ли надеть вещь: owned — куплена ли, level — уровень игрока
function Catalog.available(item, owned, level)
	if item.level then return level >= item.level end
	if item.holiday then return owned == true end
	return item.price == 0 or owned
end

function Catalog.find(kind, id)
	for _, it in Catalog.list(kind) do
		if it.id == id then return it end
	end
	return nil
end

-- эти детали не красим: стёкла прицелов, сетки, точки крепления
local SKIP = { Root = true, Reticle = true, Holo = true, ProjectorSight = true, ZoomPart = true, ScopeRet = true, Flash = true }

-- покрасить модель ствола в камуфляж ("default" — ничего не делает, модель и так стандартная)
function Catalog.applyCamo(model, id)
	local c = Catalog.find("camo", id or "default")
	if not c or not c.color then return end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and not SKIP[p.Name] and p.Transparency < 0.6 then
			p.Color = c.color
			p.Material = c.material
			if p:IsA("MeshPart") then pcall(function() p.TextureID = "" end) end
			local sm = p:FindFirstChildOfClass("SpecialMesh")
			if sm then
				sm.TextureId = ""
				sm.VertexColor = Vector3.new(1, 1, 1)
			end
			for _, ch in p:GetChildren() do
				if ch:IsA("SurfaceAppearance") then
					ch:Destroy()
				elseif ch:IsA("Decal") then
					ch.Transparency = 1
				end
			end
		end
	end
end

return Catalog
