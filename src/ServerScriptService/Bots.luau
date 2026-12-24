-- Bots: боты, которые заполняют матч, если живых игроков мало.
--   Прыгают из самолёта к точкам лута (в «Зарубе» сразу стоят на них), ходят по карте, держатся зоны, стреляют в игроков и друг в друга.
--   Каждый бот — отдельный отряд (атрибут Squad, как у игроков). Над головой честно написано «БОТ».
--   MatchServer вызывает Bots.start / Bots.clear, LootServer слушает Bots.Died, чтобы выкинуть лут.
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local Damage = require(script.Parent:WaitForChild("Damage"))
local Parachute = require(script.Parent:WaitForChild("Parachute"))
local Catalog = require(RS:WaitForChild("ShopCatalog"))

local Bots = {}

-- сложность: чтобы боты стали злее, подними HIT_CHANCE и DAMAGE
local DAMAGE = 10              -- урон одной пули
local HIT_CHANCE = 0.5         -- шанс попасть вблизи; с расстоянием падает
local MIN_HIT_CHANCE = 0.12
local SIGHT = 140              -- на каком расстоянии замечает врага
local ANGRY_SIGHT = 300        -- на каком расстоянии отвечает тому, кто в него стрелял
local ARMOR = 50               -- одна пластина (у игрока три)
local BOT_SIGHT = 60           -- на каком расстоянии боты замечают друг друга
local BOT_VS_BOT = 0.4         -- множитель меткости по другим ботам: иначе они перебьют друг друга без игрока
local LANDING_GRACE = 4        -- столько секунд после приземления в игрока не стреляют
local THINK = 0.2              -- как часто бот думает, сек
local AIRDROP_RANGE, AIRDROP_CHANCE = 280, 0.5 -- с какого расстояния и как часто боты идут за посылкой
local WALK_SPEED = 14
local NAME_DISTANCE = 40       -- с какого расстояния видно имя
local MIN_SPAWN_GAP = 60       -- минимум между ботами на старте
local PLACE_RADIUS = 90        -- насколько далеко от ящика снабжения ещё считается тем же местом

-- прыжок из самолёта: скорости как у игрока (DeployClient)
local FREEFALL_SPEED, FREEFALL_STEER = 90, 70
local CHUTE_FALL, CHUTE_STEER = 20, 40
local MIN_OPEN_HEIGHT = 90     -- ниже этой высоты парашют раскрывается в любом случае

local WEAPONS = { "Rifle", "SMG", "Pistol" }
local NAMES = { "Снежок", "Пельмень", "Валенок", "Сугроб", "Пингвин", "Морж", "Борщ", "Кефир", "Тапок", "Мороз", "Чайник", "Кактус", "Батон", "Хомяк", "Шуруп" }
local SKINS = { Color3.fromRGB(234, 184, 146), Color3.fromRGB(204, 142, 105), Color3.fromRGB(124, 92, 70), Color3.fromRGB(255, 204, 153) }
local CLOTHES = { Color3.fromRGB(196, 62, 62), Color3.fromRGB(58, 110, 196), Color3.fromRGB(74, 142, 84), Color3.fromRGB(226, 150, 48), Color3.fromRGB(132, 84, 176), Color3.fromRGB(40, 168, 176) }
local PANTS = { Color3.fromRGB(52, 60, 84), Color3.fromRGB(92, 72, 58), Color3.fromRGB(70, 78, 92) }
local ANIMS = { idle = "rbxassetid://507766388", run = "rbxassetid://507767714", hold = "rbxassetid://507768375", fall = "rbxassetid://507767968" }

local rng = Random.new()
local alive = {}        -- модель бота -> номер отряда
local roster = {}       -- номер отряда -> { name, char }: все боты матча, и мёртвые тоже (для таблицы «Зарубы»)
local generation = 0    -- растёт с каждым матчем: старые боты по нему понимают, что пора остановиться
local landedAt = setmetatable({}, { __mode = "k" }) -- персонаж игрока -> когда приземлился

local died = Instance.new("BindableEvent")
Bots.Died = died.Event  -- (позиция, имя оружия)

---------------------------------------------------------------- модель
local template

local function getTemplate()
	if template then return template end
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if not ok then
		warn("[Bots] не удалось создать модель бота: " .. tostring(model))
		return nil
	end
	local animate = model:FindFirstChild("Animate")
	if animate then animate:Destroy() end -- анимации включаем сами
	template = model
	return template
end

local function paint(char)
	local skin = SKINS[rng:NextInteger(1, #SKINS)]
	local shirt = CLOTHES[rng:NextInteger(1, #CLOTHES)]
	local pants = PANTS[rng:NextInteger(1, #PANTS)]
	local bc = char:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors")
	bc.HeadColor3 = skin
	bc.LeftArmColor3, bc.RightArmColor3, bc.TorsoColor3 = shirt, shirt, shirt
	bc.LeftLegColor3, bc.RightLegColor3 = pants, pants
	bc.Parent = char
	return shirt
end

-- зимняя одежда из простых деталей: шапка с помпоном, шарф и рюкзак, чтобы боты не были голыми манекенами
local function dress(char, shirt)
	local accent = shirt
	while accent == shirt do accent = CLOTHES[rng:NextInteger(1, #CLOTHES)] end
	local function piece(to, shape, size, offset, color)
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.Fabric
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.CFrame = to.CFrame * offset
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = to, p
		w.Parent = p
		p.Parent = char
	end
	local head, torso = char:FindFirstChild("Head"), char:FindFirstChild("UpperTorso")
	if not (head and torso) then return end
	local h, t = head.Size, torso.Size
	local upright = CFrame.Angles(0, 0, math.rad(90)) -- цилиндр стоит вертикально
	piece(head, Enum.PartType.Cylinder, Vector3.new(h.Y * 0.45, h.X * 1.12, h.X * 1.12), CFrame.new(0, h.Y * 0.38, 0) * upright, accent)
	piece(head, Enum.PartType.Cylinder, Vector3.new(h.Y * 0.16, h.X * 1.24, h.X * 1.24), CFrame.new(0, h.Y * 0.2, 0) * upright, Color3.fromRGB(240, 242, 246))
	piece(head, Enum.PartType.Ball, Vector3.one * h.X * 0.42, CFrame.new(0, h.Y * 0.72, 0), Color3.fromRGB(240, 242, 246))
	piece(torso, Enum.PartType.Cylinder, Vector3.new(0.35, t.Z * 1.25, t.Z * 1.25), CFrame.new(0, t.Y * 0.5, 0) * upright, accent)
	piece(torso, Enum.PartType.Block, Vector3.new(t.X * 0.7, t.Y * 0.85, t.Z * 0.6), CFrame.new(0, 0, t.Z * 0.75), Color3.fromRGB(92, 72, 58))
end

local function giveGun(char, hum)
	local id = WEAPONS[rng:NextInteger(1, #WEAPONS)]
	local source = SS:WaitForChild("Weapons"):FindFirstChild(id)
	if not source then return nil end
	local tool = source:Clone()
	for _, d in tool:GetDescendants() do
		if d:IsA("LuaSourceContainer") then d:Destroy() end -- за бота стреляет этот модуль
	end
	hum:EquipTool(tool)
	return tool
end

local function loadAnim(animator, id, priority)
	local a = Instance.new("Animation")
	a.AnimationId = id
	local track = animator:LoadAnimation(a)
	track.Looped = true
	track.Priority = priority
	return track
end

---------------------------------------------------------------- зрение и выстрел
local function canSee(from, char, targetChar)
	local head = targetChar:FindFirstChild("Head")
	if not head then return false end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(from, head.Position - from, params)
	return hit == nil or hit.Instance:IsDescendantOf(targetChar)
end

local function playerTarget(player)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not (hum and hum.Health > 0 and player:GetAttribute("InMatch")) then return nil end
	if c:GetAttribute("DeployState") ~= "landed" then return nil end
	landedAt[c] = landedAt[c] or os.clock()
	if os.clock() - landedAt[c] < LANDING_GRACE then return nil end
	return c
end

local function findTarget(bot)
	local pos = bot.root.Position
	local eye = bot.head.Position
	local options = {}
	local function consider(c, maxDist)
		local r = c:FindFirstChild("HumanoidRootPart")
		local d = r and (r.Position - pos).Magnitude
		if d and d <= maxDist then table.insert(options, { char = c, dist = d }) end
	end
	local angryAt = bot.char:GetAttribute("LastAttackerId")
	for _, p in Players:GetPlayers() do
		local c = playerTarget(p)
		if c then consider(c, p.UserId == angryAt and ANGRY_SIGHT or SIGHT) end
	end
	for c, squad in alive do
		if squad ~= bot.squad and c:GetAttribute("DeployState") == "landed" then consider(c, BOT_SIGHT) end
	end
	table.sort(options, function(a, b) return a.dist < b.dist end)
	for i = 1, math.min(#options, 4) do -- лучи недешёвые, проверяем только ближайших
		if canSee(eye, bot.char, options[i].char) then return options[i].char, options[i].dist end
	end
	return nil
end

local function tracer(from, to)
	local dist = (to - from).Magnitude
	if dist < 0.1 then return end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 210, 120)
	p.Transparency = 0.3
	p.Size = Vector3.new(0.05, 0.05, dist)
	p.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -dist / 2)
	p.Parent = workspace
	Debris:AddItem(p, 0.04)
end

local function shootOnce(bot, target, dist)
	local hum = target:FindFirstChildOfClass("Humanoid")
	local torso = target:FindFirstChild("UpperTorso") or target:FindFirstChild("HumanoidRootPart")
	if not (hum and torso) or hum.Health <= 0 then return end
	local handle = bot.tool and bot.tool:FindFirstChild("Handle")
	local muzzle = handle and handle.Position or bot.head.Position

	local chance = math.max(MIN_HIT_CHANCE, HIT_CHANCE - dist / 300)
	local root = target:FindFirstChild("HumanoidRootPart")
	if root and root.AssemblyLinearVelocity.Magnitude > 18 then chance *= 0.6 end -- по бегущему попасть сложнее
	if target:GetAttribute("IsBot") then chance *= BOT_VS_BOT end

	local aim = torso.Position
	if rng:NextNumber() < chance then
		Damage.apply(hum, DAMAGE, bot.char)
	else
		aim += rng:NextUnitVector() * rng:NextNumber(2, 5)
	end
	tracer(muzzle, aim)
	local sound = bot.tool and bot.tool:GetAttribute("ShotSound") or ""
	local speed = bot.tool and bot.tool:GetAttribute("SoundSpeed") or 1
	RS.ShotFX:FireAllClients(bot.char, muzzle, sound, speed)
end

---------------------------------------------------------------- куда идти
local function zoneTarget()
	-- пока зона ждёт, ориентируемся на следующий круг; бежим туда заранее
	local c = workspace:GetAttribute("ZoneNextCenter") or workspace:GetAttribute("ZoneCenter")
	local r = workspace:GetAttribute("ZoneNextRadius") or workspace:GetAttribute("ZoneRadius")
	return c, r
end

local function flat(v) return Vector3.new(v.X, 0, v.Z) end

-- посылка с воздуха: каждый бот поблизости один раз решает, идти ли за ней; кто решил, топчется рядом
local function airdropGoal(bot)
	local at = workspace:GetAttribute("AirdropAt")
	if bot.airdrop ~= at then
		bot.airdrop = at
		bot.wantsAirdrop = at ~= nil and (flat(at) - flat(bot.root.Position)).Magnitude < AIRDROP_RANGE and rng:NextNumber() < AIRDROP_CHANCE
		if bot.wantsAirdrop then bot.goal = nil end
	end
	-- посылку никто не взял, а зона ушла: возвращаться к ней в газ не стоит
	local center, radius = zoneTarget()
	if bot.wantsAirdrop and center and (flat(at) - flat(center)).Magnitude > radius - 25 then bot.wantsAirdrop = false end
	if not bot.wantsAirdrop then return nil end
	local a = rng:NextNumber(0, 2 * math.pi)
	return at + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(6, 22)
end

local function pickDestination(bot, spots)
	local drop = airdropGoal(bot)
	if drop then return drop end
	local center, radius = zoneTarget()
	for _ = 1, 12 do
		local p = spots[rng:NextInteger(1, #spots)].Position
		local inZone = not center or (flat(p) - flat(center)).Magnitude < math.max(radius * 0.85, 12)
		if inZone and (p - bot.root.Position).Magnitude < 350 then return p end
	end
	if not center then return bot.root.Position end
	local a = rng:NextNumber(0, 2 * math.pi)
	local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.5
	local hit = workspace:Raycast(Vector3.new(p.X, 300, p.Z), Vector3.new(0, -600, 0))
	return hit and hit.Position or Vector3.new(p.X, bot.root.Position.Y, p.Z)
end

local function planRoute(bot, goal)
	bot.goal, bot.route, bot.step = goal, nil, 1
	for _, radius in { 2, 1 } do -- 1: узкие двери и комнаты с мебелью, широким путём туда не пройти
		local path = PathfindingService:CreatePath({ AgentRadius = radius, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function() path:ComputeAsync(bot.root.Position, goal) end)
		if ok and path.Status == Enum.PathStatus.Success then
			bot.route = path:GetWaypoints()
			return
		end
	end
end

local function walk(bot, spots)
	local pos = bot.root.Position
	local now = os.clock()

	-- застрял: прыгаем и ищем другую дорогу
	if now - bot.checkAt > 2 then
		if (pos - bot.checkPos).Magnitude < 1.5 then
			bot.hum.Jump = true
			bot.goal = nil
		end
		bot.checkAt, bot.checkPos = now, pos
	end

	if bot.airdrop ~= workspace:GetAttribute("AirdropAt") then airdropGoal(bot) end

	-- зона сменилась, а цель осталась снаружи
	local center, radius = zoneTarget()
	if bot.goal and center and (flat(bot.goal) - flat(center)).Magnitude > math.max(radius, 12) then bot.goal = nil end

	if not bot.goal or (flat(bot.goal) - flat(pos)).Magnitude < 5 then
		if now < bot.planAt then return end
		bot.planAt = now + 1.5
		planRoute(bot, pickDestination(bot, spots))
	end
	local route = bot.route
	if not route then
		bot.hum:MoveTo(bot.goal) -- путь не нашёлся: идём напрямик
		return
	end
	while route[bot.step] and (flat(route[bot.step].Position) - flat(pos)).Magnitude < 3 do
		bot.step += 1
	end
	local point = route[bot.step]
	if not point then
		bot.goal = nil
		return
	end
	if point.Action == Enum.PathWaypointAction.Jump then bot.hum.Jump = true end
	bot.hum:MoveTo(point.Position)
end

---------------------------------------------------------------- бой
local function fight(bot, target, dist)
	local root = target:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local now = os.clock()
	local toTarget = flat(root.Position - bot.root.Position)
	if toTarget.Magnitude > 0.1 then
		bot.align.CFrame = CFrame.lookAt(Vector3.zero, toTarget)
	end
	bot.align.Enabled = true
	bot.hum.AutoRotate = false

	-- шагаем вбок, чтобы не стоять столбом
	if now >= bot.strafeAt then
		bot.strafeAt = now + rng:NextNumber(0.8, 1.6)
		local side = bot.root.CFrame.RightVector * (rng:NextNumber() < 0.5 and -7 or 7)
		local ahead = dist > 60 and bot.root.CFrame.LookVector * 8 or Vector3.zero
		bot.hum:MoveTo(bot.root.Position + side + ahead)
	end

	if now < bot.shootAt then return end
	local shots = rng:NextInteger(3, 5)
	bot.shootAt = now + shots * 0.13 + rng:NextNumber(0.8, 1.6)
	task.spawn(function()
		for _ = 1, shots do
			if not alive[bot.char] or not target.Parent or not canSee(bot.head.Position, bot.char, target) then return end
			shootOnce(bot, target, dist)
			task.wait(0.13)
		end
	end)
end

local function gasDamage(bot, dt)
	local center, radius = workspace:GetAttribute("ZoneCenter"), workspace:GetAttribute("ZoneRadius")
	if not (center and radius) then return end
	if (flat(bot.root.Position) - flat(center)).Magnitude > radius then
		bot.hum:TakeDamage((workspace:GetAttribute("ZoneDPS") or 1) * dt)
	end
end

local function think(bot, spots, gen)
	task.wait(rng:NextNumber(0, THINK)) -- чтобы все боты не думали в один кадр
	local last = os.clock()
	while generation == gen and alive[bot.char] do
		local now = os.clock()
		gasDamage(bot, now - last)
		last = now

		local target, dist = findTarget(bot)
		if target then
			if target ~= bot.target then bot.shootAt = now + rng:NextNumber(0.6, 1.2) end -- реакция
			bot.goal = nil
			fight(bot, target, dist)
		else
			bot.align.Enabled = false
			bot.hum.AutoRotate = true
			walk(bot, spots)
		end
		bot.target = target

		local moving = flat(bot.root.AssemblyLinearVelocity).Magnitude > 1
		if moving ~= bot.moving then
			bot.moving = moving
			if moving then bot.runAnim:Play(0.15) else bot.runAnim:Stop(0.15) end
		end
		task.wait(THINK)
	end
end

---------------------------------------------------------------- прыжок из самолёта
-- место под открытым небом рядом с точкой: иначе боты садились бы на крыши
local function landingNear(goal)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain, workspace.Map }
	for radius = 0, 48, 8 do
		local turn = rng:NextNumber(0, 2 * math.pi)
		for i = 1, 8 do
			local a = turn + i * math.pi / 4
			local at = goal + Vector3.new(math.cos(a), 0, math.sin(a)) * radius
			local hit = workspace:Raycast(Vector3.new(at.X, 380, at.Z), Vector3.new(0, -500, 0), params)
			if hit and hit.Instance == workspace.Terrain and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.8 then return hit.Position end
		end
	end
	return goal
end

-- летит в самолёте, прыгает, когда цель рядом с маршрутом, и садится на парашюте. false — матч кончился или бота сбили
local function dropIn(bot, goal, gen)
	local char, root = bot.char, bot.root
	local function valid() return generation == gen and alive[char] ~= nil end
	local plane = workspace:WaitForChild("Plane")
	goal = landingNear(goal)
	local early = rng:NextNumber(20, 110) -- прыгают вразнобой, а не толпой

	root.Anchored = true
	bot.hum.NameDisplayDistance = 0 -- в самолёте все стоят в одной точке, имена слиплись бы
	char:SetAttribute("DeployState", "plane")
	while valid() do
		local cf = plane:GetPivot()
		if cf.Y < 1000 then -- самолёт в воздухе, а не спрятан
			root.CFrame = cf
			local ahead = flat(goal - cf.Position):Dot(cf.LookVector)
			if ahead < early or plane:GetAttribute("LastCall") then break end
		end
		RunService.Heartbeat:Wait()
	end
	if not valid() then return false end

	local fallAnim = loadAnim(bot.animator, ANIMS.fall, Enum.AnimationPriority.Movement)
	fallAnim:Play()
	root.CFrame = plane:GetPivot() * CFrame.new(rng:NextNumber(-3, 3), -9, rng:NextNumber(-6, 6))
	root.Anchored = false
	pcall(function() root:SetNetworkOwner(nil) end)
	char:SetAttribute("DeployState", "freefall")
	bot.hum.NameDisplayDistance = NAME_DISTANCE
	bot.align.Enabled = true

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, plane }
	local started = os.clock()
	local open = false
	while valid() and os.clock() - started < 60 do
		RunService.Heartbeat:Wait()
		local pos = root.Position
		local hit = workspace:Raycast(pos, Vector3.new(0, -1000, 0), params)
		local height = hit and pos.Y - hit.Position.Y or math.huge
		if height < 4.5 or (os.clock() - started > 1 and bot.hum.FloorMaterial ~= Enum.Material.Air) then break end

		local way = flat(goal - pos)
		-- раскрываемся тем раньше, чем дальше цель: под куполом относит дальше
		local reach = height * FREEFALL_STEER / FREEFALL_SPEED
		if not open and (height < MIN_OPEN_HEIGHT or way.Magnitude > reach) then
			open = true
			char:SetAttribute("DeployState", "parachute")
			Parachute.attach(char, Catalog.Chutes[rng:NextInteger(1, #Catalog.Chutes)].id)
		end
		local steer = open and CHUTE_STEER or FREEFALL_STEER
		local side = way.Magnitude > 1 and way.Unit * math.min(steer, way.Magnitude * 2) or Vector3.zero
		root.AssemblyLinearVelocity = side + Vector3.new(0, math.max(root.AssemblyLinearVelocity.Y, open and -CHUTE_FALL or -FREEFALL_SPEED), 0)
		if way.Magnitude > 3 then bot.align.CFrame = CFrame.lookAt(Vector3.zero, way) end
	end
	fallAnim:Stop(0.2)
	Parachute.detach(char)
	bot.align.Enabled = false
	char:SetAttribute("DeployState", "landed")
	bot.checkAt, bot.checkPos = os.clock(), root.Position
	return valid()
end

---------------------------------------------------------------- появление
local function spawnBot(name, squad, pos, spots, gen, options)
	local char = getTemplate():Clone()
	char.Name = "Bot_" .. squad
	char:SetAttribute("IsBot", true)
	char:SetAttribute("InMatch", true)
	char:SetAttribute("Squad", squad)
	char:SetAttribute("Armor", ARMOR)
	char:SetAttribute("MaxArmor", ARMOR)
	dress(char, paint(char))

	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	hum.DisplayName = "БОТ " .. name
	hum.NameDisplayDistance = NAME_DISTANCE
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.WalkSpeed = WALK_SPEED

	local att = Instance.new("Attachment")
	att.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.Responsiveness = 30
	align.MaxTorque = 1e6
	align.Enabled = false
	align.Parent = root

	char:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
	char.Parent = workspace -- именно сюда: гранаты ищут цели среди детей workspace
	char:SetAttribute("DeployState", "landed")
	pcall(function() root:SetNetworkOwner(nil) end)

	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	loadAnim(animator, ANIMS.idle, Enum.AnimationPriority.Idle):Play()
	local tool = giveGun(char, hum)
	if tool then loadAnim(animator, ANIMS.hold, Enum.AnimationPriority.Action):Play() end

	local bot = {
		char = char, hum = hum, animator = animator, root = root, head = char:FindFirstChild("Head"), squad = squad, tool = tool, align = align,
		runAnim = loadAnim(animator, ANIMS.run, Enum.AnimationPriority.Movement), moving = false,
		goal = nil, route = nil, step = 1, planAt = 0, checkAt = os.clock(), checkPos = pos,
		strafeAt = 0, shootAt = 0, target = nil,
	}
	alive[char] = squad
	local before = roster[squad]
	if before then char:SetAttribute("Kills", before.char:GetAttribute("Kills")) end -- вернулся после смерти: счёт сохраняется
	roster[squad] = { name = name, char = char }

	hum.Died:Connect(function()
		if not alive[char] then return end
		alive[char] = nil
		died:Fire(root.Position, tool and tool.Name or nil)
		Debris:AddItem(char, 5)
		if not options.respawn then return end
		-- место может быть занято живым игроком: тогда ждём, пока освободится
		while true do
			task.wait(options.respawn)
			if generation ~= gen then return end
			local count = 0
			for _ in alive do count += 1 end
			if count < options.wanted() then break end
		end
		spawnBot(name, squad, spots[rng:NextInteger(1, #spots)].Position, spots, gen, options)
	end)
	char.AncestryChanged:Connect(function()
		if not char:IsDescendantOf(workspace) then alive[char] = nil end -- например, провалился под карту
	end)
	task.spawn(function()
		if options.fromPlane and not dropIn(bot, pos, gen) then return end
		think(bot, spots, gen)
	end)
end

-- в городе точек больше всего, поэтому без этого почти все боты прыгали бы туда:
-- каждый второй летит в одно из мест за городом (Map.Places), остальные куда попало
local function spreadOut(spots)
	local folder = workspace.Map:FindFirstChild("Places")
	local groups = {}
	for _, place in folder and folder:GetChildren() or {} do
		local mark = place:FindFirstChild("SupplySpot", true)
		local group = {}
		for _, s in mark and spots or {} do
			if flat(s.Position - mark.Position).Magnitude < PLACE_RADIUS then table.insert(group, s) end
		end
		if #group > 0 then table.insert(groups, group) end
	end
	if #groups == 0 then return spots end
	rng:Shuffle(groups)
	local out = {}
	for i, s in spots do
		local group = groups[(i - 1) % #groups + 1]
		table.insert(out, group[rng:NextInteger(1, #group)])
		table.insert(out, s)
	end
	return out
end

-- count ботов, номера отрядов начинаются с firstSquad. Возвращает, сколько реально появилось.
-- options (необязательно): fromPlane — прыгать из самолёта, spots — где появляться и ходить, respawn — через сколько секунд возвращаться после смерти,
-- wanted() — сколько ботов сейчас нужно (лишние не возвращаются).
function Bots.start(count, firstSquad, options)
	options = options or {}
	Bots.clear()
	local gen = generation
	if count <= 0 or not getTemplate() or generation ~= gen then return 0 end
	local spots = {}
	for _, s in options.spots or workspace.Map.LootSpots:GetChildren() do
		if not s:GetAttribute("Wild") then table.insert(spots, s) end -- в глухом лесу боты никого не встретят
	end
	if #spots == 0 then return 0 end

	rng:Shuffle(spots)
	local order = options.fromPlane and spreadOut(spots) or spots
	local places = {}
	for _, gap in { MIN_SPAWN_GAP, 0 } do -- сначала вразброс, а если не влезли, то как получится
		for _, spot in order do
			if #places >= count then break end
			local free = table.find(places, spot.Position) == nil
			for _, p in places do
				if (p - spot.Position).Magnitude < gap then free = false end
			end
			if free then table.insert(places, spot.Position) end
		end
	end

	local names = table.clone(NAMES)
	rng:Shuffle(names)
	for i, pos in places do
		spawnBot(names[(i - 1) % #names + 1], firstSquad + i - 1, pos, spots, gen, options)
	end
	return #places
end

function Bots.clear()
	generation += 1
	local old = alive
	alive = {}
	roster = {}
	for char in old do char:Destroy() end
end

-- отмечает в squads отряды живых ботов и возвращает, сколько ботов живо
function Bots.addAlive(squads)
	local n = 0
	for _, squad in alive do
		squads[squad] = true
		n += 1
	end
	return n
end

-- модели живых ботов: за ними можно наблюдать из лобби
function Bots.characters()
	local list = {}
	for char in alive do table.insert(list, char) end
	return list
end

function Bots.positions()
	local list = {}
	for char in alive do table.insert(list, char:GetPivot().Position) end
	return list
end

-- { name, kills } по каждому боту матча
function Bots.scores()
	local list = {}
	for _, b in roster do
		table.insert(list, { name = "БОТ " .. b.name, kills = b.char:GetAttribute("Kills") or 0 })
	end
	return list
end

return Bots
