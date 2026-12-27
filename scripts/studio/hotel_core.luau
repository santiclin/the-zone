-- Верхние этажи гостиницы «Полісся» пустые: сквозь окна было видно небо за домом. Тёмная сердцевина это закрывает.
-- Запуск: Edit, можно повторять (после pripyat.luau нужен снова).
local hotel = workspace.ZoneWorld.Regions.ResidentialDistrict.Architecture.Town:FindFirstChild("Hotel", true)
local old = hotel:FindFirstChild("DarkCore")
if old then
	old:Destroy()
end
local core = Instance.new("Part")
core.Name = "DarkCore"
core.Anchored = true
core.CanCollide = false
core.CanQuery = false
core.CanTouch = false
core.CastShadow = false
core.Material = Enum.Material.SmoothPlastic
core.Color = Color3.fromRGB(9, 10, 11)
core.Size = Vector3.new(69, 67, 20.4)
core.CFrame = CFrame.new(337, 66.6, -1232) -- пол второго этажа на 32
core.Parent = hotel
return hotel:GetFullName()
