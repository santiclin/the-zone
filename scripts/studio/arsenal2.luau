-- АК-74, «Гадюка-5», «Вектор-9», «Вал», «Чейзер», «Винтарь», ТРс 301, АКС-74У, ПКМ, РГ-6, РПГ-7, гаусс-пушка и «Ястреб»: ReplicatedStorage.Zone.WorldAssets.ViewWeapons.<id> из моделей scripts/blender/arsenal2.py.
-- Запускать в Edit после view_weapons.luau (он ставит старый вид АК-74, «Гадюки» и «Вектора») и items.luau, можно повторно; потом сохранить место.
local GUNS = { -- центры: art/out/<имя>_centers.txt
	rifle_kvr = { asset = 116289398758546, parts = { -- АК-74, приклад отдельно: от первого лица он не нужен
		body = Vector3.new(-0.0197, -0.2224, -0.9080),
		stock = Vector3.new(0, -0.1612, 0.9650),
		mag = Vector3.new(0, -0.5011, -0.5315),
		bolt = Vector3.new(-0.1843, 0.0688, -0.2388),
	} },
	smg_kestrel = { asset = 104664888305021, parts = { -- «Гадюка-5»
		body = Vector3.new(-0.0020, -0.1807, -0.1625),
		mag = Vector3.new(0, -0.5917, -0.4980),
		bolt = Vector3.new(-0.1005, 0.1185, -1.1530),
	} },
	pistol_vektor = { asset = 95720210376804, parts = {
		body = Vector3.new(-0.0080, -0.1801, -0.0205),
		bolt = Vector3.new(0, 0.1090, -0.0390),
		mag = Vector3.new(0, -0.2991, 0.2732),
	} },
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
	rifle_vintar = { asset = 128191285513802, parts = {
		body = Vector3.new(-0.0097, -0.2300, -0.4295),
		mag = Vector3.new(0.0000, -0.3364, -0.4733),
		bolt = Vector3.new(0.1290, 0.0450, -0.2305),
		scope = Vector3.new(-0.0035, 0.2025, -0.0975),
	} },
	rifle_tr301 = { asset = 134391170496312, parts = {
		body = Vector3.new(0.0025, -0.2191, -0.4201),
		mag = Vector3.new(0.0000, -0.4919, -0.4697),
		bolt = Vector3.new(-0.0400, 0.0539, -0.2600),
	} },
	rifle_aks74u = { asset = 81064980535301, parts = {
		body = Vector3.new(0.0025, -0.2250, -0.3060),
		mag = Vector3.new(0.0000, -0.5011, -0.5315),
		bolt = Vector3.new(0.1487, 0.0557, -0.2500),
	} },
	mg_pkm = { asset = 130172846223169, parts = {
		body = Vector3.new(-0.0235, -0.2225, -0.5926),
		cover = Vector3.new(0.0000, 0.1290, -0.0400),
		mag = Vector3.new(0.0291, -0.2525, -0.4625),
		bolt = Vector3.new(0.1830, -0.0200, -0.1000),
	} },
	launcher_rg6 = { asset = 119222115616846, parts = {
		body = Vector3.new(0.0000, -0.1875, -0.2128),
		drum = Vector3.new(-0.0000, -0.1000, -0.6140),
		mag = Vector3.new(0.0000, -0.2750, -0.6960),
		bolt = Vector3.new(-0.0900, 0.0200, -0.0200),
	} },
	launcher_rpg7 = { asset = 110359086891018, parts = {
		body = Vector3.new(0.0000, -0.2000, 0.2225),
		mag = Vector3.new(0.0000, 0.0200, -1.5050),
		bolt = Vector3.new(0.0000, -0.0750, 0.2850),
	} },
	rifle_gauss = { asset = 71990535347905, parts = {
		body = Vector3.new(-0.0086, -0.2475, -0.5677),
		mag = Vector3.new(0.0000, -0.3425, -0.4475),
		bolt = Vector3.new(0.1423, 0.0600, -0.0600),
		scope = Vector3.new(0.0325, 0.3300, -0.1640),
	} },
	pistol_hawk = { asset = 86151841062124, parts = {
		body = Vector3.new(0.0000, -0.1650, -0.0477),
		bolt = Vector3.new(0.0000, 0.1145, -0.0775),
		mag = Vector3.new(0.0000, -0.2991, 0.2773),
	} },
}
local ONLY: { string }? = nil -- например { "mg_pkm" }: поставить только эти
local weapons = game:GetService("ReplicatedStorage").Zone.WorldAssets.ViewWeapons
local log = {}
for id, gun in GUNS do
	if ONLY and not table.find(ONLY, id) then
		continue
	end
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

-- Копии на карте: заготовки WorldAssets.Weapons и автомат на витрине в бункере. Невидимые детали модели остаются основой.
local COPIES = { PM_Makarov = "pistol_vektor", SMG_Viper5 = "smg_kestrel", AK74U_Rifle = "rifle_kvr", Rifle_AK74 = "rifle_kvr", Rifle_Pulse62 = "rifle_kvr" }
local copies: { [Instance]: string } = {}
for name, id in COPIES do
	local model = weapons.Parent.Weapons:FindFirstChild(name)
	if model then
		copies[model] = id
	end
end
local shown = workspace.ZoneWorld:FindFirstChild("Display_AK74U_Rifle_7", true)
if shown then
	copies[shown] = "rifle_kvr"
end
for model, id in copies :: any do
	if ONLY and not table.find(ONLY, id) then
		continue
	end
	for _, part in model:GetChildren() do
		if part.Name == "Skin" then
			part:Destroy()
		end
	end
	local base = model.PrimaryPart
	local at, size = model:GetBoundingBox()
	local fresh = Instance.new("Model")
	for _, part in weapons[id]:GetChildren() do
		part:Clone().Parent = fresh
	end
	local center, own = fresh:GetBoundingBox()
	local axis = if size.X > size.Z then CFrame.Angles(0, math.pi / 2, 0) else CFrame.identity
	local k = math.max(size.X, size.Z) / math.max(own.X, own.Z)
	for _, part in fresh:GetChildren() do
		local rel = center:ToObjectSpace(part.CFrame)
		part.Size *= k
		part.CFrame = at * axis * CFrame.new(rel.Position * k) * rel.Rotation
		part.Name, part.Anchored, part.Massless = "Skin", base.Anchored, true
		part.Parent = model
		if not base.Anchored then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = base, part
			weld.Parent = part
		end
	end
	fresh:Destroy()
	table.insert(log, "копия " .. model.Name)
end
return table.concat(log, "\n")
