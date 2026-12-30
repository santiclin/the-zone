-- NEXT-06: именные стволы. ReplicatedStorage.Zone.WorldAssets.ViewWeapons.<id>: копия обычного ствола и его приметы.
-- Своих сеток нет: перекраска и несколько простых деталей. Имя детали это группа, с которой она движется.
-- Запускать в Edit после arsenal2.luau и view_fittings.luau, можно повторно; потом сохранить место.
local weapons = game:GetService("ReplicatedStorage").Zone.WorldAssets.ViewWeapons
local V, C = Vector3.new, Color3.fromRGB
local M = Enum.Material
local STEEL, DARK = { C(92, 96, 92), M.Metal }, { C(34, 36, 35), M.SmoothPlastic }
local BRASS, BONE = { C(168, 136, 76), M.Metal }, { C(188, 176, 146), M.SmoothPlastic }
local CLOTH, RAG = { C(96, 88, 62), M.Fabric }, { C(128, 116, 88), M.Fabric }
local TAPE, SHELL = { C(118, 36, 30), M.Fabric }, { C(134, 38, 30), M.Plastic }

type Look = { any }
local folder: Folder

local function finish(part: BasePart, group: string)
	part.Name = group
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = folder
end

local function box(group: string, look: Look, size: Vector3, at: CFrame)
	local part = Instance.new("Part")
	part.Size, part.CFrame, part.Color, part.Material = size, at, look[1], look[2]
	finish(part, group)
end

-- turn кладёт ось цилиндра: ALONG вдоль ствола, UP вертикально
local ALONG, UP = CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, 0, math.pi / 2)
local function tube(group: string, look: Look, width: number, length: number, at: Vector3, turn: CFrame)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size, part.CFrame, part.Color, part.Material = V(length, width, width), CFrame.new(at) * turn, look[1], look[2]
	finish(part, group)
end

-- Копия обычного ствола. tints: имя сетки -> оттенок поверх её текстуры.
local function copy(base: string, id: string, tints: { [string]: Color3 })
	local old = weapons:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	folder = weapons[base]:Clone()
	folder.Name = id
	folder.Parent = weapons
	for _, part in folder:GetChildren() do
		local skin = part:FindFirstChildOfClass("SurfaceAppearance")
		if skin and tints[part.Name] then
			skin.Color = tints[part.Name]
		end
	end
end

-- «Шорох»: глушитель, обмотанный тряпкой
copy("pistol_vektor", "pistol_hush", { body = C(178, 190, 170), bolt = C(178, 190, 170) })
do
	local muzzle = V(0, 0.098, -0.47) -- ViewModels.specs.pistol_vektor.muzzle
	local damper = weapons.Fittings.DamperShort:Clone()
	damper.CFrame = CFrame.new(muzzle) * damper.CFrame
	finish(damper, "body")
	for i = 0, 2 do
		tube("body", if i == 1 then RAG else CLOTH, 0.176 + i % 2 * 0.006, 0.09, muzzle + V(0, 0, -0.2 - i * 0.088), ALONG)
	end
end

-- «Полоз»: зелёный кожух и груз под стволом
copy("smg_kestrel", "smg_steady", { body = C(196, 210, 168), mag = C(196, 210, 168) })
tube("body", STEEL, 0.17, 0.42, V(0, -0.17, -1.32), ALONG)
for _, z in { -1.18, -1.46 } do
	box("body", BRASS, V(0.05, 0.24, 0.05), CFrame.new(0, -0.08, z))
end

-- «Жакан»: латунные кольца на стволах
copy("shotgun_hound", "shotgun_slug", {})
for _, z in { -0.44, -0.92, -1.4 } do
	for _, side in { -1, 1 } do
		tube("barrel", BRASS, 0.17, 0.07, V(side * 0.072, 0.045, z), ALONG)
	end
end

-- «Скороход»: планка с патронами слева на ствольной коробке, справа окно выброса
copy("shotgun_chaser", "shotgun_rush", { body = C(255, 226, 190) })
box("body", DARK, V(0.02, 0.1, 0.66), CFrame.new(-0.125, -0.03, -0.1))
for i = 0, 5 do
	local at = V(-0.16, 0, 0.17 - i * 0.108)
	tube("body", SHELL, 0.082, 0.2, at, UP)
	tube("body", BRASS, 0.088, 0.06, at - V(0, 0.12, 0), UP)
end

-- «Старшина»: латунная бирка на коробке и красная изолента на магазине
copy("rifle_kvr", "rifle_elder", { body = C(236, 230, 206) })
box("body", BRASS, V(0.012, 0.09, 0.26), CFrame.new(-0.135, 0, 0.12))
box("mag", TAPE, V(0.162, 0.07, 0.26), CFrame.new(0, -0.44, -0.47) * CFrame.Angles(math.rad(14), 0, 0))
box("mag", TAPE, V(0.162, 0.07, 0.26), CFrame.new(0, -0.6, -0.52) * CFrame.Angles(math.rad(20), 0, 0))

-- «Бумеранг»: латунный затвор и светлые щёчки рукояти с зарубками
copy("pistol_hawk", "pistol_return", {})
do
	local slide = folder:FindFirstChild("bolt")
	slide:ClearAllChildren()
	slide.Color, slide.Material = BRASS[1], BRASS[2]
end
for _, side in { -1, 1 } do
	local grip = CFrame.new(side * 0.072, -0.27, 0.262) * CFrame.Angles(math.rad(-14), 0, 0)
	box("body", BONE, V(0.02, 0.4, 0.17), grip)
	for i = 0, 5 do
		box("body", DARK, V(0.006, 0.012, 0.09), grip * CFrame.new(side * 0.01, 0.12 - i * 0.045, 0))
	end
end

-- «Шило»: ствол в полосках ткани
copy("dmr_lance", "dmr_awl", { body = C(150, 156, 140), scope = C(170, 176, 160) })
for i = 0, 6 do
	tube("body", if i % 2 == 0 then CLOTH else RAG, 0.15 + i % 2 * 0.008, 0.13, V(0, 0.02, -1.5 - i * 0.12), ALONG)
end

return "именные стволы готовы"
