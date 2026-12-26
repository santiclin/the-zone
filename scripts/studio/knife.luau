-- Полевой нож: ReplicatedStorage.Zone.WorldAssets.ViewWeapons.knife_field из модели scripts/blender/knife.py.
-- Запускать в Edit после view_weapons.luau, можно повторно; потом сохранить место.
local ID = 111874503355258
local CENTER = Vector3.new(0, 0.0083, -0.173) -- art/out/knife_centers.txt
local weapons = game:GetService("ReplicatedStorage").Zone.WorldAssets.ViewWeapons
local model = game:GetService("InsertService"):LoadAsset(ID)
local source = assert(model:FindFirstChildWhichIsA("MeshPart", true), "нет сетки")
local part = source:Clone()
part.Name = "body"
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
local skin = part:FindFirstChildOfClass("SurfaceAppearance")
if skin then
	skin.Color = Color3.fromRGB(196, 196, 190) -- светлая сталь пересвечивала на солнце
end
part.CFrame = CFrame.new(CENTER) * CFrame.Angles(0, math.pi, 0) -- сетки из GLB приходят развёрнутыми
local folder = Instance.new("Folder")
folder.Name = "knife_field"
part.Parent = folder
model:Destroy()
local old = weapons:FindFirstChild("knife_field")
if old then
	old:Destroy()
end
folder.Parent = weapons
return tostring(part.Size) .. (if part:FindFirstChildOfClass("SurfaceAppearance") then " SA" else " без текстур")
