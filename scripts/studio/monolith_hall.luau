-- Исполнитель желаний: кристалл прорастает из шахты реактора. Кольцо шахты, крышки каналов, друза, трещины со светом,
-- каменные паломники, свечи и приношения «Хора», кабели с кровли, осколки в воздухе (их водит MonolithController).
-- Запуск в Edit после world_kit и lab_kit; можно повторять: всё своё лежит в Monolith.Growth и MonolithAltar.
-- Светящееся держим внутри Monolith: сцены желаний (WishScene) красят и гасят его целиком по материалам Neon и Glass.
local art = WORLD.Regions.SilentReactorInterior.Architecture
local mono = art.Monolith
local Y = -94.2
local HEART = V3(0, Y, -1462)
local rng = Random.new(1986)
local MONO = {}
local function rad(d: number): number return math.rad(d) end
local function n(a: number, b: number): number return rng:NextNumber(a, b) end
local function fresh2(parent: Instance, name: string): Model
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local growth, altar = fresh2(mono, "Growth"), fresh2(art, "MonolithAltar")
-- угол от прохода (+Z), вправо положительный
local function spot(deg: number, r: number, h: number?): Vector3
	return HEART + V3(math.sin(rad(deg)) * r, h or 0, math.cos(rad(deg)) * r)
end
local function front(deg: number): number return math.abs((deg + 180) % 360 - 180) end

-- ================================================= главный кристалл: ядро у́же, вокруг толща стекла
local core, shell = mono.Neon_m, mono.Glass_m
local COREBOX, GLASSBOX = V3(7.367, 32.4, 6.461), V3(16.559, 34.601, 16.113)
core.Size = V3(COREBOX.X * 0.74, COREBOX.Y * 0.97, COREBOX.Z * 0.74)
core.Color = C(74, 124, 156)
shell.Size = GLASSBOX
shell.Color, shell.Transparency, shell.Reflectance = C(128, 178, 206), 0.42, 0.08
function MONO.crystal(base: CFrame, w: number, h: number, kind: string)
	local function stem(kx: number, ky: number): MeshPart
		local c = core:Clone()
		c:ClearAllChildren()
		c.Size = V3(w * kx, h * ky, w * kx * 0.9)
		c.CFrame = base * CF(0, h * ky / 2 - h * 0.08, 0)
		c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = false, false, false, false
		c.Parent = growth
		return c
	end
	if kind == "dark" then
		local c = stem(1, 1)
		c.Name, c.Material, c.Color, c.Reflectance, c.CastShadow = "Dark", M.Slate, C(26, 28, 34), 0.06, h > 6
		return
	end
	local glass = stem(1, 1)
	glass.Name, glass.Material, glass.Color, glass.Transparency, glass.Reflectance = "Glass_m", M.Glass, C(124, 176, 206), 0.38, 0.08
	if kind == "lit" then
		local c = stem(0.5, 0.88)
		c.Name, c.Material, c.Color, c.Transparency = "Core", M.Neon, C(70, 120, 152):Lerp(C(96, 150, 178), n(0, 1)), 0
	end
end
-- жилы внутри главного: светлые полосы вдоль граней
for i = 1, 7 do
	local a = i / 7 * 360 + n(-14, 14)
	local h = n(9, 24)
	local c = core:Clone()
	c:ClearAllChildren()
	c.Name = "Vein"
	c.Size = V3(0.34, h, 0.3)
	c.CFrame = CF(spot(a, 2.75, 1.5 + h / 2 + n(0, 5))) * CFrame.Angles(rad(n(-3, 3)), rad(a), rad(n(-3, 3)))
	c.Color = C(150, 206, 226)
	c.CanCollide, c.CanQuery, c.CastShadow = false, false, false
	c.Parent = growth
end

-- ================================================= друза: выше у камня, ниже и круче к краю
for i = 1, 30 do
	local a = i / 30 * 360 + n(-7, 7)
	local ring = i % 3
	local r = ({ n(4.6, 6), n(7, 9.4), n(9.8, 12.6) })[ring + 1]
	local h = ({ n(8, 16), n(4.5, 9), n(2, 4.6) })[ring + 1]
	if front(a) < 26 then h *= 0.5 end -- проход к камню открыт
	local lean = ({ n(8, 20), n(20, 38), n(34, 58) })[ring + 1]
	local base = CF(spot(a, r, 0.3)) * CFrame.Angles(0, rad(a), 0) * CFrame.Angles(rad(lean), 0, 0) * CFrame.Angles(0, n(0, 6), rad(n(-8, 8)))
	local pick = rng:NextNumber()
	MONO.crystal(base, h * n(0.17, 0.26), h, if pick < 0.28 then "dark" elseif pick < 0.7 then "lit" else "clear")
end
-- мелкая щётка, проросла сквозь кольцо и плиты
for i = 1, 40 do
	local a = n(26, 334)
	local h = n(0.7, 2.1)
	MONO.crystal(CF(spot(a, n(10, 18.5), 0.15)) * CFrame.Angles(rad(n(-34, 34)), n(0, 6), rad(n(-34, 34))), h * 0.3, h, if i % 3 == 0 then "dark" elseif i % 5 == 0 then "lit" else "clear")
end

-- ================================================= кольцо шахты и крышки каналов
for i = 0, 29 do
	local a = i * 12
	if front(a) < 24 or rng:NextNumber() < 0.14 then continue end
	local torn = rng:NextNumber() < 0.3
	local cf = CF(spot(a, 14.8, 1.25)) * yaw(a) * CFrame.Angles(if torn then rad(n(-16, 16)) else 0, if torn then rad(n(-14, 14)) else 0, if torn then rad(n(-12, 12)) else 0)
	part(altar, cf, V3(3.1, 2.6, 1.5), M.Concrete, C(98, 96, 90):Lerp(C(74, 74, 72), n(0, 1)), true)
	part(altar, cf * CF(0, 0.3, -0.8), V3(3, 1.7, 0.16), M.CorrodedMetal, C(104, 78, 60), false).CastShadow = false
	if i % 2 == 0 then part(altar, cf * CF(0, 1.36, 0), V3(0.34, 0.3, 0.34), M.Metal, C(70, 68, 64), false).CastShadow = false end
end
local CAP = { C(118, 116, 108), C(104, 104, 98), C(126, 122, 112), C(96, 94, 90), C(136, 74, 58), C(146, 122, 62), C(82, 104, 84) }
for ix = -9, 9 do
	for iz = -9, 9 do
		local x, z = ix * 1.44, iz * 1.44
		local r = math.sqrt(x * x + z * z)
		if r < 6.6 or r > 13.2 or rng:NextNumber() < 0.42 then continue end
		local shoved = rng:NextNumber() < 0.34
		local up = if shoved then n(0.2, 0.9) else n(0, 0.12)
		local cf = CF(HEART + V3(x, up + 0.55 + (13.2 - r) * 0.12, z)) * CFrame.Angles(if shoved then rad(n(-28, 28)) else 0, if shoved then n(0, 1.5) else 0, if shoved then rad(n(-28, 28)) else 0)
		local p = part(altar, cf, V3(1.26, 0.62, 1.26), M.Metal, CAP[if rng:NextNumber() < 0.7 then rng:NextInteger(1, 4) else rng:NextInteger(5, 7)], false)
		p.CastShadow = shoved
	end
end

-- ================================================= трещины в полу: свет уходит от камня и гаснет
for i = 1, 12 do
	local a = i / 12 * 360 + n(-9, 9)
	local at = spot(a, 9)
	local way, steps = a, rng:NextInteger(5, 8)
	for k = 1, steps do
		way += n(-30, 30) + (a - way) * 0.4
		local len = n(1.8, 3.6)
		local to = at + V3(math.sin(rad(way)) * len, 0, math.cos(rad(way)) * len)
		if math.abs(to.X) > 40 or to.Z < -1484 then break end
		local fade = (k - 1) / steps
		local w = 0.26 * (1 - fade) + 0.05
		local mid = (at + to) / 2 + V3(0, 0.05, 0)
		local p = part(growth, CFrame.lookAt(mid, to + V3(0, 0.05, 0)), V3(w, 0.05, len + 0.12), M.Neon, C(80, 134, 166):Lerp(C(24, 42, 54), fade), false)
		p.Name, p.CastShadow = "Crack", false
		local edge = part(altar, CFrame.lookAt(mid - V3(0, 0.012, 0), to + V3(0, 0.038, 0)), V3(w * 3.2 + 0.1, 0.05, len + 0.3), M.Slate, C(30, 31, 33), false)
		edge.CastShadow = false
		if k < steps and rng:NextNumber() < 0.45 then -- отросток
			local side = way + (if rng:NextNumber() < 0.5 then -1 else 1) * n(40, 75)
			local tip = to + V3(math.sin(rad(side)), 0, math.cos(rad(side))) * n(0.9, 2)
			local q = part(growth, CFrame.lookAt((to + tip) / 2 + V3(0, 0.05, 0), tip + V3(0, 0.05, 0)), V3(w * 0.5, 0.05, (tip - to).Magnitude), M.Neon, C(56, 96, 120):Lerp(C(20, 36, 46), fade), false)
			q.Name, q.CastShadow = "Crack", false
		end
		at = to
	end
end

-- ================================================= паломники, ставшие камнем
function MONO.pilgrim(name: string, at: CFrame, pose: { [string]: CFrame }, drop: number)
	local src = ASSETS.NPCModels[name]
	local place: { [Instance]: CFrame } = {}
	local links = {}
	for _, d in src:GetDescendants() do
		if d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
			table.insert(links, { a = d.Attachment0, b = d.Attachment1, turn = pose[d.Attachment1.Parent.Name] })
		end
	end
	place[src.HumanoidRootPart] = at * CF(0, drop, 0)
	for _ = 1, 16 do
		for _, stiff in { "Chest", "LeftClavicle", "RightClavicle" } do -- держатся за торс без своих суставов
			local q, trunk = src:FindFirstChild(stiff), src.UpperTorso
			if q and not place[q] and place[trunk] then place[q] = place[trunk] * trunk.CFrame:ToObjectSpace(q.CFrame) end
		end
		for _, l in links do
			local from, to = l.a.Parent, l.b.Parent
			if place[from] and not place[to] then place[to] = place[from] * l.a.CFrame * (l.turn or CF()) * l.b.CFrame:Inverse() end
		end
	end
	local m = Instance.new("Model")
	m.Name = "Pilgrim"
	local tone = C(74, 76, 78):Lerp(C(52, 54, 58), n(0, 1))
	for _, q in src:GetDescendants() do
		if q:IsA("MeshPart") and q.Transparency < 1 then
			local holder, cf = q, place[q]
			if not cf then -- капюшон, маска, рюкзак держатся за тело
				local near, best = nil, math.huge
				for body in place do
					local d = ((body :: BasePart).Position - q.Position).Magnitude
					if body.Name ~= "HumanoidRootPart" and d < best then near, best = body, d end
				end
				if near then cf = place[near] * (near :: BasePart).CFrame:ToObjectSpace(holder.CFrame) end
			end
			if cf then
				local c = q:Clone()
				c:ClearAllChildren()
				c.TextureID = ""
				c.Material, c.Color, c.CFrame = M.Slate, tone, cf
				c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = true, false, false, false
				c.Parent = m
			end
		end
	end
	m.Parent = altar
	return m
end
local X = function(d: number, side: number?, twist: number?): CFrame return CFrame.Angles(rad(d), rad(twist or 0), rad(side or 0)) end
-- стоит на коленях; руки сложены, воздеты или уронены
function MONO.kneel(arms: string, bow: number): { [string]: CFrame }
	local pose = {
		LeftUpperLeg = X(6, -5), RightUpperLeg = X(2, 6), LeftLowerLeg = X(-92), RightLowerLeg = X(-88), LeftFoot = X(-52), RightFoot = X(-48),
		UpperTorso = X(-bow * 0.6), Head = X(-bow * 0.7, n(-6, 6), n(-10, 10)),
	}
	-- в исходной позе руки разведены на 45°: сначала опускаем, потом сгибаем
	local function limb(s: number, lift: number, splay: number, bend: number, inward: number)
		local side = if s > 0 then "Left" else "Right"
		pose[side .. "UpperArm"] = X(lift) * CFrame.Angles(0, 0, rad(s * (45 - splay)))
		pose[side .. "LowerArm"] = CFrame.Angles(0, 0, rad(-s * 45)) * X(bend) * CFrame.Angles(0, rad(-s * inward), 0) * CFrame.Angles(0, 0, rad(s * 45))
	end
	if arms == "pray" then
		limb(1, 40, 6, 98, 34) limb(-1, 40, 6, 98, 34)
	elseif arms == "reach" then
		limb(1, 118, 14, 22, 0) limb(-1, 138, 8, 14, 0)
	else
		limb(1, 16, 4, 26, 6) limb(-1, 10, 8, 34, 6)
	end
	return pose
end
for _, q in { { 43, 17.4, "Drifter_Raincoat", "pray", 26 }, { -41, 17.8, "Drifter_Veteran", "reach", -10 }, { 62, 18.6, "Drifter_Rookie", "low", 44 }, { -60, 19.2, "Drifter_Raincoat", "pray", 34 }, { -78, 18.2, "Drifter_Skipper", "low", 30 }, { 158, 18.4, "Drifter_Grey", "reach", -4 } } do
	local at = spot(q[1], q[2])
	local face = CFrame.lookAt(at, HEART) * yaw(n(-9, 9))
	MONO.pilgrim(q[3], face, MONO.kneel(q[4], q[5]), 1.72)
	for _ = 1, 4 do -- кристаллы проросли сквозь спину и плечи
		local h = n(0.6, 1.5)
		MONO.crystal(face * CF(n(-0.6, 0.6), n(1.9, 3.2), n(0.25, 0.6)) * X(n(20, 70), n(-40, 40)), h * 0.28, h, if rng:NextNumber() < 0.4 then "lit" else "clear")
	end
	for _ = 1, 3 do
		local h = n(0.5, 1.2)
		MONO.crystal(face * CF(n(-1.4, 1.4), 0.05, n(-1, 1.6)) * X(n(-26, 26), n(-26, 26)), h * 0.3, h, "clear")
	end
end

-- ================================================= свечи, приношения, плиты с надписями
function MONO.candles(deg: number, r: number, count: number, lamp: boolean)
	local mid = spot(deg, r)
	for i = 1, count do
		local h = n(0.25, 0.95)
		local p = mid + V3(n(-1, 1), 0, n(-0.8, 0.8))
		local wax = part(altar, CF(p + V3(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), V3(h, 0.24, 0.24), M.SmoothPlastic, C(184, 170, 138), false)
		wax.Shape, wax.CastShadow = Enum.PartType.Cylinder, false
		local pool = part(altar, CF(p + V3(0, 0.03, 0)) * CFrame.Angles(0, 0, math.pi / 2), V3(0.05, 0.56, 0.56), M.SmoothPlastic, C(166, 152, 122), false)
		pool.Shape, pool.CastShadow = Enum.PartType.Cylinder, false
		if i % 4 ~= 0 then
			local flame = part(altar, CF(p + V3(0, h + 0.13, 0)), V3(0.1, 0.26, 0.1), M.Neon, C(255, 176, 84), false)
			flame.CastShadow = false
			local drop = Instance.new("SpecialMesh")
			drop.MeshType, drop.Scale = Enum.MeshType.Sphere, V3(1, 1.15, 1)
			drop.Parent = flame
			if i == 1 and lamp then light(flame, C(255, 158, 78), 3.2, 16, 0.1) end
		end
	end
end
for _, q in { { 34, 16.6, 7, true }, { -33, 16.9, 7, true }, { 52, 20.4, 5, true }, { -51, 20.8, 6, true }, { 70, 16.4, 4, false }, { -69, 16.6, 5, false } } do MONO.candles(q[1], q[2], q[3], q[4]) end
for i, q in { { 38, 19.4, "GasMask" }, { -37, 19.8, "Backpack" }, { 48, 17, "Medkit" }, { -47, 17, "Detector" }, { 56, 17.4, "Backpack" }, { -55, 17.2, "GasMask" }, { 66, 20, "GasMask" }, { -66, 21, "Medkit" } } do
	if ASSETS.PropMeshes:FindFirstChild(q[3]) then
		local ok, made = pcall(prop, altar, q[3], CF(spot(q[1], q[2], 0.02)) * yaw(i * 71))
		if ok and made then for _, d in made:GetDescendants() do if d:IsA("BasePart") then d.CanCollide = false end end if made:IsA("BasePart") then made.CanCollide = false end end
	end
end
for _, q in { { 31, 21.6, "ОТДАЙ — И ПОЛУЧИШЬ", 5 }, { -30.5, 21.8, "ОН СЛЫШИТ НЕСКАЗАННОЕ", -6 } } do
	local cf = CFrame.lookAt(spot(q[1], q[2]), spot(q[1], q[2] + 5)) * yaw(180) * X(-5, q[4])
	part(altar, cf * CF(0, 2.5, 0), V3(3.8, 6, 0.8), M.Concrete, C(86, 85, 80), true)
	part(altar, cf * CF(0.4, 0.3, 0.5), V3(4.8, 0.8, 1.9), M.Concrete, C(74, 73, 70), false)
	local p = plate(altar, q[3], cf * CF(0, 3.5, 0.41), 3.2, 1.5, C(80, 79, 75), C(176, 206, 214))
	p.Material = M.Concrete
	p.SurfaceGui.LightInfluence = 0.35
	for _ = 1, 3 do MONO.crystal(cf * CF(n(-1.9, 1.9), n(0, 1), n(-0.2, 0.7)) * X(n(-20, 30), n(-30, 30)), 0.34, n(0.8, 1.6), "clear") end
end

-- ================================================= кабели и цепи с кровли
for i = 1, 9 do
	local a = i / 9 * 360 + 18
	local top = spot(a, n(7, 13), n(46, 49))
	local foot = spot(a + n(-14, 14), n(12, 15.5), n(0.6, 1.4))
	if front(a) < 30 then foot = spot(a, 9, n(26, 32)) end -- над проходом оборван
	local last = top
	local sag = n(3, 7)
	for k = 1, 7 do
		local u = k / 7
		local p = top:Lerp(foot, u) + V3(math.sin(rad(a)), -0.5, math.cos(rad(a))) * sag * math.sin(u * math.pi)
		rod(altar, last, p, if i % 3 == 0 then 0.46 else 0.26, if i % 3 == 0 then M.CorrodedMetal else M.Rubber, if i % 3 == 0 then C(96, 74, 58) else C(30, 30, 32)).CastShadow = false
		last = p
	end
end

-- ================================================= осколки в воздухе и дыхание камня
for i = 1, 16 do
	local h = n(0.7, 2.3)
	local c = core:Clone()
	c:ClearAllChildren()
	c.Name = "Shard"
	c.Size = V3(h * 0.34, h, h * 0.3)
	local a, r, up = i / 16 * 360 + n(-9, 9), n(6.2, 10.5), n(9, 34)
	c.CFrame = CF(spot(a, r, up)) * CFrame.Angles(n(0, 6), n(0, 6), n(0, 6))
	if i % 4 == 0 then c.Material, c.Color, c.Reflectance = M.Slate, C(28, 30, 36), 0.05
	else c.Material, c.Color, c.Transparency, c.Reflectance = M.Glass, C(132, 186, 214), 0.2, 0.1 end
	c.CanCollide, c.CanQuery, c.CastShadow = false, false, false
	c:SetAttribute("Orbit", V3(a, r, up))
	c:SetAttribute("Pace", n(2.5, 6) * (if i % 5 == 0 then -1 else 1))
	c:AddTag("Zone_MonolithShard")
	c.Parent = growth
end
local function breath(name: string, size: Vector3, up: number, set: (e: ParticleEmitter) -> ())
	local p = part(altar, CF(HEART + V3(0, up, 0)), size, M.SmoothPlastic, C(120, 180, 210), false)
	p.Name, p.Transparency, p.CastShadow = name, 1, false
	local e = Instance.new("ParticleEmitter")
	set(e)
	e.Parent = p
end
breath("Motes", V3(20, 1, 20), 1.2, function(e)
	e.Texture = "rbxassetid://95185583421280"
	e.Color = ColorSequence.new(C(150, 206, 228))
	e.LightEmission, e.LightInfluence = 0.8, 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.4, 0.16), NumberSequenceKeypoint.new(1, 0.03) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(0.8, 0.5), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Rate, e.Speed = NumberRange.new(7, 13), 12, NumberRange.new(1, 2.6)
	e.SpreadAngle = Vector2.new(14, 14)
	e.EmissionDirection = Enum.NormalId.Top
end)
breath("Mist", V3(26, 0.6, 26), 0.6, function(e)
	e.Texture = "rbxassetid://92007036909249"
	e.Color = ColorSequence.new(C(128, 160, 174))
	e.LightInfluence = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 8) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.9), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Rate, e.Speed = NumberRange.new(6, 10), 5, NumberRange.new(0.3, 0.9)
	e.SpreadAngle, e.Rotation, e.RotSpeed = Vector2.new(80, 80), NumberRange.new(0, 360), NumberRange.new(-8, 8)
end)
-- ================================================= грани внутри камня: яркая ось, вокруг пучок тёмных кристаллов
-- Стекло не показывает за собой другое стекло, поэтому внутренние грани непрозрачные: тусклый Neon и чёрный камень.
local own = Random.new(26)
core.Size = V3(COREBOX.X * 0.3, COREBOX.Y * 0.93, COREBOX.Z * 0.3)
core.Color = C(104, 156, 184)
for i = 1, 15 do
	local a = i / 15 * 360 + own:NextNumber(-10, 10)
	local outer = i % 2 == 0
	local r = if outer then own:NextNumber(2.2, 2.9) else own:NextNumber(1.1, 1.7)
	local h = if outer then own:NextNumber(11, 23) else own:NextNumber(20, 29)
	local w = own:NextNumber(1.5, 2.5)
	local c = core:Clone()
	c:ClearAllChildren()
	c.Size = V3(w, h, w * own:NextNumber(0.55, 0.9))
	c.CFrame = CF(spot(a, r, 1 + h / 2)) * CFrame.Angles(0, rad(a), 0) * CFrame.Angles(rad(own:NextNumber(-4, 1.5)), rad(own:NextNumber(0, 60)), rad(own:NextNumber(-3, 3)))
	c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = false, false, false, false
	if i % 5 == 0 then
		c.Name, c.Material, c.Color, c.Reflectance = "Inclusion", M.Slate, C(12, 15, 20), 0.12
	else
		c.Name, c.Color = "Facet", C(10, 26, 40):Lerp(C(46, 92, 120), own:NextNumber() ^ 1.4)
	end
	c.Parent = growth
end
shell.Color, shell.Transparency, shell.Reflectance = C(112, 164, 196), 0.5, 0.14
return ("кристаллов %d, вокруг %d"):format(#growth:GetDescendants(), #altar:GetDescendants())
