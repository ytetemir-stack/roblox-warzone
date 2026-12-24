-- Lang: английский перевод игры. Весь код пишет по-русски, а Translate.client.luau подменяет надписи у тех,
-- у кого Роблокс не на русском.
--   EXACT    — надпись целиком
--   PATTERNS — надпись с числами и именами; пойманные куски (%1, %2) сами переводятся по EXACT
-- Добавил новую русскую надпись — добавь перевод сюда. Чего здесь нет, то остаётся на русском.
local Lang = {}

local EXACT = {
	-- лобби и матч
	["СОЛО"] = "SOLO", ["ДУО"] = "DUO", ["ТРИО"] = "TRIO", ["ЗАРУБА"] = "RUSH", ["ЛОББИ"] = "LOBBY",
	["ВСТАНЬ В КРУГ"] = "STEP INTO THE CIRCLE", ["ИДЁТ МАТЧ — ЖДИТЕ"] = "MATCH IN PROGRESS", ["ИДЁТ БОЙ — ЗАХОДИ"] = "FIGHT IS ON: JOIN IN",
	["Встань в круг: СОЛО, ДУО, ТРИО или ЗАРУБА"] = "Step into a circle: SOLO, DUO, TRIO or RUSH",
	["Идёт ЗАРУБА: встань в её круг и сразу в бой"] = "RUSH is on: step into its circle to join right away",
	["Слева — ОРУЖЕЙНИК и ТИР (стрелять можно только там)  ·  справа — ПАРАШЮТЫ и таблица лидеров"] = "Left: GUNSMITH and RANGE (the only place to shoot)  ·  Right: PARACHUTES and leaderboard",
	['ЛОББИ  ·  <font color="#ff6a55">ТИР — МОЖНО СТРЕЛЯТЬ</font>'] = 'LOBBY  ·  <font color="#ff6a55">RANGE: FREE FIRE</font>',
	["СТРЕЛЯТЬ МОЖНО ТОЛЬКО В ТИРЕ"] = "SHOOT ONLY AT THE RANGE",
	["МАТЧ НАЧИНАЕТСЯ"] = "MATCH STARTING", ["Жми ПРЫГНУТЬ, когда выбрал место"] = "Tap JUMP when you pick a spot", ["ПРОБЕЛ — прыгнуть из самолёта"] = "SPACE: jump out of the plane",
	["ПОБЕДА!"] = "VICTORY!", ["ТЫ ВЫБЫЛ"] = "ELIMINATED", ["ТВОЙ ОТРЯД ЕЩЁ В ИГРЕ"] = "YOUR SQUAD IS STILL FIGHTING",
	["КАЖДЫЙ САМ ЗА СЕБЯ"] = "FREE FOR ALL", ["Умер: через 3 секунды снова в бою"] = "Respawn 3 seconds after death",
	["Больше всех убийств за 5 минут — победа"] = "Most kills in 5 minutes wins", ["ЗАРУБА ОКОНЧЕНА"] = "RUSH IS OVER",
	["Награда даётся от минуты в бою"] = "Play at least a minute to earn a reward", ["В ЛОББИ"] = "LOBBY", ["[L]  В ЛОББИ"] = "[L]  LOBBY",
	["Кредиты"] = "Credits", ["Победы"] = "Wins",
	["ОДИН НА ВСЕХ"] = "ONE VS ALL", ["ОТРЯД ИЗ 2"] = "SQUAD OF 2", ["ОТРЯД ИЗ 3"] = "SQUAD OF 3", ["5 МИНУТ С ВОЗРОЖДЕНИЕМ"] = "5 MINUTES, RESPAWNS ON",
	["ВЫБЕРИ РЕЖИМ — ВСТАНЬ В КРУГ"] = "PICK A MODE: STEP INTO A CIRCLE", ["ЛУЧШИЕ ИГРОКИ"] = "TOP PLAYERS",
	["ТИР"] = "RANGE", ["ЗОНА СТРЕЛЬБЫ"] = "FIRING ZONE", ["ПРИСТРЕЛЯЙ СТВОЛ"] = "TRY YOUR GUNS", ["любое оружие — на стойке, [E]"] = "any gun from the rack: [E]", ["[E] ВЗЯТЬ"] = "[E] TAKE",
	["КАМУФЛЯЖИ ДЛЯ СТВОЛОВ"] = "GUN CAMOS", ["ЦВЕТ КУПОЛА"] = "CANOPY COLOURS",

	-- магазин
	["ПАРАШЮТЫ"] = "PARACHUTES", ["ОРУЖЕЙНИК"] = "GUNSMITH",
	["Цвет купола — виден всем при прыжке"] = "Canopy colour, everyone sees it when you drop",
	["Камуфляж на все стволы — в руках и у тебя на экране"] = "Camo for all your guns",
	['<font color="#ffc850">ВЫБРАНО</font>'] = '<font color="#ffc850">EQUIPPED</font>', ['<font color="#8ee69c">КУПЛЕНО — выбрать</font>'] = '<font color="#8ee69c">OWNED: equip</font>',
	["сейчас на тебе"] = "in use now", ["нажми, чтобы надеть"] = "click to equip", ["нажми, чтобы купить"] = "click to buy", ["открывается за уровень"] = "unlocked by level",
	["Магазин работает только в лобби"] = "The shop works only in the lobby", ["Нет такого товара"] = "No such item", ["Не хватает кредитов"] = "Not enough credits",
	["Сначала купи"] = "Buy it first", ["Куплено!"] = "Bought!", ["Выбрано"] = "Equipped", ["Ошибка"] = "Error",
	["СТАНДАРТ"] = "DEFAULT", ["СНЕГ"] = "SNOW", ["АРКТИКА"] = "ARCTIC", ["ЛЕС"] = "FOREST", ["ПУСТЫНЯ"] = "DESERT", ["ЗОЛОТО"] = "GOLD", ["ЗОЛОТОЙ"] = "GOLD",
	["НЕОН"] = "NEON", ["БАГРОВЫЙ"] = "CRIMSON", ["КОБАЛЬТ"] = "COBALT", ["ЛЁД"] = "ICE", ["МЯТА"] = "MINT", ["НОЧЬ"] = "NIGHT", ["ОБСИДИАН"] = "OBSIDIAN",
	["ЗАКАТ"] = "SUNSET", ["КРАСНЫЙ"] = "RED", ["СИНИЙ"] = "BLUE", ["ФИОЛЕТ"] = "VIOLET", ["ХАКИ"] = "KHAKI", ["ГОРОД"] = "CITY",

	-- оружие и лут
	["АВТОМАТ"] = "RIFLE", ["ПП"] = "SMG", ["ВИНТОВКА"] = "DMR", ["ВИНТОВКУ"] = "DMR", ["ПИСТОЛЕТ"] = "PISTOL", ["СНАЙПЕРКУ"] = "SNIPER", ["ДРОБОВИК"] = "SHOTGUN", ["СНАЙПЕРКА"] = "SNIPER", ["ПУЛЕМЁТ"] = "LMG",
	["ПАТРОНЫ"] = "AMMO", ["БРОНЕПЛАСТИНА"] = "ARMOR PLATE", ["ГРАНАТА"] = "GRENADE", ["Подобрать"] = "Pick up", ["ЯЩИК СНАБЖЕНИЯ"] = "SUPPLY CRATE", ["Открыть"] = "Open",
	["ПОСЫЛКА С ВОЗДУХА! Метка на карте"] = "AIRDROP! Marked on the map", ["[M] КАРТА"] = "[M] MAP",
	["ВТОРОЙ ШАНС"] = "SECOND CHANCE", ["Сейчас снова прыгнешь с парашютом"] = "You're about to drop in again", ["Ствол и броню найди заново"] = "Find a new gun and armor", ["Больше шансов не будет"] = "This is your only extra life",
	["ДЕРЕВНЯ"] = "VILLAGE", ["СТАНЦИЯ"] = "STATION", ["РАДАР"] = "RADAR", ["ОЗЕРО"] = "LAKE", ["ЛЕСОПИЛКА"] = "SAWMILL", ["ЛАГЕРЬ"] = "CAMP", ["ФЕРМА"] = "FARM", ["ЗАПРАВКА"] = "GAS STATION", ["САМОЛЁТ"] = "PLANE CRASH", ["ГОРНОЛЫЖКА"] = "SKI RESORT",
	["ВСТАВКА ПЛАСТИНЫ"] = "INSERTING PLATE", ['<font size="26">ПЕРЕЗАРЯДКА</font>'] = '<font size="26">RELOADING</font>',
	["БРОНЯ СЛОМАНА"] = "ARMOR BROKEN", ["УБИТ"] = "KILLED", ["ДВОЙНОЕ УБИЙСТВО"] = "DOUBLE KILL", ["ТРОЙНОЕ УБИЙСТВО"] = "TRIPLE KILL", ["ЧЕТВЕРНОЕ УБИЙСТВО"] = "QUAD KILL", ["МЯСОРУБКА"] = "RAMPAGE", ["ЗОНА ЗАКРЫЛАСЬ"] = "ZONE CLOSED",
	["[ПРОБЕЛ] ПАРАШЮТ"] = "[SPACE] PARACHUTE", ["[ПРОБЕЛ] ОТКРЫТЬ ПАРАШЮТ"] = "[SPACE] OPEN PARACHUTE", ["[ПРОБЕЛ] ОТОРВАТЬ ПАРАШЮТ"] = "[SPACE] CUT PARACHUTE", ["ОТОРВАТЬ"] = "CUT",
	["[ПРОБЕЛ] ПРЫГНУТЬ   •   МЫШЬ — ОСМОТРЕТЬСЯ"] = "[SPACE] JUMP   •   MOUSE: LOOK AROUND",

	-- кнопки на телефоне
	["БЕГ"] = "RUN", ["БРОНЯ"] = "ARMOR", ["ЛЕЧЬ"] = "PRONE", ["ОГОНЬ"] = "FIRE", ["ПАРАШЮТ"] = "CHUTE", ["ПЕРЕ-\nЗАРЯД"] = "RELOAD",
	["ПРИСЕД"] = "CROUCH", ["ПРИЦЕЛ"] = "AIM", ["ПРЫГНУТЬ"] = "JUMP", ["СМЕНА"] = "SWAP",

	-- уровни и задания
	["ЗАДАНИЯ НА СЕГОДНЯ"] = "DAILY QUESTS", ["Готово"] = "Done",
	["Убей врагов"] = "Kill enemies", ["Сыграй матчи"] = "Play matches", ["Попади в топ-5"] = "Finish in the top 5",
	["Вставь пластины"] = "Insert armor plates", ["Подбери предметы"] = "Pick up items",

	-- ранги
	["БРОНЗА III"] = "BRONZE III", ["БРОНЗА II"] = "BRONZE II", ["БРОНЗА I"] = "BRONZE I",
	["СЕРЕБРО III"] = "SILVER III", ["СЕРЕБРО II"] = "SILVER II", ["СЕРЕБРО I"] = "SILVER I",
	["ПЛАТИНА III"] = "PLATINUM III", ["ПЛАТИНА II"] = "PLATINUM II", ["ПЛАТИНА I"] = "PLATINUM I",
	["АЛМАЗ III"] = "DIAMOND III", ["АЛМАЗ II"] = "DIAMOND II", ["АЛМАЗ I"] = "DIAMOND I",
	["ЗОЛОТО III"] = "GOLD III", ["ЗОЛОТО II"] = "GOLD II", ["ЗОЛОТО I"] = "GOLD I", ["ЛЕГЕНДА"] = "LEGEND",

	-- звук
	["ЗВУК ВЫКЛЮЧЕН"] = "SOUND IS OFF", ["ВКЛЮЧИТЬ ЗВУК"] = "TURN SOUND ON", ["БЕЗ ЗВУКА"] = "MUTE",

	-- новогодний ивент и снежная стенка
	["НОВОГОДНИЙ ИВЕНТ"] = "NEW YEAR EVENT", ["Снежинки дают за матчи, убийства и подарки на карте. Награды приходят сами"] = "Earn snowflakes from matches, kills and gifts on the map. Rewards are automatic",
	["камуфляж"] = "gun camo", ["парашют"] = "parachute", ["кредиты"] = "credits", ["ПОЛУЧЕНО"] = "GOT IT", ["ПОДАРОК"] = "GIFT",
	["КАРАМЕЛЬ"] = "CANDY", ["ИНЕЙ"] = "FROST", ["ЁЛОЧНЫЙ"] = "HOLLY",
	['<font color="#96dcff">НАГРАДА ИВЕНТА</font>'] = '<font color="#96dcff">EVENT REWARD</font>', ["Награда ивента"] = "Event reward", ["собирай снежинки"] = "collect snowflakes",
	["СНЕЖНАЯ СТЕНКА"] = "SNOW WALL", ["СТЕНКА"] = "WALL", ["ЗДЕСЬ СТЕНКА НЕ ВСТАНЕТ"] = "NO ROOM FOR A WALL HERE",

	-- подсказки новичку
	["Нажми ИГРАТЬ или встань в оранжевый круг ЗАРУБА"] = "Tap PLAY or step into the orange RUSH circle",
	["Нажми F или встань в оранжевый круг ЗАРУБА, чтобы начать бой"] = "Press F or step into the orange RUSH circle to start fighting",
	["Нажми ИГРАТЬ или встань в зелёный круг СОЛО"] = "Tap PLAY or step into the green SOLO circle",
	["Нажми F или встань в зелёный круг СОЛО, чтобы начать матч"] = "Press F or step into the green SOLO circle to start a match",
	["СМОТРЕТЬ БОЙ"] = "WATCH", ["[V]  СМОТРЕТЬ БОЙ"] = "[V]  WATCH", ["ХВАТИТ СМОТРЕТЬ"] = "STOP", ["[V]  ХВАТИТ СМОТРЕТЬ"] = "[V]  STOP", ["ДРУГОЙ БОЕЦ"] = "NEXT", ["[B]  ДРУГОЙ БОЕЦ"] = "[B]  NEXT",
	["ПОЗВАТЬ ДРУГА: +20%"] = "INVITE A FRIEND: +20%",
	["ОТМЕНА"] = "CANCEL", ["[F]  ОТМЕНА"] = "[F]  CANCEL",
	["Ты в газе! Беги к кругу на миникарте"] = "You're in the gas! Run to the circle on the minimap",
	["Броня пробита: жми БРОНЯ"] = "Armor damaged: tap ARMOR", ["Броня пробита: жми 4, чтобы вставить пластину"] = "Armor damaged: press 4 to insert a plate",
	["Найди ствол получше и нажми на подсказку, чтобы взять"] = "Find a better gun and tap the prompt to take it", ["Найди ствол получше и возьми его на E"] = "Find a better gun and press E to take it",
	["Жми БЕГ, а на бегу ПРИСЕД: будет подкат"] = "Tap RUN, then CROUCH while running to slide", ["Shift: бег, C на бегу: подкат"] = "Shift: sprint, C while sprinting: slide",
	["Зона сужается: беги в следующий круг"] = "The zone is closing: run to the next circle",
}

local PATTERNS = {
	{ "^В ОЧЕРЕДИ: (%d+)$", "IN QUEUE: %1" },
	{ "^СТАРТ ЧЕРЕЗ (%d+)$", "STARTS IN %1" },
	{ "^СНАЧАЛА (.+)$", "%1 GOES FIRST" },
	{ "^(%d+)%. (.+)  —  побед: (%d+)   убийств: (%d+)$", "%1. %2  —  wins: %3   kills: %4" },
	{ "^Идёт матч (.*) · отрядов в живых: (%d+)  ·  ты в очереди (.+)$", "%1 match in progress · squads alive: %2  ·  you're queued for %3" },
	{ "^Идёт матч (.*) · отрядов в живых: (%d+)$", "%1 match in progress · squads alive: %2" },
	{ "^ТЫ В ОЧЕРЕДИ: (.+)$", "YOU'RE IN QUEUE: %1" },
	{ "^(.+) · СТАРТ ЧЕРЕЗ (%d+)$", "%1 · STARTS IN %2" },
	{ "^(.+) · сначала стартует (.+)$", "%1 · %2 starts first" },
	{ "^(%d+)  КРЕДИТОВ$", "%1  CREDITS" },
	{ "^(<font[^>]*>)(%d+) КРЕДИТОВ</font>$", "%1%2 CREDITS</font>" },
	{ "^(<font[^>]*>)УРОВЕНЬ (%d+)</font>$", "%1LEVEL %2</font>" },
	{ "^%+(%d+) КРЕДИТОВ  ·  %+(%d+) ОПЫТА$", "+%1 CREDITS  ·  +%2 XP" },
	{ "^ВЗЯТЬ (.+)$", "TAKE %1" },
	{ "^(<font[^>]*>%[E%]</font>)  ВЗЯТЬ (.+)$", "%1  TAKE %2" },
	{ "^Отрядов в матче: (%d+)$", "Squads in the match: %1" },
	{ "^МЕСТО #(%d+) из (%d+)$", "PLACE #%1 of %2" },
	{ "^МЕСТО #(%d+)$", "PLACE #%1" },
	{ "^ПОСЛЕДНИЙ ЖИВОЙ ОТРЯД — (.*)$", "LAST SQUAD STANDING: %1" },
	{ "^Убийств: (%d+)$", "Kills: %1" },
	{ "^(.+)  (<font[^>]*>)ВЫБЫЛ</font>$", "%1  %2OUT</font>" },
	{ "^Откроется на уровне (%d+)$", "Unlocks at level %1" },
	{ "^СНОВА В БОЙ ЧЕРЕЗ (%d+)$", "RESPAWN IN %1" },
	{ "^(<font[^>]*>%d+</font>)   УБИЙСТВА$", "%1   KILLS" },
	{ "^ИГРОКОВ: (%d+)  ·  ОТРЯДОВ: (%d+)$", "PLAYERS: %1  ·  SQUADS: %2" },
	{ "^ИГРОКОВ В ЖИВЫХ: (%d+)$", "PLAYERS ALIVE: %1" },
	{ "^ЗОНА (%d+)  ·  СУЖЕНИЕ ЧЕРЕЗ (.+)$", "ZONE %1  ·  CLOSES IN %2" },
	{ "^(<font[^>]*>)ЗОНА СУЖАЕТСЯ  (.+)$", "%1ZONE CLOSING  %2" },
	{ "^ЗАРУБА  ·  ДО КОНЦА (.+)$", "RUSH  ·  TIME LEFT %1" },
	{ "^ВЫ В ГАЗЕ! ДО ЗОНЫ (%d+) м$", "YOU'RE IN THE GAS! ZONE IS %1 m AWAY" },
	{ "^УРОВЕНЬ (%d+)$", "LEVEL %1" },
	{ "^(%d+) из (%d+)  ·  %+(%d+) кредитов$", "%1 of %2  ·  +%3 credits" },
	{ "^День (%d+) подряд  ·  %+(%d+) кредитов$", "Day %1 streak  ·  +%2 credits" },
	{ "^Дней подряд: (%d+)$", "Day streak: %1" },
	{ "^Задание «(.+)» готово  ·  %+(%d+)$", "Quest \"%1\" done  ·  +%2" },
	{ "^НОВЫЙ УРОВЕНЬ: (%d+)  ·  %+(%d+) кредитов$", "LEVEL UP: %1  ·  +%2 credits" },
	{ "^ГРОМКОСТЬ: (%d+)%%$", "VOLUME: %1%" },
	{ "^(.*)СНЕЖИНКИ: (%d+)$", "%1SNOWFLAKES: %2" },
	{ "^ПОДАРОК: (%d+) СНЕЖИНОК В КОНЦЕ БОЯ$", "GIFT: %1 SNOWFLAKES WHEN THE FIGHT ENDS" },
	{ "^%+(%d+) СНЕЖИНОК$", "+%1 SNOWFLAKES" },
	{ "^НАГРАДА ИВЕНТА: %+(%d+) КРЕДИТОВ$", "EVENT REWARD: +%1 CREDITS" },
	{ "^НАГРАДА ИВЕНТА: (.+)$", "EVENT REWARD: %1" },
	{ "^ДО КОНЦА (%d+) д (%d+) ч$", "ENDS IN %1d %2h" },
	{ "^ДО КОНЦА (%d+) ч (%d+) мин$", "ENDS IN %1h %2m" },
	{ "^НОВЫЙ РАНГ: (.+)  ·  %+(%d+) кредитов$", "NEW RANK: %1  ·  +%2 credits" },
	{ "^(.+)  ·  (%D+%d+) К РАНГУ$", "%1  ·  %2 RP" },
	{ "^(.*)ЕЩЁ РАЗ: (.+)$", "%1PLAY AGAIN: %2" },
	{ "^(.*)ИГРАТЬ: (.+)$", "%1PLAY: %2" },
	{ "^(.+)  (<font[^>]*>►</font>)  (.+)$", "%1  %2  %3" },
	{ "^БОТ (.+)$", "BOT %1" },
	{ "^СМОТРИШЬ: БОТ (.+)$", "WATCHING: BOT %1" },
	{ "^СМОТРИШЬ: (.+)$", "WATCHING: %1" },
	{ "^(%d+%. )БОТ (.+)$", "%1BOT %2" },
}

-- имена ботов
for ru, en in {
	["Снежок"] = "Snowball", ["Пельмень"] = "Dumpling", ["Валенок"] = "Boots", ["Сугроб"] = "Drift", ["Пингвин"] = "Penguin", ["Морж"] = "Walrus",
	["Борщ"] = "Borscht", ["Кефир"] = "Kefir", ["Тапок"] = "Slipper", ["Мороз"] = "Frost", ["Чайник"] = "Teapot", ["Кактус"] = "Cactus",
	["Батон"] = "Loaf", ["Хомяк"] = "Hamster", ["Шуруп"] = "Screw",
} do EXACT[ru] = en end

-- возвращает перевод или nil, если переводить нечего
function Lang.english(text)
	if EXACT[text] then return EXACT[text] end
	if not string.find(text, "[\208\209]") then return nil end -- кириллицы нет
	for _, p in PATTERNS do
		local caught = { string.match(text, p[1]) }
		if caught[1] then
			return (string.gsub(p[2], "%%(%d)", function(i)
				local part = caught[tonumber(i)]
				local bot = string.match(part, "^БОТ (.+)$")
				return bot and "BOT " .. (EXACT[bot] or bot) or EXACT[part] or part
			end))
		end
	end
	return nil
end

return Lang
