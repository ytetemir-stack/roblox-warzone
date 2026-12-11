-- FirstPersonArms: от первого лица прячем свои руки и оружие в руках персонажа —
-- вместо них рисуется вьюмодель (WeaponFX). Другие игроки видят персонажа с оружием как обычно.
local RunService = game:GetService("RunService")
local char = script.Parent
local camera = workspace.CurrentCamera

local ARMS = {
	["Left Arm"] = true, ["Right Arm"] = true,
	LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
	RightUpperArm = true, RightLowerArm = true, RightHand = true,
}

RunService.RenderStepped:Connect(function()
	local head = char:FindFirstChild("Head")
	local firstPerson = head and (camera.CFrame.Position - head.Position).Magnitude < 3
	for _, part in char:GetDescendants() do
		if part:IsA("BasePart") and (ARMS[part.Name] or part:FindFirstAncestorOfClass("Tool")) then
			part.LocalTransparencyModifier = firstPerson and 1 or 0
		elseif part:IsA("BasePart") and firstPerson then
			-- от первого лица голова, волосы и аксессуары не должны лезть в кадр (особенно при ПКМ)
			part.LocalTransparencyModifier = 1
		elseif part:IsA("Decal") and part:FindFirstAncestorOfClass("Tool") then
			-- текстуры на прицелах не прячутся вместе с деталью — прячем отдельно
			part.LocalTransparencyModifier = firstPerson and 1 or 0
		elseif part:IsA("SurfaceGui") and part:FindFirstAncestorOfClass("Tool") then
			part.Enabled = not firstPerson
		end
	end
end)
