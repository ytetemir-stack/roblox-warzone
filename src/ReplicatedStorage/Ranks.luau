-- Ranks: ранги по очкам. Очки даёт Progress за матчи (в «Зарубе» ранг не меняется).
--   В каждом ранге три ступени по STEP очков (III, II, I), у последнего ступеней нет.
--   fee — сколько очков стоит вход в матч: чем выше ранг, тем лучше надо играть, чтобы расти.
local Ranks = {}

local STEP = 100
local TIERS = {
	{ name = "БРОНЗА", color = Color3.fromRGB(205, 127, 70), fee = 0 },
	{ name = "СЕРЕБРО", color = Color3.fromRGB(190, 200, 215), fee = 6 },
	{ name = "ЗОЛОТО", color = Color3.fromRGB(255, 200, 80), fee = 12 },
	{ name = "ПЛАТИНА", color = Color3.fromRGB(90, 215, 205), fee = 18 },
	{ name = "АЛМАЗ", color = Color3.fromRGB(110, 165, 255), fee = 24 },
	{ name = "ЛЕГЕНДА", color = Color3.fromRGB(255, 95, 85), fee = 30 },
}
Ranks.PLAYERS_ONLY = 4 -- с этого ранга победы над одними ботами почти не двигают вверх
local STEP_NAMES = { "III", "II", "I" }

-- ранг по очкам: { tier, name, color, fee, have, need }; у высшего ранга need = nil
function Ranks.of(points)
	local tier = math.min(points // (STEP * 3) + 1, #TIERS)
	local info = TIERS[tier]
	local inside = points - (tier - 1) * STEP * 3
	local top = tier == #TIERS
	return {
		tier = tier,
		name = top and info.name or info.name .. " " .. STEP_NAMES[inside // STEP + 1],
		color = info.color,
		fee = info.fee,
		have = top and points or inside % STEP,
		need = not top and STEP or nil,
	}
end

-- очки за матч без учёта платы за вход. place — место отряда, squads — сколько отрядов было.
-- halved: место стоит вдвое меньше (с Платины, если соперниками были одни боты)
function Ranks.gain(place, squads, kills, botKills, halved)
	local share = place / math.max(squads, 1)
	local points = place == 1 and 50 or share <= 0.25 and 30 or share <= 0.5 and 15 or share <= 0.75 and 5 or 0
	return (halved and points // 2 or points) + math.min((kills - botKills) * 6 + botKills * 2, 30)
end

return Ranks
