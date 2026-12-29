-- Damage: единая функция урона. Сначала бьёт по броне, потом по хп.
-- attacker (необязательно) — игрок или модель бота, кто нанёс урон: ему засчитывается убийство.
-- Возвращает, что произошло, чтобы стрелку можно было показать хитмаркер.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local killFeed = Instance.new("RemoteEvent") -- всем: кто кого убил (лента справа)
killFeed.Name = "KillFeed"
killFeed.Parent = RS

local function nameOf(char)
	local player = Players:GetPlayerFromCharacter(char)
	if player then return player.DisplayName, player.UserId end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum and hum.DisplayName or char.Name, nil
end

local Damage = {}

function Damage.apply(hum, amount, attacker)
	local char = hum.Parent
	if not char or hum.Health <= 0 then return nil end
	if char:FindFirstChildOfClass("ForceField") then return nil end

	-- в лобби игроки не получают урон (манекены в тире — получают), свои по отряду — тоже нет
	local victim = Players:GetPlayerFromCharacter(char)
	if victim then
		if not victim:GetAttribute("InMatch") or not char:GetAttribute("Fighter") then return nil end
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
		local real = victim ~= nil or char:GetAttribute("IsBot") == true
		-- манекены из тира считаются только в лобби: матч уже начался, а игрок ещё пару секунд стоит в тире
		if real or not attacker:GetAttribute("InMatch") then
			attacker:SetAttribute("Kills", (attacker:GetAttribute("Kills") or 0) + 1)
		end
		if real then -- и в ленту не попадают
			local killer = attacker:IsA("Player") and attacker.Character or attacker
			if killer then
				local killerName, killerId = nameOf(killer)
				local victimName, victimId = nameOf(char)
				killFeed:FireAllClients({ killer = killerName, killerId = killerId, victim = victimName, victimId = victimId })
			end
		end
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
