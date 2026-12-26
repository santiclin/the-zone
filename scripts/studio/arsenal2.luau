-- «Вал» и «Чейзер»: ReplicatedStorage.Zone.WorldAssets.ViewWeapons.<id> из моделей scripts/blender/arsenal2.py.
-- Запускать в Edit после view_weapons.luau, можно повторно; потом сохранить место.
local GUNS = { -- центры: art/out/val_centers.txt, chaser_centers.txt
	rifle_val = { asset = 100627637100638, parts = {
		body = Vector3.new(-0.0097, -0.2300, -0.4949),
		mag = Vector3.new(0, -0.4930, -0.5033),
		bolt = Vector3.new(0.1290, 0.0450, -0.2305),
	} },
	shotgun_chaser = { asset = 130637543078150, parts = {
		body = Vector3.new(0.0105, -0.2466, -0.4805),
		bolt = Vector3.new(0, -0.0418, -0.7750),
		mag = Vector3.new(0, -0.0600, -0.1575),
	} },
}
local weapons = game:GetService("ReplicatedStorage").Zone.WorldAssets.ViewWeapons
local log = {}
for id, gun in GUNS do
	local model = game:GetService("InsertService"):LoadAsset(gun.asset)
	local folder = Instance.new("Folder")
	folder.Name = id
	for name, center in gun.parts do
		local group = model:FindFirstChild(name, true)
		local source = group and (if group:IsA("MeshPart") then group else group:FindFirstChildWhichIsA("MeshPart", true))
		assert(source, id .. "." .. name .. ": нет сетки")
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
		part.Parent = folder
		table.insert(log, id .. "." .. name .. " " .. tostring(part.Size) .. (if part:FindFirstChildOfClass("SurfaceAppearance") then " SA" else " без текстур"))
	end
	model:Destroy()
	local old = weapons:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	folder.Parent = weapons
end
return table.concat(log, "\n")
