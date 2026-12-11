-- StanceServer: наклоняет/опускает тело игрока, чтобы все видели позу и хитбокс был ниже
-- Работает и со старыми суставами (Motor6D), и с новыми (через RootRigAttachment)
local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("StanceEvent")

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

event.OnServerEvent:Connect(function(player, stance)
	if type(stance) ~= "string" or not VALID[stance] then return end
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
		pose = CFrame.new(0, -ground + 0.6, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	end

	applyPose(char, pose)
	bendLegs(char, stance == "crouch" and hum.HipHeight * 0.45 or 0)
	char:SetAttribute("Stance", stance)
end)
