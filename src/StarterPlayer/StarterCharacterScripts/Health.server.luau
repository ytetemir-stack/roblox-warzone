-- Health: заменяет стандартный реген. Хп начинает восстанавливаться через 5 сек без урона.
local char = script.Parent
local hum = char:WaitForChild("Humanoid")

local REGEN_DELAY = 5     -- сек без урона до начала регена
local REGEN_RATE = 30     -- хп в секунду

while char.Parent do
	task.wait(0.1)
	if hum.Health > 0 and hum.Health < hum.MaxHealth then
		local lastHit = char:GetAttribute("LastHit") or 0
		if os.clock() - lastHit >= REGEN_DELAY then
			hum.Health = math.min(hum.MaxHealth, hum.Health + REGEN_RATE * 0.1)
		end
	end
end
