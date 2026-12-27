-- Дорога смерти: заготовки для меню и вступления (Edit, можно повторно). Кладёт в ReplicatedStorage.Zone.WorldAssets.Road:
-- Truck (грузовик с водителем и телами, начало координат у земли под передней осью, перед в -Z), Segment (160 stud дороги), Trees.
-- Сцену из них собирает клиент (Client/RoadScene.luau) и сразу убирает. Модели: scripts/blender/truck.py, road.py.
local TRUCK, ROAD = 100581309123083, 89853741462842
local V3, CF, A, C = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local S = 3.4 -- студов в метре у модели грузовика
local assets = (game:GetService("ServerStorage") :: any).ZoneWorldAssets
local shared = (game:GetService("ReplicatedStorage") :: any).Zone.WorldAssets
local Insert = game:GetService("InsertService")

local AT: { [string]: Vector3 } = { -- art/out/truck_centers.txt
	Cab = V3(0, 5.4910, 3.5471),
	Glass = V3(0, 6.6810, 3.7101),
	Gauge = V3(-1.4450, 5.6610, 3.1008),
	Nose = V3(0, 3.8464, 0.6953),
	Lens = V3(0, 3.4, -3.5207),
	Chassis = V3(0, 2.2780, 7.65),
	Bed = V3(0, 6.5622, 12.92),
	Tail = V3(0, 3.4680, 19.3120),
	Wheel = V3(0.0688, 0, 0),
	Wiper = V3(0, 0.7425, -0.0462),
}
local LAND: { [string]: { any } } = { -- art/out/road_centers.txt
	Road__Asphalt = { V3(-0.0420, 0.3056, 0), M.Asphalt, C(74, 76, 80), 0.04 },
	Road__Mud = { V3(0, -1.4171, 0), M.Mud, C(78, 68, 56), 0 },
	Road__LeafyGrass = { V3(0, 3.8158, 0), M.LeafyGrass, C(92, 92, 70), 0 },
	Road__Water = { V3(0.3218, -0.9240, -4.8538), M.Glass, C(70, 78, 88), 0.5 },
	Road__Plaster = { V3(0, 0.5678, 4), M.Plaster, C(150, 150, 142), 0 },
}

local old = shared:FindFirstChild("Road")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Road"

local function still(p: BasePart)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
end
local function meshes(asset: number): { [string]: MeshPart }
	local out = {}
	for _, d in Insert:LoadAsset(asset):GetDescendants() do
		if d:IsA("MeshPart") then
			local name = if AT[d.Name] or LAND[d.Name] then d.Name else (d.Parent :: Instance).Name
			out[name] = d
		end
	end
	return out
end

-- ================================================================ грузовик
local pieces = meshes(TRUCK)
local truck = Instance.new("Model")
truck.Name = "Truck"
local function piece(name: string, as: string, at: CFrame): MeshPart
	local p = (pieces[name] :: MeshPart):Clone()
	p.Name = as
	p.CFrame = at * CF(AT[name]) * A(0, math.pi, 0) -- сетки из GLB приходят развёрнутыми
	p.RenderFidelity = Enum.RenderFidelity.Precise
	still(p)
	p.Parent = truck
	return p
end
for _, name in { "Cab", "Nose", "Chassis", "Bed", "Glass", "Lens", "Tail", "Gauge" } do
	piece(name, name, CF())
end
for name, look in { Glass = { M.Glass, C(120, 136, 140), 0.72 }, Lens = { M.Neon, C(255, 226, 178), 0 }, Tail = { M.Neon, C(150, 20, 10), 0 }, Gauge = { M.Neon, C(120, 210, 110), 0 } } :: { [string]: { any } } do
	local p = truck:FindFirstChild(name) :: any
	for _, d in p:GetChildren() do
		d:Destroy()
	end
	p.Material, p.Color, p.Transparency, p.CastShadow = look[1], look[2], look[3], false
end
for i, w in { { -0.93, 0 }, { 0.93, 0 }, { -1.02, 3.8 }, { -0.72, 3.8 }, { 1.02, 3.8 }, { 0.72, 3.8 } } do
	local side = if w[1] > 0 then 0 else math.pi
	local hub = CF(w[1] * S, 0.51 * S, w[2] * S)
	local p = piece("Wheel", "Wheel" .. i, hub * A(0, side, 0) * A(i * 1.3, 0, 0))
	p:SetAttribute("Hub", hub)
end
for i, x in { -0.52, 0.30 } do -- дворники: ось у нижней кромки стекла
	local hub = CF(x * S, 1.735 * S, 0.475 * S) * A(math.rad(17), 0, 0)
	local p = piece("Wiper", "Wiper" .. i, hub)
	p:SetAttribute("Hub", hub)
	p.CastShadow = false
end

-- ================================================================ люди: поза считается один раз, дальше это неподвижные части грузовика
type Turn = { [string]: CFrame }
local CHAIN = { "LowerTorso", "UpperTorso", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
-- reach: куда поставить кисти; без него кисти и ступни опускаются на доски кузова (подбор углов спуском по координатам)
local function person(kind: string, as: string, root: CFrame, turn: Turn, reach: { [string]: Vector3 }?): Model
	local m = assets.NPCModels[kind]:Clone()
	local done: { [Instance]: CFrame } = { [m.HumanoidRootPart] = root }
	local loose: { [BasePart]: { from: BasePart, by: CFrame } } = {}
	for _, d in m:GetDescendants() do
		if d:IsA("WeldConstraint") and d.Part0 and d.Part1 then
			local child = d.Parent :: BasePart
			local base = if d.Part0 == child then d.Part1 else d.Part0
			loose[child] = { from = base :: BasePart, by = (base :: BasePart).CFrame:ToObjectSpace(child.CFrame) }
		end
	end
	local link: { [string]: { base: BasePart, part: BasePart, a: CFrame, b: CFrame } } = {}
	local function set(name: string)
		local l = link[name]
		done[l.part] = (done[l.base] :: CFrame) * l.a * (turn[name] or CF()) * l.b
	end
	for _, name in CHAIN do
		local part = m:FindFirstChild(name) :: BasePart
		local joint = part:FindFirstChildOfClass("AnimationConstraint") :: AnimationConstraint
		local a, b = joint.Attachment0 :: any, joint.Attachment1 :: any
		local function owner(x: Instance): BasePart
			return x:FindFirstAncestorWhichIsA("BasePart") :: BasePart
		end
		local base = owner(a)
		link[name] = { base = base, part = part, a = base.CFrame:ToObjectSpace(a.WorldCFrame), b = part.CFrame:ToObjectSpace(b.WorldCFrame):Inverse() }
		set(name)
	end
	for _, limb in { { "LeftUpperArm", "LeftLowerArm", "LeftHand", 1 }, { "RightUpperArm", "RightLowerArm", "RightHand", 1 }, { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", -1 }, { "RightUpperLeg", "RightLowerLeg", "RightFoot", -1 } } :: { { any } } do
		local up, low, tip, bend = limb[1], limb[2], limb[3], limb[4]
		local goal = reach and reach[tip]
		if reach and not goal then
			continue
		end
		local first, second = turn[up] or CF(), turn[low] or CF()
		local v = { 0, 0, 0, 0 }
		local function cost(): number
			turn[up] = first * A(v[1], v[2], v[3])
			turn[low] = second * A(v[4], 0, 0)
			set(up)
			set(low)
			set(tip)
			local at = (done[link[tip].part] :: CFrame).Position
			local mid = (done[link[low].part] :: CFrame).Position
			local bad = 0
			for i = 1, 4 do
				bad += v[i] * v[i] * 0.02
			end
			if not goal then -- одежда рвётся на сгибах: большие углы запрещены
				for joint, most in { [up] = 0.5, [low] = 0.42 } :: { [string]: number } do
					local _, angle = turn[joint]:ToAxisAngle()
					bad += math.max(0, angle - most) * 14
				end
			end
			local flex = select(1, turn[low]:ToEulerAnglesXYZ()) * bend
			bad += math.max(0, -flex) * 20 + math.max(0, flex - 2.3) * 20
			if goal then
				return bad + (at - goal).Magnitude * 3 + math.max(0, mid.Y - 6.6) * 2
			end
			local floor = 4.62
			bad += math.max(0, floor - at.Y) * 9 + math.max(0, floor + 0.05 - mid.Y) * 9 -- доски
			bad += math.max(0, at.Y - floor) + math.max(0, mid.Y - floor) * 0.6 -- вес
			return bad + math.max(0, math.abs(at.X) - 3.7) * 9 + math.max(0, at.Z - 18.6) * 9 -- борта
		end
		local best, step = cost(), 0.5
		while step > 0.01 do
			local moved = false
			for i = 1, 4 do
				for _, d in { step, -step } do
					v[i] += d
					local c = cost()
					if c < best - 1e-5 then
						best, moved = c, true
						break
					end
					v[i] -= d
				end
			end
			if not moved then
				step /= 2
			end
		end
		cost()
	end
	local out = Instance.new("Model")
	out.Name = as
	for part, at in done do
		(part :: BasePart).CFrame = at
	end
	for part, w in loose do
		part.CFrame = w.from.CFrame * w.by
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local p = d:Clone()
			for _, k in p:GetChildren() do
				if not (k:IsA("SurfaceAppearance") or k:IsA("Decal") or k:IsA("Texture") or k:IsA("Bone")) then
					k:Destroy()
				end
			end
			still(p)
			p.Parent = out
		end
	end
	m:Destroy()
	out.Parent = truck
	return out
end
-- лежит: голова в сторону head, лицом вверх или вниз
local function lying(at: Vector3, head: Vector3, roll: number): CFrame
	local up = head.Unit
	local back = V3(0, -1, 0)
	return CFrame.fromMatrix(at, up:Cross(back).Unit, up, back) * A(0, math.rad(roll), 0)
end
local r = math.rad
person("Drifter_Gasmask", "Driver", CF(-0.42 * S, 5.15, 4.75) * A(r(4), 0, 0), {
	UpperTorso = A(r(-6), 0, 0), Head = A(r(-4), r(-3), 0),
	LeftUpperLeg = A(r(84), r(6), 0), LeftLowerLeg = A(r(-70), 0, 0), RightUpperLeg = A(r(80), r(-5), 0), RightLowerLeg = A(r(-58), 0, 0),
	LeftUpperArm = A(r(42), r(8), r(-6)), LeftLowerArm = A(r(46), 0, r(8)), LeftHand = A(r(-20), 0, 0),
	RightUpperArm = A(r(42), r(-8), r(6)), RightLowerArm = A(r(46), 0, r(-8)), RightHand = A(r(-20), 0, 0),
}, { LeftHand = V3(-2.12, 5.98, 3.42), RightHand = V3(-0.74, 5.98, 3.42) })
person("Drifter_Raincoat", "Body1", lying(V3(-2.5, 4.98, 11.0), V3(0.1, 0, -1), 0), {
	Head = A(0, r(34), 0), LeftUpperArm = A(0, 0, r(-22)), RightUpperArm = A(r(8), 0, r(24)), RightLowerArm = A(r(18), 0, 0),
	LeftUpperLeg = A(r(4), 0, r(-7)), RightUpperLeg = A(r(8), 0, r(10)), RightLowerLeg = A(r(-14), 0, 0),
})
person("Drifter_Balaclava", "Body2", lying(V3(1.9, 5.05, 10.2), V3(-0.2, 0, -1), 178), {
	Head = A(r(4), r(-34), 0), LeftUpperArm = A(r(6), 0, r(-26)), LeftLowerArm = A(r(18), 0, 0), RightUpperArm = A(r(6), 0, r(20)),
	LeftUpperLeg = A(r(-3), 0, r(-9)), RightUpperLeg = A(r(5), 0, r(5)), RightLowerLeg = A(r(-12), 0, 0),
})
-- Меченый: голая кисть лежит у заднего борта, она и дрогнет
person("Drifter_Green", "Marked", lying(V3(-0.6, 5.35, 14.6), V3(-1, 0.05, 0.3), 172), {
	Head = A(r(-6), r(24), 0), LeftUpperArm = A(r(10), 0, r(-24)), RightUpperArm = A(r(-6), 0, r(26)), RightLowerArm = A(r(16), 0, 0),
	LeftUpperLeg = A(r(8), 0, r(-5)), LeftLowerLeg = A(r(-16), 0, 0), RightUpperLeg = A(r(4), 0, r(8)),
})
-- поверх него
person("Drifter_Leather", "Body3", lying(V3(1.5, 5.85, 14.9), V3(0.3, 0.05, 1), 10), {
	Head = A(r(-8), r(24), 0), LeftUpperArm = A(r(6), 0, r(-27)), LeftLowerArm = A(r(14), 0, 0), RightUpperArm = A(r(8), 0, r(22)), RightLowerArm = A(r(18), 0, 0),
	LeftUpperLeg = A(r(4), 0, r(-7)), LeftLowerLeg = A(r(-8), 0, 0), RightUpperLeg = A(r(8), 0, r(9)), RightLowerLeg = A(r(-16), 0, 0),
})
truck.WorldPivot = CF()
truck.Parent = folder

-- ================================================================ дорога и лес
local segment = Instance.new("Model")
segment.Name = "Segment"
for name, p in meshes(ROAD) do
	local look = LAND[name]
	if look then
		local q = p:Clone() :: any
		for _, d in q:GetChildren() do
			d:Destroy()
		end
		q.CFrame = CF(look[1]) * A(0, math.pi, 0)
		q.RenderFidelity = Enum.RenderFidelity.Precise
		q.Material, q.Color, q.Reflectance = look[2], look[3], look[4]
		q.CastShadow = false
		q.DoubleSided = true
		still(q)
		q.Parent = segment
	end
end
segment.WorldPivot = CF()
segment.Parent = folder
local trees = Instance.new("Folder")
trees.Name = "Trees"
for _, name in { "Pine1", "Pine2", "Pine3", "Dead1", "Dead2", "Dead3", "Birch1", "Birch2", "Bush1", "Bush2", "Weed1", "Weed2", "Tuft1", "Tuft2" } do
	local t = assets.Vegetation[name]:Clone()
	local pivot = t:GetPivot()
	for _, d in t:GetDescendants() do
		if d:IsA("BasePart") then
			still(d)
			if d.Transparency >= 1 then
				d:Destroy()
			end
		end
	end
	t.PrimaryPart = nil
	t.WorldPivot = pivot
	t.Parent = trees
end
trees.Parent = folder
-- обочина: столб линии и знак радиации с карты
local posts = Instance.new("Folder")
posts.Name = "Posts"
local regions = (workspace :: any).ZoneWorld
for name, from in { Pole = regions.Roadside.Details.UtilityPole, Sign = regions.Regions.DriftersCamp.Props.RadSign_1 } :: { [string]: Model } do
	local m = from:Clone()
	m.Name = name
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			still(d)
		elseif d:IsA("LuaSourceContainer") or d:IsA("ProximityPrompt") then
			d:Destroy()
		end
	end
	for _, d in m:GetDescendants() do
		for _, tag in d:GetTags() do
			d:RemoveTag(tag)
		end
	end
	local box, size = from:GetBoundingBox()
	m.PrimaryPart = nil
	m.WorldPivot = CFrame.new(box.Position - V3(0, size.Y / 2, 0)) * from:GetPivot().Rotation
	m:PivotTo(CF())
	m.Parent = posts
end
posts.Parent = folder
folder.Parent = shared
return #folder:GetDescendants()
