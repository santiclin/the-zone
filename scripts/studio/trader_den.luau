-- ART:trader_den
-- Каморка Пидоровича: окно с прилавком, за ним стол, шкафы, сетчатая перегородка и подсобка. Модели: scripts/blender/den.py.
-- Запуск: Studio, режим Edit, после bunker_hill.luau; можно повторно. После запуска сохранить место.
-- Прежний прилавок, стеллаж и витрина уходят в ServerStorage.ZoneWorldAssets.TraderDenBefore.
local IDS = { -- центры: art/out/den_<набор>_centers.txt
	props = { asset = 89724854405759, parts = {
		Receiver = Vector3.new(-3.7021, 3.5800, -2.3500),
		Laptop = Vector3.new(-1.6526, 3.3854, -3.1613),
		LaptopScreen = Vector3.new(-1.3876, 3.4511, -2.6388),
		Folder = Vector3.new(0.3500, 2.7892, -2.7500),
		ArmyRadio = Vector3.new(2.5635, 4.5954, -3.7595),
		Lamp = Vector3.new(3.8904, 3.9879, -2.0048),
		LampGlow = Vector3.new(3.6261, 4.5819, -2.0075),
		FanBody = Vector3.new(-4.4116, 5.4431, -6.8927),
		FanBlades = Vector3.new(-4.1015, 6.7100, -6.2265),
		Can = Vector3.new(-3.3500, 5.8900, -6.1000),
		Cord = Vector3.new(-5.1973, 4.7673, -1.9225),
		StoreLamp = Vector3.new(2.9347, 3.4744, -13.4859),
		StoreGlow = Vector3.new(2.8367, 3.8491, -13.4447),
		Mug = Vector3.new(-1.9698, 2.9550, -4.5334),
		Ashtray = Vector3.new(1.1800, 2.8198, -4.6000),
	} },
	wood = { asset = 95924182626439, parts = {
		CabinetA = Vector3.new(-5.9500, 3.2650, -2.7500),
		CabinetB = Vector3.new(-3.6325, 2.7400, -6.9000),
		Bookcase = Vector3.new(6.1250, 3.1900, -4.9500),
		BookPile = Vector3.new(5.9812, 7.2167, -4.9691),
		Desk = Vector3.new(0.0000, 1.3850, -3.0550),
		Ledge = Vector3.new(0.0000, 2.7650, 0.0509),
		Crates = Vector3.new(2.2121, 1.1550, -6.6762),
		Bench = Vector3.new(1.2000, 1.4000, -13.3689),
	} },
	metal = { asset = 83175842692217, parts = {
		Window = Vector3.new(0.0000, 4.3750, -0.1275),
		Corrugated = Vector3.new(0.0000, 1.4150, 0.0485),
		BarsFront = Vector3.new(0.0096, 8.0700, -0.2500),
		Partition = Vector3.new(0.0000, 4.3492, -9.1000),
		MeshDoor = Vector3.new(4.0850, 3.1500, -7.9292),
		Shelves = Vector3.new(2.1000, 5.5650, -14.2875),
		Duct = Vector3.new(-5.6000, 7.5500, -3.4000),
	} },
	alpha = { asset = 138416824158197, parts = {
		Wire = Vector3.new(-1.0250, 3.3500, -7.9740),
		Film = Vector3.new(5.4180, 4.0750, -4.9500),
	} },
	shell = { asset = 125456180780847, parts = { Vault = Vector3.new(0.0000, 4.3100, -7.6000) } },
}
local M, C, V = Enum.Material, Color3.fromRGB, Vector3.new
local assets = game.ServerStorage.ZoneWorldAssets
local bunker = workspace.ZoneWorld:FindFirstChild("TraderBunker_Yakov", true)
local LOW = -9.6
local O = CFrame.new(-51.4, LOW, 60.2) -- пол под серединой окна; -Z в глубину каморки
local log = {}

-- ============================================================ 1. сетки в хранилище
local store = assets:FindFirstChild("Den") or Instance.new("Folder")
store.Name = "Den"
store.Parent = assets
for _, set in IDS do
	if store:GetAttribute("Asset_" .. _) == set.asset then
		continue
	end
	local model = game:GetService("InsertService"):LoadAsset(set.asset)
	for name in set.parts do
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
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.CollisionFidelity = Enum.CollisionFidelity.Box
		part.RenderFidelity = Enum.RenderFidelity.Precise
		local old = store:FindFirstChild(name)
		if old then
			old:Destroy()
		end
		part.Parent = store
	end
	model:Destroy()
	store:SetAttribute("Asset_" .. _, set.asset)
	table.insert(log, "загружен набор " .. _)
end

-- ============================================================ 2. прежняя обстановка
local before = assets:FindFirstChild("TraderDenBefore")
if not before then
	before = Instance.new("Folder")
	before.Name = "TraderDenBefore"
	before.Parent = assets
	for _, d in bunker:GetChildren() do
		local n = d.Name
		local gone = n == "CounterTop" or n == "CounterBase" or n == "DeskLamp" or n == "ShelfBack" or n == "TraderFillLight" or n:match("^Display_")
		if n == "ZoneSkin" then
			local p = d:GetPivot().Position
			gone = p.Z < 56 -- фонарь, стеллаж и светильник над прилавком; люстра и дверь остаются
		end
		if gone then
			d.Parent = before
		end
	end
end
local old = bunker:FindFirstChild("Den")
if old then
	old:Destroy()
end
local den = Instance.new("Model")
den.Name = "Den"

-- ============================================================ 3. расстановка
local function mesh(name: string): MeshPart
	local part = store[name]:Clone()
	for _, set in IDS do
		if set.parts[name] then
			part.CFrame = O * CFrame.new(set.parts[name]) * CFrame.Angles(0, math.pi, 0) -- сетки из GLB приходят развёрнутыми
		end
	end
	part.Parent = den
	return part
end
local function part(name: string, at: Vector3, size: Vector3, material: Enum.Material, color: Color3, solid: boolean?): Part
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Material, p.Color = name, true, material, color
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame = size, O * CFrame.new(at)
	p.CanCollide, p.CanTouch, p.CanQuery = solid == true, false, solid == true
	p.Parent = den
	return p
end
for _, name in { "Receiver", "Laptop", "Folder", "Lamp", "FanBody", "Can", "Cord", "StoreLamp", "Mug", "Ashtray", "CabinetA", "CabinetB", "Bookcase", "BookPile", "Desk", "Ledge", "Crates", "Bench", "Window", "Corrugated", "BarsFront", "Partition", "MeshDoor", "Shelves", "Duct" } do
	mesh(name)
end
for _, name in { "Wire", "Film" } do
	local p = mesh(name)
	p.CastShadow = false
	local skin = p:FindFirstChildOfClass("SurfaceAppearance")
	if not skin then -- одна цветная карта приходит без SurfaceAppearance
		skin = Instance.new("SurfaceAppearance")
		skin.ColorMap = p.TextureID
		skin.Parent = p
	end
	skin.AlphaMode = Enum.AlphaMode.Transparency
end
local vault = mesh("Vault")
vault.Material, vault.Color, vault.DoubleSided = M.Concrete, C(112, 114, 106), true

-- светящиеся детали: без запечённой текстуры
local function glow(name: string, color: Color3): MeshPart
	local p = mesh(name)
	local skin = p:FindFirstChildOfClass("SurfaceAppearance")
	if skin then
		skin:Destroy()
	end
	p.TextureID, p.Material, p.Color, p.CastShadow = "", M.Neon, color, false
	return p
end
local bulb = glow("LampGlow", C(255, 226, 178))
local screen = glow("LaptopScreen", C(96, 140, 176))
local small = glow("StoreGlow", C(255, 232, 196))

-- стена с окном
local GREY, PAINT = C(108, 106, 96), C(62, 78, 60)
for _, s in { -1, 1 } do
	part("FrontWall", V(s * 7.55, 4.45, -0.35), V(4.2, 9.1, 0.9), M.Concrete, GREY, true)
	part("FrontPaint", V(s * 7.55, 1.75, 0.115), V(4.2, 3.5, 0.05), M.Plaster, PAINT)
	part("FrontLine", V(s * 7.55, 3.53, 0.12), V(4.2, 0.09, 0.06), M.Plaster, C(38, 46, 38))
end
part("UnderWindow", V(0, 1.3, -0.45), V(10, 2.6, 0.5), M.Concrete, C(60, 58, 54), true)
-- в каморку не залезть, и вещи со стола не сбить
local block = part("WindowBlock", V(0, 4.4, -0.35), V(10, 9, 0.6), M.SmoothPlastic, GREY, true)
block.Transparency, block.CanQuery, block.CastShadow = 1, false, false
block:SetAttribute("OpenSight", true) -- через окошко говорят и торгуют (Shared/Sight)
-- краска по низу стен зала, как на стене у окна
for _, s in { -1, 1 } do
	part("SidePaint", V(s * 9.57, 1.75, 4.2), V(0.06, 3.5, 8.4), M.Plaster, PAINT)
	part("SideLine", V(s * 9.57, 3.53, 4.2), V(0.08, 0.09, 8.4), M.Plaster, C(38, 46, 38))
end
part("PipeLow", V(-9.3, 7.7, 4.2), V(8.4, 0.34, 0.34), M.CorrodedMetal, C(96, 78, 66)).CFrame *= CFrame.Angles(0, math.pi / 2, 0)
part("PipeHigh", V(-9.35, 8.2, 4.2), V(8.4, 0.24, 0.24), M.Metal, C(84, 88, 84)).CFrame *= CFrame.Angles(0, math.pi / 2, 0)
for _, p in { den.PipeLow, den.PipeHigh } do
	p.Shape = Enum.PartType.Cylinder
end

-- пол и плитка каморки
part("DenFloor", V(0, 0.03, -4.9), V(14, 0.06, 8.6), M.Concrete, C(84, 80, 72))
part("StoreFloor", V(0, 0.04, -12.05), V(13, 0.08, 5.6), M.CeramicTiles, C(104, 66, 52))
part("StoreTiles", V(0, 2.35, -14.62), V(12.4, 4.7, 0.1), M.CeramicTiles, C(104, 122, 104))
for _, s in { -1, 1 } do
	part("StoreTileSide", V(s * 6.02, 2.35, -12.05), V(0.1, 4.7, 5.4), M.CeramicTiles, C(104, 122, 104))
end
-- железные шкафы в темноте за сеткой
local kit = assets.PropMeshes.Kit
for i, x in { -5.2, -2.95 } do
	local at = O * CFrame.new(x, 3.1, -13.2) * CFrame.Angles(0, math.pi + (i - 1.5) * 0.06, 0)
	for _, n in { "Locker__Metal", "Locker__CorrodedMetal" } do
		local p = kit[n]:Clone()
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.CFrame = at * CFrame.Angles(0, math.pi, 0) * CFrame.new(if n == "Locker__Metal" then V(0, 0, 0.0144) else V(0, -0.35, 0.045)) * CFrame.Angles(0, math.pi, 0)
		p.Color = if n == "Locker__Metal" then (if i == 1 then C(92, 46, 38) else C(70, 84, 72)) else C(96, 80, 68)
		p.Parent = den
	end
end
-- винтовка с прицелом на верстаке
local gun = game.ReplicatedStorage.Zone.WorldAssets.Weapons.VSS_Vintorez:Clone()
gun.Name = "BenchRifle"
for _, d in gun:GetDescendants() do
	if d:IsA("BasePart") then
		d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, false
	elseif d:IsA("LuaSourceContainer") then
		d:Destroy()
	end
end
gun:RemoveTag("Zone_Weapon")
gun.Parent = den
do
	local at, size = gun:GetBoundingBox()
	local long = if size.X > size.Z then CFrame.Angles(0, 0, 0) else CFrame.Angles(0, math.pi / 2, 0)
	gun:PivotTo(O * CFrame.new(0.95, 2.8 + size.Y / 2 + 0.02, -13.35) * CFrame.Angles(0, 0.12, 0) * long * at:ToObjectSpace(gun:GetPivot()))
end
-- товар на верстаке и ящиках
for name, at in { Display_Equip_GasMask_5 = V(4.0, 2.8, -13.9), Display_Equip_Medkit_1 = V(-1.5, 2.8, -13.7), Display_Equip_Medkit_2 = V(-0.7, 2.8, -14.0), Display_Equip_CannedFood_3 = V(-1.6, 2.8, -12.9), Display_Equip_CannedFood_4 = V(-1.15, 2.8, -12.85) } do
	local source = before:FindFirstChild(name)
	if source then
		local d = source:Clone()
		d.Parent = den
		local box, size = d:GetBoundingBox()
		d:PivotTo(d:GetPivot() + (O * (at + V(0, size.Y / 2, 0)) - box.Position))
	end
end

-- ============================================================ 4. вентилятор: крутит и озвучивает клиент (CONTRACTS §4)
local blades = mesh("FanBlades")
local axle = Instance.new("Attachment")
axle.Name = "Axle"
axle.CFrame = blades.CFrame:ToObjectSpace(CFrame.lookAlong(O * V(-4.0668, 6.71, -6.1875), O:VectorToWorldSpace(V(0.6157, 0, 0.788))))
axle.Parent = blades
blades:AddTag("Zone_Fan")

-- ============================================================ 5. рация задания стоит на столе
local radio = bunker:FindFirstChild("BunkerRadio_Quest")
for _, d in radio:GetChildren() do
	if d.Name ~= "Body" then
		d:Destroy()
	end
end
local set = mesh("ArmyRadio")
radio.Body.Size, radio.Body.Transparency = V(1.5, 0.9, 1.6), 1
radio.Body.CanCollide, radio.Body.CastShadow = false, false
radio.Body.CFrame = O * CFrame.new(2.55, 3.25, -3.75) * CFrame.Angles(0, math.rad(-38), 0)
for _, d in radio.Body:GetChildren() do
	if d:IsA("Light") then
		d:Destroy()
	end
end
set.Parent = radio
radio:SetAttribute("PromptDistance", 7.5) -- только у самого окна: издалека первым виден хозяин

-- ============================================================ 6. свет
-- bounce: отсвет от стен, который добавляет LightController; в тесной каморке он залил бы всё
local function lamp(kind: string, host: BasePart, color: Color3, power: number, range: number, bounce: number?): any
	local l = Instance.new(kind) :: any
	l.Color, l.Brightness, l.Range, l.Shadows = color, power, range, true
	l:SetAttribute("Bounce", bounce or 0)
	l.Parent = host
	return l
end
local function source(name: string, at: Vector3, to: Vector3): Part
	local p = part(name, at, V(0.1, 0.1, 0.1), M.SmoothPlastic, GREY)
	p.CFrame = CFrame.lookAt(O * at, O * to)
	p.Transparency, p.CastShadow = 1, false
	return p
end
-- колпак настольной лампы: пятно на столе
local desk = source("DeskLamp", V(3.42, 4.42, -2.03), V(0.9, 2.7, -2.7))
local spot = lamp("SpotLight", desk, C(255, 222, 176), 5, 11, 0.025)
spot.Face, spot.Angle = Enum.NormalId.Front, 105
-- мягкий свет от стола на уровне глаз: лицо хозяина
local fill = lamp("SpotLight", source("TraderFillLight", V(1.1, 5.1, -1.2), V(0.1, 4, -6.4)), C(214, 210, 198), 0.75, 12)
fill.Face, fill.Angle = Enum.NormalId.Front, 100
-- тусклый голубой фон каморки
lamp("PointLight", source("DenAir", V(1.2, 7.4, -5.6), V(1.2, 0, -5.6)), C(120, 152, 160), 0.36, 16, 0.3)
local face = lamp("SpotLight", source("LaptopLight", V(-1.45, 3.45, -2.75), V(-0.9, 4.2, -6)), C(110, 165, 215), 0.7, 5)
face.Face, face.Angle = Enum.NormalId.Front, 110
local back = lamp("SpotLight", source("StoreLight", V(2.72, 3.75, -13.4), V(1.4, 2.8, -13.3)), C(255, 226, 186), 3, 8)
back.Face, back.Angle = Enum.NormalId.Front, 120
-- лампа зала сдвигается к двери: прежнее место теперь над окном
local ceiling = bunker.CeilingBulb
local shift = V(0, 0, 65 - ceiling.Position.Z)
if math.abs(shift.Z) > 0.1 then
	for _, d in bunker:GetChildren() do
		if d.Name == "ZoneSkin" and (d:GetPivot().Position - ceiling.Position).Magnitude < 3 then
			d:PivotTo(d:GetPivot() + shift)
		end
	end
	ceiling.CFrame += shift
end
ceiling:FindFirstChildOfClass("PointLight").Brightness = 0.36

-- ============================================================ 7. хозяин, кресло, точка появления
local npc = bunker.Trader_Yakov
local body = assets.NPCModels.Trader_Yakov -- ставит install_characters.luau
if npc.Head.MeshId ~= body.Head.MeshId then -- новое тело, прежние метки и атрибуты
	local fresh = body:Clone()
	for name, value in npc:GetAttributes() do
		fresh:SetAttribute(name, value)
	end
	for _, tag in npc:GetTags() do
		fresh:AddTag(tag)
	end
	fresh:PivotTo(npc:GetPivot())
	fresh.HumanoidRootPart.Anchored = true
	npc:Destroy()
	fresh.Parent = bunker
	npc = fresh
	table.insert(log, "новое тело хозяина")
end
npc:SetAttribute("FloorY", LOW)
local SEAT = V(0.1, 0, -6.45)
local chair = bunker.ZoneArmchair
chair.CFrame = O * CFrame.new(SEAT + V(0, chair.Size.Y / 2, 0)) * CFrame.Angles(0, math.pi, 0)
npc:SetAttribute("SeatHeight", 1.42)
npc:SetAttribute("DeskHeight", IDS.wood.parts.Desk.Y + store.Desk.Size.Y / 2)
npc:SetAttribute("DeskEdge", (IDS.wood.parts.Desk.Z - store.Desk.Size.Z / 2) - (SEAT.Z + 0.1)) -- от хозяина до кромки стола
local root = npc.HumanoidRootPart
local at = O * CFrame.new(SEAT + V(0, 2.97, 0.1)) * CFrame.Angles(0, math.pi, 0)
npc:PivotTo(at * root.CFrame:ToObjectSpace(npc:GetPivot()))
local spawnAt = bunker.Parent.Parent.GameplayHooks.PlayerSpawn_BunkerInside
spawnAt.CFrame = CFrame.new(-51.4, LOW + 0.4, 65.6)

den.Parent = bunker
table.insert(log, #den:GetDescendants() .. " деталей каморки")
return table.concat(log, "\n")
