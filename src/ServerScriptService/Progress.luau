-- Progress: уровни, ранги, задания на день и награда за вход.
--   Всё хранится в профиле игрока (Profiles), клиент видит это через атрибуты Level, XP, XPNeed, RankPoints, Quests, Streak.
--   Другие скрипты сообщают о действиях: Progress.matchDone(...) и Progress.event(player, "plates", 1).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Holiday = require(script.Parent:WaitForChild("Holiday"))
local Ranks = require(RS:WaitForChild("Ranks"))
local Profiles = require(script.Parent:WaitForChild("Profiles"))

local XP_MATCH, XP_KILL, XP_BOT_KILL, XP_WIN = 50, 30, 10, 100
local RANK_CREDITS = 250 -- за каждый новый ранг впервые, умножается на его номер
local QUESTS_PER_DAY = 3
local QUESTS = {
	kills = { text = "Убей врагов", need = 5, credits = 150, xp = 60 },
	matches = { text = "Сыграй матчи", need = 3, credits = 100, xp = 50 },
	top5 = { text = "Попади в топ-5", need = 1, credits = 200, xp = 80 },
	plates = { text = "Вставь пластины", need = 4, credits = 100, xp = 40 },
	loot = { text = "Подбери предметы", need = 15, credits = 100, xp = 40 },
}
-- за каждый день подряд; после седьмого дня круг начинается заново
local LOGIN_CREDITS = { 100, 150, 200, 250, 300, 400, 600 }

local event = Instance.new("RemoteEvent")
event.Name = "ProgressEvent" -- клиенту: что показать всплывашкой
event.Parent = RS

local Progress = {}
local ready = {}

local function today() return math.floor(os.time() / 86400) end -- дни считаются по UTC
local function xpNeed(level) return math.min(60 + 40 * (level - 1), 600) end
local function levelCredits(level) return math.min(50 + 10 * level, 300) end

local function publish(player, d)
	player:SetAttribute("Level", d.level)
	player:SetAttribute("XP", d.xp)
	player:SetAttribute("XPNeed", xpNeed(d.level))
	player:SetAttribute("Streak", d.streak)
	player:SetAttribute("RankPoints", d.rank)
	player:SetAttribute("Matches", d.matches)
	local list = {}
	for _, q in d.quests do
		local info = QUESTS[q.id]
		table.insert(list, { text = info.text, need = info.need, have = q.have, credits = info.credits })
	end
	player:SetAttribute("Quests", HttpService:JSONEncode(list))
end

local function newQuests(d)
	local ids = {}
	for id in QUESTS do table.insert(ids, id) end
	Random.new():Shuffle(ids)
	d.quests = {}
	for i = 1, QUESTS_PER_DAY do d.quests[i] = { id = ids[i], have = 0 } end
	d.questDay = today()
end

local function addXP(player, d, amount)
	d.xp += amount
	while d.xp >= xpNeed(d.level) do
		d.xp -= xpNeed(d.level)
		d.level += 1
		local credits = levelCredits(d.level)
		Profiles.addCredits(player, credits)
		event:FireClient(player, "level", { level = d.level, credits = credits })
	end
end

local function advance(player, d, id, n)
	if d.questDay ~= today() then newQuests(d) end -- играл в полночь
	for _, q in d.quests do
		local info = QUESTS[q.id]
		if q.id == id and q.have < info.need and n > 0 then
			q.have = math.min(info.need, q.have + n)
			if q.have >= info.need then
				Profiles.addCredits(player, info.credits)
				event:FireClient(player, "quest", { text = info.text, credits = info.credits })
				addXP(player, d, info.xp)
			end
		end
	end
end

local function start(player)
	local d = Profiles.get(player)
	if not d or ready[player] then return end
	ready[player] = true
	d.level = d.level or 1
	d.xp = math.min(d.xp or 0, xpNeed(d.level) - 1)
	-- вышел посреди матча: плата за вход сгорает
	d.rank = math.max(0, (d.rank or 0) - (d.rankFee or 0))
	d.rankFee = nil
	d.rankBest = d.rankBest or 1
	d.streak = d.streak or 1
	-- в профиле могло остаться задание, которого в игре больше нет
	local stale = type(d.quests) ~= "table" or d.questDay ~= today()
	if not stale then
		for _, q in d.quests do stale = stale or type(q) ~= "table" or QUESTS[q.id] == nil or type(q.have) ~= "number" end
	end
	if stale then newQuests(d) end

	if d.loginDay ~= today() then
		d.streak = d.loginDay == today() - 1 and (d.streak or 0) + 1 or 1
		d.loginDay = today()
		local credits = LOGIN_CREDITS[(d.streak - 1) % #LOGIN_CREDITS + 1]
		Profiles.addCredits(player, credits)
		event:FireClient(player, "login", { day = d.streak, credits = credits })
	end
	publish(player, d)
end

function Progress.event(player, id, n)
	local d = ready[player] and Profiles.get(player)
	if not d then return end
	advance(player, d, id, n or 1)
	publish(player, d)
end

-- начался матч, в котором ранг меняется. Плата за вход вычитается в конце, но запоминается сразу:
-- кто вышел раньше времени, потеряет её при следующем входе в игру
function Progress.matchStarted(player)
	local d = ready[player] and Profiles.get(player)
	if d then d.rankFee = Ranks.of(d.rank).fee end
end

-- Возвращает для экрана итогов { points, delta } или nil, если матч без ранга. place — место отряда на этот момент
function Progress.rankDone(player, place, squads, kills, botKills, onlyBots)
	local d = ready[player] and Profiles.get(player)
	if not d or not d.rankFee then return nil end
	local before = d.rank
	local halved = onlyBots and Ranks.of(before).tier >= Ranks.PLAYERS_ONLY
	d.rank = math.max(0, before + Ranks.gain(place, squads, kills, botKills, halved) - d.rankFee)
	d.rankFee = nil
	local tier = Ranks.of(d.rank).tier
	if tier > d.rankBest then
		d.rankBest = tier
		local credits = RANK_CREDITS * (tier - 1)
		Profiles.addCredits(player, credits)
		event:FireClient(player, "rank", { points = d.rank, credits = credits })
	end
	publish(player, d)
	return { points = d.rank, delta = d.rank - before }
end

-- info: kills, botKills, won, placement. Возвращает опыт за матч (для экрана итогов).
-- Вызывать после того, как матч записан в профиль.
function Progress.matchDone(player, info)
	local d = ready[player] and Profiles.get(player)
	if not d then return 0 end
	local xp = XP_MATCH + (info.kills - info.botKills) * XP_KILL + info.botKills * XP_BOT_KILL + (info.won and XP_WIN or 0)
	addXP(player, d, xp)
	Holiday.matchDone(player, info)
	advance(player, d, "matches", 1)
	advance(player, d, "kills", info.kills)
	if info.won or (info.placement and info.placement <= 5) then advance(player, d, "top5", 1) end
	publish(player, d)
	return xp
end

Profiles.Loaded:Connect(start)
for _, p in Players:GetPlayers() do start(p) end
Players.PlayerRemoving:Connect(function(p) ready[p] = nil end)

return Progress
