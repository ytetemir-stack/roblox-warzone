-- GunBuilder: мультяшные модели оружия и лута, собранные из простых форм со скруглёнными краями.
-- Запускается только в редакторе (как MapBuilder): GunBuilder.build("Rifle") возвращает Model из одной раскрашенной сетки.
-- Формы (SHAPES), координаты: x вперёд по стволу, y вверх:
--   ex   — цвет, толщина, скругление, сдвиг вбок, контур { x, y, x, y, ... }
--   cyl  — цвет, x начала, x конца, высота, радиус, радиус на конце, скругление, сдвиг вбок
--   ball — цвет, радиус, x, y, сдвиг вбок;  ring — цвет, радиус, толщина, x, y, стоит ли вдоль ствола (1) или лежит (0)
--   body — цвет, высота, сдвиг вбок, профиль { x, радиус, x, радиус, ... }
--   turn — цвет, профиль { y, радиус, ... }, число волн по краю, глубина волн, свисание (ёлки)
--   slab — цвет, низ, верх, контур сверху { x, вбок, ... }, насколько контур уже внизу (палубы, корпус корабля)
--   lump — цвет, длина вдоль стены, вынос от стены, высота, номер рисунка: сугроб, прижатый к стене (стена при x = 0)
--   roll = угол, around = высота: повернуть форму вокруг продольной оси на этой высоте (так выгнут купол парашюта)
local GunBuilder = {}

local COLORS = {
	dark = { 44, 48, 60 }, mid = { 84, 92, 110 }, light = { 176, 186, 202 }, white = { 228, 236, 246 },
	orange = { 255, 128, 36 }, cyan = { 38, 196, 224 }, blue = { 44, 92, 206 }, green = { 74, 158, 88 },
	wood = { 178, 108, 58 }, wood2 = { 140, 80, 42 }, yellow = { 255, 200, 48 }, khaki = { 150, 142, 92 },
	red = { 255, 60, 50 }, red2 = { 214, 58, 52 }, grey = { 188, 188, 188 }, glass = { 96, 190, 255 },
	snow2 = { 205, 226, 246 }, blue2 = { 140, 180, 220 },
}

local SHAPES = {
	Rifle = {
		{ "ex", "dark", .34, .05, 0, { -.7, -.08, .75, -.08, .75, .3, .55, .36, -.55, .36, -.7, .26 } },
		{ "ex", "orange", .38, .025, 0, { -.5, .05, .5, .05, .6, .2, -.4, .2 } },
		{ "ex", "orange", .36, .06, 0, { .72, -.02, 1.7, .02, 1.78, .1, 1.78, .26, 1.7, .32, .72, .32 } },
		{ "ex", "dark", .4, .012, 0, { .9, .09, .975, .09, .975, .22, .9, .22 } },
		{ "ex", "dark", .4, .012, 0, { 1.05, .09, 1.125, .09, 1.125, .22, 1.05, .22 } },
		{ "ex", "dark", .4, .012, 0, { 1.2, .09, 1.275, .09, 1.275, .22, 1.2, .22 } },
		{ "ex", "dark", .4, .012, 0, { 1.35, .09, 1.425, .09, 1.425, .22, 1.35, .22 } },
		{ "ex", "dark", .4, .012, 0, { 1.5, .09, 1.575, .09, 1.575, .22, 1.5, .22 } },
		{ "cyl", "mid", 1.75, 2.35, .17, .07, .07, .02, 0 },
		{ "cyl", "dark", 2.2, 2.55, .17, .12, .12, .03, 0 },
		{ "cyl", "light", 2.28, 2.32, .17, .128, .128, .005, 0 },
		{ "cyl", "light", 2.38, 2.42, .17, .128, .128, .005, 0 },
		{ "ex", "mid", .16, .015, 0, { -.5, .35, 1.6, .35, 1.6, .42, -.5, .42 } },
		{ "ex", "mid", .17, .012, 0, { -.45, .41, -.372, .41, -.372, .46, -.45, .46 } },
		{ "ex", "mid", .17, .012, 0, { -.295, .41, -.218, .41, -.218, .46, -.295, .46 } },
		{ "ex", "mid", .17, .012, 0, { -.14, .41, -.063, .41, -.063, .46, -.14, .46 } },
		{ "ex", "mid", .17, .012, 0, { .015, .41, .092, .41, .092, .46, .015, .46 } },
		{ "ex", "mid", .17, .012, 0, { .17, .41, .247, .41, .247, .46, .17, .46 } },
		{ "ex", "mid", .17, .012, 0, { .325, .41, .403, .41, .403, .46, .325, .46 } },
		{ "ex", "mid", .17, .012, 0, { .48, .41, .557, .41, .557, .46, .48, .46 } },
		{ "ex", "mid", .17, .012, 0, { .635, .41, .713, .41, .713, .46, .635, .46 } },
		{ "ex", "mid", .17, .012, 0, { .79, .41, .868, .41, .868, .46, .79, .46 } },
		{ "ex", "mid", .17, .012, 0, { .945, .41, 1.022, .41, 1.022, .46, .945, .46 } },
		{ "ex", "mid", .17, .012, 0, { 1.1, .41, 1.177, .41, 1.177, .46, 1.1, .46 } },
		{ "ex", "mid", .17, .012, 0, { 1.255, .41, 1.333, .41, 1.333, .46, 1.255, .46 } },
		{ "ex", "mid", .17, .012, 0, { 1.41, .41, 1.487, .41, 1.487, .46, 1.41, .46 } },
		{ "ex", "dark", .26, .06, 0, { -1.75, .26, -.68, .24, -.68, .02, -1.05, 0, -1.35, -.2, -1.75, -.3 } },
		{ "ex", "orange", .3, .05, 0, { -1.86, .3, -1.72, .3, -1.72, -.36, -1.86, -.32 } },
		{ "ex", "dark", .24, .06, 0, { -.48, -.05, -.14, -.05, -.28, -.67, -.64, -.63 } },
		{ "ex", "light", .07, .015, 0, { -.02, -.06, .07, -.06, .03, -.26, -.04, -.25 } },
		{ "ex", "mid", .09, .012, 0, { -.13, -.07, .3, -.07, .3, -.13, .22, -.28, -.05, -.28, -.05, -.23, .18, -.23, .24, -.12, -.13, -.12 } },
		{ "ex", "mid", .22, .04, 0, { .32, -.06, .66, -.06, .76, -.42, .9, -.7, .58, -.82, .42, -.46 } },
		{ "ex", "orange", .26, .03, 0, { .56, -.68, .93, -.6, .96, -.72, .58, -.86 } },
		{ "ex", "dark", .24, .02, 0, { -.22, .44, .3, .44, .3, .52, -.22, .52 } },
		{ "ex", "dark", .05, .015, .13, { -.16, .5, .24, .5, .24, .86, -.16, .86 } },
		{ "ex", "dark", .05, .015, -.13, { -.16, .5, .24, .5, .24, .86, -.16, .86 } },
		{ "ex", "orange", .31, .02, 0, { -.16, .82, .24, .82, .24, .89, -.16, .89 } },
		{ "ball", "red", .008, .13, .67 }, -- без стекла: сетка непрозрачная, сквозь него не видно врага
	},
	SMG = {
		{ "ex", "blue", .34, .06, 0, { -.6, -.06, .95, -.06, 1.05, .04, 1.05, .26, .92, .36, -.5, .36, -.6, .26 } },
		{ "ex", "cyan", .38, .03, 0, { -.45, .1, .35, .1, .42, .24, -.38, .24 } },
		{ "ex", "dark", .37, .012, 0, { .5, .08, .57, .08, .57, .24, .5, .24 } },
		{ "ex", "dark", .37, .012, 0, { .64, .08, .71, .08, .71, .24, .64, .24 } },
		{ "ex", "dark", .37, .012, 0, { .78, .08, .85, .08, .85, .24, .78, .24 } },
		{ "cyl", "mid", 1, 1.3, .16, .09, .09, .02, 0 },
		{ "cyl", "cyan", 1.2, 1.42, .16, .13, .13, .03, 0 },
		{ "ex", "dark", .15, .015, 0, { -.4, .35, .85, .35, .85, .42, -.4, .42 } },
		{ "ex", "dark", .16, .012, 0, { -.36, .41, -.285, .41, -.285, .455, -.36, .455 } },
		{ "ex", "dark", .16, .012, 0, { -.21, .41, -.135, .41, -.135, .455, -.21, .455 } },
		{ "ex", "dark", .16, .012, 0, { -.06, .41, .015, .41, .015, .455, -.06, .455 } },
		{ "ex", "dark", .16, .012, 0, { .09, .41, .165, .41, .165, .455, .09, .455 } },
		{ "ex", "dark", .16, .012, 0, { .24, .41, .315, .41, .315, .455, .24, .455 } },
		{ "ex", "dark", .16, .012, 0, { .39, .41, .465, .41, .465, .455, .39, .455 } },
		{ "ex", "dark", .16, .012, 0, { .54, .41, .615, .41, .615, .455, .54, .455 } },
		{ "ex", "dark", .16, .012, 0, { .69, .41, .765, .41, .765, .455, .69, .455 } },
		{ "ex", "cyan", .06, .012, 0, { .72, .4, .86, .4, .82, .6, .76, .6 } },
		{ "ex", "dark", .18, .02, 0, { -.36, .4, -.2, .4, -.24, .58, -.32, .58 } },
		{ "ex", "dark", .22, .06, 0, { .55, -.04, .86, -.04, .82, -.5, .6, -.52 } },
		{ "ex", "dark", .24, .06, 0, { -.42, -.04, -.08, -.04, -.22, -.62, -.58, -.58 } },
		{ "ex", "light", .07, .015, 0, { .03, -.05, .12, -.05, .08, -.25, .01, -.24 } },
		{ "ex", "mid", .09, .012, 0, { -.08, -.05, .34, -.05, .3, -.26, -.02, -.26, -.02, -.21, .25, -.21, .28, -.1, -.08, -.1 } },
		{ "ex", "mid", .2, .03, 0, { .3, -.04, .54, -.04, .56, -.86, .34, -.9 } },
		{ "ex", "cyan", .25, .03, 0, { .32, -.95, .58, -.95, .58, -.84, .32, -.84 } },
		{ "ex", "mid", .09, .015, 0, { -1.15, -.01, -.55, -.01, -.55, .06, -1.15, .06 } },
		{ "ex", "mid", .09, .015, 0, { -1.15, .23, -.55, .23, -.55, .3, -1.15, .3 } },
		{ "ex", "cyan", .26, .05, 0, { -1.27, .36, -1.13, .36, -1.13, -.24, -1.27, -.18 } },
	},
	DMR = {
		{ "ex", "green", .32, .05, 0, { -.7, -.06, .8, -.06, .8, .24, .62, .32, -.6, .32, -.7, .24 } },
		{ "ex", "dark", .35, .02, 0, { -.2, .12, .4, .12, .4, .24, -.2, .24 } },
		{ "cyl", "light", -.14, .34, .18, .05, .05, .01, .17 },
		{ "ex", "wood", .32, .07, 0, { .76, -.08, 1.85, 0, 1.92, .08, 1.92, .2, 1.85, .24, .76, .24 } },
		{ "ex", "dark", .35, .015, 0, { 1.05, -.09, 1.12, -.09, 1.12, .27, 1.05, .27 } },
		{ "ex", "dark", .35, .015, 0, { 1.5, -.09, 1.57, -.09, 1.57, .27, 1.5, .27 } },
		{ "cyl", "mid", 1.88, 3, .14, .065, .065, .02, 0 },
		{ "cyl", "dark", 2.92, 3.22, .14, .11, .13, .02, 0 },
		{ "ex", "dark", .05, .01, 0, { 2.72, .18, 2.8, .18, 2.8, .4, 2.72, .4 } },
		{ "ex", "wood", .27, .08, 0, { -2, .2, -1.3, .26, -.68, .22, -.68, -.04, -.98, -.08, -1.3, -.2, -2, -.42 } },
		{ "ex", "dark", .3, .05, 0, { -2.12, .24, -1.98, .24, -1.98, -.46, -2.12, -.42 } },
		{ "ex", "wood2", .2, .05, 0, { -1.75, .24, -1, .24, -1.05, .36, -1.7, .36 } },
		{ "ex", "wood2", .24, .06, 0, { -.66, -.02, -.32, -.02, -.46, -.58, -.82, -.54 } },
		{ "ex", "light", .07, .015, 0, { -.12, -.05, -.03, -.05, -.07, -.25, -.14, -.24 } },
		{ "ex", "mid", .09, .012, 0, { -.24, -.05, .2, -.05, .16, -.26, -.16, -.26, -.16, -.21, .11, -.21, .14, -.1, -.24, -.1 } },
		{ "ex", "dark", .21, .04, 0, { .26, -.04, .66, -.04, .7, -.42, .3, -.46 } },
		{ "ex", "dark", .16, .02, 0, { -.25, .3, -.13, .3, -.13, .5, -.25, .5 } },
		{ "ex", "dark", .16, .02, 0, { .42, .3, .54, .3, .54, .5, .42, .5 } },
		{ "cyl", "dark", -.55, .75, .62, .11, .11, .02, 0 },
		{ "cyl", "dark", .68, 1.05, .62, .12, .18, .03, 0 },
		{ "cyl", "dark", -.82, -.5, .62, .16, .16, .03, 0 },
		{ "cyl", "glass", 1.04, 1.07, .62, .155, .155, 0, 0 },
		{ "cyl", "glass", -.84, -.81, .62, .12, .12, 0, 0 },
		{ "cyl", "yellow", .02, .14, .62, .135, .135, .01, 0 },
		{ "ex", "mid", .14, .03, 0, { 0, .7, .16, .7, .16, .82, 0, .82 } },
	},
	Pistol = {
		{ "ex", "light", .27, .045, 0, { -.62, .02, .72, .02, .72, .27, .64, .33, -.52, .33, -.62, .27 } },
		{ "ex", "mid", .29, .012, 0, { -.54, .06, -.508, .06, -.508, .28, -.54, .28 } },
		{ "ex", "mid", .29, .012, 0, { -.475, .06, -.443, .06, -.443, .28, -.475, .28 } },
		{ "ex", "mid", .29, .012, 0, { -.41, .06, -.378, .06, -.378, .28, -.41, .28 } },
		{ "ex", "mid", .29, .012, 0, { -.345, .06, -.312, .06, -.312, .28, -.345, .28 } },
		{ "ex", "mid", .29, .012, 0, { -.28, .06, -.248, .06, -.248, .28, -.28, .28 } },
		{ "ex", "mid", .29, .015, 0, { .42, .08, .66, .08, .66, .2, .42, .2 } },
		{ "ex", "dark", .285, .015, 0, { -.05, .2, .24, .2, .24, .345, -.05, .345 } },
		{ "ex", "dark", .24, .03, 0, { -.56, .04, .62, .04, .6, -.13, .12, -.14, -.5, -.12 } },
		{ "cyl", "dark", .68, .8, .19, .07, .07, .012, 0 },
		{ "ex", "yellow", .25, .06, 0, { -.54, -.08, -.1, -.08, -.22, -.78, -.66, -.74 } },
		{ "ex", "dark", .28, .03, 0, { -.45, -.2, -.18, -.2, -.27, -.64, -.53, -.62 } },
		{ "ex", "dark", .28, .03, 0, { -.7, -.72, -.18, -.76, -.2, -.86, -.72, -.82 } },
		{ "ex", "light", .07, .015, 0, { .02, -.1, .11, -.1, .07, -.3, 0, -.29 } },
		{ "ex", "dark", .09, .012, 0, { -.12, -.1, .36, -.1, .33, -.34, -.06, -.34, -.06, -.29, .27, -.29, .3, -.15, -.12, -.15 } },
		{ "ex", "yellow", .05, .01, 0, { .56, .32, .64, .32, .64, .4, .56, .4 } },
		{ "ex", "dark", .06, .01, .07, { -.5, .32, -.42, .32, -.42, .4, -.5, .4 } },
		{ "ex", "dark", .06, .01, -.07, { -.5, .32, -.42, .32, -.42, .4, -.5, .4 } },
	},
	Shotgun = {
		{ "ex", "red2", .34, .06, 0, { -.7, -.06, .6, -.06, .6, .24, .45, .34, -.55, .34, -.7, .24 } },
		{ "ex", "dark", .37, .02, 0, { -.25, .1, .3, .1, .3, .24, -.25, .24 } },
		{ "ex", "dark", .13, .015, 0, { -.45, .33, .4, .33, .4, .4, -.45, .4 } },
		{ "cyl", "mid", .55, 2.15, .22, .1, .1, .02, 0 },
		{ "cyl", "dark", 2.05, 2.3, .22, .135, .135, .03, 0 },
		{ "cyl", "dark", .55, 1.9, 0, .08, .08, .02, 0 },
		{ "ex", "wood", .34, .07, 0, { .95, -.16, 1.6, -.16, 1.66, -.08, 1.66, .1, .89, .1, .89, -.08 } },
		{ "ex", "wood2", .37, .012, 0, { 1.02, -.12, 1.09, -.12, 1.09, .05, 1.02, .05 } },
		{ "ex", "wood2", .37, .012, 0, { 1.16, -.12, 1.23, -.12, 1.23, .05, 1.16, .05 } },
		{ "ex", "wood2", .37, .012, 0, { 1.3, -.12, 1.37, -.12, 1.37, .05, 1.3, .05 } },
		{ "ex", "wood2", .37, .012, 0, { 1.44, -.12, 1.51, -.12, 1.51, .05, 1.44, .05 } },
		{ "cyl", "yellow", 1.98, 2.06, .36, .04, .04, .01, 0 },
		{ "ex", "wood", .28, .08, 0, { -1.85, .16, -1.1, .24, -.68, .22, -.68, -.02, -1, -.08, -1.3, -.22, -1.85, -.42 } },
		{ "ex", "dark", .31, .05, 0, { -1.97, .2, -1.83, .2, -1.83, -.47, -1.97, -.43 } },
		{ "ex", "wood2", .24, .06, 0, { -.62, -.02, -.28, -.02, -.42, -.56, -.78, -.52 } },
		{ "ex", "light", .07, .015, 0, { -.08, -.05, .01, -.05, -.03, -.25, -.1, -.24 } },
		{ "ex", "mid", .09, .012, 0, { -.2, -.05, .24, -.05, .2, -.26, -.12, -.26, -.12, -.21, .15, -.21, .18, -.1, -.2, -.1 } },
		{ "ex", "yellow", .06, .015, -.19, { -.42, -.02, -.32, -.02, -.32, .2, -.42, .2 } },
		{ "ex", "yellow", .06, .015, -.19, { -.26, -.02, -.16, -.02, -.16, .2, -.26, .2 } },
		{ "ex", "yellow", .06, .015, -.19, { -.1, -.02, 0, -.02, 0, .2, -.1, .2 } },
		{ "ex", "yellow", .06, .015, -.19, { .06, -.02, .16, -.02, .16, .2, .06, .2 } },
	},
	Sniper = {
		{ "ex", "white", .32, .05, 0, { -.75, -.06, .9, -.06, .9, .22, .7, .32, -.6, .32, -.75, .22 } },
		{ "ex", "cyan", .36, .02, 0, { -.5, .04, .55, .04, .65, .18, -.4, .18 } },
		{ "ex", "white", .32, .06, 0, { .86, -.05, 1.7, 0, 1.76, .08, 1.76, .22, .86, .26 } },
		{ "ex", "cyan", .35, .012, 0, { 1, .05, 1.075, .05, 1.075, .17, 1, .17 } },
		{ "ex", "cyan", .35, .012, 0, { 1.15, .05, 1.225, .05, 1.225, .17, 1.15, .17 } },
		{ "ex", "cyan", .35, .012, 0, { 1.3, .05, 1.375, .05, 1.375, .17, 1.3, .17 } },
		{ "ex", "cyan", .35, .012, 0, { 1.45, .05, 1.525, .05, 1.525, .17, 1.45, .17 } },
		{ "cyl", "mid", 1.7, 3.4, .14, .075, .075, .02, 0 },
		{ "ex", "dark", .24, .04, 0, { 3.3, .03, 3.72, .03, 3.72, .25, 3.3, .25 } },
		{ "ex", "light", .27, .012, 0, { 3.37, .08, 3.45, .08, 3.45, .2, 3.37, .2 } },
		{ "ex", "light", .27, .012, 0, { 3.53, .08, 3.61, .08, 3.61, .2, 3.53, .2 } },
		{ "ex", "white", .24, .06, 0, { -1.5, .26, -.72, .24, -.72, -.02, -1, -.06, -1.2, -.2, -1.5, -.22 } },
		{ "ex", "dark", .28, .06, 0, { -2.05, .28, -1.42, .26, -1.42, -.22, -1.7, -.36, -2.05, -.4 } },
		{ "ex", "cyan", .2, .04, 0, { -1.85, .24, -1.15, .24, -1.15, .36, -1.85, .36 } },
		{ "ex", "dark", .24, .06, 0, { -.62, -.03, -.28, -.03, -.42, -.61, -.78, -.57 } },
		{ "ex", "light", .07, .015, 0, { -.1, -.05, -.01, -.05, -.05, -.25, -.12, -.24 } },
		{ "ex", "mid", .09, .012, 0, { -.22, -.05, .22, -.05, .18, -.26, -.14, -.26, -.14, -.21, .13, -.21, .16, -.1, -.22, -.1 } },
		{ "ex", "dark", .2, .04, 0, { .3, -.04, .72, -.04, .7, -.46, .34, -.46 } },
		{ "ex", "dark", .17, .02, 0, { -.3, .3, -.17, .3, -.17, .52, -.3, .52 } },
		{ "ex", "dark", .17, .02, 0, { .5, .3, .63, .3, .63, .52, .5, .52 } },
		{ "cyl", "dark", -.65, .9, .66, .125, .125, .02, 0 },
		{ "cyl", "dark", .8, 1.25, .66, .135, .21, .03, 0 },
		{ "cyl", "dark", -.95, -.6, .66, .18, .18, .03, 0 },
		{ "cyl", "glass", 1.24, 1.27, .66, .185, .185, 0, 0 },
		{ "cyl", "glass", -.97, -.94, .66, .14, .14, 0, 0 },
		{ "cyl", "cyan", .05, .18, .66, .15, .15, .01, 0 },
		{ "ex", "mid", .16, .03, 0, { .03, .76, .2, .76, .2, .9, .03, .9 } },
		{ "ex", "dark", .07, .02, .17, { 1.45, -.02, 1.55, -.02, 1.75, -.75, 1.65, -.78 } },
		{ "ex", "dark", .07, .02, -.17, { 1.45, -.02, 1.55, -.02, 1.75, -.75, 1.65, -.78 } },
		{ "cyl", "light", -.55, -.35, .12, .04, .04, .01, .22 },
	},
	LMG = {
		{ "ex", "khaki", .4, .06, 0, { -.8, -.1, .8, -.1, .8, .3, .65, .38, -.65, .38, -.8, .28 } },
		{ "ex", "orange", .44, .025, 0, { -.6, .1, .1, .1, .18, .24, -.52, .24 } },
		{ "ex", "dark", .38, .06, 0, { .76, -.04, 1.5, -.02, 1.56, .06, 1.56, .28, 1.48, .34, .76, .34 } },
		{ "ex", "khaki", .42, .012, 0, { .88, .06, .955, .06, .955, .24, .88, .24 } },
		{ "ex", "khaki", .42, .012, 0, { 1.03, .06, 1.105, .06, 1.105, .24, 1.03, .24 } },
		{ "ex", "khaki", .42, .012, 0, { 1.18, .06, 1.255, .06, 1.255, .24, 1.18, .24 } },
		{ "ex", "khaki", .42, .012, 0, { 1.33, .06, 1.405, .06, 1.405, .24, 1.33, .24 } },
		{ "cyl", "mid", 1.5, 2.6, .16, .09, .09, .02, 0 },
		{ "cyl", "dark", 2.45, 2.85, .16, .14, .17, .03, 0 },
		{ "ex", "dark", .2, .015, 0, { -.35, .36, .95, .36, .95, .44, -.35, .44 } },
		{ "ex", "dark", .1, .02, 0, { .1, .42, .2, .42, .32, .68, .75, .68, .85, .42, .95, .42, .82, .78, .22, .78 } },
		{ "ex", "khaki", .46, .07, 0, { -.02, -.72, .62, -.72, .62, -.1, -.02, -.1 } },
		{ "ex", "orange", .49, .03, 0, { .05, -.6, .55, -.6, .55, -.25, .05, -.25 } },
		{ "ex", "yellow", .06, .015, .23, { 0, -.06, .08, -.06, .08, .16, 0, .16 } },
		{ "ex", "yellow", .06, .015, .23, { .12, -.06, .2, -.06, .2, .16, .12, .16 } },
		{ "ex", "yellow", .06, .015, .23, { .24, -.06, .32, -.06, .32, .16, .24, .16 } },
		{ "ex", "yellow", .06, .015, .23, { .36, -.06, .44, -.06, .44, .16, .36, .16 } },
		{ "ex", "yellow", .06, .015, .23, { .48, -.06, .56, -.06, .56, .16, .48, .16 } },
		{ "ex", "dark", .28, .06, 0, { -1.8, .3, -.78, .26, -.78, -.04, -1.1, -.06, -1.35, -.24, -1.8, -.34 } },
		{ "ex", "orange", .32, .05, 0, { -1.93, .34, -1.78, .34, -1.78, -.4, -1.93, -.36 } },
		{ "ex", "dark", .24, .06, 0, { -.62, -.06, -.28, -.06, -.42, -.66, -.78, -.62 } },
		{ "ex", "light", .07, .015, 0, { -.2, -.08, -.11, -.08, -.15, -.28, -.22, -.27 } },
		{ "ex", "mid", .09, .012, 0, { -.3, -.08, .02, -.08, 0, -.3, -.22, -.3, -.22, -.25, -.05, -.25, -.03, -.13, -.3, -.13 } },
		{ "ex", "mid", .08, .02, .18, { 1.35, -.02, 1.46, -.02, 1.72, -.72, 1.6, -.76 } },
		{ "ex", "mid", .08, .02, -.18, { 1.35, -.02, 1.46, -.02, 1.72, -.72, 1.6, -.76 } },
		{ "ex", "orange", .05, .01, 0, { 1.95, .24, 2.05, .24, 2.05, .5, 1.95, .5 } },
	},
	Ammo = {
		{ "ex", "khaki", .8, .07, 0, { -.75, -.45, .75, -.45, .75, .3, -.75, .3 } },
		{ "ex", "dark", .86, .05, 0, { -.8, .24, .8, .24, .8, .42, -.8, .42 } },
		{ "ex", "yellow", .83, .03, 0, { -.3, -.2, .3, -.2, .3, .12, -.3, .12 } },
		{ "ex", "mid", .1, .02, 0, { -.35, .4, .35, .4, .35, .62, .25, .62, .25, .5, -.25, .5, -.25, .62, -.35, .62 } },
	},
	Plate = {
		{ "ex", "blue", .22, .08, 0, { -.55, -.8, .55, -.8, .75, -.4, .75, .4, .45, .85, -.45, .85, -.75, .4, -.75, -.4 } },
		{ "ex", "cyan", .3, .05, 0, { -.38, -.58, .38, -.58, .52, -.3, .52, .3, .32, .6, -.32, .6, -.52, .3, -.52, -.3 } },
		{ "ex", "white", .36, .03, 0, { -.08, -.34, .08, -.34, .08, .34, -.08, .34 } },
		{ "ex", "white", .35, .03, 0, { -.3, -.08, .3, -.08, .3, .08, -.3, .08 } },
	},
	Grenade = {
		{ "ball", "green", .5, 0, 0 },
		{ "ring", "yellow", .49, .07, 0, 0, 0 },
		{ "ex", "dark", .36, .05, 0, { -.18, .48, .18, .48, .18, .74, -.18, .74 } },
		{ "ex", "light", .16, .03, 0, { -.1, .72, .3, .72, .62, .3, .62, -.15, .52, -.15, .52, .26, .26, .62, -.1, .62 } },
		{ "ring", "light", .17, .035, -.32, .62, 1 },
	},
}

SHAPES.Gift = {
	{ "ex", "red2", 1.1, .06, 0, { -.55, -.5, .55, -.5, .55, .28, -.55, .28 } },
	{ "ex", "red", 1.22, .05, 0, { -.61, .22, .61, .22, .61, .5, -.61, .5 } },
	{ "ex", "white", .22, .02, 0, { -.64, -.51, .64, -.51, .64, .53, -.64, .53 } },
	{ "ex", "white", 1.28, .02, 0, { -.11, -.51, .11, -.51, .11, .53, -.11, .53 } },
	{ "ring", "white", .2, .07, -.22, .68, 1 },
	{ "ring", "white", .2, .07, .22, .68, 1 },
	{ "ball", "white", .12, 0, .58 },
}

-- снежная стенка: ряды кирпичей вразбежку и зубцы сверху; длина идёт вдоль x
SHAPES.SnowWall = { { "ex", "blue2", 1.2, .05, 0, { -3.9, 0, 3.9, 0, 3.9, 4.4, -3.9, 4.4 } } }
for row = 0, 3 do
	local shift = row % 2 == 0 and 0 or 1
	for i = 0, 4 do
		local a = math.max(-4, -4 + i * 2 - shift)
		local b = math.min(4, -2 + i * 2 - shift)
		if b - a > .2 then
			table.insert(SHAPES.SnowWall, { "ex", (i + row) % 3 == 0 and "snow2" or "white", 1.6, .14, 0, { a + .05, row * 1.1 + .05, b - .05, row * 1.1 + .05, b - .05, row * 1.1 + 1.06, a + .05, row * 1.1 + 1.06 } })
		end
	end
end
for _, x in { -3.1, 0, 3.1 } do
	table.insert(SHAPES.SnowWall, { "ex", "white", 1.6, .16, 0, { x - .85, 4.4, x + .85, 4.4, x + .8, 5.4, x - .8, 5.4 } })
end
SHAPES.WallItem = SHAPES.SnowWall -- та же стенка, маленькая: лежит как предмет

SHAPES.Plane = {
	{ "body", "white", 0, 0, { -5, .2, -4.9, .3, -4.5, .45, -3, .82, -1.5, 1.05, 2.5, 1.1, 3.5, 1.02, 4.3, .78, 4.75, .48, 4.95, .2 } },
	{ "ex", "orange", 2.26, .04, 0, { -2, -.2, 2.9, -.2, 2.9, .02, -2, .02 } },
	{ "ex", "orange", .26, .09, 0, { -5.3, 2.6, -4.5, 2.6, -2.9, .7, -4.95, .2 } },
	{ "ex", "white", .32, .06, 0, { -5.36, 2.66, -4.4, 2.66, -4.75, 2.2, -5.25, 2.2 } },
	{ "ex", "orange", 4.6, .08, 0, { -5.05, .32, -3.9, .3, -3.75, .42, -3.95, .54, -5, .52 } },
	{ "ex", "orange", 13, .1, 0, { -.7, .8, 1.5, .76, 1.75, .92, 1.45, 1.1, -.7, 1 } },
	{ "ex", "white", 1.1, .1, 6.1, { -.8, .74, 1.6, .7, 1.88, .92, 1.55, 1.17, -.8, 1.06 } },
	{ "ex", "white", 1.1, .1, -6.1, { -.8, .74, 1.6, .7, 1.88, .92, 1.55, 1.17, -.8, 1.06 } },
	{ "ex", "glass", 1.25, .05, 0, { 3.15, .72, 4.35, .42, 4.15, .72, 3.55, 1.08, 3.15, 1.14 } },
	{ "ex", "dark", .5, .05, .72, { 1.35, -1, 1.6, -1, 1.55, -1.45, 1.4, -1.45 } },
	{ "ex", "dark", .5, .05, -.72, { 1.35, -1, 1.6, -1, 1.55, -1.45, 1.4, -1.45 } },
}
for i = 0, 5 do -- иллюминаторы
	local x = -1.65 + i * 0.72
	table.insert(SHAPES.Plane, { "ex", "glass", 2.2, .05, 0, { x, .18, x + .4, .18, x + .4, .56, x, .56 } })
end
for _, side in { -2.7, 2.7 } do -- моторы и винты
	table.insert(SHAPES.Plane, { "cyl", "mid", .3, 2.3, .62, .5, .5, .14, side })
	table.insert(SHAPES.Plane, { "cyl", "yellow", 1.75, 1.95, .62, .52, .52, .02, side })
	table.insert(SHAPES.Plane, { "cyl", "yellow", 2.28, 2.75, .62, .24, .12, .05, side })
	table.insert(SHAPES.Plane, { "ex", "dark", .2, .02, side, { 2.42, -.55, 2.5, -.55, 2.5, 1.79, 2.42, 1.79 } })
	table.insert(SHAPES.Plane, { "ex", "dark", 2.34, .02, side, { 2.42, .52, 2.5, .52, 2.5, .72, 2.42, .72 } })
end
for _, at in { { 1.48, .72, .42 }, { 1.48, -.72, .42 }, { -4.2, 0, .24 } } do -- колёса
	local rim = {}
	for i = 0, 11 do
		local a = i / 12 * 2 * math.pi
		table.insert(rim, at[1] + math.cos(a) * at[3])
		table.insert(rim, -1.75 + at[3] + math.sin(a) * at[3])
	end
	table.insert(SHAPES.Plane, { "ex", "dark", .3, .06, at[2], rim })
end
table.insert(SHAPES.Plane, { "ex", "dark", .12, .02, 0, { -4.27, -1.4, -4.13, -1.4, -4.13, -.4, -4.27, -.4 } })

-- купол парашюта из девяти надутых секций; он светлый, а цвет даёт Color детали
SHAPES.Canopy = {}
for i = -4, 4 do
	table.insert(SHAPES.Canopy, { "ex", i % 2 == 0 and "white" or "grey", .28, .03, 0,
		{ -.48, 0, -.15, -.03, .28, -.03, .48, .03, .46, .1, .28, .17, 0, .18, -.28, .11, -.48, .03 }, roll = math.rad(i * 8.5), around = -1.75 })
end

---------------------------------------------------------------- геометрия
-- сетка: points — точки { x, y, z }, tris — тройки номеров. Оси уже игровые: вперёд это -Z, вверх Y.
local BEVEL_STEPS = 3
local SIDES = 20

local function newMesh() return { points = {}, tris = {} } end

local function add(mesh, x, side, y)
	table.insert(mesh.points, { side, y, -x })
	return #mesh.points
end

local function quad(mesh, a, b, c, d)
	table.insert(mesh.tris, { a, b, c })
	table.insert(mesh.tris, { a, c, d })
end

-- контур, сдвинутый внутрь на inset (обход против часовой стрелки)
local function shrink(outline, inset)
	local n, out = #outline, {}
	for i, p in outline do
		local a, b = outline[(i - 2) % n + 1], outline[i % n + 1]
		local d1x, d1y, d2x, d2y = p[1] - a[1], p[2] - a[2], b[1] - p[1], b[2] - p[2]
		local l1, l2 = math.sqrt(d1x * d1x + d1y * d1y), math.sqrt(d2x * d2x + d2y * d2y)
		local n1x, n1y, n2x, n2y = -d1y / l1, d1x / l1, -d2y / l2, d2x / l2
		local k = inset / math.max(1 + n1x * n2x + n1y * n2y, 0.4)
		out[i] = { p[1] + (n1x + n2x) * k, p[2] + (n1y + n2y) * k }
	end
	return out
end

-- скругляет углы самого контура
local function roundCorners(outline, radius)
	local n, out = #outline, {}
	for i, p in outline do
		local a, b = outline[(i - 2) % n + 1], outline[i % n + 1]
		local ax, ay, bx, by = a[1] - p[1], a[2] - p[2], b[1] - p[1], b[2] - p[2]
		local la, lb = math.sqrt(ax * ax + ay * ay), math.sqrt(bx * bx + by * by)
		local r = math.min(radius, la * 0.45, lb * 0.45)
		local x0, y0, x1, y1 = p[1] + ax / la * r, p[2] + ay / la * r, p[1] + bx / lb * r, p[2] + by / lb * r
		for s = 0, 2 do
			local t = s / 2
			local u = 1 - t
			table.insert(out, { u * u * x0 + 2 * u * t * p[1] + t * t * x1, u * u * y0 + 2 * u * t * p[2] + t * t * y1 })
		end
	end
	return out
end

local function cross(a, b, c) return (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1]) end

-- разрезает многоугольник (можно вогнутый) на треугольники
local function triangulate(poly)
	local left, out = {}, {}
	for i = 1, #poly do left[i] = i end
	local guard = 0
	while #left > 3 and guard < 5000 do
		local best
		for i = 1, #left do
			guard += 1
			local ia, ib, ic = left[(i - 2) % #left + 1], left[i], left[i % #left + 1]
			local a, b, c = poly[ia], poly[ib], poly[ic]
			if cross(a, b, c) > 1e-9 then
				local ear = true
				for _, j in left do
					local p = poly[j]
					if j ~= ia and j ~= ib and j ~= ic and cross(a, b, p) >= 0 and cross(b, c, p) >= 0 and cross(c, a, p) >= 0 then
						ear = false
						break
					end
				end
				if ear then best = i break end
			end
		end
		best = best or 1
		table.insert(out, { left[(best - 2) % #left + 1], left[best], left[best % #left + 1] })
		table.remove(left, best)
	end
	table.insert(out, { left[1], left[2], left[3] })
	return out
end

local function extrude(mesh, width, bevel, side, flat)
	local outline, area = {}, 0
	for i = 1, #flat, 2 do table.insert(outline, { flat[i], flat[i + 1] }) end
	for i, p in outline do
		local q = outline[i % #outline + 1]
		area += p[1] * q[2] - q[1] * p[2]
	end
	if area < 0 then
		local back = {}
		for i = #outline, 1, -1 do table.insert(back, outline[i]) end
		outline = back
	end
	if bevel > 0.02 then outline = roundCorners(outline, bevel * 1.6) end

	-- кольца от одной боковины к другой; у краёв контур чуть меньше, это и есть скругление
	local rings, levels = {}, {}
	local steps = bevel > 0 and (bevel > 0.02 and BEVEL_STEPS or 1) or 0
	for s = 0, steps do
		local a = steps > 0 and s / steps * math.pi / 2 or math.pi / 2
		table.insert(levels, { -width / 2 + bevel * (1 - math.cos(a)), bevel * (1 - math.sin(a)) })
	end
	for s = steps, 0, -1 do table.insert(levels, { -levels[s + 1][1], levels[s + 1][2] }) end
	for _, l in levels do
		local ring = {}
		for i, p in (l[2] > 0 and shrink(outline, l[2]) or outline) do ring[i] = add(mesh, p[1], l[1] + side, p[2]) end
		table.insert(rings, ring)
	end
	local n = #outline
	for r = 1, #rings - 1 do
		local a, b = rings[r], rings[r + 1]
		for i = 1, n do
			local j = i % n + 1
			quad(mesh, a[i], a[j], b[j], b[i])
		end
	end
	for _, t in triangulate(shrink(outline, levels[1][2])) do
		local first, last = rings[1], rings[#rings]
		table.insert(mesh.tris, { first[t[3]], first[t[2]], first[t[1]] })
		table.insert(mesh.tris, { last[t[1]], last[t[2]], last[t[3]] })
	end
end

-- тело вращения вдоль ствола; profile — список { x, радиус }
local function lathe(mesh, profile, height, side)
	local rings = {}
	for _, p in profile do
		local ring = {}
		for i = 1, SIDES do
			local a = i / SIDES * 2 * math.pi
			ring[i] = add(mesh, p[1], side + math.cos(a) * p[2], height + math.sin(a) * p[2])
		end
		table.insert(rings, ring)
	end
	for r = 1, #rings - 1 do
		for i = 1, SIDES do
			local j = i % SIDES + 1
			quad(mesh, rings[r][i], rings[r + 1][i], rings[r + 1][j], rings[r][j])
		end
	end
	local a, b = add(mesh, profile[1][1], side, height), add(mesh, profile[#profile][1], side, height)
	for i = 1, SIDES do
		local j = i % SIDES + 1
		table.insert(mesh.tris, { a, rings[1][i], rings[1][j] })
		table.insert(mesh.tris, { b, rings[#rings][j], rings[#rings][i] })
	end
end

local function ring(mesh, major, minor, x, y, upright)
	local rows = {}
	for i = 1, 24 do
		local a = i / 24 * 2 * math.pi
		rows[i] = {}
		for k = 1, 8 do
			local b = k / 8 * 2 * math.pi
			local r, h = major + math.cos(b) * minor, math.sin(b) * minor
			rows[i][k] = upright == 1 and add(mesh, x + math.cos(a) * r, h, y + math.sin(a) * r) or add(mesh, x + math.cos(a) * r, -math.sin(a) * r, y + h)
		end
	end
	for i = 1, 24 do
		for k = 1, 8 do
			local a, b, k2 = rows[i], rows[i % 24 + 1], k % 8 + 1
			quad(mesh, a[k], b[k], b[k2], a[k2])
		end
	end
end

-- тело вращения вокруг вертикали; profile — { y, радиус, y, радиус, ... }, waves и depth делают край волнистым,
-- drop опускает волны вниз (снег свисает языками)
local function turn(mesh, profile, waves, depth, drop)
	local rings = {}
	for i = 1, #profile, 2 do
		local ring = {}
		for k = 1, SIDES do
			local a = k / SIDES * 2 * math.pi
			local wave = math.cos(a * waves) * profile[i + 1]
			local r = profile[i + 1] + wave * depth
			ring[k] = add(mesh, math.cos(a) * r, math.sin(a) * r, profile[i] - wave * drop)
		end
		table.insert(rings, ring)
	end
	for r = 1, #rings - 1 do
		for i = 1, SIDES do
			local j = i % SIDES + 1
			quad(mesh, rings[r][i], rings[r + 1][i], rings[r + 1][j], rings[r][j])
		end
	end
end

-- плита по контуру сверху; понизу контур сдвинут внутрь на taper
local function slab(mesh, y0, y1, flat, taper)
	local outline, area = {}, 0
	for i = 1, #flat, 2 do table.insert(outline, { flat[i], flat[i + 1] }) end
	for i, p in outline do
		local q = outline[i % #outline + 1]
		area += p[1] * q[2] - q[1] * p[2]
	end
	if area < 0 then
		local back = {}
		for i = #outline, 1, -1 do table.insert(back, outline[i]) end
		outline = back
	end
	local low, high = {}, {}
	for i, p in (taper > 0 and shrink(outline, taper) or outline) do low[i] = add(mesh, p[1], p[2], y0) end
	for i, p in outline do high[i] = add(mesh, p[1], p[2], y1) end
	for i = 1, #outline do
		local j = i % #outline + 1
		quad(mesh, low[i], high[i], high[j], low[j])
	end
	for _, t in triangulate(outline) do
		table.insert(mesh.tris, { high[t[1]], high[t[3]], high[t[2]] })
		table.insert(mesh.tris, { low[t[1]], low[t[2]], low[t[3]] })
	end
end

-- сугроб у стены: у стены высокий, к краям и наружу сходит на нет. Задней стороны нет, её закрывает стена
local function lump(mesh, length, depth, height, seed)
	local ACROSS, OUT = 14, 6
	local rows = {}
	for i = 0, ACROSS do
		local u = i / ACROSS * 2 - 1
		local fade = math.max(1 - u * u, 0)
		local wave = 1 + 0.22 * math.sin(u * 5 + seed * 2.1) + 0.1 * math.sin(u * 11 + seed)
		rows[i] = {}
		for k = 0, OUT do
			local v = k / OUT
			local y = height * fade ^ 0.7 * wave * (1 - v) ^ 1.5 * (1 + 0.5 * v)
			rows[i][k] = add(mesh, v * depth * (0.35 + 0.65 * math.sqrt(fade)) * (0.85 + 0.15 * wave), u * length / 2, y - 0.25 * v)
		end
	end
	for i = 0, ACROSS - 1 do
		for k = 0, OUT - 1 do quad(mesh, rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]) end
	end
end

local MAKE = {
	lump = function(mesh, s) lump(mesh, s[3], s[4], s[5], s[6] or 0) end,
	slab = function(mesh, s) slab(mesh, s[3], s[4], s[5], s[6] or 0) end,
	turn = function(mesh, s) turn(mesh, s[3], s[4], s[5], s[6] or 0) end,
	ex = function(mesh, s) extrude(mesh, s[3], s[4], s[5], s[6]) end,
	cyl = function(mesh, s)
		local x0, x1, r0, r1, b = s[3], s[4], s[6], s[7], math.min(s[8], (s[4] - s[3]) / 3)
		if b <= 0 then
			lathe(mesh, { { x0, r0 }, { x1, r1 } }, s[5], s[9])
		else
			lathe(mesh, { { x0, r0 - b }, { x0 + b * 0.3, r0 - b * 0.3 }, { x0 + b, r0 }, { x1 - b, r1 }, { x1 - b * 0.3, r1 - b * 0.3 }, { x1, r1 - b } }, s[5], s[9])
		end
	end,
	ball = function(mesh, s)
		local profile = {}
		for i = 1, 11 do
			local a = i / 12 * math.pi
			table.insert(profile, { s[4] - math.cos(a) * s[3], math.sin(a) * s[3] })
		end
		lathe(mesh, profile, s[5], s[6] or 0)
	end,
	body = function(mesh, s)
		local profile = {}
		for i = 1, #s[5], 2 do table.insert(profile, { s[5][i], s[5][i + 1] }) end
		lathe(mesh, profile, s[3], s[4])
	end,
	ring = function(mesh, s) ring(mesh, s[3], s[4], s[5], s[6], s[7]) end,
}

-- сетки модели по цветам: { orange = mesh, dark = mesh, ... }
function GunBuilder.meshes(name)
	local byColor = {}
	for _, s in SHAPES[name] do
		byColor[s[2]] = byColor[s[2]] or newMesh()
		local points = byColor[s[2]].points
		local first = #points + 1
		MAKE[s[1]](byColor[s[2]], s)
		if s.roll then
			local c, sn = math.cos(s.roll), math.sin(s.roll)
			for i = first, #points do
				local p = points[i]
				local x, y = p[1], p[2] - s.around
				p[1], p[2] = x * c - y * sn, s.around + x * sn + y * c
			end
		end
	end
	return byColor
end

---------------------------------------------------------------- сборка в Studio
-- точки крепления { x, y }: прицел, дуло, правая и левая рука
local POINTS = {
	Rifle = { Aim = { 0, 0.67 }, Muzzle = { 2.58, 0.17 }, RightGrip = { -0.36, -0.3 }, LeftGrip = { 1.2, 0 } },
	SMG = { Aim = { -0.28, 0.63 }, Muzzle = { 1.45, 0.16 }, RightGrip = { -0.3, -0.3 }, LeftGrip = { 0.7, -0.25 } },
	DMR = { Aim = { -0.8, 0.62 }, Muzzle = { 3.25, 0.14 }, RightGrip = { -0.54, -0.28 }, LeftGrip = { 1.25, -0.05 } },
	Pistol = { Aim = { -0.46, 0.41 }, Muzzle = { 0.82, 0.19 }, RightGrip = { -0.38, -0.4 }, LeftGrip = { -0.36, -0.5 } },
	Shotgun = { Aim = { -0.4, 0.42 }, Muzzle = { 2.32, 0.22 }, RightGrip = { -0.5, -0.28 }, LeftGrip = { 1.25, -0.08 } },
	Sniper = { Aim = { -0.93, 0.66 }, Muzzle = { 3.74, 0.14 }, RightGrip = { -0.5, -0.3 }, LeftGrip = { 1.2, 0 } },
	LMG = { Aim = { 0, 0.86 }, Muzzle = { 2.87, 0.16 }, RightGrip = { -0.5, -0.32 }, LeftGrip = { 1.1, 0 } },
}
local SMOOTH = math.cos(math.rad(40)) -- грани под меньшим углом сглаживаются, остальные остаются острыми

-- переносит сетку одного цвета в общую; center — середина всей модели
local function paintInto(em, mesh, color, scale, center)
	local points, ids, faces, around = {}, {}, {}, {}
	for i, p in mesh.points do
		points[i] = Vector3.new(p[1], p[2], p[3]) * scale - center
		ids[i] = em:AddVertex(points[i])
		around[i] = {}
	end
	for _, t in mesh.tris do
		local n = (points[t[2]] - points[t[1]]):Cross(points[t[3]] - points[t[1]])
		if n.Magnitude > 1e-9 then -- вырожденные треугольники пропускаем
			local face = { t = t, n = n, unit = n.Unit }
			table.insert(faces, face)
			for _, i in t do table.insert(around[i], face) end
		end
	end
	local paint = em:AddColor(color, 1)
	for _, face in faces do
		local id = em:AddTriangle(ids[face.t[1]], ids[face.t[2]], ids[face.t[3]])
		local normals = {}
		for k, i in face.t do
			local sum = Vector3.zero
			for _, other in around[i] do
				if other.unit:Dot(face.unit) >= SMOOTH then sum += other.n end
			end
			normals[k] = em:AddNormal(sum.Unit)
		end
		em:SetFaceNormals(id, normals)
		em:SetFaceColors(id, { paint, paint, paint })
	end
end

-- length — длина готовой модели в стадах. toContent(em, имя) — во что превратить сетку, чтобы она пережила сохранение
-- плейса (загрузка ассета); без него модель живёт только до закрытия Studio.
-- Цвета записаны в саму сетку, поэтому весь ствол — одна деталь; Color детали умножается на них (так работает камуфляж).
function GunBuilder.build(name, length, toContent, fidelity)
	local AssetService = game:GetService("AssetService")
	local byColor = GunBuilder.meshes(name)
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, mesh in byColor do
		for _, p in mesh.points do
			local v = Vector3.new(p[1], p[2], p[3])
			low, high = low:Min(v), high:Max(v)
		end
	end
	local scale = length and length / (high.Z - low.Z) or 1 -- без длины размеры как в SHAPES
	local center = (low + high) / 2 * scale

	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.1
	root.Transparency = 1
	root.CanCollide, root.CanTouch, root.CanQuery = false, false, false
	root.Anchored = true
	root.CFrame = CFrame.identity
	root.Parent = model
	for point, at in POINTS[name] or {} do
		local a = Instance.new("Attachment")
		a.Name = point
		a.Position = Vector3.new(0, at[2], -at[1]) * scale
		a.Parent = root
	end

	local em = AssetService:CreateEditableMesh()
	for color, mesh in byColor do paintInto(em, mesh, Color3.fromRGB(table.unpack(COLORS[color])), scale, center) end
	local content = toContent and toContent(em, name) or Content.fromObject(em)
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = fidelity or Enum.CollisionFidelity.Box })
	part.Name = "Body"
	part.Size = (high - low) * scale
	part.Color = Color3.new(1, 1, 1)
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, true
	part.CFrame = CFrame.new(center)
	part.Anchored = true
	part.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Length", length)
	return model
end

---------------------------------------------------------------- новые стволы
-- Инструмент делается из автомата (Weapons.Rifle): те же скрипты, другие атрибуты.
local STATS = {
	Shotgun = { DisplayName = "ДРОБОВИК", SoundSpeed = 0.65, Damage = 11, Pellets = 8, PelletSpread = 4, HeadshotMult = 1.3, RPM = 75, MagSize = 6, ReserveAmmo = 24, ReloadTime = 2.6,
		Auto = false, Range = 90, HipSpread = 1.5, AdsSpread = 0.5, RecoilUp = 4, RecoilSide = 0.8, AimFOV = 60, Scope = false },
	Sniper = { DisplayName = "СНАЙПЕРКА", SoundSpeed = 0.8, HipDist = 1.1, AimDist = 0.7, Damage = 110, HeadshotMult = 2.5, RPM = 45, MagSize = 5, ReserveAmmo = 20, ReloadTime = 3,
		Auto = false, Range = 900, HipSpread = 7, AdsSpread = 0.02, RecoilUp = 5, RecoilSide = 0.6, AimFOV = 18, Scope = true },
	LMG = { DisplayName = "ПУЛЕМЁТ", SoundSpeed = 0.85, Damage = 18, HeadshotMult = 1.7, RPM = 700, MagSize = 75, ReserveAmmo = 150, ReloadTime = 4.5,
		Auto = true, Range = 450, HipSpread = 4.5, AdsSpread = 0.7, RecoilUp = 0.9, RecoilSide = 0.6, AimFOV = 58, Scope = false },
}

-- кладёт модель в ReplicatedStorage.GunModels, а в руки инструменту — её копию вместо прежней WorldModel
function GunBuilder.addWeapon(name, model)
	local weapons = game:GetService("ServerStorage").Weapons
	local tool = weapons.Rifle:Clone()
	tool.Name = name
	if name ~= "LMG" then tool:SetAttribute("ShotSound", weapons.DMR:GetAttribute("ShotSound")) end
	for key, value in STATS[name] do tool:SetAttribute(key, value) end
	model.Parent = game:GetService("ReplicatedStorage").GunModels
	GunBuilder.dress(tool, model)
	tool.Parent = weapons
	return tool
end

-- меняет вид инструмента, прежняя модель удаляется: сохрани её копию заранее
function GunBuilder.dress(tool, model)
	local handle, old = tool.Handle, tool:FindFirstChild("WorldModel")
	-- старая и новая модель держатся за одно место: рукоятку
	local grip = handle.CFrame
	if old then
		grip = old.Root.RightGrip.WorldCFrame
		old:Destroy()
	end
	local look = model:Clone()
	look.Name = "WorldModel"
	look:PivotTo(grip * look.Root.RightGrip.CFrame:Inverse())
	for _, p in look:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.Massless = false, true
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = handle, p
			weld.Parent = p
		end
	end
	look.Parent = tool
end

GunBuilder.Shapes = SHAPES
GunBuilder.Colors = COLORS

return GunBuilder
