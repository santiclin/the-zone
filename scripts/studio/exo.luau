-- Боец в экзоскелете (Edit, можно повторно): NPCModels.Military_Exo это солдат и каркас из scripts/blender/exo.py.
-- Каждая деталь каркаса приварена к своей части тела и двигается вместе с ней. Ставит двух таких бойцов у ЧАЭС.
-- Замеры тела для Blender (scripts/blender/trooper_scan.txt) снимаются EditableMesh:RaycastLocal, 16 уровней по 32 луча на часть.
local ASSET = 135282537656210
local AT: { [string]: Vector3 } = { -- art/out/exo_centers.txt: центр в осях HumanoidRootPart
	RightUpperLeg = Vector3.new(0.3894, -1.6533, 0.0119),
	RightLowerLeg = Vector3.new(0.3817, -2.7636, 0.0616),
	RightFoot = Vector3.new(0.3461, -3.5400, -0.1000),
	RightUpperArm = Vector3.new(1.0695, 0.3977, 0.1475),
	RightLowerArm = Vector3.new(1.6374, -0.0925, -0.0735),
	LeftUpperLeg = Vector3.new(-0.3894, -1.6533, 0.0119),
	LeftLowerLeg = Vector3.new(-0.3817, -2.7636, 0.0616),
	LeftFoot = Vector3.new(-0.3461, -3.5400, -0.1000),
	LeftUpperArm = Vector3.new(-1.0695, 0.3977, 0.1475),
	LeftLowerArm = Vector3.new(-1.6374, -0.0925, -0.0735),
	LowerTorso = Vector3.new(0.0000, -1.0736, 0.0029),
	UpperTorso = Vector3.new(0.0000, 0.0512, 0.2090),
}
local assets = (game:GetService("ServerStorage") :: any).ZoneWorldAssets
local source = game:GetService("InsertService"):LoadAsset(ASSET)
local old = assets.NPCModels:FindFirstChild("Military_Exo")
if old then
	old:Destroy()
end
local model = assets.NPCModels.Military_Trooper:Clone()
model.Name = "Military_Exo"
local root = model.HumanoidRootPart
local frame = Instance.new("Folder")
frame.Name = "Exo"
for limb, at in AT do
	local group = source:FindFirstChild("exo_" .. limb, true)
	local mesh = if group:IsA("MeshPart") then group else group:FindFirstChildWhichIsA("MeshPart", true)
	local part = mesh:Clone()
	part.Name = "Exo_" .. limb
	for _, child in part:GetChildren() do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	part.CollisionFidelity = Enum.CollisionFidelity.Box
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, false, true
	part.CFrame = root.CFrame * CFrame.new(at) * CFrame.Angles(0, math.pi, 0) -- сетки из GLB приходят развёрнутыми
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = model[limb], part
	weld.Parent = part
	part.Parent = frame
end
frame.Parent = model
model.Parent = assets.NPCModels
source:Destroy()

-- метки: по одному бойцу на площади у станции и в зале реактора
local CollectionService = game:GetService("CollectionService")
local function marker(from: string, name: string, id: string, at: Vector3)
	local pattern: any = nil
	for _, m in CollectionService:GetTagged("Zone_NpcSpawn") do
		if m.Name == from then
			pattern = m
		elseif m.Name == name then
			m:Destroy()
		end
	end
	local new = pattern:Clone()
	new.Name = name
	new:SetAttribute("SpawnId", id)
	new:SetAttribute("NpcArchetype", "choir_exo")
	new:SetAttribute("Count", 1)
	new:SetAttribute("PatrolRadius", 25)
	new:SetAttribute("RespawnSeconds", 900)
	new.Position = at
	new.Parent = pattern.Parent
end
marker("NpcSpawn_CentralChoir", "NpcSpawn_CentralExo", "cen_exo_01", Vector3.new(24, 30, -1362))
marker("NpcSpawn_ReactorChoir", "NpcSpawn_ReactorExo", "reactor_exo_01", Vector3.new(-8, -92.5, -1430))
return "каркас: " .. #frame:GetChildren() .. " деталей"
