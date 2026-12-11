-- GrenadeServer: осколочная граната (клавиша G).
-- Летит по дуге туда, куда смотришь, взрывается через 3 сек.
-- Урон тем больше, чем ближе к центру взрыва. Задевает и самого кинувшего.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Damage = require(script.Parent:WaitForChild("Damage"))
local grenadeEvent = RS:WaitForChild("GrenadeEvent")
local hitEvent = RS:WaitForChild("HitEvent")

local FUSE = 3             -- секунд до взрыва
local RADIUS = 16          -- радиус взрыва
local MAX_DAMAGE = 180     -- урон в центре (убивает с полной бронёй вплотную)
local THROW_SPEED = 75     -- сила броска
local THROW_UP = 20        -- подкидываем немного вверх
local COOLDOWN = 1

local lastThrow = {}

local function explode(pos, thrower)
	local ex = Instance.new("Explosion")
	ex.Position = pos
	ex.BlastRadius = RADIUS
	ex.BlastPressure = 0              -- не раскидывает детали
	ex.DestroyJointRadiusPercent = 0  -- урон считаем сами, а не стандартным взрывом
	ex.Parent = workspace

	for _, model in workspace:GetChildren() do
		local hum = model:IsA("Model") and model:FindFirstChildOfClass("Humanoid")
		local root = hum and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart)
		if root and hum.Health > 0 then
			local dist = (root.Position - pos).Magnitude
			if dist <= RADIUS then
				local info = Damage.apply(hum, MAX_DAMAGE * (1 - dist / RADIUS), thrower)
				if info and thrower.Parent and model ~= thrower.Character then
					info.head = false
					info.pos = root.Position
					hitEvent:FireClient(thrower, info)
				end
			end
		end
	end
end

grenadeEvent.OnServerEvent:Connect(function(player, look)
	if typeof(look) ~= "Vector3" or look.Magnitude < 0.1 then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local head = char and char:FindFirstChild("Head")
	if not (hum and head) or hum.Health <= 0 then return end
	if char:GetAttribute("DeployState") == "plane" then return end
	if not player:GetAttribute("InMatch") then return end -- в лобби гранаты не кидаются (чтобы не шумели)

	local count = char:GetAttribute("Grenades") or 0
	if count <= 0 then return end
	local now = os.clock()
	if lastThrow[player] and now - lastThrow[player] < COOLDOWN then return end
	lastThrow[player] = now
	char:SetAttribute("Grenades", count - 1)

	look = look.Unit
	local g = Instance.new("Part")
	g.Name = "Grenade"
	g.Shape = Enum.PartType.Ball
	g.Size = Vector3.new(0.8, 0.8, 0.8)
	g.Color = Color3.fromRGB(60, 75, 45)
	g.Material = Enum.Material.Metal
	g.CustomPhysicalProperties = PhysicalProperties.new(2, 0.6, 0.2)
	g.CFrame = CFrame.new(head.Position + look * 2.5)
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
