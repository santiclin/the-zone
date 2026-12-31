-- ART:worn_roads
-- Дороги и указатели после тридцати лет без ремонта: полотно расколото на плиты, выбоины с грязью и водой, трещины с травой,
-- наносы земли на краях; щиты ржавые, краска облезла, есть следы пуль. Уличный асфальт (рельеф) тоже с проплешинами.
-- Запуск: Edit, world_kit.luau впереди, ПОСЛЕ roads. Можно повторять: исходные дороги лежат в ZoneWorldAssets.HighwaysBefore.
local rng = Random.new(2611)
local function num(a: number, b: number): number return rng:NextNumber(a, b) end
local function chance(p: number): boolean return rng:NextNumber() < p end
local S = WORLD.RoadsAndSignage
local store = ASSETS :: any
if not store:FindFirstChild("HighwaysBefore") then
	local keep = S.Highways:Clone()
	keep.Name = "HighwaysBefore"
	keep.Parent = store
end
S.Highways:Destroy()
local R = store.HighwaysBefore:Clone()
R.Name = "Highways"
R.Parent = S
local count = { broken = 0, pits = 0, cracks = 0, signs = 0, cells = 0 }

-- ============================================================ 1. Полотно
local CHIP = C(78, 76, 70)
local function asphalt(): Color3
	local k = num(-9, 9)
	return C(104 + k, 101 + k, 93 + k * 0.8)
end
local drifts: { Vector3 } = {} -- где земля наползла на край: x, высота полотна, z
-- трещина: ломаная из тонких тёмных полос
local function crack(parent: Instance, at: CFrame, len: number, reach: number)
	local x, z, a = 0, 0, num(0, 360)
	local left = len
	while left > 0 do
		a += num(-62, 62)
		local l = math.min(left, num(0.5, 1.1))
		local dx, dz = math.sin(math.rad(a)) * l, math.cos(math.rad(a)) * l
		if math.abs(x + dx) > reach then break end
		local p = part(parent, at * CF(x + dx / 2, 0.505, z + dz / 2) * yaw(a), V3(num(0.035, 0.11), 0.02, l + 0.04), M.Ground, C(46, 42, 36), false)
		p.CastShadow, p.Name = false, "Crack"
		x, z, left = x + dx, z + dz, left - l
	end
	count.cracks += 1
end
local function tuft(parent: Instance, at: Vector3, k: number)
	plant(parent, if chance(0.5) then "Tuft1" else "Tuft2", at.X, at.Z, k, rng, nil, at.Y)
end
-- насколько разбит этот участок, 0..1: дорога портится полосами, а не равномерно
local function ruin(p: Vector3): number
	return math.clamp(0.5 + math.noise(p.X / 46, p.Z / 46, 7.3) * 1.25, 0, 1)
end
-- треугольный кусок полотна: две клиновидные детали, верх по трём точкам
local function shard(parent: Instance, a: Vector3, b: Vector3, c: Vector3, color: Color3)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local down = if right.Y > 0 then -right else right
	for i, q in { { (a + b) / 2, right, up, back, math.abs(ab:Dot(back)) }, { (a + c) / 2, -right, up, -back, math.abs(ac:Dot(back)) } } do
		if height > 0.05 and q[5] > 0.05 then
			local e = Instance.new("WedgePart")
			e.Anchored, e.CanTouch, e.CastShadow, e.Name = true, false, false, "Road"
			e.Size = V3(1, height, q[5])
			e.CFrame = CFrame.fromMatrix((q[1] :: Vector3) + down * 0.5, q[2], q[3], q[4])
			e.Material, e.Color = M.Asphalt, color
			e.Parent = parent
		end
	end
end
-- граница между соседними плитами: пять точек поперёк дороги, общих для обеих плит, поэтому швов-«плитки» не видно
type Row = { Vector3 }
local function row(center: Vector3, right: Vector3, ahead: Vector3, w: number, wild: number): Row
	local list = {}
	for i = 0, 4 do
		local x = -w / 2 + w * i / 4
		local rim = i == 0 or i == 4
		x += if rim then (if i == 0 then 1 else -1) * num(-0.3, 1.5) * wild else num(-1.1, 1.1)
		table.insert(list, center + right * x + ahead * num(-1.2, 1.2) * wild + Vector3.yAxis * num(-0.09, 0.03) * wild)
	end
	return list
end
local function shatter(G: Instance, cf: CFrame, front: Row, back: Row, bad: number)
	local color = asphalt()
	local list = {}
	for i = 1, 4 do
		if chance(0.5) then
			table.insert(list, { front[i], front[i + 1], back[i], i })
			table.insert(list, { front[i + 1], back[i + 1], back[i], i })
		else
			table.insert(list, { front[i], front[i + 1], back[i + 1], i })
			table.insert(list, { front[i], back[i + 1], back[i], i })
		end
	end
	for _, t in list do
		local a, b, c = t[1] :: Vector3, t[2] :: Vector3, t[3] :: Vector3
		local mid = (a + b + c) / 3
		local rim = t[4] == 1 or t[4] == 4
		if chance((if rim then 0.36 else 0.15) * bad) then -- куска нет: выбоина до земли
			count.pits += 1
			local floor = mid - Vector3.yAxis * 0.2
			if not rim and chance(0.4) then
				local d = math.min((a - mid).Magnitude, (b - mid).Magnitude, (c - mid).Magnitude) * 1.9
				local p = part(G, CF(mid - Vector3.yAxis * 0.13) * CFrame.Angles(0, 0, math.pi / 2), V3(0.04, d, d), M.SmoothPlastic, C(44, 41, 34), false)
				p.Shape = Enum.PartType.Cylinder
				p.Reflectance, p.CastShadow, p.Name = 0.16, false, "Puddle"
			end
			for _ = 1, 3 do
				local s = num(0.25, 0.7)
				local at = a:Lerp(b, rng:NextNumber()):Lerp(c, rng:NextNumber()) - Vector3.yAxis * 0.15
				part(G, CF(at) * CFrame.Angles(num(-0.5, 0.5), num(0, 6), num(-0.5, 0.5)), V3(s, s * 0.45, s * 0.8), M.Asphalt, CHIP, false).CastShadow = false
			end
			if chance(0.4) then tuft(G, floor - Vector3.yAxis * 0.1, num(0.5, 0.85)) end
		else
			local gap = num(0.02, 0.09)
			local sink = V3(0, -num(0, 0.12) * bad, 0)
			local k = num(-4, 4) / 255
			shard(G, a:Lerp(mid, gap) + sink, b:Lerp(mid, gap) + sink, c:Lerp(mid, gap) + sink, Color3.new(color.R + k, color.G + k, color.B + k))
		end
	end
	count.broken += 1
end

for _, G in R:GetChildren() do
	if not G:IsA("Folder") then continue end
	local plates: { BasePart } = {}
	for _, p in G:GetChildren() do
		if p.Name == "Road" and p:IsA("BasePart") then
			table.insert(plates, p)
		elseif p.Name == "Patch" or (p:IsA("BasePart") and p.Name == "Part" and p.Material == M.Ground) then
			p:Destroy() -- прямоугольные заплаты и бруски «земли» по краям
		elseif p.Name == "Line" and p:IsA("BasePart") then
			if ruin(p.Position) > 0.42 or chance(0.4) then
				p:Destroy()
			else -- разметка почти стёрлась
				p.Size = V3(p.Size.X * num(0.7, 1), p.Size.Y, p.Size.Z * num(0.4, 0.9))
				p.Color, p.Transparency = C(142, 138, 122), num(0.25, 0.6)
			end
		end
	end
	-- границы между плитами; у целой соседки граница ровная
	local rows: { [number]: Row } = {}
	local function broken(i: number): boolean return plates[i] ~= nil and ruin(plates[i].Position) > 0.42 end
	local shape: { { any } } = {}
	for i, p in plates do shape[i] = { p.CFrame, p.Size.X, p.Size.Z, broken(i) } end
	local function edge(i: number, dir: number): Row -- dir: 1 к следующей плите, -1 к предыдущей
		local me, other = shape[i], shape[i + dir]
		local key = if dir == 1 then i else i - 1
		local near = other ~= nil and (other[1].Position - me[1].Position).Magnitude < 7
		if near and rows[key] then return rows[key] end
		local cf: CFrame = me[1]
		local side = if near and cf.LookVector:Dot(other[1].Position - cf.Position) < 0 then 1 elseif near then -1 else 0
		if side == 0 then -- край линии: наружу от другой соседки
			local back = shape[i - dir]
			side = if back and cf.LookVector:Dot(back[1].Position - cf.Position) < 0 then -1 else 1
		end
		local ends = cf * V3(0, 0.5, side * me[3] / 2)
		local center = if near then (ends + other[1] * V3(0, 0.5, (if other[1].LookVector:Dot(cf.Position - other[1].Position) < 0 then 1 else -1) * other[3] / 2)) / 2 else ends
		local wild = if near and other[4] then 1 else 0
		if near and not other[4] then center = ends end
		local r = row(center, cf.RightVector, cf.LookVector, me[2], wild)
		if near then rows[key] = r end
		return r
	end
	for n, p in plates do
		if n % 40 == 0 then task.wait() end
		local cf, w, l = p.CFrame, p.Size.X, p.Size.Z
		local bad = ruin(p.Position)
		if bad > 0.42 then
			local front, back = edge(n, -1), edge(n, 1)
			-- у поворота соседка может смотреть в другую сторону: точки идут слева направо относительно этой плиты
			local function lined(r: Row): Row
				if (r[5] - r[1]):Dot(cf.RightVector) > 0 then return r end
				return { r[5], r[4], r[3], r[2], r[1] }
			end
			p:Destroy()
			shatter(G, cf, lined(front), lined(back), bad)
		else
			p.Color = asphalt()
			for _ = 1, if chance(0.75) then 1 else 2 do crack(G, cf * CF(num(-3, 3), 0, 0), num(2.5, 6), 3) end
			if chance(0.12) then tuft(G, (cf * CF(num(-5, 5), 0.35, num(-1, 1))).Position, num(0.4, 0.65)) end
		end
		for _, side in { -1, 1 } do
			if chance(0.2 + bad * 0.2) then table.insert(drifts, (cf * CF(side * num(w / 2 - 1.2, w / 2 + 1), 0.5, num(-2, 2))).Position) end
		end
	end
end
for _, p in R:GetChildren() do -- круги на развилках
	if p:IsA("BasePart") and p.Material == M.Asphalt then
		p.Color = asphalt()
		local top = CF(p.Position)
		for i = 1, 7 do crack(R, top * CF(math.sin(i) * 3, 0.01, math.cos(i) * 3), num(3, 7), 3.4) end
	end
end
task.wait()

-- ============================================================ 2. Столбики: часть повалена, часть сломана, краска слезла
for _, m in R:GetChildren() do
	if m.Name == "RoadPost" and m:IsA("Model") then
		local body, stripe = m:GetChildren()[1] :: BasePart, m:GetChildren()[2] :: BasePart
		if body.Size.Y < stripe.Size.Y then body, stripe = stripe, body end
		local k = num(-22, 6)
		body.Color, stripe.Color = C(150 + k, 146 + k, 130 + k), C(48, 46, 42)
		local foot = body.CFrame * CF(0, -1.2, 0)
		local fate = rng:NextNumber()
		if fate < 0.16 then -- лежит
			local x, z = foot.X, foot.Z
			local lying = CF(x, ground(x, z) + 0.12, z) * yaw(num(0, 360)) * CFrame.Angles(math.pi / 2 + num(-0.06, 0.06), 0, 0)
			local rel = body.CFrame:ToObjectSpace(stripe.CFrame)
			body.CFrame = lying
			stripe.CFrame = lying * rel
		elseif fate < 0.32 then -- обломан, торчит арматура
			stripe:Destroy()
			local h = num(0.8, 1.7)
			body.Size = V3(body.Size.X, h + 0.7, body.Size.Z)
			body.CFrame = foot * CF(0, h / 2 - 0.35, 0)
			for _, x in { -0.14, 0.12 } do part(m, foot * CF(x, h + 0.2, 0) * CFrame.Angles(num(-0.5, 0.5), 0, num(-0.5, 0.5)), V3(0.07, num(0.5, 1), 0.07), M.CorrodedMetal, C(120, 78, 52), false) end
		elseif fate < 0.62 then -- покосился
			local tilt = foot * CFrame.Angles(num(-0.35, 0.35), 0, num(-0.35, 0.35)) * foot:Inverse()
			body.CFrame, stripe.CFrame = tilt * body.CFrame, tilt * stripe.CFrame
		end
	end
end

-- ============================================================ 3. Щиты
local RUSTS = { C(104, 58, 32), C(82, 46, 28), C(126, 74, 40), C(62, 40, 28) }
local function rounded(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(r, 0)
	c.Parent = o
end
local function weather(g: SurfaceGui, board: BasePart, ink: Color3)
	for _, d in g:GetChildren() do
		if d.Name == "Wear" then d:Destroy() end
	end
	local W, H = board.Size.X * g.PixelsPerStud, board.Size.Y * g.PixelsPerStud
	local under = Instance.new("Frame")
	under.Name, under.Size, under.BackgroundTransparency, under.ClipsDescendants, under.ZIndex = "Wear", UDim2.fromScale(1, 1), 1, true, 1
	under.Parent = g
	local over = under:Clone()
	over.ZIndex = 5
	over.Parent = g
	local function spot(to: Frame, x: number, y: number, w: number, h: number, color: Color3, clear: number, round: number)
		local f = Instance.new("Frame")
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel, f.Rotation, f.ZIndex = color, clear, 0, num(-30, 30), to.ZIndex
		rounded(f, round)
		f.Parent = to
		return f
	end
	local function rust(): Color3 return RUSTS[rng:NextInteger(1, #RUSTS)] end
	-- выгоревшая краска: светлые разводы
	for _ = 1, 5 do spot(under, num(0, W), num(0, H), num(W * 0.1, W * 0.3), num(H * 0.3, H * 0.9), C(150, 158, 160), num(0.82, 0.93), 0.5) end
	-- ржавчина идёт от краёв
	for _ = 1, math.floor(W / 24) do
		local x, y = num(0, W), if chance(0.5) then num(-0.05, 0.14) * H else num(0.84, 1.05) * H
		if chance(0.25) then x, y = (if chance(0.5) then num(0, 0.04) else num(0.96, 1)) * W, num(0, H) end
		local s = num(0.14, 0.46) * H
		spot(under, x, y, s * num(1, 3), s, rust(), num(0.02, 0.25), 0.5)
	end
	-- потёки от болтов
	for _, x in { W / 2 - 4.4 * g.PixelsPerStud, W / 2 + 4.4 * g.PixelsPerStud, num(0.2, 0.8) * W } do
		if x > 4 and x < W - 4 then
			local f = spot(under, x, H * 0.56, num(5, 13), H * 1.1, rust(), 0.1, 0.4)
			f.Rotation = num(-2, 2)
			local fade = Instance.new("UIGradient")
			fade.Rotation, fade.Transparency = 90, NumberSequence.new(0, 1)
			fade.Parent = f
		end
	end
	-- отлетевшая краска поверх букв
	for _ = 1, 7 do
		local s = num(0.05, 0.17) * H
		spot(over, num(0.04, 0.96) * W, num(0.1, 0.9) * H, s * num(1, 2.4), s, rust(), num(0, 0.15), 0.5)
	end
	-- пули
	if chance(0.55) then
		local cx, cy = num(0.2, 0.8) * W, num(0.3, 0.7) * H
		for _ = 1, rng:NextInteger(1, 5) do
			local x, y, s = cx + num(-0.12, 0.12) * W, cy + num(-0.4, 0.4) * H, num(7, 10)
			spot(over, x, y, s * 2, s * 2, C(118, 82, 58), 0.15, 0.5)
			spot(over, x, y, s, s, C(12, 11, 10), 0, 0.5)
			local drip = spot(over, x, y + 16, 4, 26, C(98, 56, 34), 0.3, 0.4)
			drip.Rotation = 0
		end
	end
	local label = g:FindFirstChildWhichIsA("TextLabel")
	if label then
		label.ZIndex = 3
		label.TextColor3 = ink
		label.TextTransparency = 0.06
		local old = label:FindFirstChild("Peel")
		if old then old:Destroy() end
		local peel = Instance.new("UIGradient") -- буквы стёрты местами
		peel.Name = "Peel"
		peel.Rotation = num(-24, 24)
		local keys = {}
		for i = 0, 14 do table.insert(keys, NumberSequenceKeypoint.new(i / 14, if chance(0.3) then num(0.34, 0.58) else num(0, 0.2))) end
		peel.Transparency = NumberSequence.new(keys)
		peel.Parent = label
	end
	g.LightInfluence, g.Brightness = 1, 1
end
for _, m in R:GetChildren() do
	if m.Name ~= "RoadPointer" or not m:IsA("Model") then continue end
	count.signs += 1
	local boards, trims = {}, {}
	local low, center = math.huge, Vector3.zero
	for _, p in m:GetChildren() do
		if not p:IsA("BasePart") then continue end
		if p.Name:find("^SignBoard") then
			table.insert(boards, p)
		elseif p.Size.X > 9 then
			table.insert(trims, p)
		else -- стойки
			p.Color = C(num(92, 118), num(62, 72), num(44, 52))
			low = math.min(low, p.Position.Y - p.Size.Y / 2)
		end
	end
	for _, b in boards do
		center += b.Position / #boards
		local trim: BasePart?
		for _, t in trims do
			if (t.Position - b.Position).Magnitude < 0.4 then trim = t end
		end
		-- синяя краска выцвела, под ней ржавая жесть
		local k = num(-8, 10)
		if chance(0.5) then b.Material, b.Color = M.CorrodedMetal, C(74 + k, 92 + k, 108 + k) else b.Material, b.Color = M.Metal, C(58 + k, 76 + k, 92 + k) end
		if trim then trim.Material, trim.Color = M.CorrodedMetal, C(128 + k, 108 + k, 88 + k) end
		local g = b:FindFirstChildOfClass("SurfaceGui")
		if g then weather(g, b, C(206, 202, 182)) end
		if chance(0.3) and #boards > 1 then -- держится на одном болте
			local hinge = b.CFrame * CF((if chance(0.5) then -1 else 1) * 4.4, 0.3, 0)
			local turn = hinge * CFrame.Angles(0, 0, math.rad(num(2.5, 5) * (if chance(0.5) then 1 else -1))) * hinge:Inverse()
			b.CFrame = turn * b.CFrame
			if trim then trim.CFrame = turn * trim.CFrame end
		end
	end
	-- вся опора просела набок
	local foot = CF(center.X, low + 1, center.Z)
	local face = (boards[1] :: BasePart).CFrame.Rotation
	local sag = foot * face * CFrame.Angles(math.rad(num(-5, 5)), 0, math.rad(num(-3.5, 3.5))) * face:Inverse() * foot:Inverse()
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then p.CFrame = sag * p.CFrame end
	end
end
-- старые деревянные указатели, щиты «СТОЙ» и знаки радиации: только краска
for _, g in WORLD:GetDescendants() do
	if g:IsA("SurfaceGui") and not g:IsDescendantOf(R) and g.Parent and g.Parent:IsA("BasePart") then
		local owner = g:FindFirstAncestorOfClass("Model")
		local name = if owner then owner.Name else ""
		if name == "RoadSign" or name == "NorthernCheckpointGate" or name == "Blockpost" then
			weather(g, g.Parent, C(186, 176, 150))
			count.signs += 1
		end
	end
end
task.wait()

-- ============================================================ 4. Наносы: земля наползла на край полотна. Делается один раз
if not WORLD:GetAttribute("WornDrifts") then
	local T = workspace.Terrain
	for n, q in drifts do
		local w = num(3.5, 6)
		local lo = V3(math.floor((q.X - w) / 4) * 4, math.floor((q.Y - 10) / 4) * 4, math.floor((q.Z - w) / 4) * 4)
		local hi = V3(math.ceil((q.X + w) / 4) * 4, lo.Y + 20, math.ceil((q.Z + w) / 4) * 4)
		local region = Region3.new(lo, hi)
		local mm, oo = T:ReadVoxels(region, 4)
		for x = 1, #mm do
			for z = 1, #mm[1][1] do
				local wx, wz = lo.X + x * 4 - 2, lo.Z + z * 4 - 2
				local d = math.sqrt((wx - q.X) ^ 2 + (wz - q.Z) ^ 2) / w
				if d < 1 then
					local was = ground(wx, wz)
					local h = was + math.max(0, q.Y + 0.55 - was) * (1 - d * d)
					for y = 1, #mm[1] do
						local bottom = lo.Y + (y - 1) * 4
						if bottom + 4 > was - 6 then
							local occ = math.clamp((h - 2 - bottom) / 4, 0, 1)
							if occ > oo[x][y][z] then
								mm[x][y][z], oo[x][y][z] = M.Ground, occ
							end
						end
					end
				end
			end
		end
		T:WriteVoxels(region, 4, mm, oo)
		if n % 25 == 0 then task.wait() end
	end
	WORLD:SetAttribute("WornDrifts", true)
end

-- ============================================================ 5. Уличный асфальт: проплешины земли и мох по краям. Делается один раз
if not WORLD:GetAttribute("WornStreets") then
	local T = workspace.Terrain
	for bx = -760, 740, 60 do
		for bz = -1600, 40, 60 do
			local seen = false
			for x = bx + 10, bx + 50, 20 do
				for z = bz + 10, bz + 50, 20 do
					if select(2, ground(x, z)) == M.Asphalt then seen = true end
				end
			end
			if not seen then continue end
			local region = Region3.new(V3(bx, 0, bz), V3(bx + 60, 80, bz + 60))
			local mm, oo = T:ReadVoxels(region, 4)
			local changed = false
			for x = 1, #mm do
				for z = 1, #mm[1][1] do
					for y = 1, #mm[1] do
						if mm[x][y][z] == M.Asphalt then
							local wx, wz = bx + x * 4 - 2, bz + z * 4 - 2
							local n = math.noise(wx / 11, wz / 11, 3.1) + math.noise(wx / 4.7, wz / 4.7, 8.4) * 0.5
							local new = if n > 0.42 then M.Ground elseif n < -0.52 then M.Mud else nil
							if not new then
								for _, q in { { x - 1, z }, { x + 1, z }, { x, z - 1 }, { x, z + 1 } } do
									local side = mm[q[1]] and mm[q[1]][y][q[2]]
									if side and side ~= M.Asphalt and side ~= M.Air and n > 0.12 then new = M.LeafyGrass end
								end
							end
							if new then
								mm[x][y][z] = new
								changed = true
								count.cells += 1
							end
						end
					end
				end
			end
			if changed then T:WriteVoxels(region, 4, mm, oo) end
		end
		task.wait()
	end
	WORLD:SetAttribute("WornStreets", true)
end
return ("разбито плит %d, выбоин %d, трещин %d, щитов %d, проплешин %d, деталей %d"):format(count.broken, count.pits, count.cracks, count.signs, count.cells, #R:GetDescendants())
