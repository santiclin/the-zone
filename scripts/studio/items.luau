-- ART:items
-- Предметы в руках у мира: снаряжение (WorldAssets.Equipment и витрины Display_*), оружие WorldAssets.Weapons, артефакты.
-- Старые детали остаются невидимыми основами, на них приварена новая сетка. Можно запускать повторно.
local W = workspace.ZoneWorld
local assets = game.ReplicatedStorage.Zone.WorldAssets
local store = game.ServerStorage.ZoneWorldAssets.PropMeshes
local M = Enum.Material
local C = Color3.fromRGB
local out = {}

-- один раз: готовые сетки со стенда кладём к остальным
for name, from in { Medkit = "G_Medkit", Detector = "G_Detector", GasMask = "G_Mask" } do
	local src = workspace:FindFirstChild(from)
	if src and not store:FindFirstChild(name) then
		local mesh = src:FindFirstChildWhichIsA("MeshPart", true) :: MeshPart
		local c = mesh:Clone()
		for _, d in c:GetChildren() do
			if not d:IsA("SurfaceAppearance") then d:Destroy() end
		end
		c.Name, c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = name, true, false, false, false
		c.PivotOffset, c.CFrame = CFrame.identity, CFrame.new()
		c.Parent = store
	end
end

local function clean(model: Instance)
	for _, d in model:GetDescendants() do
		if d.Name == "Skin" or d.Name == "ZoneSkin" then d:Destroy() end
	end
end
local function base(model: Instance): BasePart?
	local best: BasePart? = (model :: any).PrimaryPart
	if best then return best end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and (not best or d.Size.Magnitude > (best :: BasePart).Size.Magnitude) then best = d end
	end
	return best
end
local function attach(p: BasePart, to: BasePart, parent: Instance)
	p.Anchored = to.Anchored
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	p.Name = "Skin"
	p.Parent = parent
	if not to.Anchored then
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = to, p
		w.Parent = p
	end
end
local function hide(model: Instance)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then d.Transparency = 1 d.CastShadow = false elseif d:IsA("SurfaceGui") or d:IsA("Decal") then (d :: any):Destroy() end
	end
end

local KIT = { CannedFood = "Can", Bandage = "Bandage", AntiRad = "Pills" }
local COLORS: any = {
	Can = { Metal = C(136, 134, 124), Fabric = C(118, 92, 58) },
	Bandage = { Fabric = C(196, 188, 168) },
	Pills = { Plastic = C(120, 74, 34), Metal = C(190, 188, 176), Plaster = C(206, 198, 172) },
}
local MESH = { Medkit = "Medkit", GeigerDetector = "Detector", GasMask = "GasMask", Backpack = "Backpack" }
local YAW: any = { Detector = 0, GasMask = 180, Medkit = 0, Backpack = 0 }
local function skin(model: Instance, kind: string)
	clean(model)
	local b = base(model)
	if not b then return end
	local cf, size
	if model:IsA("Model") then cf, size = model:GetBoundingBox() else cf, size = b.CFrame, b.Size end
	hide(model)
	if model:IsA("BasePart") then model.Transparency = 1 end
	if MESH[kind] then
		local src = store:FindFirstChild(MESH[kind])
		if not src then return end
		local mesh = src:FindFirstChildWhichIsA("MeshPart", true) or src
		local c = (if mesh:IsA("MeshPart") then mesh else src):Clone() :: MeshPart
		local k = math.max(size.X, size.Y, size.Z) / math.max(c.Size.X, c.Size.Y, c.Size.Z)
		c.Size *= k
		c.CFrame = CFrame.new(cf.Position - Vector3.new(0, size.Y / 2 - c.Size.Y / 2, 0)) * b.CFrame.Rotation * CFrame.Angles(0, math.rad(YAW[MESH[kind]] or 0), 0)
		local sa = c:FindFirstChildOfClass("SurfaceAppearance")
		if sa and kind == "Medkit" then sa.Color = C(196, 178, 158) end
		attach(c, b, model)
	else
		local item = KIT[kind]
		for _, src in store.Kit:GetChildren() do
			local n, mat = src.Name:match("^(%w+)__(%w+)$")
			if n == item then
				local c = src:Clone()
				-- сетки набора лежат вокруг начала координат предмета
				c.CFrame = b.CFrame * CFrame.new(src.Position) * CFrame.Angles(0, math.pi, 0)
				c.Material = (M :: any)[mat]
				c.Color = COLORS[item][mat]
				attach(c, b, model)
			end
		end
	end
	table.insert(out, model.Name)
end
for _, m in assets.Equipment:GetChildren() do
	skin(m, (m.Name:gsub("^Equip_", "")))
end
for _, m in W:GetDescendants() do
	local kind = m.Name:match("^Display_Equip_(%a+)_?%d*$")
	if kind and m:IsA("Model") then skin(m, kind) end
end

-- оружие мира: сетки из ViewWeapons по габаритам
local GUN = {
	PM_Makarov = "pistol_vektor", DoubleBarrel_Shotgun = "shotgun_hound", Shotgun_TOZ34 = "shotgun_hound", AK74U_Rifle = "rifle_kvr",
	Rifle_AK74 = "rifle_kvr", Rifle_Pulse62 = "rifle_kvr", VSS_Vintorez = "dmr_lance", DMR_SVD = "dmr_lance", SMG_Viper5 = "smg_kestrel", Knife_Field = "knife_field",
}
local ITEM = { Grenade_RGD5 = "GrenadeA", Grenade_F1 = "GrenadeB", Bolt_Throw = "Bolt" }
local function gun(model: Model, id: string)
	clean(model)
	local b = base(model) :: BasePart
	local cf, size = model:GetBoundingBox()
	hide(model)
	local copy = assets.ViewWeapons[id]:Clone()
	local holder = Instance.new("Model")
	for _, p in copy:GetDescendants() do
		if p:IsA("BasePart") then p.Parent = holder end
	end
	copy:Destroy()
	local c0, s0 = holder:GetBoundingBox()
	-- длинная ось обеих моделей: ствол
	local axis = if size.X > size.Z then CFrame.Angles(0, math.pi / 2, 0) else CFrame.identity
	local long, mine = math.max(size.X, size.Z), math.max(s0.X, s0.Z)
	local k = long / mine
	for _, p in holder:GetChildren() do
		local q = p :: BasePart
		local rel = c0:ToObjectSpace(q.CFrame)
		q.Size *= k
		q.CFrame = cf * axis * CFrame.new(rel.Position * k) * rel.Rotation
		attach(q, b, model)
	end
	holder:Destroy()
	table.insert(out, model.Name)
end
for name, id in GUN do
	local m = assets.Weapons:FindFirstChild(name)
	if m then gun(m, id) end
end
for name, item in ITEM do
	local m = assets.Weapons:FindFirstChild(name)
	if m then
		clean(m)
		local b = base(m) :: BasePart
		local cf = m:GetBoundingBox()
		hide(m)
		for _, src in store.Kit:GetChildren() do
			local n, mat = src.Name:match("^(%w+)__(%w+)$")
			if n == item then
				local c = src:Clone()
				c.CFrame = cf * CFrame.new(src.Position) * CFrame.Angles(0, math.pi, 0)
				c.Material = (M :: any)[mat]
				c.Color = if item == "Bolt" then C(120, 112, 104) elseif mat == "Metal" then C(74, 82, 58) else C(120, 116, 104)
				attach(c, b, m)
			end
		end
		table.insert(out, name)
	end
end
local rifle = W:FindFirstChild("Display_AK74U_Rifle_7", true)
if rifle then gun(rifle :: Model, "rifle_kvr") end

-- артефакты: камень с жилами вместо шара с палочками. Свет, частицы и основа Core остаются.
local STONE: any = {
	art_shellstone = { "Boulder1", C(150, 138, 110), C(214, 190, 130) }, art_veinroot = { "Boulder2", C(92, 58, 48), C(190, 70, 50) }, art_stormheart = { "Boulder3", C(60, 76, 92), C(120, 190, 235) },
	art_cinder = { "Boulder2", C(54, 42, 38), C(255, 120, 40) }, art_moonglass = { "Boulder1", C(128, 146, 156), C(190, 225, 240) }, art_lodestar = { "Boulder3", C(80, 70, 62), C(200, 170, 255) },
}
for name, look in STONE do
	local m = assets.Artifacts:FindFirstChild(name)
	local core = m and m:FindFirstChild("Core") :: any
	if core then
		clean(m)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d ~= core then d.Transparency = 1 d.CastShadow = false end
		end
		core.Size = Vector3.one * 0.44
		core.Color = look[3]
		for i, spin in { CFrame.Angles(0.3, 0.4, 0), CFrame.Angles(1.9, 1.2, 0.6) } do
			local src = store.Kit[look[1] .. "__Rock"]
			local c = src:Clone()
			c.Size = src.Size.Unit * (if i == 1 then 1.32 else 1.18) * Vector3.new(1, if i == 1 then 0.8 else 1, 1)
			c.CFrame = core.CFrame * spin * CFrame.new(if i == 1 then 0.1 else -0.12, if i == 1 then -0.08 else 0.06, 0.06)
			c.Material = if name == "art_moonglass" or name == "art_stormheart" then M.Glass else M.Rock
			c.Transparency = if name == "art_moonglass" then 0.35 elseif name == "art_stormheart" then 0.25 else 0
			c.Reflectance = if name == "art_moonglass" then 0.12 else 0
			c.Color = look[2]
			attach(c, core, m)
		end
		table.insert(out, name)
	end
end
return #out .. " items: " .. table.concat(out, ", ")
