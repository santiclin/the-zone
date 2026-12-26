-- Волосы фельдшера Ники (Edit): сетка сгенерирована в Studio, ассет 85510513731238.
-- Ставит их на модель в наборе и на персонажа карты. Можно запускать повторно.
local source = game:GetService("InsertService"):LoadAsset(85510513731238)
local mesh = source:FindFirstChildWhichIsA("MeshPart", true) :: MeshPart
local out = {}
for _, model in { game.ServerStorage.ZoneWorldAssets.NPCModels.Drifter_Medic, workspace.ZoneWorld:FindFirstChild("QuestGiver_giver_medic", true) } do
	local head = model:FindFirstChild("Head") :: BasePart
	local old = model:FindFirstChild("Hair")
	if old then old:Destroy() end
	local hair = mesh:Clone()
	hair.Name = "Hair"
	for _, c in hair:GetChildren() do c:Destroy() end
	local look = Instance.new("SurfaceAppearance")
	look.ColorMap = hair.TextureID
	look.Color = Color3.fromRGB(160, 138, 130)
	look.Parent = hair
	local scale = head.Size.Y / 0.8682906627655029 -- размеры подобраны на модели из набора
	hair.Size = Vector3.new(0.76, 1.02, 1) * scale
	hair.CFrame = head.CFrame * CFrame.new(0, 0.1 * scale, 0.05 * scale)
	hair.Anchored, hair.CanCollide, hair.CanQuery, hair.CanTouch, hair.Massless = false, false, false, false, true
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = head, hair
	weld.Parent = hair
	hair.Parent = model
	table.insert(out, model.Name .. " " .. tostring(hair.Position))
end
source:Destroy()
return table.concat(out, "\n")
