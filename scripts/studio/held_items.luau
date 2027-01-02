-- Вещи в руке, когда игрок лечится, ест или пьёт: ReplicatedStorage.Zone.WorldAssets.ViewWeapons.Held.
-- Армейская аптечка, бинт, таблетки, консервы и нож берутся из готовых моделей. Аптечка, хлеб, бутылки, банка и шприц сделаны
-- в scripts/blender/held.py: после загрузки held.glb вписать номер в NEW. Пока номера нет, те же вещи собраны из простых деталей.
-- Запускать в Edit, можно повторно; потом сохранить место.
local NEW: number? = 138868349108153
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
borrow("Pills", "Equip_AntiRad", 0.56, UP, 3)
borrow("Can", "Equip_CannedFood", 0.64, UP)
for _, part in folder.Can:GetChildren() do
	if part.Material == Enum.Material.Fabric then
		part.Material = Enum.Material.SmoothPlastic -- вблизи видно слишком крупное плетение
	end
end

-- Консервы вскрывают: под крышкой тушёнка, крышка отгибается на дальнем краю (ItemClips.lid), кусок едят с ножа.
local function round(shape: Enum.PartType, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	return part
end
local FLATWISE = CFrame.Angles(0, 0, math.rad(90))
local GRAVY, MEAT, FAT = Color3.fromRGB(84, 50, 30), Color3.fromRGB(128, 78, 52), Color3.fromRGB(176, 142, 100)
local TOP = 0.1344 -- верх банки
add(
	folder.Can,
	round(Enum.PartType.Cylinder, Vector3.new(0.012, 0.286, 0.286), GRAVY),
	CFrame.new(0, TOP - 0.004, 0) * FLATWISE,
	1,
	"Food"
)
for i, lump in
	{
		{ 0.05, 0.03, 0.14 },
		{ -0.055, 0.045, 0.12 },
		{ 0, -0.055, 0.14 },
		{ 0.075, -0.04, 0.1 },
		{ -0.06, -0.03, 0.12 },
		{ -0.005, 0.075, 0.11 },
		{ 0, 0.01, 0.1 },
		{ -0.05, -0.075, 0.08 },
	}
do
	local ball = round(Enum.PartType.Ball, Vector3.one * lump[3], if i % 3 == 0 then FAT else MEAT)
	add(folder.Can, ball, CFrame.new(lump[1], TOP + 0.009 - lump[3] / 2, lump[2]), 1, "Food")
end
local lid = round(Enum.PartType.Cylinder, Vector3.new(0.01, 0.292, 0.292), Color3.fromRGB(150, 148, 138))
lid.Material = Enum.Material.Metal
add(folder.Can, lid, CFrame.new(0, TOP + 0.011, 0) * FLATWISE, 1, "Lid")
lid:SetAttribute("Hinge", CFrame.new(0, TOP + 0.011, -0.146))
local bite = set("Bite")
add(bite, round(Enum.PartType.Ball, Vector3.one * 0.075, MEAT), CFrame.identity, 1)
add(bite, round(Enum.PartType.Ball, Vector3.one * 0.065, FAT), CFrame.new(0.02, 0.025, 0.04), 1)
add(bite, round(Enum.PartType.Ball, Vector3.one * 0.06, GRAVY), CFrame.new(-0.02, -0.01, 0.02), 1)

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
		add(
			folder:FindFirstChild(name) or set(name),
			part,
			CFrame.new(look[2]) * CFrame.Angles(0, math.pi, 0),
			1,
			look[6]
		)
	end
	loaded:Destroy()
else
	local rgb = Color3.fromRGB
	local function put(
		look: string,
		part: Part,
		at: CFrame,
		color: Color3,
		name: string?,
		clear: number?,
		material: Enum.Material?
	)
		part.Color = color
		part.Material = material or Enum.Material.SmoothPlastic
		part.Transparency = clear or 0
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		add(folder:FindFirstChild(look) or set(look), part, at, 1, name)
	end
	-- тело вращения ступенями; профиль: { радиус, высота }
	local function lathe(look: string, profile: { { number } }, color: Color3, name: string?, clear: number?)
		for i = 1, #profile - 1 do
			local r0, y0, r1, y1 = profile[i][1], profile[i][2], profile[i + 1][1], profile[i + 1][2]
			local n = if math.abs(r0 - r1) < 0.002 then 1 else math.max(1, math.ceil((y1 - y0) / 0.012))
			for k = 1, n do
				local mid = (k - 0.5) / n
				local r = r0 + (r1 - r0) * mid
				local part = round(Enum.PartType.Cylinder, Vector3.new((y1 - y0) / n, 2 * r, 2 * r), color)
				put(look, part, CFrame.new(0, y0 + (y1 - y0) * mid, 0) * FLATWISE, color, name, clear)
			end
		end
	end
	local function box(look: string, at: Vector3, size: Vector3, color: Color3, material: Enum.Material?)
		put(look, round(Enum.PartType.Block, size, color), CFrame.new(at), color, nil, nil, material)
	end
	local GLASS, CAP, GREEN, CORK = rgb(150, 186, 198), rgb(36, 70, 110), rgb(62, 88, 56), rgb(150, 116, 78)
	lathe(
		"Water",
		{ { 0.128, -0.42 }, { 0.128, 0.13 }, { 0.122, 0.2 }, { 0.09, 0.27 }, { 0.05, 0.33 }, { 0.046, 0.385 } },
		GLASS,
		nil,
		0.35
	)
	lathe("Water", { { 0.1345, -0.1 }, { 0.1345, 0.09 } }, rgb(58, 92, 122))
	lathe("Water", { { 0.057, 0.375 }, { 0.055, 0.432 } }, CAP, "Cap")
	lathe(
		"Spirit",
		{ { 0.14, -0.5 }, { 0.14, 0.1 }, { 0.128, 0.18 }, { 0.07, 0.275 }, { 0.05, 0.32 }, { 0.047, 0.47 } },
		GREEN,
		nil,
		0.15
	)
	lathe("Spirit", { { 0.1445, -0.335 }, { 0.1445, -0.025 } }, rgb(190, 178, 146))
	lathe("Spirit", { { 0.043, 0.45 }, { 0.037, 0.54 } }, CORK, "Cap")
	local TIN, GOLD = rgb(172, 172, 168), rgb(204, 158, 48)
	lathe("Energy", { { 0.09, -0.262 }, { 0.1065, -0.23 }, { 0.1065, 0.222 }, { 0.09, 0.258 } }, rgb(34, 44, 66))
	lathe("Energy", { { 0.089, -0.272 }, { 0.089, -0.258 } }, TIN)
	lathe("Energy", { { 0.092, 0.256 }, { 0.092, 0.27 } }, TIN)
	lathe("Energy", { { 0.1078, -0.205 }, { 0.1078, -0.185 } }, GOLD)
	lathe("Energy", { { 0.1078, 0.165 }, { 0.1078, 0.205 } }, GOLD)
	lathe("Energy", { { 0.03, 0.27 }, { 0.03, 0.28 } }, rgb(110, 110, 106), "Cap")
	local BONE, ROD = rgb(206, 198, 172), rgb(180, 172, 146)
	lathe("Syringe", { { 0.032, -0.1 }, { 0.034, 0.09 } }, BONE)
	lathe("Syringe", { { 0.046, 0.095 }, { 0.046, 0.11 } }, BONE)
	lathe("Syringe", { { 0.036, -0.025 }, { 0.036, 0.035 } }, rgb(150, 44, 36))
	lathe("Syringe", { { 0.005, -0.235 }, { 0.005, -0.1 } }, rgb(176, 176, 176))
	lathe("Syringe", { { 0.012, 0.11 }, { 0.012, 0.178 } }, ROD)
	lathe("Syringe", { { 0.034, 0.178 }, { 0.034, 0.192 } }, ROD)
	box("Medkit", Vector3.zero, Vector3.new(0.6, 0.42, 0.2), rgb(196, 96, 36))
	box("Medkit", Vector3.new(0, 0.06, 0), Vector3.new(0.606, 0.016, 0.206), rgb(30, 30, 30))
	box("Medkit", Vector3.new(0, -0.055, 0.101), Vector3.new(0.21, 0.2, 0.006), rgb(214, 210, 196))
	box("Medkit", Vector3.new(0, -0.055, 0.105), Vector3.new(0.16, 0.045, 0.006), rgb(40, 110, 60))
	box("Medkit", Vector3.new(0, -0.055, 0.1055), Vector3.new(0.045, 0.16, 0.006), rgb(40, 110, 60))
	-- хлеб: брус, сверху и по краям скруглён цилиндрами вдоль X; cut: с какой стороны виден мякиш
	local function bread(look: string, x0: number, x1: number, cut: number)
		local function slab(x: number, length: number, k: number, color: Color3)
			box(look, Vector3.new(x, -0.03, 0), Vector3.new(length, 0.2 * k, 0.3 * k), color, Enum.Material.Plastic)
			for _, edge in
				{
					{ 0, 0.05, 0.24 },
					{ -0.07, 0.035, 0.2 },
					{ 0.07, 0.035, 0.2 },
					{ -0.08, -0.1, 0.13 },
					{ 0.08, -0.1, 0.13 },
				}
			do
				local part = round(Enum.PartType.Cylinder, Vector3.new(length, edge[3] * k, edge[3] * k), color)
				put(look, part, CFrame.new(x, edge[2], edge[1]), color, nil, nil, Enum.Material.Plastic)
			end
		end
		slab((x0 + x1) / 2, x1 - x0, 1, rgb(122, 78, 44))
		slab(if cut > 0 then x1 else x0, 0.04, 0.9, rgb(196, 168, 126))
	end
	bread("Loaf", -0.24, 0.16, 1)
	bread("Crust", -0.06, 0.13, -1)
end
folder.Parent = weapons
return "ok " .. #folder:GetChildren()
