-- ShopServer: покупка и выбор камуфляжей / парашютов в лобби и покраска ствола в руках (для других игроков).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Catalog = require(RS:WaitForChild("ShopCatalog"))
local Profiles = require(script.Parent:WaitForChild("Profiles"))
local RateLimit = require(script.Parent:WaitForChild("RateLimit"))
local shopRequest = RS:WaitForChild("ShopRequest")
local gunModels = RS:WaitForChild("GunModels")
local mayAsk = RateLimit.new(4, 8)

---------------------------------------------------------------- камуфляж на стволе в руках (вид от 3-го лица)
local function rebuildWorldModel(tool, camo)
	local src = gunModels:FindFirstChild(tool.Name)
	local handle = tool:FindFirstChild("Handle")
	if not (src and handle) then return end
	local old = tool:FindFirstChild("WorldModel")
	local wm = src:Clone()
	wm.Name = "WorldModel"
	local ret = wm:FindFirstChild("Reticle")
	if ret then ret:Destroy() end
	local root = wm.PrimaryPart
	wm:PivotTo(handle.CFrame * CFrame.new(root.RightGrip.Position):Inverse())
	for _, p in wm:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = p
			w.Parent = p
		end
	end
	Catalog.applyCamo(wm, camo)
	if old then old:Destroy() end
	wm.Parent = tool
	tool:SetAttribute("CamoApplied", camo)
end

local function applyTool(player, tool)
	if not (tool:IsA("Tool") and tool:GetAttribute("IsWeapon")) then return end
	local camo = player:GetAttribute("Camo") or "default"
	local current = tool:GetAttribute("CamoApplied") or "default"
	if current == camo then return end
	rebuildWorldModel(tool, camo)
end

local function watchPlayer(player)
	local function onChar(char)
		char.ChildAdded:Connect(function(c) applyTool(player, c) end)
		for _, c in char:GetChildren() do applyTool(player, c) end
	end
	player.CharacterAdded:Connect(onChar)
	if player.Character then onChar(player.Character) end
	player:GetAttributeChangedSignal("Camo"):Connect(function()
		if player.Character then
			for _, c in player.Character:GetChildren() do applyTool(player, c) end
		end
	end)
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in Players:GetPlayers() do watchPlayer(p) end

---------------------------------------------------------------- покупка / выбор
shopRequest.OnServerInvoke = function(player, action, kind, id)
	if not mayAsk(player) then return false, "Ошибка" end
	if kind ~= "camo" and kind ~= "chute" then return false, "Ошибка" end
	if player:GetAttribute("InMatch") then return false, "Магазин работает только в лобби" end
	local item = Catalog.find(kind, id)
	if not item then return false, "Нет такого товара" end
	local itemKey = kind .. "_" .. id
	local owned = Catalog.available(item, Profiles.owns(player, itemKey), player:GetAttribute("Level") or 1)
	if item.level and not owned then return false, "Откроется на уровне " .. item.level end

	if item.holiday and not owned then return false, "Награда ивента" end

	if action == "buy" then
		if not owned then
			if not Profiles.spend(player, item.price) then
				return false, "Не хватает кредитов"
			end
			Profiles.own(player, itemKey)
		end
		Profiles.setEquipped(player, kind, id)
		-- только после настоящей покупки: лимит записей у сервера общий, один игрок мог бы его выбрать за всех
		if not owned then task.spawn(Profiles.save, player) end
		return true, owned and "Выбрано" or "Куплено!"
	elseif action == "equip" then
		if not owned then return false, "Сначала купи" end
		Profiles.setEquipped(player, kind, id)
		return true, "Выбрано"
	end
	return false, "Ошибка"
end
