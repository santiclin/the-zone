-- Обвесы: ReplicatedStorage.Zone.WorldAssets.ViewWeapons.Fittings из модели scripts/blender/attachments.py.
-- CFrame каждой сетки записан относительно точки крепления. Запускать в Edit, можно повторно; потом сохранить место.
local ID = 90829055373104
local CENTERS = { -- art/out/attachments_centers.txt
	DamperRifle = Vector3.new(0.0000,0.0022,-0.3375),
	DamperShort = Vector3.new(0.0000,0.0000,-0.2500),
	Choke = Vector3.new(0.0000,0.0000,-0.0625),
	Sight = Vector3.new(-0.0093,0.1500,0.0160),
	SightLens = Vector3.new(0.0000,0.2000,-0.1360),
	Drum = Vector3.new(0.0000,-0.2005,0.0115),
}
local weapons = game:GetService("ReplicatedStorage").Zone.WorldAssets.ViewWeapons
local model = game:GetService("InsertService"):LoadAsset(ID)
local folder = Instance.new("Folder")
folder.Name = "Fittings"
local log = {}
for name, center in CENTERS do
	-- импорт кладёт каждую сетку в одноимённую группу
	local group = model:FindFirstChild(name, true)
	local source = group and (if group:IsA("MeshPart") then group else group:FindFirstChildWhichIsA("MeshPart", true))
	assert(source, name .. ": нет сетки")
	local part = source:Clone()
	part.Name = name
	for _, child in part:GetChildren() do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.CollisionFidelity = Enum.CollisionFidelity.Box
	part.RenderFidelity = Enum.RenderFidelity.Precise
	part.CFrame = CFrame.new(center) * CFrame.Angles(0, math.pi, 0) -- сетки из GLB приходят развёрнутыми
	if name == "SightLens" then
		part:ClearAllChildren()
		part.Material = Enum.Material.SmoothPlastic -- сквозь материал Glass не видно дыма и других прозрачных вещей
		part.Color = Color3.fromRGB(120, 150, 170)
		part.Transparency = 0.9
		part.Reflectance = 0.04
	end
	part.Parent = folder
	table.insert(log, name .. " " .. tostring(part.Size) .. (if part:FindFirstChildOfClass("SurfaceAppearance") then " SA" else ""))
end
model:Destroy()
local old = weapons:FindFirstChild("Fittings")
if old then
	old:Destroy()
end
folder.Parent = weapons
return table.concat(log, "\n")
