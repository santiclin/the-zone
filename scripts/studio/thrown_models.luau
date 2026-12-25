-- Болт и граната для броска: ReplicatedStorage.Zone.WorldAssets.ViewWeapons.Thrown (Bolt, Grenade).
-- Берёт детали из набора PropMeshes.Kit. Запускать в Edit, можно повторно; потом сохранить место.
local kit = game:GetService("ServerStorage").ZoneWorldAssets.PropMeshes.Kit
local weapons = game:GetService("ReplicatedStorage").Zone.WorldAssets.ViewWeapons
local old = weapons:FindFirstChild("Thrown")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Thrown"
local LOOK = {
	Bolt = { scale = 0.42, { "Bolt__CorrodedMetal", Color3.fromRGB(128, 112, 96), Enum.Material.CorrodedMetal }, { "Bolt__Metal", Color3.fromRGB(120, 114, 104), Enum.Material.Metal } },
	Grenade = { scale = 0.5, { "GrenadeA__CorrodedMetal", Color3.fromRGB(96, 98, 92), Enum.Material.Metal }, { "GrenadeA__Metal", Color3.fromRGB(62, 72, 46), Enum.Material.Metal } },
}
for name, look in LOOK do
	local model = Instance.new("Model")
	model.Name = name
	for _, item in ipairs(look) do
		local part = kit[item[1]]:Clone()
		part.Name = "Piece"
		part.Color = item[2]
		part.Material = item[3]
		part.Size *= look.scale
		part.CFrame = CFrame.new(part.Position * look.scale) * part.CFrame.Rotation
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Parent = model
	end
	model.WorldPivot = CFrame.identity
	model.Parent = folder
end
folder.Parent = weapons
return "ok"
