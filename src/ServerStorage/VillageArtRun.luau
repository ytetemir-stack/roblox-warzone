-- VillageArtRun: украшает всю карту. Запускать в редакторе у копии модуля, иначе Studio отдаст старую версию:
--   local run = script:Clone(); run.Parent = ServerStorage; require(run)({ "ДЕРЕВНЯ" }) или без списка для всех мест.
--   Недостающие сетки рисует и загружает сам. Чтобы перерисовать сетку, удали её из ServerStorage.ArtModels.
local PLACES = {
	["ДЕРЕВНЯ"] = {
		center = Vector3.new(-334, 7, 357), yard = 24,
		lamps = { { -352, 340 }, { -314, 356 }, { -346, 376 }, { -318, 326 }, { -372, 320 } },
		top = Vector3.new(-334, 39, 357),
		strings = { Vector3.new(-366, 16, 343), Vector3.new(-301, 16, 366), Vector3.new(-356, 16, 379), Vector3.new(-299, 16, 347), Vector3.new(-326, 30, 325) },
		mounds = { { -390, 307 }, { -386, 350 }, { -250, 350 }, { -330, 290 }, { -364, 290 }, { -352, 268 } },
	},
	["СТАНЦИЯ"] = { center = Vector3.new(380, 7, 360) },
	["РАДАР"] = { center = Vector3.new(380, 7, -340) },
	["ОЗЕРО"] = {},
	["ЛЕСОПИЛКА"] = { center = Vector3.new(85, 7, -450), lamps = { { 65, -415 }, { 105, -415 } } },
	["ЛАГЕРЬ"] = { center = Vector3.new(-424, 7, -45), lamps = { { -416, -26 }, { -454, -64 } } },
	["ФЕРМА"] = { center = Vector3.new(-134, 7, 250), lamps = { { -99, 250 }, { -134, 285 } } },
	["ЗАПРАВКА"] = { center = Vector3.new(388, 7, -42), lamps = { { 404, -14 }, { 372, -14 } } },
	["САМОЛЁТ"] = {},
	["ГОРНОЛЫЖКА"] = { center = Vector3.new(-430, 7, 490), lamps = { { -450, 515 } } },
	["ГОРОД"] = {},
	["ДОРОГИ"] = {}, -- дома, стоящие вдали от всех мест
}
local SKIRTS = { Fence = true, LogPile = true, Woodpile = true, Sandbags = true, PlankStack = true, HayRoll = true, HayStack = true, Wreck = true, TireStack = true }
local NEAR = 150 -- дальше этого от места дом относится к дорогам

return function(only)
	local SS = game:GetService("ServerStorage")
	local tmp = Instance.new("Folder")
	tmp.Name = "ArtTemp"
	tmp.Parent = SS
	for _, n in { "GunBuilder", "VillageArt" } do SS[n]:Clone().Parent = tmp end
	local VA = require(tmp.VillageArt)
	tmp:Destroy()
	for _, n in VA.Names do
		if not SS.ArtModels:FindFirstChild(n) then
			VA.model(n, function(em, name)
				local result, id = game:GetService("AssetService"):CreateAssetAsync(em, Enum.AssetType.Mesh, { Name = "WZ Art " .. name, Description = "Map decoration" })
				assert(result == Enum.CreateAssetResult.Success, name .. ": " .. tostring(result))
				return Content.fromAssetId(id)
			end).Parent = SS.ArtModels
			task.wait(0.5)
		end
	end

	local map = workspace.Map
	-- середина места: по его предметам
	local middles = {}
	for name, spec in PLACES do
		local folder = map.Places:FindFirstChild(name)
		if folder and name ~= "ДОРОГИ" then
			local sum, count = Vector3.zero, 0
			for _, c in folder:GetChildren() do
				if c:IsA("PVInstance") then sum, count = sum + c:GetPivot().Position, count + 1 end
			end
			middles[name] = spec.center or sum / count
		end
	end
	local function placeOf(p)
		if math.abs(p.X) < 175 and math.abs(p.Z) < 150 then return "ГОРОД" end
		local best, distance = "ДОРОГИ", NEAR
		for name, middle in middles do
			local d = ((p - middle) * Vector3.new(1, 0, 1)).Magnitude
			if d < distance then best, distance = name, d end
		end
		return best
	end

	local houses, paths, yards = {}, {}, {}
	for _, m in map.Buildings:GetChildren() do
		if m:IsA("Model") and (m.Name == "Cabin" or m.Name == "House" or m.Name == "FishingHut") then
			local name = placeOf(m:GetPivot().Position)
			houses[name] = houses[name] or {}
			table.insert(houses[name], m)
			local center, floor = PLACES[name].center, m:FindFirstChild("Base")
			if center and floor then table.insert(paths, { (floor.CFrame * CFrame.new(0, 0, -floor.Size.Z / 2 - 3)).Position, center }) end
		end
	end
	for _, spec in PLACES do
		if spec.yard then table.insert(yards, { spec.center, spec.yard }) end
	end

	local report = {}
	for name, spec in PLACES do
		if not only or table.find(only, name) then
			local skirts, roofs = {}, {}
			local folder = map.Places:FindFirstChild(name)
			for _, d in folder and folder:GetDescendants() or {} do
				if d:IsA("BasePart") then
					if SKIRTS[d.Name] then
						table.insert(skirts, d)
					elseif d.Name == "RoofSnow" and d.Size.Magnitude > 9 and d.Parent.Name ~= "ArmyTent" and d.Parent.Name ~= "OpenContainer" then
						table.insert(roofs, d)
					end
				end
			end
			local apartments = {}
			for _, m in name == "ГОРОД" and map.Buildings:GetChildren() or {} do
				if m.Name == "Apartment" then table.insert(apartments, m) end
			end
			local full = table.clone(spec)
			full.apartments = apartments
			full.houses, full.skirts, full.roofs, full.autoLamps = houses[name], skirts, roofs, name ~= "ДЕРЕВНЯ" and name ~= "ГОРОД" -- там фонари уже стоят
			local art = VA.dress(name, full)
			table.insert(report, ("%s: домов %d, деталей %d"):format(name, #(houses[name] or {}), #art:GetDescendants()))
			task.wait()
		end
	end
	return VA, table.concat(report, "\n"), paths, yards
end
