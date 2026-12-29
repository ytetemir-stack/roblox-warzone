-- StanceServer: наклоняет/опускает тело игрока, чтобы все видели позу и хитбокс был ниже
-- Работает и со старыми суставами (Motor6D), и с новыми (через RootRigAttachment)
local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("StanceEvent")
local RateLimit = require(script.Parent:WaitForChild("RateLimit"))

local VALID = { stand = true, crouch = true, slide = true, prone = true }

local function applyPose(char, pose)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local lowerTorso = char:FindFirstChild("LowerTorso")
	local joint = lowerTorso and lowerTorso:FindFirstChild("Root")
	if not (hrp and joint) then return end

	-- старый вариант: Motor6D с изменяемым C0
	if joint:IsA("Motor6D") then
		if joint:GetAttribute("OrigC0") == nil then
			joint:SetAttribute("OrigC0", joint.C0)
		end
		local ok = pcall(function()
			joint.C0 = joint:GetAttribute("OrigC0") * pose
		end)
		if ok then return end
	end

	-- новый вариант: двигаем точку крепления на HumanoidRootPart
	local att = (joint:IsA("Constraint") and joint.Attachment0) or hrp:FindFirstChild("RootRigAttachment")
	if att then
		if att:GetAttribute("OrigCFrame") == nil then
			att:SetAttribute("OrigCFrame", att.CFrame)
		end
		att.CFrame = att:GetAttribute("OrigCFrame") * pose
	end
end

-- ноги: в приседе сгибаем колени (бедро вперёд, голень назад, стопа ровно), в остальных позах — прямые
local function rotateJoint(char, partName, jointName, rot)
	local part = char:FindFirstChild(partName)
	local j = part and part:FindFirstChild(jointName)
	if not j then return end
	if j:IsA("Motor6D") then
		if j:GetAttribute("OrigC0") == nil then j:SetAttribute("OrigC0", j.C0) end
		if pcall(function() j.C0 = j:GetAttribute("OrigC0") * rot end) then return end
	end
	local att = j:IsA("Constraint") and j.Attachment0
	if att then
		if att:GetAttribute("OrigCFrame") == nil then att:SetAttribute("OrigCFrame", att.CFrame) end
		att.CFrame = att:GetAttribute("OrigCFrame") * rot
	end
end

local function legLength(char, side)
	local up = char:FindFirstChild(side .. "UpperLeg")
	local low = char:FindFirstChild(side .. "LowerLeg")
	if not (up and low) then return nil end
	local h, k1 = up:FindFirstChild(side .. "HipRigAttachment"), up:FindFirstChild(side .. "KneeRigAttachment")
	local k2, a = low:FindFirstChild(side .. "KneeRigAttachment"), low:FindFirstChild(side .. "AnkleRigAttachment")
	if not (h and k1 and k2 and a) then return nil end
	return (k1.Position - h.Position).Magnitude + (a.Position - k2.Position).Magnitude
end

local function bendLegs(char, drop)
	for _, side in { "Left", "Right" } do
		local angle = 0
		local len = legLength(char, side)
		if drop > 0 and len and len > 0 then
			angle = math.acos(math.clamp(1 - drop / len, -1, 1))
		end
		rotateJoint(char, side .. "UpperLeg", side .. "Hip", CFrame.Angles(angle, 0, 0))
		rotateJoint(char, side .. "LowerLeg", side .. "Knee", CFrame.Angles(-2 * angle, 0, 0))
		rotateJoint(char, side .. "Foot", side .. "Ankle", CFrame.Angles(angle, 0, 0))
	end
end

---------------------------------------------------------------- лёжа на склоне
-- Тело лежит вдоль земли: горизонтальное упирается головой в подъём, и вверх не проползти.
-- С рельефом, лестницами и крышами тело лёжа не сталкивается вовсе, высоту держат ноги. Стены и мебель его останавливают.
local PhysicsService = game:GetService("PhysicsService")
local BODY, GROUND = "ProneBody", "Ground"
PhysicsService:RegisterCollisionGroup(BODY)
PhysicsService:RegisterCollisionGroup(GROUND)
PhysicsService:CollisionGroupSetCollidable(BODY, GROUND, false)
workspace.Terrain.CollisionGroup = GROUND
local SLOPES = { Stairs = true, Gangway = true, Track = true, TrackSnow = true, Roof = true, RoofSnow = true }
for _, part in workspace:WaitForChild("Map"):GetDescendants() do
	if SLOPES[part.Name] and part:IsA("BasePart") then part.CollisionGroup = GROUND end
end

local MAX_TILT = math.rad(50)
local TILT_STEP = math.rad(2) -- мельче не поправляем, чтобы не слать лишнего по сети
local ROOT_DROP = 1
local BODY_HEIGHT = 0.65 -- середина тела над землёй: ниже оно уходит в снег
local HEAD_REACH = 2.5 -- от центра персонажа до середины головы, с запасом
local LAG = 0.25 -- поза доходит до всех с опозданием, ползущего отодвигаем заранее
local CAST_BEHIND = 1
local BACK_STEP = 0.1
local prone = {} -- [персонаж] = { tilt = наклон, back = сдвиг назад от стены }

local function setBodyGroup(char, name)
	for _, partName in { "Head", "UpperTorso", "LowerTorso" } do
		local part = char:FindFirstChild(partName)
		if part then part.CollisionGroup = name end
	end
end

local function pronePose(hum, hrp, lie)
	-- таз крепится ниже центра персонажа, это смещение уже есть в суставе
	local ground = hum.HipHeight + hrp.Size.Y / 2 - ROOT_DROP
	local along = CFrame.new(0, -ground + BODY_HEIGHT, 0) * CFrame.Angles(lie.tilt, 0, 0)
	return along * CFrame.new(0, 0, lie.back) * CFrame.Angles(-math.rad(90), 0, 0)
end

local function groundTilt(char, hrp)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { char }
	params.RespectCanCollide = true
	local look = hrp.CFrame.LookVector
	local normal = Vector3.zero
	for _, forward in { 0, 2 } do
		local hit = workspace:Raycast(hrp.Position + look * forward, Vector3.new(0, -8, 0), params)
		if hit then normal += hit.Normal end
	end
	if normal.Y <= 0 then return 0 end
	return math.clamp(math.atan2(-normal:Dot(look), normal.Y), -MAX_TILT, MAX_TILT)
end

-- голова не сталкивается со стенами и торчала бы сквозь тонкую: отодвигаем всё тело назад
local function wallBack(char, hum, hrp, tilt)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { char }
	params.RespectCanCollide = true
	params.CollisionGroup = BODY -- склоны и лестницы не считаем
	local low = Vector3.new(0, BODY_HEIGHT - hum.HipHeight - hrp.Size.Y / 2, 0)
	local way = (hrp.CFrame * CFrame.Angles(tilt, 0, 0)).LookVector
	local reach = HEAD_REACH + math.clamp(hrp.AssemblyLinearVelocity:Dot(way), 0, 6) * LAG
	-- начинаем позади центра: шар, который на старте уже касается стены, её не замечает
	local hit = workspace:Spherecast(hrp.CFrame * low - way * CAST_BEHIND, 0.5, way * (reach + CAST_BEHIND), params)
	return hit and math.clamp(reach + CAST_BEHIND - hit.Distance, 0, HEAD_REACH) or 0
end

local function lieDown(char, hum, hrp)
	local tilt = groundTilt(char, hrp)
	return { tilt = tilt, back = wallBack(char, hum, hrp, tilt) }
end

task.spawn(function()
	while true do
		task.wait(0.1)
		for char, lie in prone do
			local hum, hrp = char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
			if not (char.Parent and hum and hrp and hum.Health > 0) then
				prone[char] = nil
				continue
			end
			local new = lieDown(char, hum, hrp)
			if math.abs(new.tilt - lie.tilt) > TILT_STEP or math.abs(new.back - lie.back) > BACK_STEP then
				prone[char] = new
				applyPose(char, pronePose(hum, hrp, new))
			end
		end
	end
end)

local function setStance(player, stance)
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp) then return end

	local ground = hum.HipHeight + hrp.Size.Y / 2 -- расстояние от центра до пола
	local pose
	if stance == "stand" then
		pose = CFrame.new()
	elseif stance == "crouch" then
		pose = CFrame.new(0, -hum.HipHeight * 0.45, 0)
	elseif stance == "slide" then
		pose = CFrame.new(0, -ground + 1.2, 0) * CFrame.Angles(math.rad(40), 0, 0)
	elseif stance == "prone" then
		prone[char] = lieDown(char, hum, hrp)
		pose = pronePose(hum, hrp, prone[char])
	end
	if stance ~= "prone" then prone[char] = nil end
	setBodyGroup(char, stance == "prone" and BODY or "Default")

	applyPose(char, pose)
	bendLegs(char, stance == "crouch" and hum.HipHeight * 0.45 or 0)
	char:SetAttribute("Stance", stance)
end

-- Клиент шлёт позу один раз при смене, поэтому лишние не теряем, а ставим последнюю из них чуть позже
local mayChange = RateLimit.new(6, 8)
local waiting = {} -- [player] = поза, которая ждёт своей очереди

event.OnServerEvent:Connect(function(player, stance)
	if type(stance) ~= "string" or not VALID[stance] then return end
	if waiting[player] then
		waiting[player] = stance
	elseif mayChange(player) then
		setStance(player, stance)
	else
		waiting[player] = stance
		task.delay(0.3, function()
			local last = waiting[player]
			waiting[player] = nil
			if player.Parent then setStance(player, last) end
		end)
	end
end)
