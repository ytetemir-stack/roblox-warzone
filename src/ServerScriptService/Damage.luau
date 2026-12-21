-- Damage: единая функция урона. Сначала бьёт по броне, потом по хп.
-- attacker (необязательно) — игрок или модель бота, кто нанёс урон: ему засчитывается убийство.
-- Возвращает, что произошло, чтобы стрелку можно было показать хитмаркер.
local Players = game:GetService("Players")

local Damage = {}

function Damage.apply(hum, amount, attacker)
	local char = hum.Parent
	if not char or hum.Health <= 0 then return nil end
	if char:FindFirstChildOfClass("ForceField") then return nil end

	-- в лобби игроки не получают урон (манекены в тире — получают), свои по отряду — тоже нет
	local victim = Players:GetPlayerFromCharacter(char)
	if victim then
		if not victim:GetAttribute("InMatch") then return nil end
		if attacker and attacker ~= victim then
			if not attacker:GetAttribute("InMatch") then return nil end
			local s1, s2 = attacker:GetAttribute("Squad"), victim:GetAttribute("Squad")
			if s1 ~= nil and s1 == s2 then return nil end
		end
	end

	local armorBefore = char:GetAttribute("Armor") or 0
	local armorDamage = 0
	if armorBefore > 0 then
		armorDamage = math.min(armorBefore, amount)
		char:SetAttribute("Armor", armorBefore - armorDamage)
		amount -= armorDamage
	end

	local healthBefore = hum.Health
	if amount > 0 then
		hum:TakeDamage(amount)
	end
	char:SetAttribute("LastHit", os.clock())
	if attacker and attacker:IsA("Player") then
		char:SetAttribute("LastAttackerId", attacker.UserId) -- бот отвечает тому, кто в него стрелял
	end

	local killed = hum.Health <= 0
	if killed and attacker and attacker.Parent and Players:GetPlayerFromCharacter(char) ~= attacker then
		attacker:SetAttribute("Kills", (attacker:GetAttribute("Kills") or 0) + 1)
		if char:GetAttribute("IsBot") then
			attacker:SetAttribute("BotKills", (attacker:GetAttribute("BotKills") or 0) + 1)
		end
	end

	local armorAfter = char:GetAttribute("Armor") or 0
	local healthAfter = math.max(0, hum.Health)
	return {
		armorDamage = armorDamage,
		healthDamage = healthBefore - healthAfter,
		armor = armorAfter,
		maxArmor = char:GetAttribute("MaxArmor") or 0,
		health = healthAfter,
		maxHealth = hum.MaxHealth,
		broke = armorBefore > 0 and armorAfter <= 0, -- броня только что сломалась
		killed = killed,
	}
end

return Damage
