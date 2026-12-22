-- Profiles: данные игрока (кредиты, победы, убийства, купленные вещи) с сохранением в DataStore.
-- В Studio сохранение работает, только если включено Game Settings → Security → Enable Studio Access to API Services,
-- иначе данные живут до конца теста.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local STORE_NAME = "WZ_Profiles_v1"
local START_CREDITS = 500
local AUTOSAVE = 120        -- как часто сохраняем всех, сек: если сервер упадёт, пропадёт немного
local LOAD_TRIES = 3

local store
pcall(function() store = DataStoreService:GetDataStore(STORE_NAME) end)

local Profiles = {}
local data = {}
local loaded = {}
local loadedEvent = Instance.new("BindableEvent")
Profiles.Loaded = loadedEvent.Event -- (игрок) профиль готов

local function defaults()
	return { credits = START_CREDITS, wins = 0, kills = 0, matches = 0, owned = {}, camo = "default", chute = "default" }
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

local function load(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local c = Instance.new("IntValue"); c.Name = "Кредиты"; c.Parent = ls
	local w = Instance.new("IntValue"); w.Name = "Победы"; w.Parent = ls
	ls.Parent = player

	local d = defaults()
	if store then
		-- не прочиталось с трёх раз: играет с чистым профилем, но поверх старого он не запишется
		local ok, saved
		for try = 1, LOAD_TRIES do
			ok, saved = pcall(function() return store:GetAsync(key(player)) end)
			if ok or RunService:IsStudio() then break end
			task.wait(try)
		end
		if ok and type(saved) == "table" then
			for k, v in saved do d[k] = v end
			loaded[player] = true
		elseif ok then
			loaded[player] = true -- новый игрок
		end
	end
	if type(d.owned) ~= "table" then d.owned = {} end
	if not player.Parent then return end -- вышел, пока грузилось
	data[player] = d
	Profiles.publish(player)
	loadedEvent:Fire(player)
end

function Profiles.save(player)
	local d = data[player]
	if not (store and d and loaded[player]) then return end
	pcall(function() store:SetAsync(key(player), d) end)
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
	Profiles.save(p)
	data[p] = nil
	loaded[p] = nil
end)
game:BindToClose(function()
	-- все сразу: на закрытие сервера даётся 30 секунд
	local left = 0
	for _, p in Players:GetPlayers() do
		left += 1
		task.spawn(function()
			Profiles.save(p)
			left -= 1
		end)
	end
	while left > 0 do task.wait() end
end)
task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for _, p in Players:GetPlayers() do task.spawn(Profiles.save, p) end
	end
end)

return Profiles
