return function(remodel, look)
	local SS = game.ServerStorage
	local tmp = Instance.new("Folder") tmp.Name = "ArtTemp" tmp.Parent = SS
	for _, n in { "GunBuilder", "VillageArt" } do SS[n]:Clone().Parent = tmp end
	local VA = require(tmp.VillageArt)
	if remodel then
				for _, n in VA.Names do if not SS.ArtModels:FindFirstChild(n) then VA.model(n, function(em, name)
			local result, id = game:GetService("AssetService"):CreateAssetAsync(em, Enum.AssetType.Mesh, { Name = "WZ Art " .. name, Description = "Village decoration" })
			assert(result == Enum.CreateAssetResult.Success, name .. ": " .. tostring(result))
			return Content.fromAssetId(id)
		end).Parent = SS.ArtModels task.wait(0.5) end end
	end
	local center = Vector3.new(-334, 7, 357)
	local houses = {}
	for _, m in workspace.Map.Buildings:GetChildren() do
		if m:IsA("Model") and (m.Name == "Cabin" or m.Name == "House") and ((m:GetPivot().Position - center) * Vector3.new(1, 0, 1)).Magnitude < 150 then table.insert(houses, m) end
	end
	local f = VA.dress(houses, center, "ДЕРЕВНЯ", {
		lamps = { { -352, 340 }, { -314, 356 }, { -346, 376 }, { -318, 326 }, { -372, 320 } },
		top = Vector3.new(-334, 39, 357),
		strings = { Vector3.new(-366, 16, 343), Vector3.new(-301, 16, 366), Vector3.new(-356, 16, 379), Vector3.new(-299, 16, 347), Vector3.new(-326, 30, 325) },
		mounds = { { -290, 336 }, { -276, 336 }, { -390, 307 }, { -410, 307 }, { -316, 276 }, { -304, 390 }, { -304, 412 }, { -376, 404 }, { -352, 268 }, { -288, 282 }, { -386, 350 }, { -250, 350 }, { -330, 290 }, { -364, 290 } },
	})
	if look then VA.look(look) end
	tmp:Destroy()
	return f
end
