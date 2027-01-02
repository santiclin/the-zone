-- ART:under_agroprom_deep
-- Коллектор под НИИ «Колос», ярусы Б и В (подземелья больше в 3 раза, решение владельца 02.01.2027). Верхний ярус ставит under_agroprom.luau.
-- Б (-114): круглая шахта с винтовой лестницей, главный тоннель с водой, водосборник, караулка гарнизона, склад, насосная, диспетчерская, затвор.
-- В (-154): затопленный резервуар с колоннами и мостками, фильтровальная, убежище группы Стрелка, лаз наверх в его нору.
-- Запуск: Edit, world_kit + lab_kit + этот скрипт, после under_agroprom.luau и hatches.luau. Можно повторять.
local CO = WORLD.Regions.InstituteCollector
local g = fresh(CO, "Deep")
local G = hooks("InstituteCollector")
local A = CO.Architecture
local ID = "institute_collector"
G:SetAttribute("RegionId", ID)
local OX, OZ = -440, -370
local YA, YB, YC = -74.2, -114.2, -154.2
local rng = Random.new(77)
local area = 0
local function P(x: number, y: number, z: number, deg: number?): CFrame return CF(OX + x, y, OZ + z) * yaw(deg or 0) end
local function D(x: number, z: number, axis: string, kind: string, o: any?): Door return door(OX + x, OZ + z, axis, kind, o) end
local function R(y: number, doors: { Door }, x0: number, z0: number, x1: number, z1: number, h: number, style: string, name: string, o: any?): any
	local opt = o or {}
	opt.name = name
	area += (x1 - x0) * (z1 - z0)
	return room(g, y, doors, OX + x0, OZ + z0, OX + x1, OZ + z1, h, style, opt)
end
local function lamp(kind: string, x: number, y: number, z: number, color: Color3, b: number, range: number, turn: number?)
	if kind == "tube" then tube(g, OX + x, y, OZ + z, color, b, range, turn) elseif kind == "bulb" then bulb(g, OX + x, y, OZ + z, turn or 3, color, b, range) else cage(g, OX + x, y, OZ + z, turn or 0, color, b, range) end
end
local function sign(text: string, x: number, y: number, z: number, deg: number, w: number, h: number?, red: boolean?)
	plate(g, text, P(x, y, z, deg), w, h or 0.9, if red then C(150, 40, 32) else C(150, 132, 74), if red then C(232, 222, 196) else C(28, 26, 22))
end
local function pipe(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, d: number, color: Color3?, solid: boolean?) rod(g, P(x0, y0, z0).Position, P(x1, y1, z1).Position, d, M.CorrodedMetal, color or C(112, 84, 64), solid) end
local function block(x: number, y: number, z: number, sx: number, sy: number, sz: number, mat: Enum.Material, color: Color3, deg: number?) return part(g, P(x, y + sy / 2, z, deg), V3(sx, sy, sz), mat, color, true) end
-- перегородки: вдоль X от x0 и вдоль Z от z1 вниз; проёмы { центр от начала, ширина }
local function partX(y: number, x0: number, x1: number, z: number, h: number, gaps: { { number } }, color: Color3)
	local holes = {}
	for _, q in gaps do table.insert(holes, { q[1], q[3] or 0, q[2], q[4] or 8.4 }) end
	wall(g, P(x0, y, z), x1 - x0, h, holes, color, M.Plaster, 0.7)
end
local function partZ(y: number, x: number, z0: number, z1: number, h: number, gaps: { { number } }, color: Color3)
	local holes = {}
	for _, q in gaps do table.insert(holes, { q[1], 0, q[2], 8.4 }) end
	wall(g, P(x, y, z1, 90), z1 - z0, h, holes, color, M.Plaster, 0.7)
end
local function glass(x: number, y: number, z: number, w: number, h: number, deg: number, broken: boolean?)
	if not broken then
		local p = part(g, P(x, y + h / 2, z, deg), V3(w, h, 0.14), M.Glass, C(150, 176, 170), true)
		p.Transparency, p.CastShadow = 0.7, false
	end
	for i = 0, math.max(1, math.floor(w / 5)) do local u = -w / 2 + i * w / math.max(1, math.floor(w / 5)); part(g, P(x, y + h / 2, z, deg) * CF(u, 0, 0), V3(0.3, h, 0.5), M.CorrodedMetal, C(104, 86, 72), false) end
	for _, v in { 0, h } do part(g, P(x, y + v, z, deg), V3(w, 0.3, 0.6), M.CorrodedMetal, C(104, 86, 72), false) end
end

-- лестничная клетка 24 x 16: пять маршей по 8 вниз (как в Х-16). flip: верхняя площадка у стены +X
local function well(x0: number, z0: number, top: number, h: number, doors: { Door }, flip: boolean, name: string)
	local bottom = top - 40
	R(bottom, doors, x0, z0, x0 + 24, z0 + 16, 40 + h, "concrete", name, { noPipe = true })
	local cx, cz, s = x0 + 12, z0 + 8, if flip then -1 else 1
	local STEP, DARK = C(118, 116, 108), C(96, 96, 90)
	part(g, P(cx, bottom + 20, cz), V3(12, 40, 0.6), M.Concrete, C(128, 126, 116), true)
	part(g, P(cx - s * 8.6, top - 0.4, cz), V3(5.2, 0.8, 14.4), M.Concrete, DARK, true).Name = "Landing"
	for i = 1, 5 do
		local dir, lane = if i % 2 == 1 then s else -s, if i % 2 == 1 then -1 else 1
		local y, z = top - 8 * i, cz + lane * 3.75
		for k = 0, 7 do part(g, P(cx + dir * (-6 + 1.5 * (k + 0.5)), y + 8 - k - 1.5, z), V3(1.5, 1, 6.9), M.Concrete, STEP, false) end
		local a, b = P(cx - dir * 6, y + 8 - 0.5, z).Position, P(cx + dir * 6, y - 0.5, z).Position
		local ramp = part(g, CFrame.lookAt((a + b) / 2, b) * CF(0, 0.25, 0), V3(6.9, 0.5, (b - a).Magnitude + 0.5), M.Concrete, STEP, true)
		ramp.Transparency, ramp.CastShadow, ramp.Name = 1, false, "Ramp"
		part(g, CFrame.lookAt((a + b) / 2, b) * CF(0, -1.1, 0), V3(6.9, 0.5, (b - a).Magnitude), M.Concrete, DARK, false).Name = "Under"
		if i < 5 then part(g, P(cx + dir * 8.6, y - 0.4, cz), V3(5.2, 0.8, 14.4), M.Concrete, DARK, true).Name = "Landing" end
		cage(g, OX + cx + dir * 11, y + 6.6, OZ + cz, if dir > 0 then -90 else 90, if i == 3 then RED else ORANGE, 1.4, 24)
		sign(if i < 5 then "-" .. tostring(i) else "НИЗ", cx + dir * 11.1, y + 9, cz, if dir > 0 then -90 else 90, 1.8, 1)
	end
	for _, v in { 1.8, 3.4 } do rod(g, P(cx - s * 6.1, top + v, cz + 0.4).Position, P(cx - s * 6.1, top + v, cz + 7.1).Position, 0.25, M.CorrodedMetal, C(112, 84, 64), true) end
	for _, z in { 0.5, 3.8, 7 } do rod(g, P(cx - s * 6.1, top, cz + z).Position, P(cx - s * 6.1, top + 3.5, cz + z).Position, 0.25, M.CorrodedMetal, C(112, 84, 64), true) end
end

local RUST, BRICKS, WET = C(112, 84, 64), C(126, 84, 68), C(30, 40, 36)
local function water(x0: number, z0: number, x1: number, z1: number, y: number, clear: number?)
	local w = part(g, P((x0 + x1) / 2, y - 0.05, (z0 + z1) / 2), V3(x1 - x0, 0.1, z1 - z0), M.SmoothPlastic, WET, false)
	w.Name, w.Transparency, w.Reflectance, w.CastShadow = "Water", clear or 0.22, 0.08, false
end
local function slab(x0: number, z0: number, x1: number, z1: number, top: number, t: number, color: Color3, mat: Enum.Material?): Part
	local p = part(g, P((x0 + x1) / 2, top - t / 2, (z0 + z1) / 2), V3(x1 - x0, t, z1 - z0), mat or M.Concrete, color, true)
	p.Name = "Floor"
	return p
end

-- ============================================================ Ярус А: насосная получает дверь к шахте
do
	local old = A:FindFirstChild("Pumps")
	if old then old:Destroy() end
	local S = { D(-54, 0, "x", "none", { w = 7.4, h = 8.6 }), D(-90, 0, "x", "steel") }
	room(g, YA, S, OX - 90, OZ - 20, OX - 54, OZ + 20, 14, "steel", { name = "PumpsTop" })
	doorway(g, S[2], YA)
	sign("К ГЛАВНОМУ ТОННЕЛЮ", -89, YA + 9.4, 0, 90, 5)
end

-- ============================================================ Круглая шахта: винтовая лестница на 40 вниз вдоль стены
local SX, SR = -108, 14
do
	drum(g, OX + SX, OZ, YB, SR, 52, { [0] = { { 4.7, 8.2, 0 }, { 4.7, 8.2, 40 } } }, M.Brick, C(118, 82, 68))
	area += math.pi * SR * SR
	for _, y in { YA, YB } do -- переход от двери к шахте
		part(g, P(-92, y - 0.5, 0), V3(3.4, 1, 6.4), M.Concrete, C(96, 94, 88), true); part(g, P(-92, y + 8.7, 0), V3(3.4, 1, 6.4), M.Concrete, C(70, 70, 66), true)
		for _, s in { -1, 1 } do part(g, P(-92, y + 4.1, s * 2.75), V3(3.4, 8.4, 0.8), M.Concrete, C(104, 100, 92), true) end
	end
	local N, TURN, FROM = 80, 680, 16
	local function at(i: number, r: number, up: number): Vector3
		local t = math.rad(FROM + i * TURN / N)
		return P(SX + math.cos(t) * r, YA - i * 0.5 + up, math.sin(t) * r).Position
	end
	local function rail(a: Vector3, b: Vector3, post: boolean)
		for _, v in { 1.8, 3.4 } do rod(g, a + V3(0, v, 0), b + V3(0, v, 0), 0.24, M.CorrodedMetal, RUST) end
		if post then rod(g, a, a + V3(0, 3.5, 0), 0.26, M.CorrodedMetal, RUST) end
		local m = (a + b) / 2
		local w = part(g, CFrame.lookAt(m, V3(b.X, m.Y, b.Z)) * CF(0, 1.9, 0), V3(0.3, 4.6, (b - a).Magnitude), M.Metal, RUST, true)
		w.Name, w.Transparency, w.CastShadow = "Guard", 1, false
	end
	part(g, P(SX + 11.2, YA - 0.45, 0), V3(6.8, 0.9, 7), M.DiamondPlate, C(92, 92, 86), true).Name = "Landing"
	for i = 1, N - 1 do
		local t = math.rad(FROM + (i - 0.5) * TURN / N)
		local s = part(g, P(SX + math.cos(t) * 11.1, YA - i * 0.5 - 0.45, math.sin(t) * 11.1) * CFrame.Angles(0, -t, 0), V3(6.6, 0.9, 2.3), M.Concrete, if i % 2 == 0 then C(118, 114, 104) else C(110, 106, 98), true)
		s.Name, s.CastShadow = "Step", i % 4 == 0
	end
	for i = 0, N - 8, 4 do rail(at(i, 8.1, 0), at(i + 4, 8.1, 0), true) end
	local c0, c1, c2 = P(SX + 7.9, YA, 3.2).Position, P(SX + 7.9, YA, -3.4).Position, P(SX + 13.6, YA, -3.4).Position
	rail(c0, c1, true); rail(c1, c2, true)
	-- дно: колодец с водой, сверху три лампы на длинных проводах
	for i = 0, 11 do
		local t = i * math.pi / 6
		part(g, P(SX + math.cos(t) * 5, YB + 0.7, math.sin(t) * 5) * CFrame.Angles(0, -t, 0), V3(0.9, 1.4, 2.75), M.Brick, BRICKS, true)
	end
	local pool = rod(g, P(SX, YB + 0.02, 0).Position, P(SX, YB + 0.9, 0).Position, 9.4, M.SmoothPlastic, WET); pool.Name, pool.Reflectance = "Water", 0.08
	for i, q in { { 2, 1, 14 }, { -2.4, 2, 27 }, { 0.6, -2.6, 41 } } do bulb(g, OX + SX + q[1], YB + 52, OZ + q[2], q[3], if i == 2 then TEAL else WARM, 1.9, 34) end
	for _, q in { { 100, 1.5 }, { 110, 0.8 }, { 250, 1.5 } } do local t = math.rad(q[1]); pipe(SX + math.cos(t) * 7.1, YB, math.sin(t) * 7.1, SX + math.cos(t) * 7.1, YB + 52, math.sin(t) * 7.1, q[2], RUST, true) end
	for _, k in { 6, 19, 32, 45, 58, 71 } do -- фонари вдоль спуска
		local t = math.rad(FROM + k * TURN / N)
		cage(g, OX + SX + math.cos(t) * 13.9, YA - k * 0.5 + 6.6, OZ + math.sin(t) * 13.9, -math.deg(t) - 90, if k == 45 then RED else ORANGE, 1.7, 24)
	end
	sign("ЯРУС Б · ГЛАВНЫЙ ТОННЕЛЬ", SX + 13.4, YB + 9.6, 0, -90, 5.4, 1)
	furn(g, "Rubble", P(SX - 9, YB - 0.15, 7, 40), { solid = false, scale = 0.6 }); body(g, "NPCModels", "Drifter_Green", P(SX - 4, YB + 0.9, -9.6) * CFrame.Angles(-math.pi / 2, 0, 1.1))
end
task.wait()

-- ============================================================ Ярус Б
local ARCH = { w = 18.4, h = 17.4 }
local B = {
	D(-42, 0, "x", "none", ARCH), D(-6, 0, "x", "none", ARCH), D(42, 0, "x", "none", ARCH),
	D(-24, 18, "z", "steel"), D(-24, -18, "z", "gate", { flip = true }), D(-42, 32, "x", "steel", { flip = true }), D(2, -58, "x", "steel"),
}
for _, d in B do doorway(g, d, YB) end
-- большой свод: те же кирпичные кольца вдвое крупнее, вдоль X; посередине жёлоб с водой
local function big(x0: number, x1: number)
	local n = math.round((x1 - x0) / 16)
	local step = (x1 - x0) / n
	area += (x1 - x0) * 18.4
	for i = 1, n do
		local m = put(g, "Vault", P(x0 + (i - 0.5) * step, YB, 0, 90), { scale = 2 })
		for _, p in m:GetChildren() do if p:IsA("MeshPart") then p.Size += V3(0, 0, step - 16) end end
	end
	for _, s in { -1, 1 } do slab(x0, if s < 0 then -10.4 else 3, x1, if s < 0 then -3 else 10.4, YB, 1.4, C(98, 94, 84)) end
	slab(x0, -3, x1, 3, YB - 0.8, 0.8, C(64, 64, 56)); water(x0, -3, x1, 3, YB - 0.3)
	for _, x in { x0, x1 } do -- углы прямого проёма вокруг арки
		if x ~= -90 then
			for _, s in { -1, 1 } do for _, a in { 22, 40, 58, 74 } do
				local t = math.rad(a)
				part(g, P(x, YB + 8.3 + math.sin(t) * 11.3, s * math.cos(t) * 11.3) * CFrame.Angles(-s * t, 0, 0), V3(1.9, 5, 3.8), M.Brick, BRICKS, false)
			end end
		end
	end
	for x = x0 + 12, x1 - 6, 24 do bulb(g, OX + x, YB + 17.4, OZ, 5, WARM, 1.9, 34) end
	part(g, P((x0 + x1) / 2, YB + 20.6, 0), V3(x1 - x0, 1, 24), M.Concrete, C(58, 56, 52), true).Name = "Cover"
end
do
	local Y = YB
	big(-90, -42)
	wall(g, P(-90, Y, 11.5, 90), 23, 20, { { 11.5, 0, 4.7, 8.2 } }, BRICKS, M.Brick, 0.8); doorway(g, D(-90, 0, "x", "steel"), Y)
	pipe(-89, Y + 2.4, 7.6, -42, Y + 2.4, 7.6, 2.2, RUST, true); pipe(-89, Y + 4.4, 8.2, -42, Y + 4.4, 8.2, 0.9, C(108, 116, 106)); for x = -84, -46, 12 do block(x, Y, 7.6, 1, 1.5, 2.6, M.Concrete, C(96, 94, 88)) end
	for i, x in { -82, -66, -50 } do lamp("cage", x, Y + 9, -9, if i == 2 then TEAL else ORANGE, 1.9, 26, 0) end
	for _, x in { -74, -56 } do local b = put(g, "Grating", P(x, Y + 0.16, 0, 90), { scale = 1.6, solid = false }); b.Name = "Bridge" end
	prop(g, "WoodCrate", P(-70, Y, -7.4, 12)); prop(g, "Barrel", P(-67.4, Y, -7.8)); furn(g, "Rubble", P(-58, Y - 0.15, -7, 80), { solid = false, scale = 0.7 }); furn(g, "Rubble", P(-80, Y - 0.15, -7.6, 10), { solid = false, scale = 0.5 })
	sign("ВОДОСБОРНИК  60 м", -76, Y + 6.4, -8.8, 0, 6, 1)

	big(-6, 42)
	pipe(-5, Y + 2.4, -7.6, 41, Y + 2.4, -7.6, 2.2, RUST, true); for x = 0, 36, 12 do block(x, Y, -7.6, 1, 1.5, 2.6, M.Concrete, C(96, 94, 88)) end
	for i, x in { 4, 20, 36 } do lamp("cage", x, Y + 9, 9, if i == 2 then RED else ORANGE, if i == 2 then 1.5 else 1.9, 26, 180) end
	for i, q in { { 12, 6.4, 1 }, { 16, 7.4, 1.2 }, { 21, 6, 0.9 }, { 24, 7.8, 0.7 }, { 15, 4.4, 0.6 } } do furn(g, "Rubble", P(q[1], Y - 0.15, q[2], i * 70), { solid = false, scale = q[3] }) end -- осыпь под проломом в своде
	for i, q in { { 14, 2, 6.4, 3.4, 20 }, { 19, 1.4, 7.4, 4.2, -35 }, { 17, 3.4, 8, 2.8, 60 } } do part(g, P(q[1], Y + q[2], q[3], q[5]) * CFrame.Angles(0.4 * i, 0, 0.3), V3(q[4], 1.1, 2.4), M.Concrete, C(112, 108, 100), true) end
	local gr = put(g, "Grating", P(30, Y + 0.16, 0, 90), { scale = 1.6, solid = false }); gr.Name = "Bridge"
	body(g, "NPCModels", "Military_Trooper", P(27, Y + 0.9, 6.4) * CFrame.Angles(-math.pi / 2, 0, 0.7)); sign("ЗАТВОР № 2", 8, Y + 6.4, 8.8, 180, 4, 1)

	-- водосборник: перекрёсток, под решёткой шумит вода
	local j = R(Y, B, -42, -18, -6, 18, 20, "brick", "Junction", { noPipe = true })
	for _, x in { -37, -11 } do for _, z in { -13.5, 13.5 } do block(x, Y, z, 3.4, 20, 3.4, M.Brick, BRICKS); block(x, Y, z, 4.4, 1.4, 4.4, M.Concrete, C(96, 92, 84)) end end
	local hole = part(g, P(-24, Y + 0.03, 0), V3(11, 0.06, 11), M.Slate, C(10, 14, 14), false); hole.CastShadow = false
	for i = 0, 2 do put(g, "Grating", P(-24, Y + 0.12, -3.7 + i * 3.7), { scale = 1.25, solid = false }) end
	local deep = part(g, P(-24, Y + 0.3, 0), V3(0.3, 0.1, 0.3), M.Neon, TEAL, false); deep.Transparency = 1; light(deep, TEAL, 1.6, 24, 0.15)
	for i = 0, 3 do part(g, P(-24, Y + 0.16, 0, i * 90) * CF(0, 0, 5.7), V3(11.8, 0.32, 0.5), M.CorrodedMetal, RUST, false) end
	furn(g, "Sandbags", P(-32, Y, 12, 200)); furn(g, "Sandbags", P(-16, Y, -11.6, 20)); put(g, "Fusebox", P(-6.9, Y + 1.8, 14, -90)); prop(g, "ArmyCrate", P(-38, Y, 9.6, 8))
	pipe(-41, Y + 14.5, -15, -7, Y + 14.5, -15, 1.8); pipe(-30, Y + 14.5, -15, -30, Y + 20, -15, 1.2)
	sign("КАРАУЛ", -24, Y + 9.6, 17.1, 180, 3.4); sign("НАСОСНАЯ 2-го ПОДЪЁМА", -24, Y + 11, -17.1, 0, 7, 1.1); sign("ШАХТА", -41.1, Y + 18.6, 0, 90, 3.2); sign("ЗАТВОР № 2", -6.9, Y + 18.6, 0, -90, 4)
	lamp("bulb", -24, Y + 20, 10, WARM, 2, 36, 6); lamp("bulb", -24, Y + 20, -10, ORANGE, 1.5, 32, 7); litter(g, j, rng, { rubble = 4, puddle = 3, paper = 2 })
	task.wait()

	-- караулка
	local gu = R(Y, B, -42, 18, -6, 46, 11, "concrete", "Guardroom")
	for i = 0, 2 do furn(g, "Bed", P(-38 + i * 6, Y, 41, 180)); furn(g, "Locker", P(-35 + i * 6, Y, 44.2, 180)) end
	furn(g, "Desk", P(-12, Y, 28, -90)); den(g, "ArmyRadio", P(-12, Y + 3, 29.4, -90), { solid = false }); den(g, "Mug", P(-12.4, Y + 3, 26.4), { solid = false }); put(g, "Chair", P(-15.4, Y, 28, 90)); put(g, "Blackboard", P(-6.9, Y + 3.8, 28, -90))
	den(g, "Bench", P(-20, Y, 38, 90)); prop(g, "ArmyCrate", P(-10, Y, 42.6, 6)); prop(g, "ArmyCrate", P(-10, Y + 2.6, 42.6, -9)); prop(g, "ArmyCrate", P(-13.4, Y, 43, 2)); furn(g, "Can", P(-19, Y, 34), { solid = false }); furn(g, "Lantern", P(-10, Y + 5.2, 42.4), { solid = false })
	sign("ПОСТ 2. ГАРНИЗОН", -24, Y + 9.4, 18.9, 0, 5); lamp("bulb", -14, Y + 11, 28, WARM, 1.8, 28, 2.8); lamp("bulb", -33, Y + 11, 36, WARM, 1.3, 26, 2.8); litter(g, gu, rng, { paper = 4, rubble = 1 })

	-- склад
	local st = R(Y, B, -74, 18, -42, 46, 11, "dark", "Depot")
	for i = 0, 2 do put(g, "Shelving", P(-67 + i * 8, Y, 25, 180)); if i < 2 then put(g, "Shelving", P(-66 + i * 7, Y, 43.8, 180)) end end
	furn(g, "Pallets", P(-70, Y, 32, 90)); prop(g, "WoodCrateIron", P(-46, Y, 42.6, 10)); prop(g, "WoodCrateIron", P(-46, Y + 2.4, 42.6, -6)); prop(g, "WoodCrate", P(-46.4, Y, 22, 14)); prop(g, "Barrel", P(-71, Y, 43)); prop(g, "Barrel", P(-71.2, Y, 40.4, 30)); furn(g, "Spool", P(-53, Y, 32, 20))
	sign("СКЛАД", -41.1, Y + 9.2, 32, 90, 2.8); lamp("tube", -58, Y + 11, 32, COLD, 1.3, 28, 0); litter(g, st, rng, { rubble = 3, paper = 3, puddle = 1 })

	-- насосная второго подъёма: четыре машины в два человеческих роста
	local WIN = { { "x", OX + 2, OZ - 45, 12, 3.2, 5 } }
	local pu = R(Y, B, -50, -64, 2, -18, 18, "steel", "PumpHall", { noPipe = true, windows = WIN })
	for i, q in { { -38, -32 }, { -10, -32 }, { -38, -48 }, { -10, -48 } } do
		local x, z = q[1], q[2]
		block(x, Y, z, 16, 0.8, 8, M.Concrete, C(104, 100, 90)); put(g, "Pump", P(x, Y + 0.8, z, if i % 2 == 0 then 180 else 0), { scale = 1.9 })
		local up = if i % 2 == 0 then x + 2.5 else x - 2.5
		pipe(up, Y + 12.6, z, up, Y + 15, z, 1.8); pipe(up, Y + 15, z, up, Y + 15, -63.2, 1.8); sign("Н-" .. tostring(i), x, Y + 1.9, z + 4.06, 0, 1.6, 0.9)
		if i == 3 then lamp("cage", x, Y + 7, -63.1, RED, 1.4, 22, 0) end
	end
	for _, x in { -46, -24, -2 } do pipe(x, Y, -62, x, Y + 18, -62, 1.3, C(108, 116, 106), true) end
	for i = -2, 2 do part(g, P(-24, Y + 0.03, -40 + i * 7), V3(7, 0.06, 0.6), M.Concrete, C(168, 138, 52), false) end
	prop(g, "Barrel", P(-47, Y, -22)); prop(g, "Barrel", P(-44.6, Y, -21)); furn(g, "Locker", P(-3, Y, -20, 180)); furn(g, "Spool", P(-46, Y, -57, 70)); put(g, "Generator", P(-8, Y, -23.4))
	sign("РАБОТАТЬ В ПАРЕ", -24, Y + 11, -18.9, 180, 5, 1, true); lamp("bulb", -24, Y + 18, -30, WARM, 1.9, 36, 6); lamp("bulb", -24, Y + 18, -52, ORANGE, 1.5, 34, 6); litter(g, pu, rng, { puddle = 6, rubble = 4, liquid = C(26, 24, 20) })
	task.wait()

	-- диспетчерская: окно на машины, пульт затвора
	local di = R(Y, B, 2, -64, 34, -36, 11, "office", "Dispatch", { windows = WIN })
	glass(2, Y + 3.2, -45, 12, 5, 90); put(g, "Console", P(6, Y, -45, 90)); put(g, "Chair", P(9.6, Y, -45, -90)); put(g, "Console", P(20, Y, -61.4)); put(g, "Mainframe", P(31.6, Y, -58, -90)); put(g, "Mainframe", P(31.6, Y, -53.6, -90)); put(g, "Office", P(22, Y, -46, 200)); put(g, "Terminal", P(21, Y + 3, -46, 200), { scale = 0.85 }); put(g, "Chair", P(21, Y, -49.4, 10)); put(g, "Files", P(31.6, Y, -40, -90)); put(g, "Blackboard", P(14, Y + 3.8, -37, 180))
	body(g, "NPCModels", "Researcher_Scientist", P(15, Y + 0.9, -52) * CFrame.Angles(-math.pi / 2, 0, 2.2)); sign("ДИСПЕТЧЕРСКАЯ", 1.1, Y + 9.4, -58, -90, 4.4); sign("ЗАТВОР № 2", 20, Y + 7.4, -63.1, 0, 3.4, 0.8, true)
	lamp("bulb", 20, Y + 11, -50, WARM, 1.7, 30, 2.8); lamp("cage", 20, Y + 9, -63.1, RED, 1, 14, 0); litter(g, di, rng, { paper = 7, rubble = 1 })

	-- камера затвора: круглый щит в южной стене, трубы в восточной
	local sl = R(Y, B, 42, -20, 80, 20, 20, "concrete", "Sluice", { noPipe = true })
	for _, z in { -7, 2, 11 } do
		pipe(79.2, Y + 5.4, z, 74, Y + 5.4, z, 7, RUST, true); pipe(74.05, Y + 5.4, z, 73.9, Y + 5.4, z, 6, C(12, 14, 14)); pipe(75, Y + 5.4, z, 74.4, Y + 5.4, z, 7.8, C(92, 72, 58))
	end
	slab(70, -11, 79.2, 15, Y + 0.3, 0.3, C(70, 74, 66)); block(69.6, Y, 2, 0.8, 1.1, 26, M.Concrete, C(104, 102, 94)); water(70, -11, 79.2, 15, Y + 0.8)
	put(g, "Console", P(46, Y, 12, 90), { scale = 0.9 }); prop(g, "ArmyCrate", P(45, Y, -17, 8)); furn(g, "Sandbags", P(52, Y, 15, 180)); put(g, "Duct", P(61, Y + 16, 19, 180), { scale = 1.6 }); furn(g, "Rubble", P(58, Y - 0.15, -16, 20), { solid = false, scale = 0.6 })
	sign("НА ЯРУС В", 67.6, Y + 11.4, -18.9, 0, 4, 1.1); lamp("bulb", 58, Y + 20, 0, ORANGE, 2, 38, 6); lamp("cage", 61, Y + 9, -19.1, RED, 1.6, 22, 0); lamp("cage", 74, Y + 11.6, -19.1, RED, 1, 16, 0); litter(g, sl, rng, { puddle = 5, rubble = 4 })
end
-- щит затвора: диск на винтовых подъёмниках; s: в какую сторону лицом
local function shield(x: number, z: number, s: number)
	local y = YB + 4.7
	pipe(x, y, z, x, y, z + s * 0.9, 9, C(96, 88, 78), true); pipe(x, y, z + s * 0.9, x, y, z + s * 1.2, 7.4, C(118, 92, 70)); pipe(x, y, z + s * 1.2, x, y, z + s * 1.7, 1.6, C(70, 66, 60))
	for i = 0, 3 do part(g, P(x, y, z + s * 1.3) * CFrame.Angles(0, 0, i * math.pi / 4), V3(8.2, 0.5, 0.35), M.CorrodedMetal, C(84, 70, 60), false) end
	for i = 0, 11 do local t = i * math.pi / 6; pipe(x + math.cos(t) * 4.1, y + math.sin(t) * 4.1, z + s * 0.8, x + math.cos(t) * 4.1, y + math.sin(t) * 4.1, z + s * 1.1, 0.5, C(70, 66, 60)) end
end
shield(67.6, -19.2, 1); shield(67.6, -20.8, -1)
for _, x in { 62.6, 72.6 } do pipe(x, YB, -18.6, x, YB + 13, -18.6, 0.7, C(108, 116, 106), true); block(x, YB + 13, -18.4, 2, 1.8, 1.8, M.CorrodedMetal, C(104, 82, 64)) end
well(49, -36, YB, 11, { D(49, -30, "x", "steel") }, true, "StairBC")
task.wait()

-- ============================================================ Ярус В
local V = { D(49, -30, "x", "steel", { flip = true }), D(36, -30, "x", "frame"), D(-36, 0, "x", "gate", { flip = true }), D(-16, -36, "z", "steel", { flip = true }), D(-62, 20, "z", "steel") }
for _, d in V do doorway(g, d, YC) end
do
	local Y = YC
	local ov = R(Y, V, 36, -36, 49, -24, 11, "brick", "Overflow")
	lamp("cage", 42, Y + 7.6, -24.9, ORANGE, 1.4, 20, 180); sign("РЕЗЕРВУАР", 42, Y + 9.4, -24.9, 180, 3.4); litter(g, ov, rng, { puddle = 2, rubble = 2 })

	-- резервуар: пол ниже мостков на 3, вода по пояс, под водой ток
	local W = { D(36, -30, "x", "frame", { up = 3 }), D(-36, 0, "x", "gate", { up = 3 }), D(-16, -36, "z", "steel", { up = 3 }) }
	R(Y - 3, W, -36, -36, 36, 20, 23, "brick", "Cistern", { noPipe = true })
	water(-35.2, -35.2, 35.2, 19.2, Y - 0.9, 0.3)
	for _, x in { -24, -8, 8, 24 } do for _, z in { -24, -8, 8 } do
		block(x, Y - 3, z, 2.8, 23, 2.8, M.Brick, BRICKS); block(x, Y - 3, z, 3.8, 2.6, 3.8, M.Concrete, C(92, 90, 80)); block(x, Y + 12.4, z, 3.8, 0.8, 3.8, M.Concrete, C(104, 100, 90))
		if x < 24 then
			part(g, P(x + 8, Y + 18.4, z), V3(13.2, 3.2, 2), M.Brick, C(112, 76, 62), false)
			for _, s in { -1, 1 } do part(g, P(x + 8 + s * 5, Y + 15.2, z) * CFrame.Angles(0, 0, -s * math.rad(52)), V3(6.4, 1.6, 2), M.Brick, C(112, 76, 62), false) end -- подпруги арки
		end
		if z < 8 then
			part(g, P(x, Y + 18.4, z + 8), V3(2, 3.2, 13.2), M.Brick, C(108, 74, 60), false)
			for _, s in { -1, 1 } do part(g, P(x, Y + 15.2, z + 8 + s * 5) * CFrame.Angles(s * math.rad(52), 0, 0), V3(2, 1.6, 6.4), M.Brick, C(108, 74, 60), false) end
		end
	end end
	-- мостки: настил на бетонных быках
	local function walk(x0: number, z0: number, x1: number, z1: number)
		local long = x1 - x0 > z1 - z0
		slab(x0, z0, x1, z1, Y - 0.25, 0.7, C(104, 100, 90))
		local L = if long then x1 - x0 else z1 - z0
		local n = math.floor(L / 1.5)
		for i = 0, n - 1 do
			if rng:NextNumber() > 0.1 then
				local u = (i + 0.5) * L / n
				local p = part(g, if long then P(x0 + u, Y - 0.12, (z0 + z1) / 2, rng:NextNumber(-2, 2)) else P((x0 + x1) / 2, Y - 0.12, z0 + u, rng:NextNumber(-2, 2)), if long then V3(1.3, 0.24, z1 - z0 + 0.3) else V3(x1 - x0 + 0.3, 0.24, 1.3), M.WoodPlanks, C(104, 82, 60):Lerp(C(70, 58, 46), rng:NextNumber()), true)
				p.CastShadow = false
			end
		end
		for u = 3, L - 2, 8 do local x, z = if long then x0 + u else (x0 + x1) / 2, if long then (z0 + z1) / 2 else z0 + u; block(x, Y - 3, z, 1.6, 2.2, 1.6, M.Concrete, C(84, 84, 74)) end
	end
	walk(13.5, -32.5, 35.2, -27.5); walk(13.5, -27.5, 18.5, 11.5); walk(-18.5, 11.5, 18.5, 16.5); walk(-18.5, -35.2, -13.5, 11.5); walk(-35.2, -2.5, -18.5, 2.5); walk(5, -2.5, 13.5, 2.5); walk(-13.5, -2.5, -5, 2.5)
	walk(24, 9, 34, 18); walk(18.5, 12.6, 24, 15) -- островок с ящиком
	-- сходни в воду: { x, z, поворот }, верх у настила
	for _, q in { { 2.2, 0, 90 }, { -2.2, 0, -90 }, { 29, 6.1, 0 }, { -21.2, -20, 90 }, { 21.3, -14, -90 } } do
		local s = part(g, P(q[1], Y - 1.75, q[2], q[3]) * CFrame.Angles(math.rad(-28), 0, 0), V3(4, 0.5, 6.4), M.WoodPlanks, C(92, 74, 56), true)
		s.Name = "Ramp"
	end
	for _, q in { { 24, -27.2, 0 }, { 13.3, -20, 90 }, { 0, 16.6, 0 }, { -8, 16.6, 0 }, { -18.7, 7, 90 }, { -13.3, -27, 90 } } do put(g, "Rail", P(q[1], Y, q[2], q[3])) end
	for _, q in { { -20, 1.6 }, { 4, 2.2 }, { 28, 1.6 } } do pipe(q[1], Y + 9, -35.2, q[1], Y + 9, -32.4, q[2] * 1.6, RUST); for k = 1, 6 do -- струи
		local x = q[1] + (k - 3.5) * q[2] * 0.2
		local f = rod(g, P(x, Y + 8.4, -32.3).Position, P(x + rng:NextNumber(-0.3, 0.3), Y - 0.9, -31.6 + rng:NextNumber(-0.3, 0.3)).Position, rng:NextNumber(0.12, 0.3), M.SmoothPlastic, C(150, 168, 164)); f.Transparency, f.CastShadow = 0.55, false
	end end -- вода льётся из труб
	body(g, "NPCModels", "Drifter_Raincoat", P(-5, Y - 0.9, -14) * CFrame.Angles(-math.pi / 2, 0, 0.5)); prop(g, "Barrel", P(30, Y - 1.9, -18) * CFrame.Angles(0, 0, 1.3), nil, false); prop(g, "Barrel", P(-28, Y - 1.9, 12) * CFrame.Angles(1.4, 0, 0), nil, false); prop(g, "WoodCrate", P(3, Y - 2.4, -28, 30), nil, false)
	sign("ОСТОРОЖНО: ТОК В ВОДЕ", 35.1, Y + 9.6, -30, -90, 6, 1.1, true); sign("ФИЛЬТРОВАЛЬНАЯ", -16, Y + 9.4, -35.1, 0, 4.6)
	for _, q in { { 24, -30, WARM, 1.6 }, { 16, -6, TEAL, 1.5 }, { 0, 14, ORANGE, 1.7 }, { -16, -16, TEAL, 1.5 }, { -28, 0, WARM, 1.9 }, { 29, 13, ORANGE, 1.1 } } do lamp("bulb", q[1], Y + 20, q[2], q[3], q[4], 32, 9) end
	task.wait()

	-- фильтровальная: баки под потолок
	local fi = R(Y, V, -36, -72, 16, -36, 15, "tile", "Filters", { noPipe = true })
	for i, q in { { -28, -62 }, { -12, -62 }, { 4, -62 }, { 7, -45 }, { -30, -45 } } do
		pipe(q[1], Y, q[2], q[1], Y + 11, q[2], 9, C(104, 108, 98), true); for _, v in { 0.5, 5.5, 10.6 } do pipe(q[1], Y + v - 0.3, q[2], q[1], Y + v + 0.3, q[2], 9.6, C(92, 72, 58)) end
		pipe(q[1], Y + 11, q[2], q[1], Y + 15, q[2], 1.6); pipe(q[1] + 3, Y + 1.6, q[2] + 4, q[1] + 3, Y + 1.6, q[2] + 6, 1, C(150, 40, 32)); pipe(q[1] + 3, Y, q[2] + 5.6, q[1] + 3, Y + 2, q[2] + 5.6, 1, C(150, 40, 32)); sign("Ф-" .. tostring(i), q[1], Y + 7, q[2] + 4.7, 0, 1.8)
	end
	put(g, "LabBench", P(-10, Y, -38.4, 180)); put(g, "Glassware", P(-10, Y + 3.1, -38.4, 180)); put(g, "Shelving", P(-4, Y, -37.8, 180)); put(g, "PipeRun", P(-35.1, Y + 7, -54, 90)); furn(g, "Locker", P(14.2, Y, -54, -90)); furn(g, "Locker", P(14.2, Y, -56.4, -90)); body(g, "NPCModels", "Military_Trooper", P(-20, Y + 0.9, -50) * CFrame.Angles(-math.pi / 2, 0, 2.6))
	lamp("bulb", -18, Y + 15, -50, ACID, 1.4, 34, 4); lamp("bulb", 2, Y + 15, -52, TEAL, 1.2, 30, 4); lamp("cage", -35.1, Y + 8, -52, ORANGE, 1.1, 18, 90); litter(g, fi, rng, { puddle = 7, liquid = C(66, 88, 44), shard = 26, rubble = 2 })

	-- убежище: три койки, три имени
	local sh = R(Y, V, -76, -14, -36, 20, 11, "brick", "Shelter")
	local PAINT = C(140, 128, 104)
	partZ(Y, -58, -13.2, 19.2, 10, { { 6, 4.6 }, { 25, 4.6 } }, PAINT); partX(Y, -75.2, -58.4, 4, 10, {}, PAINT)
	part(g, P(-47, Y + 0.03, 10), V3(13, 0.06, 10), M.Fabric, C(104, 46, 38), false); prop(g, "Armchair", P(-43, Y, 15.6, 200)); prop(g, "Armchair", P(-50.6, Y, 15, 160)); furn(g, "Spool", P(-47, Y, 10), { scale = 0.8 }); furn(g, "Lantern", P(-47, Y + 2.9, 10), { solid = false }); furn(g, "Guitar", P(-54.6, Y, 17.4, 30), { solid = false })
	put(g, "Shelving", P(-50, Y, -12.4)); put(g, "Shelving", P(-43.6, Y, -12.4)); prop(g, "ArmyCrate", P(-55.4, Y, -10.6, 86)); prop(g, "ArmyCrate", P(-55.4, Y + 2.6, -10.8, 98)); den(g, "Bench", P(-38, Y, 9.6, 90)); for i = 0, 3 do furn(g, "Can", P(-46 + i * 0.7, Y, 5.6 - i * 0.4), { solid = false }) end
	for i, who in { "СТРЕЛОК", "КЛЫК", "ПРИЗРАК" } do
		local z = 6.8 + (i - 1) * 5 -- изголовьем к западной стене, проход к лазу свободен
		if i == 1 then furn(g, "Mattress", P(-71.6, Y, z)) else furn(g, "Bed", P(-71.4, Y, z, 90)) end
		sign(who, -75.1, Y + 5.4, z, 90, 2.8, 0.7)
	end
	-- комната с записью: стол, приёмник, карта с нитками
	furn(g, "Desk", P(-70, Y, -11.6)); den(g, "Receiver", P(-72, Y + 3, -11.8), { solid = false }); furn(g, "Papers", P(-68.6, Y + 3.02, -11.4, 20), { solid = false }); put(g, "Chair", P(-70, Y, -8, 176)); put(g, "Fusebox", P(-75.1, Y + 1.8, -3, 90)); put(g, "Files", P(-61, Y, -12)); prop(g, "ArmyCrate", P(-73.4, Y, 1.4, 4))
	part(g, P(-70, Y + 6.4, -13.1), V3(8.4, 4.2, 0.1), M.Cardboard, C(176, 156, 116), false)
	for _, q in { { -3, -1, 0, 0.6 }, { 0, 0.6, 2.8, 1.4 }, { 0, 0.6, 1.4, -1.5 } } do rod(g, P(-70 + q[1], Y + 6.4 + q[2], -12.98).Position, P(-70 + q[3], Y + 6.4 + q[4], -12.98).Position, 0.07, M.Fabric, C(150, 40, 32)) end
	sign("УБЕЖИЩЕ", -35.1 - 1.8, Y + 9.9, 0, -90, 3.4); lamp("bulb", -47, Y + 11, 8, WARM, 2, 30, 3); lamp("bulb", -46, Y + 11, -8, WARM, 1.2, 22, 2.6); lamp("bulb", -67, Y + 11, 12, WARM, 1.3, 22, 2.8); lamp("bulb", -69, Y + 11, -5, WARM, 1.8, 24, 2.6); litter(g, sh, rng, { paper = 4 })

	-- лаз наверх
	local la = R(Y, V, -76, 20, -58, 40, 14, "dark", "Crawlway", { noPipe = true })
	for _, s in { -1, 1 } do pipe(-67 + s, Y, 37.6, -67 + s, Y + 14, 37.6, 0.3, C(118, 86, 62)) end; for v = 1, 13.5, 1.1 do pipe(-68, Y + v, 37.6, -66, Y + v, 37.6, 0.22, C(130, 104, 80)) end
	part(g, P(-67, Y + 13.94, 36.6), V3(4.4, 0.1, 4.4), M.Slate, C(8, 8, 8), false); prop(g, "WoodCrate", P(-73, Y, 36, 10)); furn(g, "Lantern", P(-73, Y + 2.5, 36), { solid = false })
	sign("НАВЕРХ, В НОРУ", -62, Y + 9.4, 19.1, 180, 4); lamp("cage", -63, Y + 8, 39.1, WARM, 1.5, 22, 180); litter(g, la, rng, { rubble = 4 })
end
task.wait()

-- ============================================================ Метки
region("Region_InstituteCollector", OX - 126, OX + 84, OZ - 80, OZ + 74, YC - 5, YA + 24)
shift("InstituteCollector", "Shelter_InstituteCollector", CF(OX - 21, (YC + YA) / 2 + 10, OZ - 3), V3(206, 112, 150))
local function lever(name: string, cf: CFrame, id: string, title: string, act: string)
	local q = copy(G, "Quest_swamp_eco_beacon", name, cf, { ObjectiveId = id, RegionId = ID, QuestId = "side_kolos_pioneer", DisplayName = title, InteractionText = act })
	for _, d in q:GetDescendants() do
		if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
	end
end
lever("Quest_col_map", CF(-405, YA + 3.3, -353.4), "read_strelok_map", "Карта Стрелка", "Рассмотреть")
lever("Quest_col_sluice", P(20, YB + 3.9, -60.6), "open_col_sluice", "Пульт затвора № 2", "Поднять затвор")
shift("InstituteCollector", "Quest_col_flashdrive", P(-70, YC + 3.1, -11.2))
mark(G, "Zone_NpcSpawn", "NpcSpawn_ColGuards", P(-24, YB + 2, 30), V3(2, 1, 2), { SpawnId = "col_guards_01", Faction = "Garrison", NpcArchetype = "military_patrol", Count = 3, PatrolRadius = 12, DangerTier = 3, RegionId = ID, RespawnSeconds = 900, PatrolRouteId = "" })
mutant("InstituteCollector", "col_gnawers_01", "MutantSpawn_ColGnawers", OX - 24, YB, OZ - 40, "Gnawer", 3, 20, 3, 420)
mutant("InstituteCollector", "col_crawlers_01", "MutantSpawn_ColCrawlers", OX - 16, YC, OZ + 6, "Crawler", 2, 24, 3, 420)
mutant("InstituteCollector", "col_shade_01", "MutantSpawn_ColFilters", OX - 18, YC, OZ - 52, "Shade", 1, 16, 3, 600)
for i, q in { { 0, -1 }, { 27, -14 }, { -27, -18 }, { 0, -20 }, { -27, 11 } } do
	copy(G, "Anomaly_vil_electro_01", "Anomaly_col_arc_0" .. tostring(i), P(q[1], YC - 0.8, q[2]), { AnomalyId = "col_arc_0" .. tostring(i), RegionId = ID, Radius = 5, Damage = 24, ArtifactSpawnChance = if i == 5 then 0.5 else 0, ArtifactTier = 3 })
end
for i, q in { { -20, -61 }, { -2, -53 } } do
	copy(G, "Anomaly_inst_acid_01", "Anomaly_col_acid_0" .. tostring(i + 1), P(q[1], YC + 2.2, q[2]), { AnomalyId = "col_acid_0" .. tostring(i + 1), RegionId = ID, Radius = 4, Damage = 20, ArtifactSpawnChance = if i == 1 then 0.5 else 0, ArtifactTier = 3 })
end
do
	local from = "Loot_valley_office_01"
	local function box(name: string, cf: CFrame, id: string, title: string, loot: string) copy(G, from, name, cf, { ContainerId = id, RegionId = ID, DisplayName = title, Tier = 3, LootTable = loot }) end
	box("Loot_col_depot", P(-52, YB, 43.6, 180), "col_depot_01", "Шкаф на складе", "military_armory")
	box("Loot_col_island", P(31, YC, 16.4, 180), "col_island_01", "Ящик в резервуаре", "military_armory")
	box("Loot_col_filters", P(-33.6, YC, -69, 90), "col_filters_01", "Шкаф лаборанта", "lab_classified")
	box("Loot_col_shelter", P(-39, YC, 17.6, 180), "col_shelter_01", "Припасы группы", "military_armory")
end
local function gate(name: string, act: string, title: string, id: string, to: string, cf: CFrame, size: Vector3, arrival: CFrame, step: string, locked: string)
	local p = copy(G, "Portal_X18ToValley", name, cf, { PortalId = id, TargetPortalId = to, RegionId = ID, InteractionText = act, DisplayName = title, RequiresObjective = step, LockedText = locked, RequiresKeyId = "" })
	p:ClearAllChildren()
	local t = part(p, cf, size, M.SmoothPlastic, C(128, 128, 128), false)
	t.Name, t.Transparency, t.CastShadow, t.CanQuery = "Hatch", 1, false, true;
	(p :: any).PrimaryPart = t
	p:SetAttribute("Arrival", arrival)
end
local SHUT = "Затвор опущен, руками не сдвинуть. Пульт в диспетчерской, за насосной"
gate("Portal_ColSluiceOuter", "Пройти под затвором", "Спуск на ярус В", "portal_col_sluice_outer", "portal_col_sluice_inner", P(67.6, YB + 4, -17.2), V3(6, 7.6, 1), P(66, YB + 3.4, -12, 180), "open_col_sluice", SHUT)
gate("Portal_ColSluiceInner", "Пройти под затвором", "К затвору № 2", "portal_col_sluice_inner", "portal_col_sluice_outer", P(69, YB + 4, -22.8), V3(5, 7.6, 1), P(69.6, YB + 3.4, -27, 0), "open_col_sluice", SHUT)
gate("Portal_ColLadderLow", "Подняться", "Лаз в нору Стрелка", "portal_col_ladder_low", "portal_col_ladder_top", P(-67, YC + 4.2, 36.6), V3(4, 7, 3), P(-67, YC + 3.6, 29, 0), "find_pioneer_flashdrive", "Люк наверху держит пружинный замок. Ключ от него где-то в убежище, рядом с записью")
gate("Portal_ColLadderTop", "Спуститься", "Лаз в убежище", "portal_col_ladder_top", "portal_col_ladder_low", CF(-412, YA + 2, -355), V3(4.4, 4, 4.4), CF(-412, YA + 3.4, -361), "find_pioneer_flashdrive", "Люк заперт снизу. Откроете его из убежища")
part(g, CF(-412, YA + 0.04, -355), V3(4, 0.08, 4), M.Slate, C(8, 8, 8), false)
for i = 0, 3 do part(g, CF(-412, YA + 0.15, -355) * yaw(i * 90) * CF(0, 0, 2.1), V3(4.6, 0.3, 0.4), M.CorrodedMetal, C(118, 86, 62), false) end
for i = -2, 2 do part(g, CF(-412 + i * 0.8, YA + 0.16, -355), V3(0.7, 0.14, 4), M.WoodPlanks, C(104, 82, 60), false) end
return ("Коллектор: новая площадь %d, деталей %d"):format(area, #g:GetDescendants())
