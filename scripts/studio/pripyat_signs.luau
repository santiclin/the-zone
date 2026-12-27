-- ART:pripyat_signs
-- Припять: новый герб на шестнадцатиэтажках и вывеска «ГОТЕЛЬ ПОЛІССЯ» на гостинице вместо старых.
-- Запуск: world_kit + lab_kit + этот скрипт. Повторный запуск ставит вывески заново.
local buildings = WORLD.Regions.ResidentialDistrict.Architecture.Town.Buildings
local done = {}
for _, b in buildings:GetChildren() do
	if b.Name == "Tower16" or b.Name == "Hotel" then
		local at = b:GetPivot()
		for _, c in b:GetChildren() do
			-- Metal: старые буквы и герб, CorrodedMetal: старая решётка вместе с перилами и антеннами
			if c:IsA("MeshPart") and (c.Name == "Metal" or c.Name == "CorrodedMetal") or c.Name == "Emblem" or c.Name == "HotelSign" then c:Destroy() end
		end
		local src = LAB[b.Name .. "__CorrodedMetal"] :: MeshPart
		local c = src:Clone()
		c.Name, c.CFrame, c.Material, c.Color = "CorrodedMetal", at * CF(src.Position) * CFrame.Angles(0, math.pi, 0), M.CorrodedMetal, TINT.CorrodedMetal
		c.Parent = b
		if b.Name == "Tower16" then
			put(b, "Emblem", at * CF(0, 140.8 + 14.4, 15), { scale = 1.2 })
		else
			put(b, "HotelSign", at * CF(0, 82, 10))
		end
		table.insert(done, b.Name)
	end
end
WORLD.Regions.ResidentialDistrict.GameplayHooks.Shelter_Hotel:SetAttribute("DisplayName", "Гостиница «Полісся»")
-- библиотека города: чтобы повторная сборка Припяти не вернула старые буквы
for _, n in { "Tower16", "Hotel" } do
	local old = town:FindFirstChild(n .. "__Metal")
	if old then old:Destroy() end
	local iron = town:FindFirstChild(n .. "__CorrodedMetal")
	if iron then iron:Destroy() end
	LAB[n .. "__CorrodedMetal"]:Clone().Parent = town
end
return table.concat(done, ", ")
