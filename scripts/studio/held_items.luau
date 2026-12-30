-- Вещи в руке, когда игрок лечится, ест или пьёт: ReplicatedStorage.Zone.WorldAssets.ViewWeapons.Held.
-- Армейская аптечка, бинт, таблетки, консервы и нож берутся из готовых моделей. Аптечка, хлеб, бутылки, банка и шприц сделаны
-- в scripts/blender/held.py: после загрузки held.glb вписать номер в NEW. Без них движение идёт с пустой рукой.
-- Запускать в Edit, можно повторно; потом сохранить место.
local NEW: number? = nil
local world = game:GetService("ReplicatedStorage").Zone.WorldAssets
local weapons, gear = world.ViewWeapons, world.Equipment
local old = weapons:FindFirstChild("Held")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Held"

local function set(name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = folder
	return model
end

local function add(model: Model, part: BasePart, at: CFrame, scale: number, name: string?)
	for _, child in part:GetChildren() do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	part.Name = name or "Piece"
	part.Size *= scale
	part.CFrame = CFrame.new(at.Position * scale) * at.Rotation
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = model
end

-- turn ставит ось вещи вверх
local function borrow(name: string, source: string, scale: number, turn: CFrame, cap: number?)
	local model = set(name)
	local from = gear[source]
	local pivot = from:GetPivot()
	local n = 0
	for _, part in from:GetChildren() do
		if part:IsA("MeshPart") then
			n += 1
			add(model, part:Clone(), turn * pivot:ToObjectSpace(part.CFrame), scale, if n == cap then "Cap" else nil)
		end
	end
end
local UP = CFrame.Angles(0, 0, math.rad(90))
borrow("MedkitArmy", "Equip_Medkit", 0.6, CFrame.new(0, -0.16, 0))
borrow("Bandage", "Equip_Bandage", 0.6, CFrame.identity)
borrow("Pills", "Equip_AntiRad", 0.42, UP, 3)
borrow("Can", "Equip_CannedFood", 0.64, UP)
for _, part in folder.Can:GetChildren() do
	if part.Material == Enum.Material.Fabric then
		part.Material = Enum.Material.SmoothPlastic -- вблизи видно слишком крупное плетение
	end
end
local knife = weapons.knife_field.body
add(set("Knife"), knife:Clone(), knife.CFrame, 1)

local pill = Instance.new("Part")
pill.Shape = Enum.PartType.Ball
pill.Size = Vector3.one * 0.05
pill.Color = Color3.fromRGB(214, 208, 190)
pill.Material = Enum.Material.SmoothPlastic
add(set("Pill"), pill, CFrame.identity, 1)

local band = Instance.new("Part") -- виток бинта, ось вдоль X
band.Shape = Enum.PartType.Cylinder
band.Size = Vector3.new(0.09, 0.35, 0.35)
band.Color = Color3.fromRGB(196, 188, 168)
band.Material = Enum.Material.SmoothPlastic
add(folder :: any, band, CFrame.identity, 1, "Band")

-- { деталь, центр (art/out/held_centers.txt), цвет, материал, прозрачность, имя }
local LOOKS = {
	{ "Loaf__Crust", Vector3.new(-0.0195, 0.0089, 0.0002), Color3.fromRGB(122, 78, 44), Enum.Material.Plastic },
	{ "Loaf__Crumb", Vector3.new(0.1465, 0.0125, 0), Color3.fromRGB(196, 168, 126), Enum.Material.Plastic },
	{ "Crust__Crust", Vector3.new(0.0302, 0.0073, -0.0003), Color3.fromRGB(122, 78, 44), Enum.Material.Plastic },
	{ "Crust__Crumb", Vector3.new(-0.0462, 0.0104, 0.0001), Color3.fromRGB(196, 168, 126), Enum.Material.Plastic },
	{ "Water__Shell", Vector3.new(0, -0.0175, 0), Color3.fromRGB(176, 206, 214), Enum.Material.SmoothPlastic, 0.55 },
	{ "Water__Drink", Vector3.new(0, -0.1525, 0), Color3.fromRGB(120, 160, 172), Enum.Material.SmoothPlastic, 0.5 },
	{ "Water__Label", Vector3.new(0, -0.005, 0), Color3.fromRGB(58, 92, 122), Enum.Material.SmoothPlastic },
	{ "Water__Cap", Vector3.new(0, 0.4035, 0), Color3.fromRGB(36, 70, 110), Enum.Material.SmoothPlastic, 0, "Cap" },
	{ "Spirit__Shell", Vector3.new(0, -0.015, 0), Color3.fromRGB(62, 88, 56), Enum.Material.SmoothPlastic, 0.25 },
	{ "Spirit__Label", Vector3.new(0, -0.18, 0), Color3.fromRGB(190, 178, 146), Enum.Material.SmoothPlastic },
	{ "Spirit__Cap", Vector3.new(0, 0.495, 0), Color3.fromRGB(150, 116, 78), Enum.Material.SmoothPlastic, 0, "Cap" },
	{ "Energy__Shell", Vector3.new(0, -0.002, 0), Color3.fromRGB(34, 44, 66), Enum.Material.SmoothPlastic },
	{ "Energy__Lid", Vector3.new(0, 0, 0), Color3.fromRGB(172, 172, 168), Enum.Material.SmoothPlastic },
	{ "Energy__Band", Vector3.new(0, 0, 0), Color3.fromRGB(204, 158, 48), Enum.Material.SmoothPlastic },
	{ "Energy__Cap", Vector3.new(0, 0.263, 0), Color3.fromRGB(150, 150, 146), Enum.Material.SmoothPlastic, 0, "Cap" },
	{ "Syringe__Body", Vector3.new(0, 0.005, 0), Color3.fromRGB(206, 198, 172), Enum.Material.SmoothPlastic },
	{ "Syringe__Mark", Vector3.new(0, 0.005, 0), Color3.fromRGB(150, 44, 36), Enum.Material.SmoothPlastic },
	{ "Syringe__Needle", Vector3.new(0, -0.1675, 0), Color3.fromRGB(176, 176, 176), Enum.Material.SmoothPlastic },
	{ "Syringe__Rod", Vector3.new(0, 0.146, 0), Color3.fromRGB(180, 172, 146), Enum.Material.SmoothPlastic },
	{ "Medkit__Box", Vector3.new(0, 0, 0), Color3.fromRGB(196, 96, 36), Enum.Material.SmoothPlastic },
	{ "Medkit__Seam", Vector3.new(0, 0.06, 0), Color3.fromRGB(30, 30, 30), Enum.Material.SmoothPlastic },
	{ "Medkit__Pad", Vector3.new(0, -0.055, 0.101), Color3.fromRGB(214, 210, 196), Enum.Material.SmoothPlastic },
	{ "Medkit__CrossH", Vector3.new(0, -0.055, 0.105), Color3.fromRGB(40, 110, 60), Enum.Material.SmoothPlastic },
	{ "Medkit__CrossV", Vector3.new(0, -0.055, 0.105), Color3.fromRGB(40, 110, 60), Enum.Material.SmoothPlastic },
}
if NEW then
	local loaded = game:GetService("InsertService"):LoadAsset(NEW)
	for _, look in LOOKS do
		local part = loaded:FindFirstChild(look[1], true):Clone()
		part.Color = look[3]
		part.Material = look[4]
		part.Transparency = look[5] or 0
		local name = look[1]:match("^%a+")
		add(folder:FindFirstChild(name) or set(name), part, CFrame.new(look[2]) * CFrame.Angles(0, math.pi, 0), 1, look[6])
	end
	loaded:Destroy()
end
folder.Parent = weapons
return "ok " .. #folder:GetChildren()
