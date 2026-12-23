-- Friends: кто из игроков на сервере дружит между собой.
--   Друзья в очереди ДУО / ТРИО попадают в один отряд, а за матч вместе с другом кредитов больше.
local Players = game:GetService("Players")

local BONUS = 0.2 -- прибавка к кредитам за матч с другом (число стоит и на кнопке приглашения в LobbyClient)

local Friends = {}
local friendsOf = {} -- игрок -> { [его друг на сервере] = true }

local function link(player)
	friendsOf[player] = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and friendsOf[other] then
			task.spawn(function()
				local ok, yes = pcall(player.IsFriendsWithAsync, player, other.UserId)
				-- пока ждали ответ, кто-то из двоих мог выйти
				if ok and yes and friendsOf[player] and friendsOf[other] then
					friendsOf[player][other] = true
					friendsOf[other][player] = true
				end
			end)
		end
	end
end
Players.PlayerAdded:Connect(link)
for _, p in Players:GetPlayers() do link(p) end
Players.PlayerRemoving:Connect(function(player)
	friendsOf[player] = nil
	for _, set in friendsOf do set[player] = nil end
end)

-- делит игроков на отряды до size человек: сначала друзья вместе, потом остальные на свободные места
function Friends.squads(list, size)
	local taken, parties = {}, {}
	for _, p in list do
		if not taken[p] then
			taken[p] = true
			local party = { p }
			local i = 1
			while i <= #party and #party < size do -- друзья друзей тоже идут в отряд
				for _, other in list do
					if #party < size and not taken[other] and friendsOf[party[i]] and friendsOf[party[i]][other] then
						taken[other] = true
						table.insert(party, other)
					end
				end
				i += 1
			end
			table.insert(parties, party)
		end
	end
	table.sort(parties, function(a, b) return #a > #b end)
	local squads = {}
	for _, party in parties do
		local home = nil
		for _, squad in squads do
			if #squad + #party <= size then
				home = squad
				break
			end
		end
		if home then
			table.move(party, 1, #party, #home + 1, home)
		else
			table.insert(squads, party)
		end
	end
	return squads
end

-- кредиты за матч с прибавкой, если среди участников (ключи roster) есть друг
function Friends.boost(player, credits, roster)
	for friend in friendsOf[player] or {} do
		if roster[friend] then return math.floor(credits * (1 + BONUS)) end
	end
	return credits
end

return Friends
