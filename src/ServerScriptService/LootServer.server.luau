-- LootServer: раскладывает лут по точкам LootSpot на карте и даёт его подбирать (клавиша E).
--   оружие   — максимум 2 ствола; если оба слота заняты, оружие в руках меняется на новое, старое падает на землю
--              (такое же оружие, как у тебя уже есть, идёт в запас патронов)
--   патроны  — запас для всех твоих стволов
--   пластины — максимум 8 в кармане
--   гранаты  — максимум 3
--   снежная стенка — укрытие, которое ставят перед собой (модуль Walls), максимум 3
--   подарок  — снежинки новогоднего ивента (модуль Holiday), только пока он идёт
--   ящик снабжения — стоит только в местах за городом (точки SupplySpot в Map.Places), внутри мощный ствол, броня, патроны и граната
--   посылка с воздуха — такой же ящик, но с двойным содержимым; падает в середине матча в следующую зону
-- Когда игрок умирает, его оружие, патроны и пластины выпадают на землю.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local Ammo = require(script.Parent:WaitForChild("Ammo"))
local Bots = require(script.Parent:WaitForChild("Bots"))
local Holiday = require(script.Parent:WaitForChild("Holiday"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local RateLimit = require(script.Parent:WaitForChild("RateLimit"))
local ammoEvent = RS:WaitForChild("AmmoEvent")
local weaponsFolder = SS:WaitForChild("Weapons")
local spots = workspace:WaitForChild("Map"):WaitForChild("LootSpots")

local MAX_WEAPONS = 2
local MAX_PLATES = 8
local MAX_GRENADES = 3
local MAX_WALLS = 3
local GIFT_CHANCE = 0.07     -- шанс, что вместо обычного предмета на точке подарок
local SPAWN_CHANCE = 0.85   -- шанс, что на точке что-то лежит
local SUPPLY_CHANCE = 0.3   -- один ящик снабжения в каждом месте есть всегда, остальные с таким шансом
local SUPPLY_WEAPONS = { "LMG", "Sniper", "DMR", "Rifle" }
local AIRDROP_PHASES = { [2] = true, [3] = true } -- в начале каких зон падает посылка
local AIRDROP_HEIGHT, AIRDROP_TIME = 260, 18     -- откуда и сколько секунд опускается

-- вес = как часто выпадает
local LOOT_TABLE = {
	{ kind = "weapon", id = "Rifle", weight = 10 },
	{ kind = "weapon", id = "SMG", weight = 10 },
	{ kind = "weapon", id = "DMR", weight = 5 },
	{ kind = "weapon", id = "Pistol", weight = 5 },
	{ kind = "weapon", id = "Shotgun", weight = 7 },
	{ kind = "weapon", id = "LMG", weight = 4 },
	{ kind = "weapon", id = "Sniper", weight = 3 },
	{ kind = "ammo", weight = 26 },
	{ kind = "plate", weight = 26 },
	{ kind = "grenade", weight = 12 },
	{ kind = "wall", weight = 10 },
}

local COLORS = {
	weapon = Color3.fromRGB(255, 170, 40),
	ammo = Color3.fromRGB(210, 210, 210),
	plate = Color3.fromRGB(120, 190, 255),
	grenade = Color3.fromRGB(120, 220, 120),
	crate = Color3.fromRGB(255, 110, 40),
	wall = Color3.fromRGB(190, 225, 255),
	gift = Color3.fromRGB(255, 80, 110),
}

local lootFolder = workspace:FindFirstChild("Loot") or Instance.new("Folder")
lootFolder.Name = "Loot"
lootFolder.Parent = workspace

local rng = Random.new()
for i = #LOOT_TABLE, 1, -1 do -- ствола нет в ServerStorage.Weapons: не выпадает
	local id = LOOT_TABLE[i].id
	if id and not weaponsFolder:FindFirstChild(id) then table.remove(LOOT_TABLE, i) end
end
local totalWeight = 0
for _, e in LOOT_TABLE do totalWeight += e.weight end

local function roll()
	local r = rng:NextNumber(0, totalWeight)
	for _, e in LOOT_TABLE do
		r -= e.weight
		if r <= 0 then return e end
	end
	return LOOT_TABLE[#LOOT_TABLE]
end

local function itemName(kind, id)
	if kind == "weapon" then
		local t = weaponsFolder:FindFirstChild(id)
		return t and t:GetAttribute("DisplayName") or id
	end
	return ({ ammo = "ПАТРОНЫ", plate = "БРОНЕПЛАСТИНА", grenade = "ГРАНАТА", crate = "ЯЩИК СНАБЖЕНИЯ", wall = "СНЕЖНАЯ СТЕНКА", gift = "ПОДАРОК" })[kind] or kind
end

local requestPickup -- объявлена ниже
local AUTO_PICKUP = 5     -- на каком расстоянии патроны и броня подбираются сами
local RUSH_LOOT_TIME = 20 -- в «Зарубе» умирают часто: выпавшее лежит столько секунд, чтобы карта не заросла

---------------------------------------------------------------- предмет на земле
local LOOT_MODELS = { ammo = "Ammo", plate = "Plate", grenade = "Grenade", crate = "Crate", wall = "WallItem", gift = "Gift" } -- имена в ReplicatedStorage.LootModels

-- кладёт на землю модель предмета (только вид, без столкновений)
local function addLook(model, cf, parent)
	local look = model:Clone()
	look.Name = "Look"
	local ret = look:FindFirstChild("Reticle")
	if ret then ret:Destroy() end
	for _, p in look:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CastShadow = true
		end
	end
	look:PivotTo(cf)
	look.Parent = parent
end

local function spawnLoot(kind, id, pos)
	local color = COLORS[kind]
	local m = Instance.new("Model")
	m.Name = "LootItem"
	m:SetAttribute("Kind", kind)
	if id then m:SetAttribute("ItemId", id) end

	local item = Instance.new("Part")
	item.Name = "Item"
	item.Anchored = true
	item.CanCollide = false
	item.CanTouch = false
	item.Material = Enum.Material.Metal
	if kind == "weapon" then
		-- настоящая модель оружия лежит на боку, а невидимый блок держит подсказку
		local gm = game:GetService("ReplicatedStorage"):FindFirstChild("GunModels")
		local model = gm and gm:FindFirstChild(id)
		local len = model and model:GetAttribute("Length") or 2.5
		item.Size = Vector3.new(0.8, 0.8, len)
		item.Transparency = 1
		item.CFrame = CFrame.new(pos + Vector3.new(0, -1.1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		if model then addLook(model, item.CFrame * CFrame.Angles(0, 0, math.rad(90)), m) end
	elseif kind == "ammo" then
		item.Size = Vector3.new(1.4, 0.9, 1.8)
		item.Color = Color3.fromRGB(90, 95, 60)
		item.CFrame = CFrame.new(pos + Vector3.new(0, -1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	elseif kind == "plate" then
		item.Size = Vector3.new(1.8, 2.2, 0.35)
		item.Color = Color3.fromRGB(90, 150, 210)
		item.CFrame = CFrame.new(pos + Vector3.new(0, -0.35, 0)) * CFrame.Angles(math.rad(-15), rng:NextNumber(0, 6.28), 0)
	elseif kind == "gift" or kind == "wall" then
		item.Size = Vector3.new(1.6, 1.6, 1.6)
		item.CFrame = CFrame.new(pos + Vector3.new(0, -0.7, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	elseif kind == "crate" then
		item.Size = Vector3.new(5, 3.2, 3.8)
		item.CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	else
		item.Shape = Enum.PartType.Ball
		item.Size = Vector3.new(0.9, 0.9, 0.9)
		item.Color = Color3.fromRGB(60, 75, 45)
		item.CFrame = CFrame.new(pos + Vector3.new(0, -1, 0))
	end
	-- если для предмета есть модель, простую деталь прячем под ней
	local folder = RS:FindFirstChild("LootModels")
	local lootModel = folder and LOOT_MODELS[kind] and folder:FindFirstChild(LOOT_MODELS[kind])
	if lootModel then
		item.Transparency = 1
		addLook(lootModel, item.CFrame, m)
	end
	item.Parent = m

	if kind == "crate" then -- столб света: ящик видно из самолёта
		local beam = Instance.new("Part")
		beam.Name = "Beam"
		beam.Shape = Enum.PartType.Cylinder
		beam.Size = Vector3.new(140, 1.6, 1.6)
		beam.CFrame = CFrame.new(pos + Vector3.new(0, 71, 0)) * CFrame.Angles(0, 0, math.rad(90))
		beam.Anchored = true
		beam.CanCollide, beam.CanQuery, beam.CanTouch, beam.CastShadow = false, false, false, false
		beam.Material = Enum.Material.Neon
		beam.Color = color
		beam.Transparency = 0.65
		beam.Parent = m
	end

	-- светящийся круг под предметом
	local glow = Instance.new("Part")
	glow.Name = "Glow"
	glow.Shape = Enum.PartType.Cylinder
	glow.Size = kind == "crate" and Vector3.new(0.05, 8, 8) or Vector3.new(0.05, 3, 3)
	glow.CFrame = CFrame.new(pos + Vector3.new(0, -1.45, 0)) * CFrame.Angles(0, 0, math.rad(90))
	glow.Anchored = true
	glow.CanCollide = false
	glow.CanQuery = false
	glow.CanTouch = false
	glow.Material = Enum.Material.Neon
	glow.Color = color
	glow.Transparency = 0.55
	glow.CastShadow = false
	glow.Parent = m

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 7
	light.Brightness = 1.2
	light.Parent = item

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(160, 20)
	bb.StudsOffset = Vector3.new(0, kind == "crate" and 3 or 1.8, 0)
	bb.MaxDistance = kind == "crate" and 80 or kind == "weapon" and 40 or 14 -- издалека подписан только ствол, иначе надписи налезают друг на друга
	bb.LightInfluence = 0
	bb.Parent = item
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Text = itemName(kind, id)
	label.Parent = bb

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = kind == "crate" and "Открыть" or "Подобрать"
	prompt.ObjectText = itemName(kind, id)
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = item
	prompt.Triggered:Connect(function(player)
		requestPickup(player, m)
	end)

	m.PrimaryPart = item
	m.Parent = lootFolder
	return m
end

---------------------------------------------------------------- подбор
local function weaponTools(player)
	local list = {}
	for _, container in { player.Character, player:FindFirstChild("Backpack") } do
		if container then
			for _, t in container:GetChildren() do
				if t:IsA("Tool") and t:GetAttribute("IsWeapon") then table.insert(list, t) end
			end
		end
	end
	table.sort(list, function(a, b) return (a:GetAttribute("Slot") or 99) < (b:GetAttribute("Slot") or 99) end)
	return list
end

local function freeSlot(list)
	for slot = 1, MAX_WEAPONS do
		local taken = false
		for _, t in list do
			if t:GetAttribute("Slot") == slot then taken = true end
		end
		if not taken then return slot end
	end
	return nil
end

-- патроны считает клиент, поэтому сервер ведёт свой счёт и сообщает клиенту о прибавке
local function addAmmo(player, tool, amount)
	Ammo.add(tool, amount)
	ammoEvent:FireClient(player, tool, amount)
end

-- left: сколько патронов осталось в поднимаемом стволе, nil — он новый
local function giveWeapon(player, id, dropPos, left)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChild("Backpack")
	local template = weaponsFolder:FindFirstChild(id)
	if not (hum and backpack and template) then return false end

	local list = weaponTools(player)
	for _, t in list do
		if t.Name == id then
			-- такое оружие уже есть — забираем как патроны к нему
			addAmmo(player, t, math.min((t:GetAttribute("MagSize") or 30) * 2, left or math.huge))
			return true
		end
	end

	local slot = freeSlot(list)
	local equipNew = char:FindFirstChildOfClass("Tool") == nil
	if not slot then
		-- оба слота заняты: меняем оружие в руках, старое бросаем
		local replaced = char:FindFirstChildOfClass("Tool")
		if not (replaced and replaced:GetAttribute("IsWeapon")) then replaced = list[#list] end
		slot = replaced:GetAttribute("Slot") or MAX_WEAPONS
		equipNew = replaced.Parent == char
		hum:UnequipTools()
		spawnLoot("weapon", replaced.Name, dropPos):SetAttribute("Left", Ammo.left(replaced))
		replaced:Destroy()
	end

	local tool = template:Clone()
	tool:SetAttribute("Slot", slot)
	tool:SetAttribute("Left", left)
	tool.Parent = backpack
	if equipNew then hum:EquipTool(tool) end
	return true
end

local function pickup(player, m)
	if not m.Parent or m:GetAttribute("Taken") then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	if not player:GetAttribute("InMatch") or not char:GetAttribute("Fighter") then return end -- из лобби лут не взять
	local state = char:GetAttribute("DeployState")
	if state == "plane" or state == "freefall" then return end

	local kind, id = m:GetAttribute("Kind"), m:GetAttribute("ItemId")
	local pos = m.PrimaryPart.Position + Vector3.new(0, 1, 0)
	local ok = false
	if kind == "weapon" then
		m:SetAttribute("Taken", true)
		ok = giveWeapon(player, id, pos, m:GetAttribute("Left"))
		if not ok then m:SetAttribute("Taken", nil) end
	elseif kind == "ammo" then
		local list = weaponTools(player)
		for _, t in list do
			addAmmo(player, t, (t:GetAttribute("MagSize") or 30) * 2)
		end
		ok = #list > 0
	elseif kind == "plate" then
		local p = char:GetAttribute("Plates") or 0
		if p < MAX_PLATES then
			char:SetAttribute("Plates", p + 1)
			ok = true
		end
	elseif kind == "grenade" then
		local g = char:GetAttribute("Grenades") or 0
		if g < MAX_GRENADES then
			char:SetAttribute("Grenades", g + 1)
			ok = true
		end
	elseif kind == "wall" then
		local w = char:GetAttribute("Walls") or 0
		if w < MAX_WALLS then
			char:SetAttribute("Walls", w + 1)
			ok = true
		end
	elseif kind == "gift" then
		Holiday.gift(player)
		ok = true
	elseif kind == "crate" then
		-- содержимое ложится на место ящика; патроны и броня подберутся сами, если подойти
		local floor = m.PrimaryPart.Position - Vector3.new(0, 0.1, 0)
		local pool = {}
		for _, w in SUPPLY_WEAPONS do
			if weaponsFolder:FindFirstChild(w) then table.insert(pool, w) end
		end
		rng:Shuffle(pool)
		local airdrop = m:GetAttribute("Airdrop")
		local items = { "plate", "plate", "ammo", "grenade" }
		if airdrop then
			for _, item in { "plate", "plate", "ammo", "grenade" } do table.insert(items, item) end
		end
		for i = 1, math.min(airdrop and 2 or 1, #pool) do
			spawnLoot("weapon", pool[i], floor + Vector3.new(0, 0, (i - 1) * 2.5))
		end
		for i, item in items do
			local a = i / #items * 2 * math.pi
			spawnLoot(item, nil, floor + Vector3.new(math.cos(a), 0, math.sin(a)) * (airdrop and 3 or 1.8))
		end
		ok = true
	end
	if ok then
		m:Destroy()
		Progress.event(player, "loot", 1)
	end
end

-- игрок просит предмет: подсказкой или клавишей E из LootClient (надёжнее стандартного нажатия подсказки)
local REACH = 14 -- подсказка видна с 9, остальное запас на задержку сети
local mayPickup = RateLimit.new(6, 6)
requestPickup = function(player, m)
	if typeof(m) ~= "Instance" or m.Parent ~= lootFolder or not m:IsA("Model") or not m.PrimaryPart then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not ((root.Position - m.PrimaryPart.Position).Magnitude <= REACH) then return end
	if mayPickup(player) then pickup(player, m) end
end
RS:WaitForChild("PickupEvent").OnServerEvent:Connect(requestPickup)

-- патроны, пластины и гранаты подбираются сами, если пройти рядом; на E берут только стволы
task.spawn(function()
	while true do
		task.wait(0.2)
		for _, player in Players:GetPlayers() do
			local root = player:GetAttribute("InMatch") and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				for _, m in lootFolder:GetChildren() do
					local kind = m:GetAttribute("Kind")
					if kind ~= "weapon" and kind ~= "crate" and m.PrimaryPart and (m.PrimaryPart.Position - root.Position).Magnitude < AUTO_PICKUP then
						pickup(player, m)
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------- выпадение лута при смерти
local function dropLoot(kind, id, pos, left)
	local m = spawnLoot(kind, id, pos)
	m:SetAttribute("Left", left)
	if workspace:GetAttribute("MatchMode") == "Rush" then game:GetService("Debris"):AddItem(m, RUSH_LOOT_TIME) end
end

local function onCharacter(player, char)
	local hum = char:WaitForChild("Humanoid")
	hum.Died:Connect(function()
		local root = char:FindFirstChild("HumanoidRootPart")
		if not root or not char:GetAttribute("Fighter") then return end
		local center = root.Position
		-- лут выпадает только на карте (в лобби нет)
		if math.abs(center.X) > 850 or math.abs(center.Z) > 850 then return end
		local i = 0
		local function dropPos()
			i += 1
			local a = i * 1.3
			return center + Vector3.new(math.cos(a) * 4, -1, math.sin(a) * 4)
		end
		for _, t in weaponTools(player) do
			dropLoot("weapon", t.Name, dropPos(), Ammo.left(t))
		end
		dropLoot("ammo", nil, dropPos())
		for _ = 1, math.min(char:GetAttribute("Plates") or 0, 3) do
			dropLoot("plate", nil, dropPos())
		end
	end)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char) onCharacter(player, char) end)
end)
for _, player in Players:GetPlayers() do
	if player.Character then task.spawn(onCharacter, player, player.Character) end
	player.CharacterAdded:Connect(function(char) onCharacter(player, char) end)
end

-- с бота падает его ствол, патроны и иногда пластина
Bots.Died:Connect(function(pos, weapon)
	if weapon then dropLoot("weapon", weapon, pos + Vector3.new(2, -1, 0)) end
	dropLoot("ammo", nil, pos + Vector3.new(-2, -1, 0))
	if rng:NextNumber() < 0.5 then dropLoot("plate", nil, pos + Vector3.new(0, -1, 2)) end
end)

---------------------------------------------------------------- посылка с воздуха
-- атрибут AirdropAt: где лежит или куда падает посылка (её рисует карта игрока), пусто — посылки нет
local function airdropSpot()
	local center, radius = workspace:GetAttribute("ZoneNextCenter"), workspace:GetAttribute("ZoneNextRadius")
	if not center then return nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { lootFolder }
	for _ = 1, 60 do
		local a, r = rng:NextNumber(0, 2 * math.pi), radius * 0.8 * math.sqrt(rng:NextNumber())
		local hit = workspace:Raycast(Vector3.new(center.X + math.cos(a) * r, 370, center.Z + math.sin(a) * r), Vector3.new(0, -500, 0), params)
		if hit and hit.Instance == workspace.Terrain and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.92 then return hit.Position end
	end
	return nil
end

local function airdrop()
	local id = workspace:GetAttribute("MatchId")
	local ground = airdropSpot()
	local models = SS:FindFirstChild("Models")
	local canopy, crate = models and models:FindFirstChild("Canopy"), RS.LootModels:FindFirstChild("Crate")
	if not (ground and crate) then return end
	local fall = Instance.new("Model")
	fall.Name = "Airdrop"
	addLook(crate, CFrame.new(), fall)
	if canopy then
		local dome = canopy.Body:Clone()
		dome.Anchored, dome.CanCollide, dome.CanQuery = true, false, false
		dome.Color = COLORS.crate
		dome.CFrame = CFrame.new(0, 11, 0)
		dome.Parent = fall
	end
	fall.WorldPivot = CFrame.new()
	fall:PivotTo(CFrame.new(ground + Vector3.new(0, AIRDROP_HEIGHT, 0)))
	fall.Parent = lootFolder
	workspace:SetAttribute("AirdropAt", ground)
	local started = os.clock()
	while fall.Parent and os.clock() - started < AIRDROP_TIME do
		local left = 1 - (os.clock() - started) / AIRDROP_TIME
		fall:PivotTo(CFrame.new(ground + Vector3.new(0, 1.6 + left * AIRDROP_HEIGHT, 0)) * CFrame.Angles(0, left * 5, 0))
		task.wait()
	end
	fall:Destroy()
	if workspace:GetAttribute("MatchId") ~= id or workspace:GetAttribute("MatchState") ~= "live" then
		if workspace:GetAttribute("AirdropAt") == ground then workspace:SetAttribute("AirdropAt", nil) end
		return
	end
	local m = spawnLoot("crate", nil, ground + Vector3.new(0, 1.5, 0))
	m:SetAttribute("Airdrop", true)
	m.Destroying:Connect(function() -- открыли или матч кончился
		if workspace:GetAttribute("AirdropAt") == ground then workspace:SetAttribute("AirdropAt", nil) end
	end)
end

workspace:GetAttributeChangedSignal("ZonePhase"):Connect(function()
	local mode = workspace:GetAttribute("MatchMode")
	if mode and mode ~= "Rush" and AIRDROP_PHASES[workspace:GetAttribute("ZonePhase")] then airdrop() end
end)

---------------------------------------------------------------- раскладка лута (заново в начале каждого матча)
local function spawnAll()
	lootFolder:ClearAllChildren()
	local spawned = 0
	local gifts = Holiday.active()
	for i, spot in spots:GetChildren() do
		if rng:NextNumber() < SPAWN_CHANCE then
			local e = roll()
			if gifts and rng:NextNumber() < GIFT_CHANCE then e = { kind = "gift" } end
			spawnLoot(e.kind, e.id, spot.Position)
			spawned += 1
		end
		if i % 40 == 0 then task.wait() end
	end
	local crates = 0
	local places = workspace.Map:FindFirstChild("Places")
	if places and workspace:GetAttribute("MatchMode") ~= "Rush" then -- «Заруба» идёт в городе, ящики там ни к чему
		for _, place in places:GetChildren() do
			local free = {}
			for _, spot in place:GetDescendants() do
				if spot.Name == "SupplySpot" then table.insert(free, spot) end
			end
			rng:Shuffle(free)
			for i, spot in free do
				if i == 1 or rng:NextNumber() < SUPPLY_CHANCE then
					spawnLoot("crate", nil, spot.Position)
					crates += 1
				end
			end
		end
	end
	print("[Loot] разложено предметов: " .. spawned .. ", ящиков снабжения: " .. crates)
end
spawnAll()
workspace:GetAttributeChangedSignal("MatchState"):Connect(function()
	local state = workspace:GetAttribute("MatchState")
	if state == "drop" or (state == "live" and workspace:GetAttribute("MatchMode") == "Rush") then
		spawnAll()
	end
end)
