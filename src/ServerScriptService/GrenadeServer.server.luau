-- GrenadeServer: осколочная граната (клавиша G).
-- Летит по дуге туда, куда смотришь, взрывается через 3 сек.
-- Урон тем больше, чем ближе к центру взрыва. Задевает и самого кинувшего. За стеной взрыв не достаёт.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Damage = require(script.Parent:WaitForChild("Damage"))
local Walls = require(script.Parent:WaitForChild("Walls"))
local grenadeEvent = RS:WaitForChild("GrenadeEvent")
local hitEvent = RS:WaitForChild("HitEvent")

local FUSE = 3             -- секунд до взрыва
local RADIUS = 16          -- радиус взрыва
local MAX_DAMAGE = 180     -- урон в центре (убивает с полной бронёй вплотную)
local THROW_SPEED = 75     -- сила броска
local THROW_UP = 20        -- подкидываем немного вверх
local COOLDOWN = 1

local lastThrow = {}

-- видно ли из точки взрыва голову, грудь или ноги (люди, лут и гранаты друг друга не заслоняют)
local function reaches(pos, model, root, params)
	local head = model:FindFirstChild("Head")
	for _, point in { root.Position, head and head.Position or root.Position, root.Position - Vector3.new(0, 2, 0) } do
		if not workspace:Raycast(pos, point - pos, params) then return true end
	end
	return false
end

local function explode(pos, thrower)
	local ex = Instance.new("Explosion")
	ex.Position = pos
	ex.BlastRadius = RADIUS
	ex.BlastPressure = 0              -- не раскидывает детали
	ex.DestroyJointRadiusPercent = 0  -- урон считаем сами, а не стандартным взрывом
	ex.Parent = workspace

	local ignore = { workspace:FindFirstChild("Loot") }
	for _, child in workspace:GetChildren() do
		if child.Name == "Grenade" or child:FindFirstChildOfClass("Humanoid") then table.insert(ignore, child) end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local from = pos + Vector3.new(0, 0.6, 0) -- граната лежит на земле, а смотреть надо чуть выше неё

	for _, model in workspace:GetChildren() do
		local hum = model:IsA("Model") and model:FindFirstChildOfClass("Humanoid")
		local root = hum and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart)
		if root and hum.Health > 0 then
			local dist = (root.Position - pos).Magnitude
			if dist <= RADIUS and reaches(from, model, root, params) then
				local info = Damage.apply(hum, MAX_DAMAGE * (1 - dist / RADIUS), thrower)
				if info and thrower.Parent and model ~= thrower.Character then
					info.head = false
					info.pos = root.Position
					hitEvent:FireClient(thrower, info)
				end
			end
		end
	end
	Walls.blast(from, RADIUS, MAX_DAMAGE) -- после людей: стенка успевает их прикрыть
end

grenadeEvent.OnServerEvent:Connect(function(player, look)
	if typeof(look) ~= "Vector3" or not (look.Magnitude >= 0.1 and look.Magnitude < 1e6) then return end -- NaN тоже не проходит
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local head = char and char:FindFirstChild("Head")
	if not (hum and head) or hum.Health <= 0 then return end
	if char:GetAttribute("DeployState") == "plane" then return end
	if not player:GetAttribute("InMatch") or not char:GetAttribute("Fighter") then return end -- в лобби гранаты не кидаются (чтобы не шумели)

	local count = char:GetAttribute("Grenades") or 0
	if count <= 0 then return end
	local now = os.clock()
	if lastThrow[player] and now - lastThrow[player] < COOLDOWN then return end
	lastThrow[player] = now
	char:SetAttribute("Grenades", count - 1)

	look = look.Unit
	-- вплотную к стене граната не должна появиться по другую её сторону
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local block = workspace:Raycast(head.Position, look * 3, params)
	local ahead = block and math.max(0, block.Distance - 0.5) or 2.5
	local g = Instance.new("Part")
	g.Name = "Grenade"
	g.Shape = Enum.PartType.Ball
	g.Size = Vector3.new(0.8, 0.8, 0.8)
	g.Color = Color3.fromRGB(60, 75, 45)
	g.Material = Enum.Material.Metal
	g.CustomPhysicalProperties = PhysicalProperties.new(2, 0.6, 0.2)
	g.CFrame = CFrame.new(head.Position + look * ahead)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 60, 40)
	light.Range = 6
	light.Brightness = 2
	light.Parent = g
	g.Parent = workspace
	g:SetNetworkOwner(nil)
	g.AssemblyLinearVelocity = look * THROW_SPEED + Vector3.new(0, THROW_UP, 0)

	task.delay(FUSE, function()
		if g.Parent then
			local pos = g.Position
			g:Destroy()
			explode(pos, player)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(p)
	lastThrow[p] = nil
end)
