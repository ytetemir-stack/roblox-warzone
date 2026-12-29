-- Profiles: данные игрока (кредиты, победы, убийства, купленные вещи) с сохранением в DataStore.
-- В Studio сохранение работает, только если включено Game Settings → Security → Enable Studio Access to API Services,
-- иначе данные живут до конца теста.
-- Профиль в каждый момент принадлежит одному серверу: в хранилище рядом с данными лежит lock = { id, at }.
-- Сервер ставит метку при загрузке, снимает последней записью и пишет, только пока метка его. Поэтому при переходе
-- на другой сервер старые данные не ложатся поверх новых.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local STORE_NAME = "WZ_Profiles_v1"
local START_CREDITS = 500
local AUTOSAVE = 120        -- как часто сохраняем всех, сек: если сервер упадёт, пропадёт немного
local LOAD_TRIES = 5
local LOCK_TTL = AUTOSAVE + 30 -- метка старше: сервер упал и уже не вернётся
local CLOSE_TIME = 28       -- на закрытие сервера Roblox даёт 30 секунд
local GIVE_UP = 300         -- сколько секунд пытаемся записать профиль ушедшего игрока
local MAX_PAUSE = 5         -- самая длинная пауза между попытками записи
local LOCK_WAIT = 15        -- сколько ждём, пока прежний сервер допишет. Потом забираем профиль, а его поздние записи не пройдут

local store
pcall(function() store = DataStoreService:GetDataStore(STORE_NAME) end)

local Profiles = {}
local data = {}
local sessions = {} -- [player] = { id, key, data, wanted, writing, leftAt }: профили, которые этот сервер может писать
local open = {}     -- [session] = true: ещё не отпущены, в том числе у тех, кто уже вышел
local closing = false
local loadedEvent = Instance.new("BindableEvent")
Profiles.Loaded = loadedEvent.Event -- (игрок) профиль готов

local function defaults()
	return { credits = START_CREDITS, wins = 0, kills = 0, matches = 0, owned = {}, camo = "default", chute = "default" }
end

-- целое число не меньше low. Мусор из хранилища меняется на fallback
local function whole(value, fallback, low, high)
	value = tonumber(value)
	if not value or value ~= value then return fallback end
	return math.clamp(math.floor(value), low or 0, high or 1e12)
end
Profiles.whole = whole

-- приводит сохранённый профиль к верным типам: одно испорченное поле не должно ронять матч.
-- Задания, ивент и звук проверяют их хозяева: Progress, Holiday, SoundSettings
local function clean(d)
	local new = defaults()
	for _, field in { "credits", "wins", "kills", "matches" } do d[field] = whole(d[field], new[field]) end
	for _, field in { "level", "xp", "rank", "rankBest", "streak", "rankFee", "loginDay", "questDay" } do d[field] = whole(d[field], nil) end
	if d.level then d.level = math.max(d.level, 1) end
	if d.rankBest then d.rankBest = math.max(d.rankBest, 1) end
	local owned = {}
	for item, has in type(d.owned) == "table" and d.owned or {} do
		if type(item) == "string" and has == true then owned[item] = true end
	end
	d.owned = owned
	if type(d.camo) ~= "string" then d.camo = new.camo end
	if type(d.chute) ~= "string" then d.chute = new.chute end
end

local function key(player) return "p_" .. player.UserId end

function Profiles.publish(player)
	local d = data[player]
	if not d then return end
	player:SetAttribute("Credits", d.credits)
	player:SetAttribute("Wins", d.wins)
	player:SetAttribute("TotalKills", d.kills)
	player:SetAttribute("Camo", d.camo)
	player:SetAttribute("Chute", d.chute)
	local owned = {}
	for k in d.owned do table.insert(owned, k) end
	player:SetAttribute("Owned", table.concat(owned, ","))
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls["Кредиты"].Value = d.credits
		ls["Победы"].Value = d.wins
	end
end

-- забирает профиль себе. Возвращает "ok" и данные, "busy" (держит другой сервер), "broken" (в хранилище не таблица) или "error"
local function claim(id, name, force)
	local state, saved
	local ok, err = pcall(function()
		store:UpdateAsync(name, function(old) -- при споре двух серверов Roblox вызывает функцию ещё раз
			saved = nil
			if old ~= nil and type(old) ~= "table" then
				state = "broken"
				return nil
			end
			local lock = old and old.lock
			if type(lock) == "table" and lock.id ~= id and not force and os.time() - (tonumber(lock.at) or 0) < LOCK_TTL then
				state = "busy"
				return nil
			end
			state, saved = "ok", old or {}
			local new = table.clone(saved)
			new.lock = { id = id, at = os.time() }
			return new
		end)
	end)
	if not ok then return "error", err end
	return state, saved
end

-- одна запись. release: последняя, метка снимается. Возвращает, удалось ли и наш ли ещё профиль
local function write(session, release)
	local ours = true
	local ok, err = pcall(function()
		store:UpdateAsync(session.key, function(old)
			ours = type(old) == "table" and type(old.lock) == "table" and old.lock.id == session.id
			if not ours then return nil end
			local new = table.clone(session.data)
			new.lock = not release and { id = session.id, at = os.time() } or nil
			return new
		end)
	end)
	if not ok then warn("[Profiles] запись не удалась: " .. tostring(err)) end
	return ok, ours
end

-- пишет профиль, пока есть что писать: по одной записи за раз, после ошибки повтор с паузой.
-- Просьбы, пришедшие во время записи, сливаются в одну
local function pump(session)
	if session.writing then return end
	session.writing = true
	local fails = 0
	while session.wanted do
		session.wanted = false
		local release = session.leftAt ~= nil
		local ok, ours = write(session, release)
		if not ours or ok and release then
			session.closed = true -- отпустили сами или профиль уже у другого сервера
			break
		elseif not ok then
			session.wanted = true
			fails += 1
			if release and os.clock() - session.leftAt > GIVE_UP then
				warn("[Profiles] профиль так и не записан: " .. session.key)
				session.closed = true
				break
			end
			task.wait(math.min(fails, MAX_PAUSE))
		else
			fails = 0
		end
	end
	session.writing = false
	if session.closed then open[session] = nil end
end

local function request(session)
	if session.closed then return end
	session.wanted = true
	task.spawn(pump, session)
end

-- последняя запись: после неё профиль может взять другой сервер
local function finish(session)
	session.leftAt = session.leftAt or os.clock()
	request(session)
end

local function load(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local c = Instance.new("IntValue"); c.Name = "Кредиты"; c.Parent = ls
	local w = Instance.new("IntValue"); w.Name = "Победы"; w.Parent = ls
	ls.Parent = player

	local d = defaults()
	local session = nil
	if store then
		-- не прочиталось: играет с чистым профилем, но поверх старого он не запишется
		local id, started, tries = HttpService:GenerateGUID(false), os.clock(), 0
		while player.Parent do
			local state, saved = claim(id, key(player), os.clock() - started >= LOCK_WAIT)
			if state == "ok" then
				for k, v in saved do d[k] = v end
				d.lock = nil
				session = { id = id, key = key(player), data = d }
				open[session] = true
				break
			elseif state == "busy" then
				task.wait(1.5)
			else
				tries += 1
				if state == "broken" or tries >= LOAD_TRIES or RunService:IsStudio() then
					warn("[Profiles] профиль не прочитан, прогресс не сохранится: " .. tostring(saved or state))
					break
				end
				task.wait(tries)
			end
		end
	end
	clean(d)
	if not player.Parent or closing then -- вышел, пока грузилось: отдаём профиль следующему серверу
		if session then finish(session) end
		return
	end
	data[player] = d
	sessions[player] = session
	Profiles.publish(player)
	loadedEvent:Fire(player)
end

-- не ждёт конца записи
function Profiles.save(player)
	if sessions[player] then request(sessions[player]) end
end

function Profiles.get(player) return data[player] end

function Profiles.addCredits(player, n)
	local d = data[player]
	if not d then return end
	d.credits = math.max(0, d.credits + n)
	Profiles.publish(player)
end

function Profiles.spend(player, n)
	local d = data[player]
	if not d or d.credits < n then return false end
	d.credits -= n
	Profiles.publish(player)
	return true
end

function Profiles.addStat(player, stat, n)
	local d = data[player]
	if not d then return end
	d[stat] = (d[stat] or 0) + n
	Profiles.publish(player)
end

function Profiles.owns(player, itemKey)
	local d = data[player]
	return d ~= nil and d.owned[itemKey] == true
end

function Profiles.own(player, itemKey)
	local d = data[player]
	if not d then return end
	d.owned[itemKey] = true
	Profiles.publish(player)
end

function Profiles.setEquipped(player, kind, id)
	local d = data[player]
	if not d then return end
	if kind == "camo" then d.camo = id else d.chute = id end
	Profiles.publish(player)
end

Players.PlayerAdded:Connect(load)
for _, p in Players:GetPlayers() do task.spawn(load, p) end
Players.PlayerRemoving:Connect(function(p)
	data[p] = nil
	local session = sessions[p]
	sessions[p] = nil
	if session then finish(session) end
end)
game:BindToClose(function(reason)
	-- ждём все записи, и тех, кто вышел только что: последний игрок ушёл, и сервер сразу закрывается
	closing = true
	-- Матч оборвал сервер, а не игрок: плату за вход в ранговый матч возвращаем. Кто вышел сам, платит.
	-- При обновлении игроков может отключить чуть раньше, чем вызовется эта функция
	local aborted = reason ~= nil and reason ~= Enum.CloseReason.ServerEmpty
	for session in table.clone(open) do
		if not session.leftAt or aborted and os.clock() - session.leftAt < 5 then session.data.rankFee = nil end
		finish(session)
	end
	local started = os.clock()
	while next(open) and os.clock() - started < CLOSE_TIME do task.wait(0.1) end
end)
task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for _, p in Players:GetPlayers() do Profiles.save(p) end
	end
end)

return Profiles
