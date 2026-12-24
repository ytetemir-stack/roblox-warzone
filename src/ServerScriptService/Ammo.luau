-- Ammo: сколько патронов осталось в стволе (магазин и запас вместе), серверный счёт.
-- Лежит в атрибуте Left. Клиент считает магазин сам, а Left читает один раз, когда ствол попал к игроку:
-- поэтому выброшенный и снова поднятый ствол не становится полным.
local Ammo = {}

local function limits(tool)
	local mag = tool:GetAttribute("MagSize") or 30
	return mag, tool:GetAttribute("ReserveAmmo") or mag * 4
end

function Ammo.left(tool)
	local mag, reserve = limits(tool)
	return tool:GetAttribute("Left") or mag + reserve
end

function Ammo.spend(tool)
	tool:SetAttribute("Left", math.max(0, Ammo.left(tool) - 1))
end

-- потолок запаса такой же, как в GunClient
function Ammo.add(tool, amount)
	local mag, reserve = limits(tool)
	tool:SetAttribute("Left", math.min(Ammo.left(tool) + amount, mag + reserve * 2))
end

return Ammo
