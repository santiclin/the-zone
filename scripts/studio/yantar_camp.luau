-- ART:yantar_camp
-- Старый «Янтарь» заново: озеро шире и глубже, новая насосная вместо тесной, лаборатория № 7 с отсеками, двор лагеря.
-- Запуск: Edit, world_kit.luau и lab_kit.luau впереди, после yantar.luau, lake.luau и yantar_factory.luau. Можно повторять:
-- рельеф берётся со снимка ServerStorage.ZoneWorldAssets.YantarLakeBefore, постройки лежат в Yantar.Camp.
local T = workspace.Terrain
local R = WORLD.Regions.Yantar
local A0, H = R.Architecture, R.GameplayHooks
local A = fresh(R, "Camp")
local rng = Random.new(77)
local store = game.ServerStorage.ZoneWorldAssets
local X0, X1, Y0, Y1, Z0, Z1 = -724, -548, -16, 60, 172, 316 -- кратно 4
local LX, LZ, RX, RZ, TOP = -628, 222, 58, 34, 8 -- озеро
local P = CF(-636, 11.2, 271) -- насосная: пол
local L = CF(-640, 16.6, 146) * CF(0, 1.28, 0) -- лаборатория: пол

-- ============================================================ 0. Что ставили прежние скрипты
do
	local DROP = {}
	for n in ("Mainframe Console Terminal Chair LabBench Microscope Glassware FumeHood Scope Files MedCabinet Bed Locker Papers Bulb Lantern Mattress Desk Rubble WoodCrate Barrel Sandbags ArmyCrate Pallets Boat WellHead"):gmatch("%w+") do DROP[n] = true end
	for _, o in A0:GetChildren() do if DROP[o.Name] then o:Destroy() end end
	local old = A0:FindFirstChild("PumpHouse")
	if old then old.Parent = store.Retired end
end

-- ============================================================ 1. Озеро
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function pad(x: number, z: number, cx: number, cz: number, hx: number, hz: number, fall: number): number
	return smooth(1 - math.max(math.abs(x - cx) - hx, math.abs(z - cz) - hz, 0) / fall)
end
local function camp(x: number, z: number): number return pad(x, z, -634, 150, 50, 25, 14) end
local function pump(x: number, z: number): number return pad(x, z, -636, 277, 34, 18, 10) end
local function near(x: number, z: number, px: number, pz: number, r: number): number return smooth(1 - math.sqrt((x - px) ^ 2 + (z - pz) ^ 2) / r) end
-- 1 на кромке, 0 в середине; берег изрезан, у насосной и западного прибора суша не уходит под воду
local function edge(x: number, z: number): number
	local d = math.sqrt(((x - LX) / RX) ^ 2 + ((z - LZ) / RZ) ^ 2)
	return d + math.noise(x / 23, z / 23, 3.7) * 0.2 + math.noise(x / 9, z / 9, 8.1) * 0.07 + 0.5 * pump(x, z) + 0.3 * camp(x, z) + 0.5 * near(x, z, -690, 216, 13)
end
local function bed(e: number): number -- дно: отмель, потом яма
	if e > 0.84 then return 8.4 - 2.4 * smooth((1 - e) / 0.16) end
	return 6 - 9 * smooth((0.84 - e) / 0.42)
end
local plants: { Model } = {}
do
	local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
	local saved = store:FindFirstChild("YantarLakeBefore")
	if saved then
		T:PasteRegion(saved, corner, true)
		task.wait(3) -- лучи видят вставленный рельеф не сразу
	else
		saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
		saved.Name = "YantarLakeBefore"
		saved.Parent = store
	end
	-- растения помнят высоту над землёй: после лепки встанут на новую
	for _, root in { WORLD.Wilds, A0.Greenery } do
		for _, m in root:GetDescendants() do
			if m:IsA("Model") and ASSETS.Vegetation:FindFirstChild(m.Name) then
				local p = m:GetPivot().Position
				if p.X > X0 and p.X < X1 and p.Z > Z0 and p.Z < Z1 then
					if not m:GetAttribute("Lift") then m:SetAttribute("Lift", p.Y - ground(p.X, p.Z)) end
					table.insert(plants, m)
				end
			end
		end
	end
	sculpt(X0, X1, Z0, Z1, function(x, z, was)
		local e = edge(x, z)
		if e > 1.5 then return was, nil end
		local h = 8.7 + (was - 8.7) * smooth((e - 1) / 0.45)
		h += (10.4 - h) * pump(x, z) * smooth((e - 1.02) / 0.12)
		if e < 1.3 then h += math.noise(x / 7, z / 7, 2) * 0.5 * smooth((e - 1.04) / 0.1) * (1 - pump(x, z)) end
		return h, if e < 1.1 then M.Mud else nil
	end, function() return true end)
	task.wait()
	local CH = { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" }
	local data = T:ReadVoxelChannels(Region3.new(V3(X0, -12, Z0), V3(X1, 12, Z1)), 4, CH)
	for i = 1, (X1 - X0) / 4 do
		for k = 1, (Z1 - Z0) / 4 do
			local e = edge(X0 + i * 4 - 2, Z0 + k * 4 - 2)
			if e < 1 then
				local top = bed(e) - 2 -- полный воксель под пустым рисуется на 2 выше своей границы
				for y = 1, 6 do
					local low = -12 + (y - 1) * 4
					local occ = if y == 1 then 1 else math.clamp((top - low) / 4, 0, 1)
					data.SolidMaterial[i][y][k], data.SolidOccupancy[i][y][k] = if occ > 0 then M.Mud else M.Air, occ
					data.LiquidOccupancy[i][y][k] = if low < TOP and occ < 1 then 1 else 0
				end
			end
		end
	end
	T:WriteVoxelChannels(Region3.new(V3(X0, -12, Z0), V3(X1, 12, Z1)), 4, { SolidMaterial = data.SolidMaterial, SolidOccupancy = data.SolidOccupancy, LiquidOccupancy = data.LiquidOccupancy })
	task.wait(1)
	for i, m in plants do
		local cf = m:GetPivot()
		local x, z = cf.X, cf.Z
		local e = edge(x, z)
		local tree = not m.Name:find("^Tuft") and not m.Name:find("^Weed") and not m.Name:find("^Bush")
		local dry = m.Name:find("^Dead") ~= nil
		if (e < 1.05 and not dry) or (e < 0.55) or (math.abs(x + 636) < 24 and math.abs(z - 271) < 15) or (math.abs(x + 648) < 5 and z > 168 and z < 212) or (tree and x > -658 and x < -608 and z > 281 and z < 304) or (x > -650 and x < -612 and z > 281 and z < 300) then
			m:Destroy()
		else
			m:PivotTo(cf + V3(0, ground(x, z) + (m:GetAttribute("Lift") :: number) - cf.Y, 0))
			if tree then m:SetAttribute("Lake", true) end
		end
		if i % 80 == 0 then task.wait() end
	end
end
local function at(x: number, z: number, deg: number?): CFrame return CF(x, ground(x, z), z) * yaw(deg or 0) end
paint({ V3(-584, 0, 160), V3(-568, 0, 180), V3(-556, 0, 204), V3(-556, 0, 236), V3(-572, 0, 264), V3(-598, 0, 282), V3(-622, 0, 290) }, 6, M.Ground)
paint({ V3(-648, 0, 166), V3(-648, 0, 186) }, 5, M.Ground)
paint({ V3(-650, 0, 290), V3(-612, 0, 290) }, 12, M.Ground)
task.wait()

-- ============================================================ 2. Приборы, знаки, машины: на новый берег
do
	local function go(name: string, x: number, z: number, deg: number)
		local m = A0[name]
		local was = m:GetPivot()
		local to = at(x, z, deg)
		local move = to * was:Inverse()
		for _, o in A0:GetChildren() do if o.Name == "ProbeLamp" and (o.Position - was.Position).Magnitude < 10 then o.CFrame = move * o.CFrame end end
		H["Quest_" .. name]:PivotTo(move * H["Quest_" .. name]:GetPivot())
		m:PivotTo(to)
	end
	go("ProbeEast", -565, 214, -80)
	go("ProbeSouth", -600, 259, -140)
	go("ProbeWest", -690, 216, 80)
	H.EventPoint_ep_yantar.CFrame = at(-556, 224) + V3(0, 1, 0)
	for _, m in A0:GetChildren() do
		if m.Name == "Sign" and m:GetAttribute("Moved") == nil then
			local c = m:GetBoundingBox().Position
			if (V3(c.X, 0, c.Z) - V3(-590, 0, 188)).Magnitude < 4 then
				m:PivotTo(m:GetPivot() + V3(-9, ground(-599, 181) - ground(c.X, c.Z), -7))
				m:SetAttribute("Moved", true)
			end
		end
	end
	local t = A0.Truck
	t.CFrame = at(-666, 295, 96) * CF(0, t.Size.Y / 2 - 0.6, 0)
	local h = A0.CrashedHeli
	h.CFrame = CF(-667, 11.4, 229) * CFrame.Angles(math.rad(9), math.rad(52), math.rad(-17))
	local rad = H.RadZone_YantarLake
	rad.CFrame, rad.Size = CF(LX, 8, LZ), V3(RX * 1.5, 14, RZ * 1.4)
end

-- ============================================================ 3. Берег: мостки, затонувшая машина, хлам, туман
local RUST, WOOD, DARKWOOD = C(112, 84, 62), C(116, 98, 74), C(84, 72, 58)
do
	local S = Instance.new("Model")
	S.Name = "Shore"
	S.Parent = A
	-- дощатая дорожка от тамбура и мостки
	local z = 169
	while z < 187 do
		local y, y2 = ground(-648, z), ground(-648, z + 1)
		part(S, CFrame.lookAt(V3(-648, y + 0.12, z), V3(-648, y2 + 0.12, z + 1)) * CFrame.Angles(0, rng:NextNumber(-0.06, 0.06), 0), V3(3.8, 0.24, 0.95), M.WoodPlanks, WOOD:Lerp(DARKWOOD, rng:NextNumber()), false)
		z += 1.15
	end
	local DY = math.max(ground(-648, 187) + 0.1, 9.9)
	part(S, CF(-648, DY - 0.3, 199), V3(4.4, 0.5, 25), M.WoodPlanks, WOOD, true).Transparency = 1
	for i = 0, 21 do
		if i ~= 9 then part(S, CF(-648 + rng:NextNumber(-0.1, 0.1), DY - 0.15, 187 + i * 1.15) * CFrame.Angles(0, rng:NextNumber(-0.04, 0.04), 0), V3(4.6, 0.24, 1), M.WoodPlanks, WOOD:Lerp(DARKWOOD, rng:NextNumber()), false) end
	end
	for _, s in { -1.9, 1.9 } do
		part(S, CF(-648 + s, DY - 0.5, 199.4), V3(0.4, 0.5, 25), M.Wood, DARKWOOD, false)
		for i = 0, 4 do
			local pz = 188 + i * 5.8
			local b = ground(-648 + s, pz)
			local up = if s < 0 then 0.5 else 3.2
			part(S, CF(-648 + s * 1.06, (b - 1 + DY + up) / 2, pz), V3(0.5, DY + up - b + 1, 0.5), M.Wood, DARKWOOD, false)
		end
	end
	rod(S, V3(-645.98, DY + 2.9, 188), V3(-645.98, DY + 2.9, 211.2), 0.22, M.Wood, WOOD)
	furn(S, "Lantern", CF(-646.6, DY, 210.4), { solid = false })
	furn(S, "Case", CF(-649.4, DY, 209) * yaw(30), { solid = false })
	furn(S, "Boat", CF(-653.4, 7.5, 203) * yaw(6))
	rod(S, V3(-653.2, 8.7, 197.4), V3(-650, DY - 0.1, 194), 0.12, M.Fabric, C(150, 136, 104))
	-- машина, ушедшая под воду
	local tr = prop(S, "Truck", CF(-606, 0, 226), C(84, 92, 74))
	tr.CFrame = CF(-607, 3.4, 224) * CFrame.Angles(math.rad(13), math.rad(118), math.rad(9))
	-- буи с приборами учёных
	for _, q in { { -630, 206 }, { -642, 236 }, { -618, 244 } } do
		local b = part(S, CF(q[1], TOP + 0.1, q[2]), V3(1.7, 1.7, 1.7), M.Metal, C(168, 74, 44), false)
		b.Shape = Enum.PartType.Ball
		rod(S, V3(q[1], TOP + 0.8, q[2]), V3(q[1] + 0.3, TOP + 3.6, q[2]), 0.14, M.Metal, C(150, 150, 142))
		part(S, CF(q[1] + 0.3, TOP + 3.6, q[2]), V3(0.5, 0.4, 0.5), M.Metal, C(190, 150, 60), false)
	end
	-- что вынесло на берег
	local function afloat(name: string, x: number, zz: number, roll: number, tint: Color3?)
		local c = prop(S, name, CF(x, 0, zz), tint, false)
		c.CFrame = CF(x, TOP - 0.1, zz) * CFrame.Angles(math.pi / 2 - 0.1, roll, 0)
	end
	afloat("Barrel", -622, 196, 0.6, C(118, 84, 56)); afloat("Barrel", -594, 236, 2.1, C(96, 92, 72))
	prop(S, "Barrel", at(-586, 246, 30) * CF(0, -0.9, 0) * CFrame.Angles(0.5, 0, 0.2), C(118, 84, 56))
	furn(S, "Log", CF(-664, TOP - 0.7, 244) * yaw(24), { solid = false, scale = 1.5 }); furn(S, "Log", CF(-600, TOP - 0.6, 204) * yaw(100), { solid = false, scale = 1.3 })
	furn(S, "Wheelset", at(-584, 232, 40) * CF(0, -0.7, 0) * CFrame.Angles(0, 0, 0.25))
	place(S, "PripRad", at(-668, 186, 20), {}); place(S, "PripRad", at(-588, 257, -150), {}); place(S, "PripRad", at(-570, 190, -70), {})
	for i = 1, 9 do -- валуны у кромки
		local a = rng:NextNumber(0, 6.28)
		for d = 0.9, 1.4, 0.02 do
			local x, zz = LX + math.cos(a) * RX * d, LZ + math.sin(a) * RZ * d
			if edge(x, zz) > 1.02 then
				if math.abs(x + 648) > 8 and not (zz > 246 and math.abs(x + 630) < 20) then furn(S, "Boulder" .. (i % 3 + 1), at(x, zz, i * 50) * CF(0, -0.8, 0), { scale = rng:NextNumber(0.9, 1.9), tint = { Slate = C(92, 90, 80), Rock = C(92, 90, 80) } }) end
				break
			end
		end
	end
	-- туман над водой
	for _, q in { { -660, 226 }, { -634, 214 }, { -606, 232 }, { -632, 240 } } do
		local p = part(S, CF(q[1], TOP + 0.6, q[2]), V3(26, 0.6, 20), M.SmoothPlastic, C(150, 160, 150), false)
		p.Name, p.Transparency, p.CastShadow = "Mist", 1, false
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxassetid://92007036909249"
		e.Color = ColorSequence.new(C(158, 164, 150))
		e.LightInfluence = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 15) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.88), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime, e.Rate, e.Speed = NumberRange.new(9, 14), 2, NumberRange.new(0.2, 0.7)
		e.SpreadAngle, e.Rotation, e.RotSpeed = Vector2.new(85, 85), NumberRange.new(0, 360), NumberRange.new(-5, 5)
		e.Parent = p
	end
end
task.wait()

local function cot(parent: Instance, cf: CFrame, solid: boolean?)
	furn(parent, "Bed", cf, { solid = solid })
	furn(parent, "Mattress", cf * CF(0, 0.95, 0), { solid = false, scale = 0.9 })
end

-- ============================================================ 4. Насосная: зал, щитовая с люком, дежурная
local function open(list: { { number } }, h: number): { { number } } -- вырезы, которые достают до полосы высотой h
	local r = {}
	for _, q in list do if q[2] < h then table.insert(r, { q[1], q[2], q[3], math.min(q[4], h - q[2]) }) end end
	return r
end
do
	local S = Instance.new("Model")
	S.Name = "PumpStation"
	S.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	S.Parent = A
	local HT, BRICK, PLASTER, DADO, CONC = 15, C(134, 92, 74), C(158, 160, 144), C(82, 106, 100), C(128, 124, 114)
	local function p3(x: number, y: number, z: number): Vector3 return (P * CF(x, y, z)).Position end
	local function b(x: number, y: number, z: number, sx: number, sy: number, sz: number, mat: Enum.Material, col: Color3, solid: boolean?): Part return part(S, P * CF(x, y, z), V3(sx, sy, sz), mat, col, solid) end
	b(0, -0.9, -0.5, 41.4, 1.8, 24.4, M.Concrete, CONC, true).Name = "Floor"
	-- стены: кирпич снаружи, штукатурка и панель внутри. cf: начало понизу, +Z наружу; вырез = { вдоль, низ, ширина, высота }
	local WIN = {
		{ P * CF(-20, 0, 11), 40, { { 6.4, 4.6, 5, 4.4 }, { 25, 0, 9, 9.4 }, { 34.6, 4.6, 5, 5.4 } } },
		{ P * CF(20, 0, -12) * yaw(180), 40, { { 34.4, 6.6, 4, 3.2 }, { 19.2, 9, 4.6, 4 }, { 12, 9, 4.6, 4 }, { 4.8, 9, 4.6, 4 } } },
		{ P * CF(20, 0, 11) * yaw(90), 23, { { 5, 4.6, 4.6, 5.4 }, { 16, 9, 4.6, 4 } } },
		{ P * CF(-20, 0, -12) * yaw(-90), 23, { { 18, 4.6, 4.6, 4.4 } } },
	}
	for _, q in WIN do
		local cf, w, holes = q[1] :: CFrame, q[2] :: number, q[3] :: { { number } }
		wall(S, cf * CF(0, 0, 0.35), w, HT, holes, BRICK, M.Brick, 0.7)
		wall(S, cf * CF(0, 0, -0.15), w, HT - 0.4, holes, PLASTER, M.Plaster, 0.3)
		wall(S, cf * CF(0, 0, -0.33), w, 4.4, open(holes, 4.4), DADO, M.Plaster, 0.06)
		wall(S, cf * CF(0, -1.2, 0.8), w, 2, open({ { holes[1][1], holes[1][2] + 1.2, holes[1][3], holes[1][4] }, if #holes > 2 then { holes[2][1], holes[2][2] + 1.2, holes[2][3], 9 } else nil }, 2), CONC, M.Concrete, 0.3)
		part(S, cf * CF(w / 2, HT + 0.3, 0.5), V3(w + 1.6, 0.9, 1.4), M.Concrete, CONC, true)
		part(S, cf * CF(w / 2, HT - 0.9, 0.82), V3(w + 0.6, 0.5, 0.3), M.Brick, BRICK:Lerp(C(0, 0, 0), 0.15), false)
		for _, h in holes do
			if h[2] > 0.1 then
				part(S, cf * CF(h[1], h[2] - 0.16, 0.5), V3(h[3] + 0.6, 0.32, 1.2), M.Concrete, CONC, false) -- отлив
				part(S, cf * CF(h[1], h[2] + h[4] + 0.3, 0.72), V3(h[3] + 1.2, 0.6, 0.14), M.Concrete, CONC, false) -- перемычка
				for i = 0, 3 do part(S, cf * CF(h[1] - h[3] / 2 + h[3] * i / 3, h[2] + h[4] / 2, 0.3), V3(0.16, h[4], 0.16), M.CorrodedMetal, RUST, false) end
				for i = 0, 3 do part(S, cf * CF(h[1], h[2] + h[4] * i / 3, 0.3), V3(h[3], 0.16, 0.16), M.CorrodedMetal, RUST, false) end
				for i = 0, 2 do for k = 0, 2 do
					if rng:NextNumber() < 0.55 then
						local gl = part(S, cf * CF(h[1] - h[3] / 2 + h[3] * (i + 0.5) / 3, h[2] + h[4] * (k + 0.5) / 3, 0.3), V3(h[3] / 3 - 0.16, h[4] / 3 - 0.16, 0.05), M.Glass, C(120, 138, 128), false)
						gl.Transparency, gl.CastShadow = 0.55, false
					end
				end end
				part(S, cf * CF(h[1], h[2] + h[4] / 2, 0.3), V3(h[3], h[4], 0.2), M.Glass, CONC, true).Transparency = 1 -- в окно не пролезть
			end
		end
	end
	for _, q in { { -20.4, 11.4 }, { -7, 11.6 }, { -0.6, 11.6 }, { 10.6, 11.6 }, { 20.4, 11.4 }, { -20.4, -12.4 }, { -7, -12.6 }, { 4.4, -12.6 }, { 11.6, -12.6 }, { 20.4, -12.4 }, { 20.6, 0 }, { -20.6, 0 } } do b(q[1], 6.9, q[2], 1.3, 16.2, 1.1, M.Brick, BRICK:Lerp(C(0, 0, 0), 0.1), true) end
	-- крыша
	b(0, HT - 0.2, -0.5, 40, 0.5, 23, M.Concrete, C(116, 114, 106), true); b(0, HT + 0.16, -0.5, 39.6, 0.3, 22.6, M.Slate, C(40, 40, 38), false)
	for _, x in { -14, 2, 12 } do rod(S, p3(x, HT, -5), p3(x, HT + 2.6, -5), 1.1, M.Metal, C(120, 118, 106)); rod(S, p3(x, HT + 2.7, -5), p3(x, HT + 3, -5), 1.9, M.CorrodedMetal, RUST) end
	b(-3, HT + 1.5, 4, 4, 2.6, 3, M.Metal, C(112, 120, 108), false); for i = 0, 4 do b(-3, HT + 0.7 + i * 0.4, 5.55, 3.4, 0.12, 0.1, M.Rubber, C(40, 40, 38), false) end
	rod(S, p3(-17, HT, 6), p3(-17, HT + 9, 6), 0.2, M.CorrodedMetal, RUST); for i = 0, 2 do rod(S, p3(-18.4 + i * 0.3, HT + 8.6 - i, 6), p3(-15.6 - i * 0.3, HT + 8.6 - i, 6), 0.1, M.CorrodedMetal, RUST) end
	for _, x in { -19.2, 19.2 } do rod(S, p3(x, 0.2, 12.2), p3(x, HT, 12.2), 0.5, M.CorrodedMetal, RUST); rod(S, p3(x, 0.3, 12.2), p3(x, -0.3, 13), 0.5, M.CorrodedMetal, RUST) end
	for i = -2, 2 do b(i * 7 + 1, HT - 0.9, -0.5, 0.9, 1, 22.6, M.Concrete, C(104, 102, 96), false).CastShadow = false end
	-- вход
	b(5, -0.75, 13.4, 13, 1.3, 4, M.Concrete, CONC, true); b(5, -0.95, 16.2, 13, 0.9, 1.8, M.Concrete, CONC, true)
	b(5, 10.3, 13.2, 11.6, 0.4, 3.8, M.Concrete, CONC, true); for _, x in { -0.3, 10.3 } do b(x, 4.9, 14.7, 0.4, 10.6, 0.4, M.CorrodedMetal, RUST, true) end
	for _, x in { 0.35, 9.65 } do b(x, 4.7, 11.3, 0.4, 9.4, 1.5, M.CorrodedMetal, RUST, true) end
	part(S, P * CF(0.7, 4.6, 12) * yaw(-104) * CF(2.1, 0, 0), V3(4.2, 9, 0.24), M.CorrodedMetal, C(116, 92, 74), true) -- левая створка настежь
	part(S, P * CF(13.6, -0.55, 18) * yaw(24), V3(4.2, 0.24, 9), M.CorrodedMetal, C(108, 84, 66), false) -- правую сорвало
	plate(S, "НАСОСНАЯ СТАНЦИЯ № 2", P * CF(5, 12.3, 11.82), 13, 1.5, C(58, 74, 70), C(226, 210, 160))
	do local c = p3(5, 9.6, 12) cage(S, c.X, c.Y - 0.2, c.Z, 0, WARM, 1.4, 24) end
	-- перегородки
	local function inner(cf: CFrame, w: number, holes: { { number } })
		wall(S, cf, w, HT - 0.4, holes, PLASTER, M.Plaster, 0.6)
		for _, s in { -0.33, 0.33 } do wall(S, cf * CF(0, 0, s), w, 4.4, open(holes, 4.4), DADO, M.Plaster, 0.06) end
		for _, h in holes do
			for _, s in { -1, 1 } do part(S, cf * CF(h[1] + s * (h[3] / 2 - 0.1), h[4] / 2, 0), V3(0.35, h[4], 0.95), M.Wood, C(104, 88, 68), false) end
			part(S, cf * CF(h[1], h[4] - 0.15, 0), V3(h[3], 0.35, 0.95), M.Wood, C(104, 88, 68), false)
		end
	end
	inner(P * CF(-7, 0, 11) * yaw(90), 23, { { 5, 0, 4.4, 8 }, { 12.8, 0, 4.4, 8 } })
	inner(P * CF(-20, 0, 1), 13, {})
	part(S, P * CF(-6.6, 3.9, 8.1) * yaw(-12) * CF(0.2, 0, -0.1) * yaw(90) * CF(-1.6, 0, 0), V3(3.7, 7.6, 0.2), M.WoodPlanks, C(112, 92, 70), false)
	plate(S, "ДЕЖУРНАЯ", P * CF(-6.64, 9, 6) * yaw(90), 3.6, 0.8); plate(S, "ЩИТОВАЯ", P * CF(-6.64, 9, -1.8) * yaw(90), 3.6, 0.8)

	-- зал: три насоса на фундаментах, трубы уходят в озеро
	local PIPE, GREEN = C(112, 88, 70), C(92, 112, 104)
	for i, x in { 0.8, 8, 15.2 } do
		b(x, 0.3, -3.4, 5.4, 0.6, 13, M.Concrete, C(112, 110, 102), true)
		put(S, "Pump", P * CF(x, 0.6, -3) * yaw(90), { scale = 1.35 })
		rod(S, p3(x, 3.2, -8), p3(x, 3.2, -18), 1.8, M.CorrodedMetal, PIPE, true)
		for _, z in { -8.4, -11.4, -12.9, -17.6 } do rod(S, p3(x, 3.2, z - 0.25), p3(x, 3.2, z + 0.25), 2.6, M.Metal, GREEN) end
		rod(S, p3(x, 3.5, -17.8), p3(x, -9.5, -35), 1.8, M.CorrodedMetal, PIPE, true)
		b(x, -0.4, -16, 2.8, 5.6, 1.6, M.Concrete, CONC, true)
		rod(S, p3(x, 4, -14.6), p3(x, 6, -14.6), 0.24, M.Metal, GREEN); rod(S, p3(x, 6, -14.6), p3(x, 6.2, -14.6), 2.2, M.CorrodedMetal, C(150, 58, 42)) -- задвижка снаружи
		plate(S, "Н-" .. i, P * CF(x, 2.2, 3.14), 1.4, 0.9, C(196, 184, 150)); b(x, 1.3, 3.05, 0.3, 1.8, 0.16, M.Metal, C(96, 100, 92), false)
	end
	for _, q in { { 12.6, 1.1, GREEN }, { 11.4, 0.7, PIPE } } do rod(S, p3(-6.6, q[1] :: number, -10.6), p3(19.6, q[1] :: number, -10.6), q[2] :: number, M.Metal, q[3] :: Color3) end
	for _, x in { 0.8, 8, 15.2 } do rod(S, p3(x - 2.2, 3.6, -10.6), p3(x - 2.2, 12.4, -10.6), 0.6, M.CorrodedMetal, PIPE) end
	-- таль на балке
	b(6.4, 12.9, -2.4, 25.6, 0.9, 0.7, M.Metal, C(176, 140, 58), false); b(6.4, 13.4, -2.4, 25.6, 0.14, 1.3, M.Metal, C(150, 120, 52), false); b(8, 12, -2.4, 1.8, 1, 1.4, M.Metal, C(96, 84, 60), false)
	for _, s in { -0.3, 0.3 } do rod(S, p3(8 + s, 11.6, -2.4), p3(8 + s, 9.9, -2.4), 0.12, M.Metal, C(70, 70, 66)) end; b(8, 9.7, -2.4, 1, 0.6, 0.6, M.Metal, C(176, 140, 58), false)
	-- у стен
	put(S, "Shelving", P * CF(-5.5, 0, -8.2) * yaw(90)); put(S, "Fusebox", P * CF(-6.64, 1.9, 2) * yaw(90))
	put(S, "LabBench", P * CF(13.1, 0, 9.1) * yaw(180), { scale = 0.9, tint = { Plaster = C(108, 116, 106) } }); prop(S, "WoodCrateIron", P * CF(17.8, 0, 2.2 + 3.4) * yaw(8))
	prop(S, "Barrel", P * CF(-5.3, 0, 9.6), C(112, 84, 58)); prop(S, "Barrel", P * CF(-3, 0, 9.8) * yaw(50), C(96, 90, 72)); prop(S, "Barrel", P * CF(18.3, 0, -10) * yaw(20), C(118, 84, 56))
	plate(S, "НЕ ВКЛЮЧАТЬ БЕЗ ДЕЖУРНОГО", P * CF(19.66, 11.2, 5.2) * yaw(-90), 7, 0.9, C(150, 40, 32), C(232, 222, 196))
	body(S, "NPCModels", "Drifter_Gasmask", P * CF(11.6, 0.8, 6.6) * CFrame.Angles(-math.pi / 2, 0, 1.1)) -- человек из группы Круглова
	furn(S, "Sandbags", P * CF(1.4, 0, 8.2) * yaw(20)); prop(S, "Backpack", P * CF(8.6, 0, 8.4) * yaw(70))
	for _, x in { 3, 15 } do local c = p3(x, HT - 0.4, 6) bulb(S, c.X, c.Y, c.Z, 2.8, WARM, 1.5, 28) end
	do local c = p3(8, HT - 0.4, -8) bulb(S, c.X, c.Y, c.Z, 2.2, COLD, 1.1, 24) end
	local o = P.Position
	litter(S, { x0 = o.X - 6, x1 = o.X + 19, z0 = o.Z + 3.6, z1 = o.Z + 10.4, y = o.Y }, rng, { paper = 1, puddle = 2, shard = 14, shardMat = M.Brick, shardColor = BRICK })
	litter(S, { x0 = o.X - 3, x1 = o.X + 19, z0 = o.Z - 11.4, z1 = o.Z + 3, y = o.Y }, rng, { puddle = 2 })

	-- щитовая: щит вдоль перегородки, люк в колодец
	for i = 0, 2 do
		local c = P * CF(-18.1 + i * 2.7, 0, 0) * yaw(180)
		part(S, c * CF(0, 3.5, 0), V3(2.6, 7, 1.3), M.Metal, C(92, 104, 98), true); part(S, c * CF(0, 7.1, 0), V3(2.7, 0.2, 1.4), M.CorrodedMetal, RUST, false); part(S, c * CF(0, 0.2, 0.05), V3(2.7, 0.4, 1.4), M.Concrete, C(70, 70, 66), false)
		for k = -1, 1, 2 do -- шкалы
			local q = part(S, c * CF(k * 0.62, 5.5, 0.68), V3(0.95, 0.95, 0.08), M.Plaster, C(206, 200, 178), false)
			q.CastShadow = false
			part(S, c * CF(k * 0.62, 5.4, 0.74) * CFrame.Angles(0, 0, k * 0.5 + i * 0.4), V3(0.07, 0.6, 0.04), M.Metal, C(30, 30, 28), false)
		end
		part(S, c * CF(0, 2.7, 0.68), V3(2, 2.6, 0.06), M.Metal, C(80, 92, 88), false); part(S, c * CF(0.75, 2.7, 0.76), V3(0.14, 0.6, 0.14), M.Metal, C(40, 40, 38), false)
		for k = -1, 1 do local lampPart = part(S, c * CF(k * 0.6, 6.5, 0.69), V3(0.28, 0.28, 0.1), M.Neon, if i == 1 and k == 0 then ACID else RED, false) lampPart.CastShadow = false end
	end
	local sw = P * CF(-15.4, 0, 0) * yaw(180) * CF(0, 0, 0.66)
	plate(S, "НАСОС", sw * CF(0, 7.7, 0), 2.6, 0.8, C(64, 74, 62), C(220, 212, 180)); rod(S, (sw * CF(0, 4, 0)).Position, (sw * CF(0, 4, 0.34)).Position, 0.8, M.Metal, C(60, 62, 58)); rod(S, (sw * CF(0, 4, 0.34)).Position, (sw * CF(0, 5, 0.8)).Position, 0.24, M.Metal, C(170, 52, 40))
	H.Quest_yantar_pump:PivotTo(sw * CF(0, 4, 0.6))
	H.Portal_YantarToWell:PivotTo(P * CF(-14.6, 0.1, -7.5))
	H.Portal_YantarToWell:SetAttribute("Arrival", P * CF(-9.2, 3.2, -1.8) * yaw(-90))
	H.Portal_YantarToWell:SetAttribute("LockedText", "Под люком стоит вода. Насос не работает, включи щит здесь же, у стены")
	for i = 0, 3 do rod(S, p3(-18.4 + i * 0.35, 7.2, -0.1), p3(-18.4 + i * 0.35, HT - 0.5, -0.1), 0.22, M.Rubber, C(34, 34, 32)) end
	furn(S, "Relay", P * CF(-8.6, 0, -10.7)); do local c = p3(-13, 9.6, -11.68) cage(S, c.X, c.Y, c.Z, 0, ORANGE, 1.3, 20) end
	plate(S, "ВНИЗУ ВОДА", P * CF(-19.62, 6.4, -7.5) * yaw(90), 4, 0.9, C(150, 40, 32), C(232, 222, 196))

	-- дежурная: стол под окном, койка у перегородки, на столе журнал
	local desk = P * CF(-13.8, 0, 8.8)
	furn(S, "Desk", desk); put(S, "Chair", P * CF(-14, 0, 5.7) * yaw(6)); furn(S, "Radio", desk * CF(-2.8, 3, 0.3) * yaw(170), { solid = false }); furn(S, "Lantern", desk * CF(3, 3, 0.5), { solid = false }); den(S, "Mug", desk * CF(2, 3, -0.5), { solid = false }); furn(S, "Papers", desk * CF(-1, 3.02, -0.4) * yaw(20), { solid = false })
	H.Quest_yantar_log:PivotTo(desk * CF(0.6, 3.08, -0.3) * yaw(188))
	cot(S, P * CF(-15.6, 0, 3.2) * yaw(90)); furn(S, "Locker", P * CF(-10.4, 0, 2.5)); furn(S, "Can", P * CF(-18.9, 0, 5.4), { solid = false }); furn(S, "Can", P * CF(-18.5, 0, 6), { solid = false })
	put(S, "Blackboard", P * CF(-15.6, 4.6, 1.4), { scale = 0.8 }); do local c = p3(-13, HT - 0.4, 6) bulb(S, c.X, c.Y, c.Z, 4.4, WARM, 1.5, 22) end
	H.Loot_yantar_pump:PivotTo(P * CF(18.2, 0, 9.4) * yaw(-90) * CF(0, 0, 0))

	-- снаружи
	prop(S, "Transformer", P * CF(-25, -0.9, -5) * yaw(90)); for i = -1, 1 do rod(S, p3(-25, 5, -5 + i * 1.4), p3(-20.6, 9.4, -5 + i * 0.7), 0.14, M.Rubber, C(30, 30, 28)) end
	place(S, "PripRad", P * CF(25.4, -0.8, 9) * yaw(20), {}); furn(S, "Spool", P * CF(24.6, -0.8, -1) * yaw(30)); prop(S, "Barrel", P * CF(23.2, -0.8, 3.4), C(108, 82, 58)); prop(S, "WoodCrate", P * CF(-10, -0.8, 14.4) * yaw(10)); prop(S, "WoodCrate", P * CF(-10.4, 1.6, 14.4) * yaw(-20)); furn(S, "Rubble", P * CF(23, -0.9, 14) * yaw(40), { scale = 0.8 }); furn(S, "Sandbags", at(-641, 292, 168)); furn(S, "Pallets", P * CF(-15.6, -0.8, 14.2) * yaw(4))
	local sh = H.Shelter_YantarPump
	sh.CFrame, sh.Size = P * CF(0, 7, -0.5), V3(39, 14, 22)
end
task.wait()

-- ============================================================ 5. Лаборатория № 7: жилой отсек, рабочий зал, аппаратная
do
	local S = Instance.new("Model")
	S.Name = "LabRooms"
	S.Parent = A
	local function at2(x: number, y: number, z: number, deg: number?): CFrame return L * CF(x, y, z) * yaw(deg or 0) end
	local function w3(x: number, y: number, z: number): Vector3 return (L * CF(x, y, z)).Position end
	local PANEL, TRIM = C(168, 170, 154), C(150, 116, 58)
	-- перегородка по форме свода
	local function screen(x: number, dz: number, text: string, side: number)
		local cf = at2(x, 0, 9.2, 90)
		wall(S, cf, 18.4, 7.1, { { 9.2 - dz, 0, 4, 7.1 } }, PANEL, M.Plaster, 0.4)
		part(S, at2(x, 7.75, 0), V3(0.4, 1.3, 16.8), M.Plaster, PANEL, true); part(S, at2(x, 9.1, 0), V3(0.4, 1.5, 14.6), M.Plaster, PANEL, true)
		for _, s in { -1, 1 } do part(S, at2(x, 3.55, dz + s * 2), V3(0.7, 7.1, 0.3), M.CorrodedMetal, TRIM, false) end
		part(S, at2(x, 7.1, dz), V3(0.7, 0.3, 4.3), M.CorrodedMetal, TRIM, false)
		part(S, at2(x, 2.2, 0), V3(0.44, 0.12, 0.1), M.Metal, TRIM, false)
		plate(S, text, at2(x + side * 0.24, 8, dz, side * 90), 4.6, 0.8)
	end
	screen(-12, 1, "ЖИЛОЙ ОТСЕК", 1); screen(8, 0.6, "АППАРАТНАЯ", -1)
	-- жилой отсек: койки в два яруса
	for _, s in { -1, 1 } do
		local cf = at2(-17.3, 0, s * 5.2)
		cot(S, cf); cot(S, cf * CF(0, 4, 0), false)
		for _, a in { -1.6, 1.6 } do for _, q in { -3.4, 3.4 } do part(S, cf * CF(a, 2.6, q), V3(0.2, 5.2, 0.2), M.CorrodedMetal, C(84, 88, 80), false) end end
		furn(S, "Locker", at2(-13.5, 0, s * 7.8, if s < 0 then 0 else 180))
	end
	prop(S, "ArmyCrate", at2(-18.1, 0, 0, 90), C(92, 98, 76)); furn(S, "Lantern", at2(-18.2, 2.6, 0.6), { solid = false }); den(S, "Mug", at2(-17.8, 2.6, -0.6), { solid = false }); prop(S, "Backpack", at2(-14.6, 0, -5.4, 30))
	furn(S, "Guitar", at2(-13.1, 0, 5.2, -100) * CFrame.Angles(-0.2, 0, 0), { solid = false })
	tube(S, L.X - 15.6, L.Y + 9.7, L.Z, WARM, 1.1, 18, 90)
	-- рабочий зал
	put(S, "FumeHood", at2(-8.4, 0, -7.6)); put(S, "LabBench", at2(-1.2, 0, -7.6)); put(S, "Microscope", at2(-3, 3.1, -7.3)); put(S, "Glassware", at2(0.4, 3.1, -7.3)); put(S, "MedCabinet", at2(5.5, 0, -8.2))
	put(S, "LabBench", at2(3, 0, 7.6, 180)); put(S, "Scope", at2(4.8, 3.1, 7.3, 180)); put(S, "Terminal", at2(1.4, 3.1, 7.4, 180), { scale = 0.8 }); put(S, "Chair", at2(1.4, 0, 4.9)); put(S, "Chair", at2(-2.6, 0, -4.9, 176))
	exhibit(S, at2(-1.2, 0, 0.4, 90), "art_droplet")
	H.Loot_yantar_lab:PivotTo(at2(-3.2, 0, 7.8, 180))
	plate(S, "ПРОБЫ РУКАМИ НЕ БРАТЬ", at2(-1.2, 7.6, -9.1), 5.4, 0.7, C(150, 40, 32), C(232, 222, 196))
	tube(S, L.X - 7.6, L.Y + 9.7, L.Z - 1, COLD, 1.3, 22); tube(S, L.X + 2.6, L.Y + 9.7, L.Z + 1, COLD, 1.3, 22)
	-- аппаратная
	put(S, "Console", at2(13.9, 0, -7.3)); put(S, "Chair", at2(13.6, 0, -4, 180)); put(S, "Mainframe", at2(17.7, 0, 0, -90)); put(S, "Mainframe", at2(17.7, 0, 4.1, -90)); put(S, "Files", at2(18, 0, 7.8, 180))
	put(S, "Office", at2(12.8, 0, 7.7, 180)); put(S, "Chair", at2(12.6, 0, 5)); furn(S, "Radio", at2(10.8, 3, 7.9, 180), { solid = false }); put(S, "Blackboard", at2(8.3, 3, -5.4, 90), { scale = 0.85 })
	tube(S, L.X + 13.6, L.Y + 9.7, L.Z - 1, TEAL, 1.3, 20)
	-- трубы и кабели под сводом
	rod(S, w3(-19, 8.6, 6.7), w3(19, 8.6, 6.7), 0.7, M.Metal, C(150, 116, 58)); rod(S, w3(-19, 8.9, 5.7), w3(19, 8.9, 5.7), 0.35, M.Metal, C(120, 126, 98))
	for i = 0, 2 do rod(S, w3(-19, 9.3 - i * 0.24, -6.2 - i * 0.24), w3(19, 9.3 - i * 0.24, -6.2 - i * 0.24), 0.2, M.Rubber, C(38, 38, 36)) end
	-- тамбур: лавка, маски, обувь
	den(S, "Bench", at2(-11.1, 0, 13.6, 90), { solid = false })
	part(S, at2(-11.6, 6, 13.6), V3(0.2, 0.5, 6), M.WoodPlanks, WOOD, false)
	for i = -1, 1 do prop(S, "GasMask", at2(-11.2, 4.7, 13.6 + i * 1.9, 90), nil, false) end
	plate(S, "БЕЗ МАСКИ НЕ ВЫХОДИТЬ", at2(-11.68, 7, 13.6, 90), 4.6, 0.7, C(150, 40, 32), C(232, 222, 196))
	do local c = w3(-8, 7.4, 13.6) local q = part(S, CF(c), V3(1.6, 0.14, 0.5), M.Neon, C(226, 214, 184), false) q.CastShadow = false light(q, WARM, 1.1, 14) end
	do local c = w3(-8, 8, 17.5) cage(S, c.X, c.Y - 0.1, c.Z, 0, WARM, 1.5, 26) end
	local n = H.NpcSpawn_YantarLab
	n.CFrame = at2(-5.6, 2, 3.4)
	n:SetAttribute("PatrolRadius", 4)
end
task.wait()

-- ============================================================ 6. Двор и палатка
do
	local S = Instance.new("Model")
	S.Name = "Yard"
	S.Parent = A
	-- дизель под навесом и кабель к лаборатории
	local G = at(-671, 138)
	put(S, "Generator", G * CF(0, 0, 0.4)); part(S, G * CF(0, 0.05, 0), V3(13, 0.3, 8), M.Concrete, C(120, 118, 108), true)
	for _, x in { -6.4, 6.4 } do for _, z in { -4, 4 } do part(S, G * CF(x, 5 + (if z < 0 then 0.5 else 0), z), V3(0.5, if z < 0 then 11 else 10, 0.5), M.Wood, DARKWOOD, true) end end
	part(S, G * CF(0, 10.7, 0) * CFrame.Angles(0.11, 0, 0), V3(15, 0.25, 11), M.CorrodedMetal, C(118, 92, 74), true)
	for _, q in { { 0.5, 0.2, 3.4, 4, 0.2, 7 }, { 4, 0.2, 7, 11.2, 0.2, 7.4 }, { 11.2, 0.2, 7.4, 11.2, 4.6, 7.4 } } do rod(S, (G * CF(q[1], q[2], q[3])).Position, (G * CF(q[4], q[5], q[6])).Position, 0.28, M.Rubber, C(32, 32, 30)) end
	prop(S, "Barrel", G * CF(-8.4, -0.1, -2), C(112, 104, 60)); prop(S, "Barrel", G * CF(-8.6, -0.1, 0.6) * yaw(30), C(98, 92, 74)); prop(S, "Barrel", G * CF(-8.2, -0.1, 3) * yaw(70), C(118, 84, 56)); plate(S, "НЕ КУРИТЬ", G * CF(-6.4, 6, 4.32), 2.4, 0.9, C(150, 40, 32), C(232, 222, 196))
	light(part(S, G * CF(0, 9.6, 1), V3(0.3, 0.2, 0.3), M.Neon, WARM, false), WARM, 1.1, 18)
	-- полевой пост под сетью
	local N = at(-666, 166)
	place(S, "BaseNet", N, { scale = 0.72, tint = { Fabric = C(92, 92, 66) } })
	local t = N * CF(0, 0, -1)
	furn(S, "Desk", t); den(S, "Laptop", t * CF(-1.6, 3, 0) * yaw(180), { solid = false })
	furn(S, "Radio", t * CF(1.4, 3, 0.2), { solid = false }); furn(S, "Papers", t * CF(0, 3.02, 0.5) * yaw(30), { solid = false }); furn(S, "Case", t * CF(3, 3, -0.2) * yaw(20), { solid = false })
	put(S, "Chair", N * CF(-0.4, 0, 2.4) * yaw(184)); prop(S, "ArmyCrate", N * CF(5.6, 0, -2) * yaw(8), C(92, 98, 76)); prop(S, "ArmyCrate", N * CF(5.4, 2.6, -2.1) * yaw(-10), C(86, 92, 72)); furn(S, "Pallets", N * CF(-6, 0, -1) * yaw(86), { scale = 0.8 })
	-- антенна-тарелка
	local Q = at(-659, 130)
	part(S, Q * CF(0, 0.2, 0), V3(5, 0.8, 5), M.Concrete, C(124, 120, 112), true); rod(S, (Q * CF(0, 0.4, 0)).Position, (Q * CF(0, 5, 0)).Position, 0.7, M.CorrodedMetal, RUST, true)
	furn(S, "Dish", Q * CF(0, 1.8, 0) * yaw(60) * CFrame.Angles(0, 0, 0.5), { scale = 0.34, solid = false, tint = { Metal = C(176, 176, 164) } })
	rod(S, (Q * CF(0, 1, 0)).Position, V3(-652, Q.Y + 11.6, 139), 0.16, M.Rubber, C(32, 32, 30))
	-- фургон, ящики с пробами, дезкамера у тамбура
	place(S, "BaseVan", at(-588, 165, 8), { tint = { Metal = C(168, 170, 158), Plastic = C(150, 116, 58) } })
	prop(S, "ArmyCrate", at(-616.4, 158.4, 6), C(92, 98, 76)); prop(S, "ArmyCrate", at(-616.2, 162, 88), C(86, 92, 72)); prop(S, "ArmyCrate", at(-616.3, 158.6, 0) + V3(0, 2.6, 0), C(98, 104, 82)); furn(S, "Case", at(-616.2, 162, 30) + V3(0, 2.6, 0), { solid = false })
	local D0 = at(-641.4, 167)
	for _, x in { -2, 2 } do part(S, D0 * CF(x, 4, 0), V3(0.35, 8, 0.35), M.CorrodedMetal, TINT.CorrodedMetal or RUST, true) end
	part(S, D0 * CF(0, 8, 0), V3(5, 0.35, 0.6), M.CorrodedMetal, RUST, false); for x = -1, 1 do rod(S, (D0 * CF(x, 7.9, 0)).Position, (D0 * CF(x, 7.2, 0)).Position, 0.4, M.Metal, C(140, 140, 130)) end
	part(S, D0 * CF(0, 0.1, 0), V3(5, 0.25, 4), M.DiamondPlate, C(96, 96, 92), true); prop(S, "Barrel", D0 * CF(3.4, 0, 0), C(112, 126, 120)); rod(S, (D0 * CF(3.4, 3.2, 0)).Position, (D0 * CF(2, 7.8, 0)).Position, 0.18, M.Rubber, C(32, 32, 30)); plate(S, "ДЕЗАКТИВАЦИЯ", D0 * CF(0, 9, 0.1), 4.6, 0.8)
	-- мешки, фонари, дрова
	furn(S, "Sandbags", at(-598, 177, 176)); furn(S, "Sandbags", at(-590.6, 176, 150)); furn(S, "Sandbags", at(-629, 178, 6)); furn(S, "Sandbags", at(-662, 178, 170)); furn(S, "Sandbags", at(-619.4, 166.2, 90), { scale = 0.9 })
	for _, q in { { -636, 177, 180 }, { -604, 161, 90 } } do
		local c = at(q[1], q[2], q[3])
		place(S, "Lamp", c * CF(0, -0.3, 0), { scale = 0.72 })
		light(part(S, c * CF(0, 14.9, 4.4), V3(0.9, 0.14, 0.5), M.Neon, C(255, 226, 180), false), WARM, 1.5, 34)
	end
	-- палатка: четыре койки, стол связи, ящики
	local E = A0.ArmyTent:GetPivot()
	for _, x in { -6.7, -2.5, 2.5, 6.7 } do cot(S, E * CF(x, 0.1, -6)) end
	furn(S, "Desk", E * CF(-6.8, 0.1, 3) * yaw(90)); den(S, "ArmyRadio", E * CF(-6.8, 3.1, 1.2) * yaw(90), { solid = false }); furn(S, "Lantern", E * CF(-6.6, 3.1, 4.6), { solid = false }); furn(S, "Papers", E * CF(-6.6, 3.12, 3) * yaw(70), { solid = false }); put(S, "Chair", E * CF(-3.9, 0.1, 3) * yaw(-90))
	prop(S, "ArmyCrate", E * CF(6.9, 0.1, 2.4) * yaw(90), C(92, 98, 76)); prop(S, "ArmyCrate", E * CF(6.9, 0.1, 6) * yaw(84), C(86, 92, 72)); prop(S, "Backpack", E * CF(4.6, 0.1, -1.6)); prop(S, "Backpack", E * CF(-4.6, 0.1, -1.6) * yaw(50))
	light(part(S, E * CF(1.2, 7.6, 1), V3(0.3, 0.2, 0.3), M.Neon, WARM, false), WARM, 1.3, 20)
end
task.wait()

-- ============================================================ 7. Камыш и бурьян у новой кромки
local count = 0
do
	local G = fresh(A, "Greenery")
	local REED = { C(146, 134, 82), C(124, 122, 70), C(108, 112, 62) }
	-- куст камыша: стебли от дна до высоты над водой, у части бурые початки
	local function reeds(x: number, z: number, h: number)
		local m = Instance.new("Model")
		m.Name = "Reeds"
		for k = 1, 10 do
			local px, pz = x + rng:NextNumber(-1.5, 1.5), z + rng:NextNumber(-1.5, 1.5)
			local y = ground(px, pz)
			local top = math.max(y, TOP) + h * rng:NextNumber(0.7, 1.1)
			local lean = CFrame.Angles(rng:NextNumber(-0.14, 0.14), rng:NextNumber(0, 6.28), rng:NextNumber(-0.14, 0.14))
			local cf = CF(px, y - 0.3, pz) * lean
			local len = top - y + 0.3
			local q = part(m, cf * CF(0, len / 2, 0), if k <= 3 then V3(0.1, len, 0.1) else V3(0.2, len, 0.04), M.Fabric, REED[rng:NextInteger(1, 3)], false)
			q.CastShadow = false
			if k <= 3 then
				local head = part(m, cf * CF(0, len - 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2), V3(0.8, 0.22, 0.22), M.Fabric, C(82, 56, 36), false)
				head.Shape, head.CastShadow = Enum.PartType.Cylinder, false
			end
		end
		m.Parent = G
	end
	for i = 1, 1700 do
		local x, z = rng:NextNumber(-700, -552), rng:NextNumber(178, 268)
		local e = edge(x, z)
		local clump = math.noise(x / 11, z / 11, 5)
		local away = math.abs(x + 648) > 5.4 or z > 214
		local pipes = z > 234 and x > -640 and x < -616
		if away and not pipes and e > 0.86 and e < 1.24 and ground(x, z) < 13 then
			local y = ground(x, z)
			if e < 1.05 then
				if clump > 0.02 and i % 4 == 0 then reeds(x, z, rng:NextNumber(2.6, 4.4)) count += 1 end
			elseif clump > -0.2 and free(x, y + 0.6, z, 0.7) then
				plant(G, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(1, 1.9), rng, REED[rng:NextInteger(1, 3)])
				count += 1
			end
		end
		if i % 60 == 0 then task.wait() end
	end
	for i = 1, 12 do -- утонувший лес
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(0.55, 0.96)
		local x, z = LX + math.cos(a) * RX * d, LZ + math.sin(a) * RZ * d
		if edge(x, z) < 1 and math.abs(x + 650) > 9 and (V3(x, 0, z) - V3(-667, 0, 229)).Magnitude > 17 and (V3(x, 0, z) - V3(-607, 0, 224)).Magnitude > 12 and not (z > 232 and x > -642 and x < -614) then plant(G, "Dead" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.5, 0.85), rng) count += 1 end
	end
end
return ("Лагерь: растений %d, деталей %d"):format(count, #A:GetDescendants())
