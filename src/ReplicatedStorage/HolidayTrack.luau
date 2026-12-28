-- HolidayTrack: новогодний ивент. Снежинки дают за матчи, убийства и подарки на карте, награды выдаются сами.
-- Конец ивента задан только здесь. После него подарки, ёлка и дорожка исчезают, а полученное остаётся у игрока.
local HolidayTrack = {}

HolidayTrack.ID = "newyear2027" -- новый ивент: сменить, и снежинки у всех начнутся с нуля
HolidayTrack.ENDS = DateTime.fromUniversalTime(2027, 1, 31, 19, 0, 0).UnixTimestamp -- полночь 1 февраля, UTC+5: 31 января последний день
HolidayTrack.GIFT, HolidayTrack.MATCH, HolidayTrack.WIN = 5, 10, 10
HolidayTrack.KILL, HolidayTrack.BOT_KILL, HolidayTrack.KILLS_MAX = 3, 1, 20 -- KILLS_MAX: больше за убийства в одном матче не дают

-- need — сколько всего снежинок собрать. Последняя рассчитана примерно на пять дней по пять матчей
HolidayTrack.REWARDS = {
	{ need = 20, credits = 100 },
	{ need = 60, credits = 150 },
	{ need = 120, kind = "chute", id = "holly" },
	{ need = 190, credits = 200 },
	{ need = 270, kind = "camo", id = "candy" },
	{ need = 360, credits = 250 },
	{ need = 460, credits = 300 },
	{ need = 570, credits = 400 },
	{ need = 680, credits = 500 },
	{ need = 800, kind = "camo", id = "frost" },
}

-- сервер кладёт время конца в атрибут, клиент берёт его оттуда же
function HolidayTrack.left()
	return (workspace:GetAttribute("HolidayEnds") or HolidayTrack.ENDS) - workspace:GetServerTimeNow()
end

function HolidayTrack.active() return HolidayTrack.left() > 0 end

function HolidayTrack.leftText()
	local hours = math.max(0, HolidayTrack.left() // 3600)
	if hours >= 24 then return string.format("ДО КОНЦА %d д %d ч", hours // 24, hours % 24) end
	return string.format("ДО КОНЦА %d ч %d мин", hours, math.max(0, HolidayTrack.left() % 3600 // 60))
end

return HolidayTrack
