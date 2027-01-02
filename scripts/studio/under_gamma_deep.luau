-- ART:under_gamma_deep
-- Узел «Гамма», ярусы Б и В (подземелья больше в 3 раза, решение владельца 02.01.2027). Верхний ярус ставит under_gamma.luau.
-- Б (-129): распределительная, кабельный тоннель под током, трансформаторный зал, шифровальная, пост связистов, мастерская, аккумуляторная.
-- В (-169): охлаждение, зал генераторов поля с кольцами, пульт поля, зал прослушки, кабельный ввод, клеть в антенный зал.
-- Запуск: Edit, world_kit + lab_kit + этот скрипт, после under_gamma.luau и hatches.luau. Можно повторять.
local ID, QUEST = "vault_gamma", "side_node_gamma"
local OX, OZ = -178, -900
local K = deepKit("VaultGamma", ID, OX, OZ)
local g, G, P, D, R, lamp, sign, pipe, block = K.g, K.G, K.P, K.D, K.R, K.lamp, K.sign, K.pipe, K.block
local A = WORLD.Regions.VaultGamma.Architecture
local YA, YB, YC = -89.2, -129.2, -169.2
local rng = Random.new(7733)
local RUST, IRON, COPPER, CERAMIC, RUBBER, OIL = C(112, 84, 64), C(74, 78, 74), C(168, 98, 58), C(112, 52, 38), C(34, 34, 32), C(24, 20, 16)
local function down(folder: string, x: number, y: number, z: number, turn: number) body(g, "NPCModels", folder, P(x, y + 0.9, z) * CFrame.Angles(-math.pi / 2, 0, turn)) end
local function V(x: number, y: number, z: number): Vector3 return P(x, y, z).Position end
-- кольцо вокруг оси Y из n брусков сечением w x h
local function ring(cf: CFrame, r: number, n: number, w: number, h: number, mat: Enum.Material, color: Color3, solid: boolean?)
	for k = 0, n - 1 do part(g, cf * CFrame.Angles(0, k * 2 * math.pi / n, 0) * CF(r, 0, 0), V3(w, h, 2 * (r + w / 2) * math.tan(math.pi / n) + 0.04), mat, color, solid == true) end
end
-- изолятор: стопка тарелок
local function insulator(x: number, y: number, z: number, h: number, d: number)
	pipe(x, y, z, x, y + h, z, d * 0.5, CERAMIC, true, M.CeramicTiles)
	for v = 0.5, h - 0.4, 0.9 do pipe(x, y + v, z, x, y + v + 0.3, z, d, C(138, 66, 48), false, M.CeramicTiles) end
end

-- ============================================================ Ярус А: дверь на складе, место под клеть в антенном зале
do
	local old = A:FindFirstChild("Store")
	if old then old:Destroy() end
	local S = { D(44, 70, "x", "breach"), D(76, 73, "x", "steel") }
	room(g, YA, S, OX + 44, OZ + 56, OX + 76, OZ + 80, 11, "dark", { name = "StoreTop" })
	doorway(g, S[2], YA)
	sign("КАБЕЛЬНЫЕ ЯРУСЫ", 74.8, YA + 9.4, 73, -90, 4.4, 0.8); lamp("cage", 75, YA + 7.6, 67.6, ORANGE, 1.3, 18, -90)
	for _, x in A:GetChildren() do -- крайнее реле уступает место клети
		if x.Name == "Relay" and (x:GetPivot().Position - V3(-161, -79.9, -851)).Magnitude < 4 then x:Destroy() end
	end
	for _, x in A:GetChildren() do
		if x:IsA("BasePart") and x.Material == M.Rubber and (x.Position - V3(-161, YA + 12.7, -851)).Magnitude < 1 then x:Destroy() end
	end
end
K.well(76, 65, YA, 11, { D(76, 73, "x", "steel", { up = 40 }), D(97, 81, "z", "steel") }, false, "StairAB")
task.wait()

-- ============================================================ Ярус Б
local B = {
	D(97, 81, "z", "steel"), D(72, 94, "x", "gate"), D(58, 101, "z", "gate"), D(8, 101, "z", "steel"), D(-4, 94, "x", "steel", { flip = true }), D(46, 87, "z", "steel", { flip = true }),
	D(8, 87, "z", "breach"), D(33, 49, "z", "steel", { flip = true }), D(20, 68, "x", "frame"), D(20, 120, "x", "steel"),
}
for _, d in B do doorway(g, d, YB) end
do
	local Y = YB
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	local kr = R(Y, B, 72, 81, 108, 107, 12, "steel", "Switchgear")
	for i = 0, 5 do put(g, "Mainframe", at(78 + i * 4.6, 104.6, 180)) end; for i = 0, 2 do put(g, "Fusebox", at(107.1, 86 + i * 4.4, -90, 1.8)) end; prop(g, "Transformer", at(77, 84.4, 0)); put(g, "Console", at(88, 94, 180)); put(g, "Chair", at(88, 90.6, 200)); furn(g, "Spool", at(104, 101, 20)); down("Military_Trooper", 96, Y, 93, 0.7)
	sign("ЯРУС Б · КАБЕЛЬНОЕ ХОЗЯЙСТВО", 97, Y + 10, 82.1, 0, 8, 1); sign("ТОННЕЛЬ ПОД ТОКОМ", 73.1, Y + 11, 94, 90, 6, 1, true); lamp("bulb", 90, Y + 12, 94, ORANGE, 1.9, 32, 3); lamp("cage", 107.1, Y + 8, 101, RED, 1.1, 18, -90); litter(g, kr, rng, { puddle = 3, paper = 3, rubble = 1 })

	-- кабельный тоннель: полки с кабелем по обеим стенам, лужи, пробой изоляции
	local tu = R(Y, B, -4, 87, 72, 101, 11, "dark", "CableTunnel", { noPipe = true })
	for _, side in { 1, -1 } do
		local z = if side == 1 then 99.4 else 88.6
		for v = 0, 3 do
			local y = Y + 2.2 + v * 1.9
			for _, seg in (if side == 1 then { { -2, 4.4 }, { 11.6, 51.6 }, { 64.4, 70 } } else { { -2, 2 }, { 14, 42.4 }, { 49.6, 70 } }) do
				if seg[2] - seg[1] < 3 and v == 3 then continue end
				pipe(seg[1], y, z, seg[2], y, z, 0.7, ({ C(36, 36, 34), C(92, 42, 34), C(44, 46, 42), C(110, 84, 40) })[v + 1], false, M.Rubber); pipe(seg[1], y, z + side * 0.5, seg[2], y, z + side * 0.5, 0.5, RUBBER, false, M.Rubber)
				for x = seg[1] + 1, seg[2] - 0.4, 6 do part(g, at(x, z + side * 0.3, 0, 2.2 + v * 1.9 - 0.5), V3(0.3, 0.2, 2), M.CorrodedMetal, RUST, false); if v == 0 then part(g, at(x, z + side * 1.1, 0, 4.9), V3(0.35, 9.8, 0.3), M.CorrodedMetal, RUST, false) end end
			end
		end
	end
	for _, q in { { 30, 91.6, 88.9, 1 }, { 52, 96.6, 99.1, -1 } } do -- оборванный кабель провис с полки и лежит в луже
		local pts = { { -2.4, 7.9, 0 }, { -1.4, 5.6, 0.5 }, { -0.7, 3, 0.9 }, { -0.2, 1, 1.3 }, { 0.6, 0.3, 2 }, { 1.9, 0.26, 2.7 }, { 3.4, 0.26, 2.6 }, { 4.6, 0.26, 3.4 } }
		for k = 2, #pts do local a, b = pts[k - 1], pts[k]; pipe(q[1] + a[1], Y + a[2], q[3] + a[3] * q[4], q[1] + b[1], Y + b[2], q[3] + b[3] * q[4], 0.5, RUBBER, false, M.Rubber); part(g, at(q[1] + b[1], q[3] + b[3] * q[4], 0, b[2]), V3(0.5, 0.5, 0.5), M.Rubber, RUBBER, false).Shape = Enum.PartType.Ball end
		pipe(q[1], Y + 0.06, q[2], q[1], Y + 0.12, q[2], 7, C(26, 32, 34), false, M.SmoothPlastic)
	end
	down("Drifter_Gasmask", 27, Y, 95.6, 2.2); for _, x in { 8, 28, 48, 66 } do lamp("tube", x, Y + 11, 94, if x == 48 then RED else COLD, if x == 28 then 0.8 else 1.3, 24, 0) end; litter(g, tu, rng, { puddle = 6, rubble = 2 })
	task.wait()

	-- трансформаторный зал: четыре больших трансформатора на рельсах
	local tr = R(Y, B, 20, 101, 72, 139, 18, "steel", "Transformers", { noPipe = true })
	for i, q in { { 32, 109 }, { 32, 129 }, { 56, 129 } } do
		local x, z = q[1], q[2]
		block(x, Y, z, 13, 0.8, 10, M.Concrete, C(104, 102, 94)); block(x, Y + 0.8, z, 9, 7, 6, M.CorrodedMetal, if i == 2 then C(64, 54, 48) else C(96, 106, 98))
		for k = -4, 4 do for _, s in { -1, 1 } do block(x + k * 0.95, Y + 1.4, z + s * 3.6, 0.3, 5.6, 1.2, M.Metal, C(84, 92, 86), nil, false) end end
		block(x, Y + 7.8, z, 10, 0.4, 7, M.Metal, IRON); for k = -1, 1 do insulator(x + k * 3, Y + 8.2, z, 3.6, 1.2); pipe(x + k * 3, Y + 11.8, z, x + k * 3, Y + 16, z, 0.3, C(44, 42, 40)) end
		pipe(x - 4.4, Y + 9.6, z + 2, x + 1, Y + 9.6, z + 2, 2, C(104, 112, 104), false, M.Metal); for _, s in { -2, 2 } do pipe(x + s - 2, Y + 8.1, z + 2, x + s - 2, Y + 9.2, z + 2, 0.4, IRON) end
	end
	for k = -1, 1 do pipe(22, Y + 16, 109 + k * 3, 70, Y + 16, 109 + k * 3, 0.5, COPPER, false, M.Metal); pipe(22, Y + 16, 129 + k * 3, 70, Y + 16, 129 + k * 3, 0.5, COPPER, false, M.Metal) end
	for k = -1, 1 do for _, q in { { 32, 109 }, { 32, 129 }, { 56, 129 } } do pipe(q[1] + k * 3, Y + 16, q[2], q[1] + k * 3, Y + 16, q[2] + k * 3, 0.3, C(44, 42, 40)) end; for _, x in { 24, 46, 68 } do for _, z in { 109, 129 } do pipe(x, Y + 16, z + k * 3, x, Y + 18, z + k * 3, 0.5, CERAMIC, false, M.CeramicTiles) end end end
	put(g, "Console", at(69, 116, -90)); for i = 0, 2 do put(g, "Fusebox", at(71.1, 122 + i * 4, -90, 1.8)) end; prop(g, "Barrel", at(22.6, 136.6)); prop(g, "Barrel", at(25.2, 136.8, 40), C(120, 60, 46)); prop(g, "WoodCrateIron", at(68.4, 136, 10)); down("Researcher_Scientist", 47, Y, 118, 1.3)
	sign("ТОКОВЕДУЩИЕ ЧАСТИ. НЕ ПРИБЛИЖАТЬСЯ", 46, Y + 12, 137.6, 180, 11, 1.2, true); lamp("bulb", 46, Y + 18, 112, ORANGE, 1.8, 34, 6); lamp("bulb", 44, Y + 18, 130, TEAL, 1.5, 32, 6); lamp("cage", 71.1, Y + 9, 130, RED, 1.2, 20, -90); litter(g, tr, rng, { puddle = 6, rubble = 2, liquid = OIL })
	task.wait()

	-- шифровальная: столы с аппаратами, стена записей
	local co = R(Y, B, -32, 101, 20, 131, 11, "lab", "Codes")
	K.partZ(Y, -12, 101, 131, 11, { { 22, 5 } }, C(150, 150, 134))
	for i = 0, 2 do local x = -4 + i * 8; put(g, "Office", at(x, 121, 0)); put(g, "Chair", at(x, 124.4, 180 + i * 12)); den(g, (({ "Receiver", "ArmyRadio", "Receiver" })[i + 1]), at(x - 1, 121, 180, 3), { solid = false }); den(g, "Lamp", at(x + 1.8, 120.8, 160, 3), { solid = false }) end
	for i = 0, 3 do put(g, "Files", at(-9 + i * 2, 102.6, 0)) end; for i = 0, 2 do put(g, "Mainframe", at(-3 + i * 4.6, 128.6, 180)) end; put(g, "Blackboard", at(13, 129.8, 180, 4)); for i = 0, 2 do put(g, "Bookcase", at(-30, 106 + i * 5.3, 90)) end; put(g, "Safe", at(-29, 126, 90)); put(g, "Office", at(-20, 126, 180)); put(g, "Chair", at(-20, 122.6, 0)); furn(g, "Papers", at(-19, 126, 20, 3), { solid = false }); down("Military_Trooper", -24, Y, 113, 2.4)
	sign("ШИФРОВАЛЬНАЯ", 8, Y + 9.5, 102.1, 0, 4.4); sign("ОН ЗНАЕТ НАШИ ПОЗЫВНЫЕ", 4, Y + 9.4, 129.9, 180, 7, 1, true); lamp("bulb", 4, Y + 11, 114, WARM, 1.7, 30, 2.6); lamp("bulb", -22, Y + 11, 116, ORANGE, 1.5, 24, 2.6); litter(g, co, rng, { paper = 10, shard = 4, puddle = 1 })

	-- пост связистов
	local po = R(Y, B, -32, 73, -4, 101, 10, "office", "SignalPost")
	for i = 0, 2 do furn(g, "Bed", at(-29 + i * 5, 77)); furn(g, "Locker", at(-30.4, 88 + i * 2.35, 90)) end; den(g, "Bench", at(-14, 88, 90)); furn(g, "Cabinet", at(-6, 78, -90)); furn(g, "Guitar", at(-16, 99, 200), { solid = false }); put(g, "Office", at(-22, 98, 180)); put(g, "Chair", at(-22, 94.6, 20)); den(g, "Receiver", at(-23, 98, 180, 3), { solid = false })
	sign("ПОСТ СВЯЗИ", -4.9, Y + 9.3, 94, -90, 3.6); lamp("bulb", -18, Y + 10, 88, WARM, 1.7, 28, 2.4); litter(g, po, rng, { paper = 5, rubble = 2, puddle = 1 })

	-- мастерская: барабаны с кабелем
	local wo = R(Y, B, -4, 49, 20, 87, 13, "concrete", "Workshop")
	for i, q in { { 1, 56, 6 }, { 1, 65, 5 }, { 15, 54, 6.6 } } do
		local x, z, d = q[1], q[2], q[3]
		for _, s in { -1, 1 } do pipe(x + s * 1.9, Y + d / 2, z, x + s * 2.2, Y + d / 2, z, d, C(122, 96, 70), true, M.Wood) end; pipe(x - 1.9, Y + d / 2, z, x + 1.9, Y + d / 2, z, d * 0.72, if i == 2 then COPPER else RUBBER, true, if i == 2 then M.Metal else M.Rubber)
	end
	put(g, "LabBench", at(-1.6, 76, 90)); prop(g, "Barrel", at(17.6, 84)); prop(g, "WoodCrate", at(16.6, 79.6, 14)); put(g, "Shelving", at(6, 50.8)); down("Researcher_Scientist", 8, Y, 70, 0.3); lamp("bulb", 8, Y + 13, 64, ORANGE, 1.8, 30, 3); litter(g, wo, rng, { rubble = 4, puddle = 2, shard = 6 })

	-- аккумуляторная: стеллажи с банками, кислота на полу
	local ba = R(Y, B, 20, 49, 72, 87, 13, "orange", "Battery")
	for r = 0, 2 do for k = 0, 1 do
		local x0, z = 40 + k * 15, 55 + r * 9.4
		for _, v in { 0.8, 4.2 } do part(g, at(x0 + 5.5, z, 0, v), V3(12, 0.3, 2.6), M.CorrodedMetal, RUST, false); for n = 0, 6 do if rng:NextNumber() < 0.12 then continue end; block(x0 + n * 1.8 + 0.1, Y + v + 0.15, z, 1.4, 1.9, 2, M.SmoothPlastic, if rng:NextNumber() < 0.2 then C(96, 92, 60) else C(58, 66, 64), nil, false); pipe(x0 + n * 1.8 + 0.1, Y + v + 2.05, z, x0 + n * 1.8 + 0.1, Y + v + 2.4, z, 0.4, COPPER, false, M.Metal) end end
		for _, sx in { -0.3, 11.3 } do block(x0 + sx, Y, z, 0.35, 6.6, 2.6, M.CorrodedMetal, RUST) end; local guard = block(x0 + 5.5, Y, z, 12, 6.6, 2.2, M.Metal, RUST); guard.Transparency, guard.CastShadow = 1, false
	end end
	put(g, "MedCabinet", at(24, 85, 180)); put(g, "Pump", at(25, 53, 0)); put(g, "Duct", at(70, 62, -90, 9)); put(g, "Duct", at(70, 72, -90, 9)); for _, q in { { 33, 75, 6.5 }, { 31, 79, 4.4 }, { 35.6, 78, 4 } } do pipe(q[1], Y + 0.04, q[2], q[1], Y + 0.1, q[2], q[3], C(78, 92, 44), false, M.SmoothPlastic).Transparency = 0.2 end
	sign("КИСЛОТА", 46, Y + 10, 86.1, 180, 3, 1, true); sign("ЯРУС В", 33, Y + 10, 50.1, 0, 2.6); lamp("bulb", 32, Y + 13, 66, ACID, 1.7, 30, 3.4); lamp("bulb", 54, Y + 13, 69, ORANGE, 1.7, 32, 3.4); litter(g, ba, rng, { puddle = 6, liquid = C(74, 86, 42), shard = 10, rubble = 2 })

	-- тамбур перед шахтой
	local ta = R(Y, B, 20, 16, 46, 49, 12, "dark", "Lock", { noPipe = true })
	K.hermo(at(20.8, 29, 90), "ЯРУС В · ГЕНЕРАТОРЫ ПОЛЯ"); furn(g, "Sandbags", at(36, 38, 10)); prop(g, "ArmyCrate", at(43, 20, 8)); put(g, "Mainframe", at(43.6, 30, -90)); put(g, "Fusebox", at(21, 39, 90, 1.8)); down("Military_Exo", 33, Y, 23, 2.7); pipe(45, Y + 9, 17.4, 21, Y + 9, 17.4, 1.2, C(104, 112, 104))
	sign("ПОД ТОКОМ НЕ ОТКРЫВАЕТСЯ", 33, Y + 9.4, 17.2, 0, 7, 1, true); lamp("cage", 21, Y + 11, 29, RED, 1.5, 20, 90); lamp("bulb", 34, Y + 12, 32, ORANGE, 1.6, 26, 3); litter(g, ta, rng, { rubble = 3, puddle = 2, paper = 2 })
end
K.well(-4, 21, YB, 12, { D(-4, 29, "x", "steel") }, true, "StairBC")
K.hermo(P(19.2, YB, 29, -90), "ЯРУС Б")
task.wait()

-- ============================================================ Ярус В
local C3 = { D(-4, 29, "x", "steel", { flip = true }), D(-12, 48, "z", "gate"), D(60, 68, "x", "steel"), D(60, 101, "x", "gate"), D(0, 108, "z", "steel"), D(40, 108, "z", "gate") }
for _, d in C3 do doorway(g, d, YC) end
do
	local Y = YC
	local function at(x: number, z: number, deg: number?, up: number?): CFrame return P(x, Y + (up or 0), z, deg) end
	-- охлаждение
	local cl = R(Y, C3, -32, 10, -4, 48, 14, "steel", "Cooling")
	for i = 0, 1 do local z = 17 + i * 9; pipe(-30, Y + 3.4, z, -13, Y + 3.4, z, 5.4, if i == 0 then C(92, 110, 112) else C(112, 92, 72), true, M.Metal); for _, x in { -28, -21.5, -15 } do block(x, Y, z, 1, 1.6, 4, M.Concrete, C(104, 102, 94)); pipe(x - 0.3, Y + 3.4, z, x + 0.3, Y + 3.4, z, 5.9, RUST, false) end; pipe(-21.5, Y + 6, z, -21.5, Y + 14, z, 1.4, C(104, 112, 104)) end
	put(g, "Pump", at(-26, 42, 90)); put(g, "Pump", at(-26, 35.6, 90)); prop(g, "Barrel", at(-6.6, 13)); put(g, "Fusebox", at(-4.9, 40, -90, 1.8))
	sign("ГЕНЕРАТОРЫ ПОЛЯ", -12, Y + 11.2, 46.9, 180, 5.4); lamp("bulb", -12, Y + 14, 32, TEAL, 1.9, 32, 3.4); lamp("cage", -31.1, Y + 8, 30, RED, 1.1, 18, 90); litter(g, cl, rng, { puddle = 6, rubble = 2 })
	task.wait()

	-- зал генераторов поля: катушка из трёх колец вокруг столба
	local WIN = { { "x", OX + 60, OZ + 82, 14, 3.4, 5 } }
	local fi = R(Y, C3, -20, 48, 60, 108, 28, "concrete", "FieldHall", { noPipe = true, windows = WIN })
	local X, Z = 20, 78
	pipe(X, Y, Z, X, Y + 1.2, Z, 34, C(98, 98, 92), true, M.Concrete); ring(at(X, Z, 0, 1.24), 16.4, 32, 0.8, 0.1, M.SmoothPlastic, C(178, 144, 50))
	pipe(X, Y + 1.2, Z, X, Y + 4.2, Z, 9, C(84, 92, 86), true, M.Metal); ring(at(X, Z, 0, 4.3), 4.4, 20, 0.5, 0.4, M.CorrodedMetal, RUST)
	insulator(X, Y + 4.2, Z, 5.2, 4.6); insulator(X, Y + 18.4, Z, 5.2, 4.6); pipe(X, Y + 23.6, Z, X, Y + 28, Z, 5, C(84, 92, 86), false, M.Metal)
	local core = pipe(X, Y + 9.4, Z, X, Y + 18.4, Z, 1.7, C(150, 230, 190), false, M.Neon); core.CastShadow, core.Transparency = false, 0.15
	local halo = pipe(X, Y + 9.4, Z, X, Y + 18.4, Z, 3.4, C(150, 190, 180), false, M.Glass); halo.Transparency, halo.CastShadow = 0.72, false
	local src = part(g, at(X, Z, 0, 14), V3(0.4, 0.4, 0.4), M.Neon, ACID, false); src.Transparency = 1; light(src, C(130, 220, 180), 2.8, 46, 0.2)
	for _, v in { 7, 14, 21 } do -- медные кольца с бандажом, держатся на шести стойках
		ring(at(X, Z, 0, v), 11, 36, 2, 2, M.Metal, COPPER); for k = 0, 11 do part(g, at(X, Z, k * 30 + 15, v) * CF(11, 0, 0), V3(2.3, 2.3, 0.9), M.Rubber, RUBBER, false) end
	end
	for k = 0, 5 do local cf = at(X, Z, k * 60, 0) * CF(13, 0, 0); part(g, cf * CF(0, 13, 0), V3(1.2, 23.6, 1.6), M.CorrodedMetal, C(92, 76, 64), true); for _, v in { 7, 14, 21 } do part(g, cf * CF(-0.7, v - 1.3, 0), V3(2.2, 0.6, 1.2), M.Metal, IRON, false) end; part(g, cf * CF(1.6, 2, 0) * CFrame.Angles(0, 0, 0.5), V3(0.6, 4.4, 1), M.CorrodedMetal, RUST, false) end
	ring(at(X, Z, 0, 24.6), 13, 24, 1.2, 0.8, M.CorrodedMetal, C(92, 76, 64))
	-- четыре генератора по углам, от каждого кабели к катушке
	for i, q in { { -9, 60 }, { 49, 58 }, { -9, 97 }, { 48, 93 } } do
		local x, z = q[1], q[2]
		block(x, Y, z, 14, 1, 8, M.Concrete, C(104, 102, 94)); pipe(x - 5, Y + 4.6, z, x + 5, Y + 4.6, z, 6.4, C(92, 104, 96), true, M.Metal); for s = -3, 3 do pipe(x + s * 1.3 - 0.2, Y + 4.6, z, x + s * 1.3 + 0.2, Y + 4.6, z, 6.9, if s % 2 == 0 then COPPER else RUST, false, M.Metal) end
		pipe(x + 5, Y + 4.6, z, x + 6.6, Y + 4.6, z, 2.4, IRON, true, M.Metal); for _, s in { -4, 4 } do block(x + s, Y + 1, z, 1.6, 1.6, 6, M.CorrodedMetal, C(92, 76, 64)) end; block(x, Y + 7.6, z, 3, 1.2, 3, M.Metal, C(84, 92, 86), nil, false)
		local d = (V3(X, 0, Z) - V3(x, 0, z)).Unit; for s = -1, 1 do local o = V3(-d.Z, 0, d.X) * (s * 0.8); local a = V3(x, 0, z) + d * 5 + o; local b = V3(X, 0, Z) - d * 17 + o; pipe(a.X, Y + 0.3, a.Z, b.X, Y + 0.3, b.Z, 0.5, RUBBER, false, M.Rubber) end
		sign("ГП-" .. tostring(i), x, Y + 6.2, z + (if z > 78 then -3.5 else 3.5), if z > 78 then 180 else 0, 2, 1)
	end
	down("Drifter_Gasmask", 36, Y, 66, 0.9); down("Military_Trooper", 4, Y, 98, 2.5); down("Researcher_Scientist", 52, Y, 76, 1.8); prop(g, "WoodCrateIron", at(-17, 78, 6)); furn(g, "Rubble", at(-16, 84, 40, -0.1), { solid = false, scale = 0.8 })
	sign("ПОЛЕ ВКЛЮЧЕНО. МЕТАЛЛ НЕ ВНОСИТЬ", 20, Y + 12, 49.4, 0, 12, 1.4, true); sign("КЛЕТЬ", 58.9, Y + 11.4, 101, -90, 2.6); sign("ПУЛЬТ ПОЛЯ", 58.9, Y + 9.6, 68, -90, 3.4); sign("ПРОСЛУШКА", 0, Y + 9.6, 106.9, 180, 3.4); sign("КАБЕЛЬНЫЙ ВВОД", 40, Y + 11.4, 106.9, 180, 4.6)
	for _, q in { { -10, 72, ORANGE, 1.6 }, { 48, 72, ORANGE, 1.6 }, { 20, 54, TEAL, 1.5 }, { 20, 101, WARM, 1.5 } } do lamp("bulb", q[1] :: any, Y + 28, q[2] :: any, q[3] :: any, q[4] :: any, 36, 13) end; litter(g, fi, rng, { puddle = 6, rubble = 5, paper = 4 })
	task.wait()

	-- пульт поля
	local pu = R(Y, C3, 60, 60, 88, 92, 12, "lab", "FieldControl", { windows = WIN })
	put(g, "Console", at(63, 79, -90)); put(g, "Console", at(63, 86, -90)); put(g, "Chair", at(66.6, 79, 80)); put(g, "Chair", at(66.4, 86, 100)); for i = 0, 3 do put(g, "Mainframe", at(85.6, 67 + i * 4.6, -90)) end; put(g, "Office", at(76, 63, 0)); put(g, "Blackboard", at(76, 90.9, 180, 4)); put(g, "Fusebox", at(68, 91.1, 180, 1.8)); den(g, "Receiver", at(75, 63, 0, 3), { solid = false }); down("Researcher_Scientist", 73, Y, 74, 0.5)
	sign("ОСТАНОВ ТОЛЬКО ПО КОМАНДЕ СНИЗУ", 76, Y + 9.6, 61.1, 0, 7, 1, true); lamp("bulb", 74, Y + 12, 76, WARM, 1.7, 30, 2.8); lamp("tube", 74, Y + 12, 87, TEAL, 0.9, 20, 0); litter(g, pu, rng, { paper = 7, shard = 8, puddle = 1 })
	local ce = R(Y, C3, 60, 92, 84, 116, 12, "concrete", "LiftHall")
	K.lift(at(72, 115.1, 180), "КЛЕТЬ · АНТЕННЫЙ ЗАЛ"); prop(g, "WoodCrate", at(81, 95, 12)); prop(g, "Barrel", at(63, 113)); furn(g, "Pallets", at(64, 94.6)); lamp("bulb", 72, Y + 12, 104, ORANGE, 1.8, 26, 2.8); litter(g, ce, rng, { paper = 2, rubble = 2 })

	-- зал прослушки: ряд стульев лицом к стене с динамиками, на каждом месте наушники
	local li = R(Y, C3, -20, 108, 20, 136, 12, "office", "Listening")
	for i = 0, 5 do for k = 0, 1 do local x = -14 + i * 5.6; block(x, Y + 2 + k * 3.6, 134.6, 4, 3, 1.2, M.Wood, C(96, 70, 50)); pipe(x, Y + 3.5 + k * 3.6, 134.1, x, Y + 3.5 + k * 3.6, 133.9, 2.4, C(36, 34, 32), false, M.Fabric) end; block(-14 + i * 5.6, Y, 134.6, 4, 2, 1.2, M.Wood, C(74, 54, 40)) end
	for i = 0, 5 do for k = 0, 1 do local x, z = -14 + i * 5.6, 119 + k * 5.6; if i == 2 and k == 0 then continue end; put(g, "Chair", at(x, z, rng:NextNumber(-10, 10))) end end
	body(g, "NPCModels", "Researcher_Scientist", at(-3, 122.4, 0, 0.9) * CFrame.Angles(-math.pi / 2, 0, 0.9)); put(g, "Office", at(14, 111, 0)); den(g, "Receiver", at(14, 111, 0, 3), { solid = false }); furn(g, "Papers", at(15.6, 111, 30, 3), { solid = false }); put(g, "Files", at(-17, 109.8)); put(g, "Files", at(-15, 109.8))
	sign("СЛУШАЙ МОЛЧА", 0, Y + 10.4, 134.9, 180, 5, 1, true); lamp("bulb", 0, Y + 12, 116, WARM, 1.6, 26, 2.8); lamp("tube", 0, Y + 12, 129, RED, 1.2, 24, 0); litter(g, li, rng, { paper = 8, puddle = 1 })

	-- кабельный ввод: жгуты уходят в стену, обвал
	local en = R(Y, C3, 20, 108, 60, 136, 14, "dark", "CableEntry", { noPipe = true })
	for i = 0, 3 do for v = 0, 2 do local x = 25 + i * 9.4; pipe(x + v * 1.3, Y + 2.4 + v * 2.6, 116, x + v * 1.3, Y + 2.4 + v * 2.6, 135.4, 1, if v == 1 then C(92, 42, 34) else RUBBER, v == 0, M.Rubber); pipe(x + v * 1.3, Y + 2.4 + v * 2.6, 134, x + v * 1.3, Y + 2.4 + v * 2.6, 135, 1.8, RUST) end; block(25 + i * 9.4 + 1.3, Y, 119, 4.4, 8.6, 0.5, M.CorrodedMetal, RUST, nil, true); block(25 + i * 9.4 + 1.3, Y, 128, 4.4, 8.6, 0.5, M.CorrodedMetal, RUST, nil, true) end
	furn(g, "Rubble", at(54, 113, 20, -0.1), { solid = false }); prop(g, "WoodCrateIron", at(23.6, 111, 8)); lamp("bulb", 40, Y + 14, 114, ORANGE, 1.7, 30, 4); lamp("cage", 59.1, Y + 9, 124, RED, 1.2, 20, -90); litter(g, en, rng, { rubble = 4, puddle = 4 })
end
K.lift(P(12.9, YA, 51, 90), "КЛЕТЬ · ЯРУС В", true)
task.wait()

-- ============================================================ Метки
region("Region_VaultGamma", -214, -66, -903, -736, YC - 5, YA + 22)
shift("VaultGamma", "Shelter_VaultGamma", CF(-140, (YC + YA) / 2 + 9, -819), V3(150, 112, 170))
K.lever("Quest_gamma_cables", P(69, YB + 3.9, 116), "cut_gamma_cables", QUEST, "Пульт трансформаторов", "Снять ток")
K.lever("Quest_gamma_field", P(63.4, YC + 3.9, 79), "stop_gamma_field", QUEST, "Пульт поля", "Остановить кольца")
mutant("VaultGamma", "gamma_gnawers_01", "MutantSpawn_GammaBattery", OX + 30, YB, OZ + 64, "Gnawer", 3, 12, 5, 600)
mutant("VaultGamma", "gamma_shade_02", "MutantSpawn_GammaTransformers", OX + 46, YB, OZ + 120, "Shade", 1, 14, 5, 600)
mutant("VaultGamma", "gamma_crawlers_01", "MutantSpawn_GammaField", OX + 34, YC, OZ + 54, "Crawler", 2, 18, 5, 600)
for i, q in { { -18, YB, 84 }, { 2, YB, 116 }, { 8, YC, 114 }, { 44, YC, 113 } } do
	copy(G, "NpcSpawn_WellLost1", "NpcSpawn_GammaLost" .. tostring(i), P(q[1], q[2] + 2, q[3]), { SpawnId = "gamma_lost_0" .. tostring(i), RegionId = ID, Count = 1, PatrolRadius = 5, DangerTier = 4 })
end
copy(G, "Anomaly_vil_electro_01", "Anomaly_gamma_arc_01", P(30, YB + 2.2, 91), { AnomalyId = "gamma_arc_01", RegionId = ID, Radius = 4, Damage = 24, ArtifactSpawnChance = 0.5, ArtifactTier = 4 })
copy(G, "Anomaly_vil_electro_01", "Anomaly_gamma_arc_02", P(52, YB + 2.2, 97), { AnomalyId = "gamma_arc_02", RegionId = ID, Radius = 4, Damage = 24, ArtifactSpawnChance = 0.5, ArtifactTier = 4 })
copy(G, "Anomaly_vil_acid_01", "Anomaly_gamma_acid_01", P(33, YB + 2.2, 77), { AnomalyId = "gamma_acid_01", RegionId = ID, Radius = 4, Damage = 20, ArtifactSpawnChance = 0.5, ArtifactTier = 4 })
copy(G, "Anomaly_well_psi_01", "Anomaly_gamma_psi_01", P(-14, YC + 2.2, 124), { AnomalyId = "gamma_psi_01", RegionId = ID, Radius = 6, Damage = 14, ArtifactSpawnChance = 0.5, ArtifactTier = 5 })
K.box("Loot_gamma_switch", P(104.6, YB, 84, -45), "gamma_switch_01", "Ящик электрика", "factory_industrial", 4)
K.box("Loot_gamma_codes", P(-16, YB, 104, 0), "gamma_codes_01", "Шкаф шифровальщика", "military_armory", 4)
K.box("Loot_gamma_lock", P(24, YB, 45, 90), "gamma_lock_01", "Ящик караула", "military_armory", 4)
K.box("Loot_gamma_field", P(84, YC, 88.6, 180), "gamma_field_01", "Ящик оператора", "lab_classified", 5)
K.box("Loot_gamma_entry", P(56, YC, 132, -90), "gamma_entry_01", "Ящик монтажника", "lab_classified", 4)
local LIVE, CAGE = "Дверь держит магнит, и он под током. Снять напряжение можно с пульта в трансформаторном зале, на восточной стороне", "Пока кольца крутятся, клеть не поедет. Пульт поля на ярусе В, за стеклом"
K.gate("Portal_GammaGateOuter", "Открыть", "Генераторы поля", "portal_gamma_gate_outer", "portal_gamma_gate_inner", P(22, YB + 5, 29), V3(1, 9, 8), P(28, YB + 3.6, 29, -90), "cut_gamma_cables", LIVE)
K.gate("Portal_GammaGateInner", "Открыть", "Ярус Б", "portal_gamma_gate_inner", "portal_gamma_gate_outer", P(18, YB + 5, 29), V3(1, 9, 8), P(15.6, YB + 3.6, 29, 90), "cut_gamma_cables", LIVE)
K.gate("Portal_GammaLiftLow", "Подняться", "Антенный зал", "portal_gamma_lift_low", "portal_gamma_lift_top", P(72, YC + 4.4, 114), V3(7, 8.4, 1.4), P(72, YC + 3.6, 107, 0), "stop_gamma_field", CAGE)
K.gate("Portal_GammaLiftTop", "Спуститься", "Ярус В", "portal_gamma_lift_top", "portal_gamma_lift_low", P(14, YA + 4.4, 51), V3(1.4, 8.4, 7), P(19, YA + 3.6, 51, -90), "stop_gamma_field", CAGE)
return ("«Гамма»: новая площадь %d, деталей %d"):format(K.area, #g:GetDescendants())
