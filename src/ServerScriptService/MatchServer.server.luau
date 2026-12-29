-- MatchServer: лобби и матчи.
--   В лобби игрок встаёт в круг СОЛО / ДУО / ТРИО — попадает в очередь. Как только в очереди кто-то есть,
--   идёт отсчёт. После него игроки делятся на отряды (1 / 2 / 3 человека) и летят в самолёте на карту.
--   Умер в начале матча — один раз возвращаешься с парашютом («второй шанс»), потом смерть отправляет в лобби. Последний живой отряд — победитель.
--   Если живых игроков мало, свободные места занимают боты (модуль Bots). Когда живых игроков не осталось,
--   матч сразу заканчивается, чтобы лобби не ждало, пока боты перестреляют друг друга.
--   За матч даются кредиты: за участие, за каждое убийство (за бота меньше) и за победу.
-- Круг ЗАРУБА запускает быстрый режим с возрождением (модуль Rush), туда пускают и посреди игры.
-- Состояние матча — атрибут Workspace.MatchState: lobby / drop / live / ended
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Profiles = require(script.Parent:WaitForChild("Profiles"))
local Bots = require(script.Parent:WaitForChild("Bots"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local Rush = require(script.Parent:WaitForChild("Rush"))
local Friends = require(script.Parent:WaitForChild("Friends"))
local matchEvent = RS:WaitForChild("MatchEvent")
local lobby = workspace:WaitForChild("Lobby")

local MODES = { Solo = 1, Duo = 2, Trio = 3, Rush = 1 }
local MODE_NAMES = { Solo = "СОЛО", Duo = "ДУО", Trio = "ТРИО", Rush = "ЗАРУБА" }
local COUNTDOWN = 10          -- отсчёт до старта, сек
local FULL_COUNTDOWN = 5      -- если в очереди набралось много народу — старт быстрее
local FULL_PLAYERS = 12
local DROP_TIME = 26          -- сколько летит самолёт
local END_DELAY = 8           -- экран итогов перед возвратом в лобби
local MAX_MATCH_TIME = 20 * 60
local CREDITS_PLAY, CREDITS_KILL, CREDITS_WIN = 50, 100, 500
local CREDITS_BOT_KILL = 25   -- за бота меньше, чтобы на них не фармили
local CREDITS_BOT_WIN = 200   -- победа, когда из живых в матче был только твой отряд
local FILL_SQUADS = 12        -- до скольких отрядов добираем матч ботами
local CHANCE_PHASE = 2         -- до какой зоны действует второй шанс
local CHANCE_HEIGHT = 330

workspace:SetAttribute("MatchState", "lobby")
workspace:SetAttribute("MatchId", 0)
workspace:SetAttribute("MatchMode", nil)
workspace:SetAttribute("SquadsAlive", 0)
workspace:SetAttribute("PlayersAlive", 0)

---------------------------------------------------------------- зоны очереди в лобби
local pads = {}
for _, m in lobby:WaitForChild("Pads"):GetChildren() do
	local zone = m:FindFirstChild("Zone")
	if zone and MODES[m.Name] then
		pads[m.Name] = { model = m, zone = zone, radius = zone:GetAttribute("Radius") or 9, board = m.Sign.Board }
	end
end

local queue = { Solo = {}, Duo = {}, Trio = {}, Rush = {} }
local countdownMode, countdownEnd = nil, 0
local quick = {}    -- игрок -> режим: встал в очередь кнопкой ИГРАТЬ, не заходя в круг

local function padOf(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (hrp and hum) or hum.Health <= 0 then return nil end
	for mode, pad in pads do
		local c = pad.zone.Position
		local d = Vector2.new(hrp.Position.X - c.X, hrp.Position.Z - c.Z).Magnitude
		if d <= pad.radius and math.abs(hrp.Position.Y - c.Y) < 10 then return mode end
	end
	return nil
end

local function removeFromQueues(player)
	for _, q in queue do
		local i = table.find(q, player)
		if i then table.remove(q, i) end
	end
end

local function setCountdown(mode, seconds)
	countdownMode = mode
	countdownEnd = os.clock() + (seconds or 0)
	workspace:SetAttribute("CountdownMode", mode)
	workspace:SetAttribute("CountdownEnd", mode and (workspace:GetServerTimeNow() + seconds) or nil)
end

---------------------------------------------------------------- матч
local matchPlayers = {}   -- player -> { squad, alive, placement }
local startSquads = 0
local playerSquads = 0    -- сколько из них отрядов живых игроков
local matchStart = 0
local matchMode = nil
local ending = false

local function countAlive()
	local squads, n, players = {}, 0, 0
	for p, info in matchPlayers do
		if info.alive and p.Parent then
			players += 1
			if not squads[info.squad] then
				squads[info.squad] = true
				n += 1
			end
		end
	end
	local bots = Bots.addAlive(squads) -- каждый бот — отдельный отряд
	return n + bots, squads, players, bots
end

-- place — место для ранга: у отряда, который ещё играет, это сколько отрядов осталось
local function reward(player, won, placement, place)
	local kills = player:GetAttribute("Kills") or 0
	local botKills = math.min(player:GetAttribute("BotKills") or 0, kills)
	local winCredits = playerSquads > 1 and CREDITS_WIN or CREDITS_BOT_WIN
	local credits = CREDITS_PLAY + (kills - botKills) * CREDITS_KILL + botKills * CREDITS_BOT_KILL + (won and winCredits or 0)
	credits = Friends.boost(player, credits, matchPlayers)
	Profiles.addCredits(player, credits)
	Profiles.addStat(player, "kills", kills)
	Profiles.addStat(player, "matches", 1)
	if won then Profiles.addStat(player, "wins", 1) end
	local xp = Progress.matchDone(player, { kills = kills, botKills = botKills, won = won, placement = placement })
	local rank = Progress.rankDone(player, place, startSquads, kills, botKills, playerSquads <= 1)
	Profiles.save(player)
	matchEvent:FireClient(player, "result", {
		won = won, placement = placement, kills = kills, credits = credits, xp = xp,
		mode = MODE_NAMES[matchMode] or "", squads = startSquads, rank = rank,
	})
end

-- ошибка у одного игрока не должна останавливать матч для всех
local function safeReward(player, ...)
	local ok, err = pcall(reward, player, ...)
	if not ok then warn("[Match] награда не выдана: " .. tostring(err)) end
end

local function sendHome(player)
	player:SetAttribute("InMatch", false)
	player:SetAttribute("DropPending", false)
	player:SetAttribute("Redeploy", nil)
	player:SetAttribute("Squad", nil)
	player:SetAttribute("SquadSize", nil)
end

local rng = Random.new()

-- первая смерть в начале матча: игрок остаётся в матче и прыгает снова над текущей зоной.
-- Нового персонажа Роблокс создаёт сам, а PlaneServer ставит его в точку Redeploy
local function secondChance(player)
	local info = matchPlayers[player]
	if ending or info.usedChance or (workspace:GetAttribute("ZonePhase") or 1) > CHANCE_PHASE then return false end
	info.usedChance = true
	local center = workspace:GetAttribute("ZoneNextCenter") or Vector3.zero
	local spread = math.min(workspace:GetAttribute("ZoneNextRadius") or 200, 300) * 0.7
	local a = rng:NextNumber(0, 2 * math.pi)
	local point = Vector3.new(center.X + math.cos(a) * spread, CHANCE_HEIGHT, center.Z + math.sin(a) * spread)
	player:SetAttribute("Redeploy", point)
	matchEvent:FireClient(player, "chance")
	task.spawn(function() pcall(function() player:RequestStreamAroundAsync(point, 5) end) end)
	return true
end

local function eliminate(player)
	local info = matchPlayers[player]
	if not info or not info.alive then return end
	info.alive = false
	local n, squads = countAlive()
	local placement = nil
	if not squads[info.squad] then placement = n + 1 end -- весь отряд выбыл
	if not ending then
		safeReward(player, false, placement, placement or n)
	end
	sendHome(player)
end

local function endMatch(winSquad)
	if ending then return end
	ending = true
	workspace:SetAttribute("MatchState", "ended")
	local left = countAlive()
	for p, info in matchPlayers do
		if p.Parent and info.alive then
			local won = winSquad ~= nil and info.squad == winSquad
			safeReward(p, won, won and 1 or nil, won and 1 or math.max(left, 2))
		end
	end
	task.wait(END_DELAY)
	for p, info in matchPlayers do
		if p.Parent and p:GetAttribute("InMatch") then
			sendHome(p)
			p:LoadCharacter()
		end
	end
	Bots.clear()
	matchPlayers = {}
	matchMode = nil
	ending = false
	workspace:SetAttribute("MatchMode", nil)
	workspace:SetAttribute("SquadsAlive", 0)
	workspace:SetAttribute("PlayersAlive", 0)
	workspace:SetAttribute("MatchState", "lobby")
end

local function startMatch(mode)
	local size = MODES[mode]
	local list = {}
	for _, p in queue[mode] do
		if p.Parent and not p:GetAttribute("InMatch") then table.insert(list, p) end
	end
	queue[mode] = {}
	if #list == 0 then return end
	if mode == "Rush" then
		Rush.start(list)
		return
	end

	local id = (workspace:GetAttribute("MatchId") or 0) + 1
	matchPlayers = {}
	matchMode = mode
	local groups = Friends.squads(list, size)
	local squads = #groups
	for sq, members in groups do
		for _, p in members do
			p:SetAttribute("Queue", nil)
			p:SetAttribute("InMatch", true)
			p:SetAttribute("Squad", sq)
			p:SetAttribute("SquadSize", size)
			p:SetAttribute("Kills", 0)
			p:SetAttribute("BotKills", 0)
			p:SetAttribute("DropPending", true)
			matchPlayers[p] = { squad = sq, alive = true }
			Progress.matchStarted(p)
		end
	end
	playerSquads = squads
	squads += Bots.start(math.max(0, FILL_SQUADS - squads), squads + 1, { fromPlane = true })
	startSquads = squads
	matchStart = os.clock()
	workspace:SetAttribute("MatchId", id)
	workspace:SetAttribute("MatchMode", mode)
	workspace:SetAttribute("MatchState", "drop") -- самолёт, зона и лут стартуют по этому сигналу
	for p in matchPlayers do
		matchEvent:FireClient(p, "start", { mode = MODE_NAMES[mode], squads = squads })
		task.spawn(function()
			pcall(function() p:RequestStreamAroundAsync(workspace:GetAttribute("PlaneStart") or Vector3.zero, 10) end)
			if p.Parent then p:LoadCharacter() end
		end)
	end
	task.delay(DROP_TIME, function()
		if workspace:GetAttribute("MatchId") == id and workspace:GetAttribute("MatchState") == "drop" then
			workspace:SetAttribute("MatchState", "live")
		end
	end)
end

local function checkEnd()
	local n, squads, players, bots = countAlive()
	workspace:SetAttribute("SquadsAlive", n)
	workspace:SetAttribute("PlayersAlive", players + bots)
	if ending then return end
	if players == 0 then
		task.spawn(endMatch, nil)
	elseif n == 1 and (startSquads > 1 or workspace:GetAttribute("ZoneState") == "done") then
		local win = next(squads)
		task.spawn(endMatch, win)
	elseif os.clock() - matchStart > MAX_MATCH_TIME then
		task.spawn(endMatch, nil)
	end
end

---------------------------------------------------------------- игроки
local function onCharacter(player, char)
	-- Fighter: персонаж создан для боя. У начавшего матч игрока ещё несколько секунд старое тело из лобби,
	-- оно не должно драться и подбирать лут
	if player:GetAttribute("InMatch") then char:SetAttribute("Fighter", true) end
	local hum = char:WaitForChild("Humanoid")
	hum.Died:Connect(function()
		if matchPlayers[player] and matchPlayers[player].alive and player:GetAttribute("InMatch") then
			if not secondChance(player) then eliminate(player) end
		end
	end)
end

local function onPlayer(player)
	player:SetAttribute("InMatch", false)
	player:SetAttribute("DropPending", false)
	player.CharacterAdded:Connect(function(c) onCharacter(player, c) end)
	if player.Character then task.spawn(onCharacter, player, player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do onPlayer(p) end
Players.PlayerRemoving:Connect(function(p)
	quick[p] = nil
	removeFromQueues(p)
	if matchPlayers[p] then matchPlayers[p].alive = false end
end)

-- кнопка ИГРАТЬ / ЕЩЁ РАЗ: ставит в очередь прямо из любого места лобби, повторное нажатие убирает
matchEvent.OnServerEvent:Connect(function(player, action, mode)
	if action ~= "play" or player:GetAttribute("InMatch") then return end
	if quick[player] then
		quick[player] = nil
	elseif type(mode) == "string" and MODES[mode] and pads[mode] then
		quick[player] = mode
	end
end)

---------------------------------------------------------------- таблички над зонами
local function updatePads()
	local state = workspace:GetAttribute("MatchState")
	local rushing = state == "live" and workspace:GetAttribute("MatchMode") == "Rush"
	for mode, pad in pads do
		local n = #queue[mode]
		local status
		if mode == "Rush" and rushing then
			status = "ИДЁТ БОЙ — ЗАХОДИ"
		elseif state ~= "lobby" then
			status = "ИДЁТ МАТЧ — ЖДИТЕ"
		elseif countdownMode == mode then
			status = "СТАРТ ЧЕРЕЗ " .. math.max(0, math.ceil(countdownEnd - os.clock()))
		elseif countdownMode then
			status = "СНАЧАЛА " .. MODE_NAMES[countdownMode]
		else
			status = "ВСТАНЬ В КРУГ"
		end
		pad.board.Count.Text = "В ОЧЕРЕДИ: " .. n
		pad.board.Status.Text = status
	end
end

---------------------------------------------------------------- таблица лидеров
local boardGui = lobby:FindFirstChild("Leaderboard") and lobby.Leaderboard.Board.BoardGui
local function updateBoard()
	if not boardGui then return end
	local list = {}
	for _, p in Players:GetPlayers() do
		local d = Profiles.get(p)
		if d then table.insert(list, { name = p.DisplayName, wins = d.wins or 0, kills = d.kills or 0 }) end
	end
	table.sort(list, function(a, b)
		if a.wins ~= b.wins then return a.wins > b.wins end
		return a.kills > b.kills
	end)
	for i = 1, 8 do
		local row = boardGui:FindFirstChild("Row" .. i)
		local e = list[i]
		if row then
			row.Text = e and string.format("%d. %s  —  побед: %d   убийств: %d", i, e.name, e.wins, e.kills) or ""
			row.TextColor3 = (i == 1) and Color3.fromRGB(255, 205, 90) or Color3.new(1, 1, 1)
		end
	end
end

---------------------------------------------------------------- главный цикл
local boardTimer = 0
while true do
	task.wait(0.25)
	-- кто в каком круге
	for _, p in Players:GetPlayers() do
		if not p:GetAttribute("InMatch") then
			local pad = padOf(p)
			if pad then quick[p] = nil end -- зашёл в круг ногами: круг главнее
			local mode = pad or quick[p]
			if mode ~= p:GetAttribute("Queue") then
				removeFromQueues(p)
				if mode then table.insert(queue[mode], p) end
				p:SetAttribute("Queue", mode)
			end
		else
			quick[p] = nil
		end
	end

	local state = workspace:GetAttribute("MatchState")
	if state == "lobby" then
		if countdownMode and #queue[countdownMode] == 0 then
			setCountdown(nil)
		end
		if not countdownMode then
			local best, bestN = nil, 0
			for mode, q in queue do
				if #q > bestN then best, bestN = mode, #q end
			end
			if best then setCountdown(best, COUNTDOWN) end
		else
			if #queue[countdownMode] >= FULL_PLAYERS and countdownEnd - os.clock() > FULL_COUNTDOWN then
				setCountdown(countdownMode, FULL_COUNTDOWN)
			end
			if os.clock() >= countdownEnd then
				local mode = countdownMode
				setCountdown(nil)
				startMatch(mode)
			end
		end
	elseif workspace:GetAttribute("MatchMode") == "Rush" then
		if state == "live" then
			for _, p in table.clone(queue.Rush) do
				removeFromQueues(p)
				Rush.join(p)
			end
			Rush.step()
		end
	elseif state == "drop" or state == "live" then
		checkEnd()
	end

	updatePads()
	boardTimer -= 0.25
	if boardTimer <= 0 then
		boardTimer = 5
		updateBoard()
	end
end
