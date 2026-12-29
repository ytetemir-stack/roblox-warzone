-- Rush: режим «ЗАРУБА». Каждый сам за себя, 5 минут, маленький кусок карты, после смерти сразу обратно в бой.
--   Зайти можно в любой момент: встал в круг и ты уже там. Выйти тоже (клавиша L или кнопка на экране).
--   Побеждает тот, у кого больше всех убийств. Свободные места занимают боты.
--   MatchServer запускает режим (Rush.start), пускает опоздавших (Rush.join) и каждый такт вызывает Rush.step.
-- Клиент видит: Workspace.RushEnd (когда закончится), Workspace.RushTop (таблица, JSON).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local Bots = require(script.Parent:WaitForChild("Bots"))
local Profiles = require(script.Parent:WaitForChild("Profiles"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local Friends = require(script.Parent:WaitForChild("Friends"))
local matchEvent = RS:WaitForChild("MatchEvent")

local DURATION = 5 * 60
local RESPAWN = 3             -- через сколько секунд после смерти обратно в бой
local SHIELD = 2              -- неуязвимость после появления
local RADIUS = 150            -- размер арены, снаружи газ
local FIGHTERS = 8            -- до скольких бойцов добираем ботами
local END_DELAY = 8
local MIN_TIME = 60           -- кто пробыл меньше, награду не получает (чтобы не фармили вход и выход)
local CREDITS_PLAY, CREDITS_KILL, CREDITS_BOT_KILL, CREDITS_WIN = 30, 40, 10, 100
local START_GUNS = { "Rifle", "SMG" }
local TOP_ROWS = 5

local Rush = {}

local rng = Random.new()
local active = false
local ending = false
local fighters = {}     -- игрок -> { joined, gun }
local spots = {}        -- точки появления внутри арены
local nextSquad = 100   -- у каждого игрока свой номер отряда, номера ниже заняты ботами
local lastTop = nil

local function flat(v) return Vector3.new(v.X, 0, v.Z) end

---------------------------------------------------------------- арена
-- центр арены: точка лута, вокруг которой больше всего других точек (то есть самая застроенная часть карты)
local center
local function findArena()
	local all = workspace.Map.LootSpots:GetChildren()
	if not center then
		local best = -1
		for _, a in all do
			local n = 0
			for _, b in all do
				if (flat(a.Position) - flat(b.Position)).Magnitude < RADIUS * 0.85 then n += 1 end
			end
			if n > best then best, center = n, flat(a.Position) end
		end
	end
	spots = {}
	for _, s in all do
		if center and (flat(s.Position) - center).Magnitude < RADIUS * 0.85 then table.insert(spots, s) end
	end
	return #spots > 0
end

-- из нескольких случайных точек берём ту, что дальше всех от врагов
local function spawnPoint(player)
	local enemies = Bots.positions()
	for p in fighters do
		local root = p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then table.insert(enemies, root.Position) end
	end
	local best, bestDist
	for _ = 1, 10 do
		local pos = spots[rng:NextInteger(1, #spots)].Position
		local near = math.huge
		for _, e in enemies do near = math.min(near, (e - pos).Magnitude) end
		if not best or near > bestDist then best, bestDist = pos, near end
	end
	return best
end

---------------------------------------------------------------- игроки
local spawnPart = Instance.new("SpawnLocation")
spawnPart.Name = "RushSpawn"
spawnPart.Size = Vector3.new(1, 0.2, 1)
spawnPart.Anchored = true
spawnPart.Transparency = 1
spawnPart.CanCollide, spawnPart.CanTouch, spawnPart.CanQuery = false, false, false
spawnPart.Duration = 0
spawnPart.Neutral = false
spawnPart.Parent = workspace

local function respawn(player)
	if not player.Parent or not fighters[player] then return end
	pcall(function() player:RequestStreamAroundAsync(center, 5) end)
	if not player.Parent or not fighters[player] then return end
	-- появляемся сразу в бою: перенос из лобби заставлял клиента загружать персонажа дважды
	local point = spawnPoint(player)
	spawnPart.CFrame = CFrame.new(point - Vector3.new(0, 1.4, 0))
	spawnPart.Neutral = true
	player.RespawnLocation = spawnPart
	fighters[player].point = point
	player:LoadCharacter()
	player.RespawnLocation = nil
	spawnPart.Neutral = false -- чтобы на этой точке не появлялись те, кто в лобби
end

local function giveGun(player, char)
	local info = fighters[player]
	local source = SS.Weapons:FindFirstChild(info.gun or START_GUNS[rng:NextInteger(1, #START_GUNS)])
	local hum = char:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not (source and hum and backpack) then return end
	local tool = source:Clone()
	tool:SetAttribute("Slot", 2) -- в первом слоте пистолет
	tool.Parent = backpack
	hum:EquipTool(tool)
end

local function onCharacter(player, char)
	if not (active and fighters[player]) or ending then return end
	local hum = char:WaitForChild("Humanoid")
	char:WaitForChild("HumanoidRootPart")

	hum.Died:Connect(function()
		local info = fighters[player]
		if not (active and info) or ending then return end
		-- с каким стволом умер, с таким и вернётся (пистолет не считается)
		local held = char:FindFirstChildOfClass("Tool")
		if held and held:GetAttribute("IsWeapon") and held.Name ~= "Pistol" then info.gun = held.Name end
		matchEvent:FireClient(player, "respawn", { seconds = RESPAWN })
		task.wait(RESPAWN)
		if active and not ending and fighters[player] == info and player.Character == char then respawn(player) end
	end)

	task.wait()
	if not (active and fighters[player]) or not char.Parent then return end
	local shield = Instance.new("ForceField")
	shield.Parent = char
	game:GetService("Debris"):AddItem(shield, SHIELD)
	local point = fighters[player].point or spawnPoint(player)
	if (char:GetPivot().Position - point).Magnitude > 20 then char:PivotTo(CFrame.new(point + Vector3.new(0, 3, 0))) end
	giveGun(player, char)
end

local function onPlayer(player)
	player.CharacterAdded:Connect(function(char) onCharacter(player, char) end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do onPlayer(p) end
Players.PlayerRemoving:Connect(function(p) fighters[p] = nil end)

function Rush.join(player)
	if not active or ending or fighters[player] then return end
	fighters[player] = { joined = os.clock() }
	nextSquad += 1
	player:SetAttribute("Queue", nil)
	player:SetAttribute("Squad", nextSquad)
	player:SetAttribute("SquadSize", 1)
	player:SetAttribute("Kills", 0)
	player:SetAttribute("BotKills", 0)
	player:SetAttribute("DropPending", false)
	player:SetAttribute("InMatch", true)
	matchEvent:FireClient(player, "start", { rush = true })
	task.spawn(respawn, player)
end

local function sendHome(player)
	fighters[player] = nil
	player:SetAttribute("InMatch", false)
	player:SetAttribute("Squad", nil)
	player:SetAttribute("SquadSize", nil)
	if player.Parent then task.spawn(function() player:LoadCharacter() end) end
end

---------------------------------------------------------------- таблица и награды
local function standings()
	local list = Bots.scores()
	for p in fighters do
		table.insert(list, { name = p.DisplayName, kills = p:GetAttribute("Kills") or 0, player = p })
	end
	table.sort(list, function(a, b)
		if a.kills ~= b.kills then return a.kills > b.kills end
		if (a.player ~= nil) ~= (b.player ~= nil) then return a.player ~= nil end -- при ничьей живой игрок выше бота
		return a.name < b.name
	end)
	return list
end

local function publishTop()
	local rows = {}
	for i, e in standings() do
		if i <= TOP_ROWS or e.player then
			table.insert(rows, { place = i, name = e.name, kills = e.kills, id = e.player and e.player.UserId or nil })
		end
	end
	local text = HttpService:JSONEncode(rows)
	if text ~= lastTop then
		lastTop = text
		workspace:SetAttribute("RushTop", text)
	end
end

local function reward(player, place, total)
	local info = fighters[player]
	local won = place == 1
	local kills = player:GetAttribute("Kills") or 0
	local botKills = math.min(player:GetAttribute("BotKills") or 0, kills)
	local credits, xp = 0, 0
	if info and os.clock() - info.joined >= MIN_TIME then
		credits = CREDITS_PLAY + (kills - botKills) * CREDITS_KILL + botKills * CREDITS_BOT_KILL + (won and CREDITS_WIN or 0)
		credits = Friends.boost(player, credits, fighters)
		Profiles.addCredits(player, credits)
		Profiles.addStat(player, "kills", kills)
		Profiles.addStat(player, "matches", 1)
		xp = Progress.matchDone(player, { kills = kills, botKills = botKills, won = won })
		Profiles.save(player)
	end
	matchEvent:FireClient(player, "result", {
		rush = true, won = won, placement = place, squads = total, kills = kills, credits = credits, xp = xp,
	})
end

-- ошибка у одного игрока не должна останавливать бой для всех
local function safeReward(player, ...)
	local ok, err = pcall(reward, player, ...)
	if not ok then warn("[Rush] награда не выдана: " .. tostring(err)) end
end

local function placeOf(player)
	local list = standings()
	for i, e in list do
		if e.player == player then return i, #list end
	end
	return #list, #list
end

matchEvent.OnServerEvent:Connect(function(player, action)
	if action ~= "leave" or not (active and fighters[player]) or ending then return end
	local place, total = placeOf(player)
	safeReward(player, math.max(place, 2), total) -- победа только у того, кто доиграл
	sendHome(player)
end)

---------------------------------------------------------------- ход режима
local function finish()
	Bots.clear()
	active, ending, lastTop = false, false, nil
	for p in table.clone(fighters) do sendHome(p) end
	workspace:SetAttribute("RushEnd", nil)
	workspace:SetAttribute("RushTop", nil)
	workspace:SetAttribute("MatchMode", nil)
	workspace:SetAttribute("MatchState", "lobby")
end

function Rush.start(list)
	if active or not findArena() then return end
	active, ending = true, false
	fighters = {}
	workspace:SetAttribute("RushCenter", center)
	workspace:SetAttribute("RushRadius", RADIUS)
	workspace:SetAttribute("RushEnd", workspace:GetServerTimeNow() + DURATION)
	workspace:SetAttribute("MatchId", (workspace:GetAttribute("MatchId") or 0) + 1)
	workspace:SetAttribute("MatchMode", "Rush")
	workspace:SetAttribute("MatchState", "live") -- без самолёта: зона и лут стартуют по этому сигналу
	for _, p in list do Rush.join(p) end
	Bots.start(math.max(0, FIGHTERS - #list), 1, {
		spots = spots,
		respawn = RESPAWN + 1,
		-- пришли живые игроки: лишние боты после смерти не возвращаются
		wanted = function()
			local humans = 0
			for _ in fighters do humans += 1 end
			return FIGHTERS - humans
		end,
	})
end

function Rush.step()
	if not active or ending then return end
	if next(fighters) == nil then
		finish() -- все вышли
		return
	end
	publishTop()
	if workspace:GetServerTimeNow() < (workspace:GetAttribute("RushEnd") or 0) then return end
	ending = true
	workspace:SetAttribute("MatchState", "ended")
	local list = standings()
	for i, e in list do
		if e.player then safeReward(e.player, i, #list) end
	end
	task.delay(END_DELAY, finish)
end

return Rush
