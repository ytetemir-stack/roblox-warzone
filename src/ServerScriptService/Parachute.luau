-- Parachute: купол над персонажем. Нужен игрокам (PlaneServer) и ботам (Bots).
--   attach(char, chuteId) — раскрыть, detach(char, fly) — убрать; с fly купол отрывается и улетает вверх.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")
local Catalog = require(RS:WaitForChild("ShopCatalog"))

local Parachute = {}

local FLY_TIME = 2.5 -- сколько секунд видно оторванный купол

function Parachute.attach(char, chuteId)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp or char:FindFirstChild("Parachute") then return end
	local model = Instance.new("Model")
	model.Name = "Parachute"
	local models = SS:FindFirstChild("Models") -- красивые модели из GunBuilder
	local dome = models and models:FindFirstChild("Canopy")
	local canopy = dome and dome.Body:Clone() or Instance.new("Part")
	canopy.Name = "Canopy"
	canopy.Anchored = false
	if not dome then canopy.Size = Vector3.new(12, 1.2, 9) end
	local look = Catalog.find("chute", chuteId or "default") or Catalog.Chutes[1]
	canopy.Color = look.color
	canopy.Material = look.material
	canopy.CanCollide = false
	canopy.CanQuery = false
	canopy.Massless = true
	canopy.CFrame = hrp.CFrame * CFrame.new(0, 10, 0)
	canopy.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hrp
	weld.Part1 = canopy
	weld.Parent = canopy
	-- стропы
	for _, x in { -5, 5 } do
		local a0 = Instance.new("Attachment")
		a0.Position = dome and Vector3.new(math.sign(x) * canopy.Size.X * 0.44, -canopy.Size.Y * 0.35, 0) or Vector3.new(x, -0.6, 0)
		a0.Parent = canopy
		local a1 = Instance.new("Attachment")
		a1.Name = "ChuteLine"
		a1.Position = Vector3.new(x * 0.15, 1, 0)
		a1.Parent = hrp
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Width0 = 0.1
		beam.Width1 = 0.1
		beam.Color = ColorSequence.new(Color3.fromRGB(40, 40, 40))
		beam.FaceCamera = true
		beam.Parent = canopy
	end
	model.Parent = char
end

function Parachute.detach(char, fly)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	for _, a in hrp and hrp:GetChildren() or {} do
		if a.Name == "ChuteLine" then a:Destroy() end
	end
	local model = char:FindFirstChild("Parachute")
	if not model then return end
	local canopy = model:FindFirstChild("Canopy")
	if not (fly and canopy and hrp) then
		model:Destroy()
		return
	end
	-- на его месте летит отдельный купол: у старого физикой управляет клиент игрока
	local loose = canopy:Clone()
	for _, d in loose:GetChildren() do d:Destroy() end
	loose.CFrame = canopy.CFrame
	model:Destroy()
	loose.Name = "LooseCanopy"
	loose.Massless = false
	local at = Instance.new("Attachment")
	at.Parent = loose
	local lift = Instance.new("LinearVelocity")
	lift.Attachment0 = at
	lift.MaxForce = math.huge
	lift.VectorVelocity = hrp.CFrame.LookVector * -14 + Vector3.new(0, 10, 0)
	lift.Parent = loose
	loose.AssemblyAngularVelocity = Vector3.new(1.2, 0.8, 0.6)
	loose.Parent = workspace
	Debris:AddItem(loose, FLY_TIME)
end

return Parachute
