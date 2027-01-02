-- ART:under_works_deep
-- Архив завода «Агропром», ярусы Б и В (подземелья больше в 3 раза, решение владельца 02.01.2027). Верхний ярус ставит under_works.luau.
-- Б (-114): проходная, читальный зал с картотекой и галереей, подвижные стеллажи, плёнкохранилище, реставрация.
-- В (-154): шлюз охраны, спецхран с камерами, хранилище за круглой дверью, печь и грузовой подъёмник наверх.
-- Запуск: Edit, world_kit + lab_kit + этот скрипт, после under_works.luau и hatches.luau. Можно повторять.
local ID, QUEST = "works_archive", "main_struck"
local WA = WORLD.Regions.WorksArchive
local K = deepKit("WorksArchive", ID, -600, -478)
local g, G, P, D, R, lamp, sign, pipe, block = K.g, K.G, K.P, K.D, K.R, K.lamp, K.sign, K.pipe, K.block
local A = WA.Architecture
local YA, YB, YC = -74.2, -114.2, -154.2
local rng = Random.new(171)
local STEEL, GREEN, BRASS, OAK, PAPER = { Metal = C(104, 116, 108) }, C(84, 98, 86), C(168, 132, 70), C(104, 74, 50), C(182, 172, 140)
local FOLD = { C(158, 124, 86), C(138, 108, 76), C(112, 96, 74), C(94, 104, 90), C(126, 60, 46), C(176, 160, 124) }

-- лицевая сторона шкафа из одинаковых ящичков: рисуется надписями на одной детали
local function drawers(at: CFrame, w: number, h: number, cols: number, rows: number, back: Color3, tagged: Color3, first: number?)
	local p = part(g, at, V3(w, h, 0.12), M.Wood, back, false)
	p.Name, p.CastShadow = "Drawers", false
	local s = Instance.new("SurfaceGui")
	s.Face, s.SizingMode, s.PixelsPerStud, s.LightInfluence, s.MaxDistance = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 1, 60
	local function box(parent: Instance, x: number, y: number, sx: number, sy: number, c: Color3): Frame
		local f = Instance.new("Frame")
		f.BorderSizePixel, f.BackgroundColor3 = 0, c
		f.Position, f.Size = UDim2.fromScale(x, y), UDim2.fromScale(sx, sy)
		f.Parent = parent
		return f
	end
	local n = first or 1
	for j = 0, rows - 1 do
		for i = 0, cols - 1 do
			local d = box(s, (i + 0.04) / cols, (j + 0.05) / rows, 0.92 / cols, 0.9 / rows, back:Lerp(C(0, 0, 0), 0.05 + ((i * 7 + j * 5) % 4) * 0.05))
			box(d, 0.2, 0.18, 0.6, 0.3, tagged)
			box(d, 0.42, 0.64, 0.16, 0.16, BRASS)
			if first then
				local t = Instance.new("TextLabel")
				t.BackgroundTransparency, t.Size, t.Position = 1, UDim2.fromScale(0.6, 0.34), UDim2.fromScale(0.2, 0.16)
				t.Font, t.TextScaled, t.TextColor3, t.Text = Enum.Font.Oswald, true, C(40, 36, 30), tostring(n)
				t.Parent = d
				n += 1
			end
		end
	end
	s.Parent = p
end
-- картотечный шкаф: низ на cf, лицо в +Z
local function catalog(cf: CFrame, letters: string, open: boolean?)
	part(g, cf * CF(0, 0.4, -0.1), V3(4.8, 0.8, 1.6), M.Wood, C(70, 50, 36), false)
	part(g, cf * CF(0, 3.4, 0), V3(5, 5.2, 1.9), M.Wood, OAK, true)
	part(g, cf * CF(0, 6.1, 0), V3(5.3, 0.25, 2.2), M.Wood, C(120, 86, 58), false)
	drawers(cf * CF(0, 3.4, 1), 4.8, 5, 5, 6, C(112, 80, 54), PAPER)
	plate(g, letters, cf * CF(0, 6.6, 0), 1.9, 0.8, C(36, 54, 44), C(222, 208, 166)); plate(g, letters, cf * CF(0, 6.6, -0.12) * yaw(180), 1.9, 0.8, C(36, 54, 44), C(222, 208, 166))
	if open then
		part(g, cf * CF(0.96, 4.1, 1.9), V3(0.84, 0.7, 1.9), M.Wood, C(126, 90, 60), false); part(g, cf * CF(0.96, 4.36, 1.9), V3(0.66, 0.5, 1.7), M.SmoothPlastic, C(196, 184, 150), false)
	end
end
-- ряд подвижного стеллажа вдоль Z: ширина 3.3, открытые стороны видны папками; штурвал на конце end_ (-1 или 1)
local function stack(x: number, z0: number, z1: number, left: boolean, right: boolean, end_: number, label: string)
	local L, zc, Y = z1 - z0, (z0 + z1) / 2, YB
	block(x, Y, zc, 3.3, 0.55, L, M.CorrodedMetal, C(70, 66, 60))
	local w = 3.1 - (if left then 1.25 else 0) - (if right then 1.25 else 0)
	block(x + (if left then 0.62 else 0) - (if right then 0.62 else 0), Y + 0.55, zc, w, 8.2, L - 0.1, M.Metal, GREEN)
	for _, s in { -1, 1 } do block(x, Y + 0.55, zc + s * (L / 2 - 0.1), 3.3, 8.4, 0.24, M.Metal, C(96, 110, 98)) end
	block(x, Y + 8.85, zc, 3.3, 0.2, L, M.Metal, GREEN, nil, false)
	for _, q in { { left, -1 }, { right, 1 } } do
		if q[1] then
			local s = q[2] :: any
			for v = 0, 3 do
				block(x + s * 1.02, Y + 0.6 + v * 2.05, zc, 1.25, 0.14, L - 0.3, M.Metal, C(110, 122, 112), nil, false)
				local u = z0 + 0.4
				while u < z1 - 1.2 do
					local t = rng:NextNumber(0.9, 2.4)
					if rng:NextNumber() > 0.2 then
						local f = part(g, P(x + s * rng:NextNumber(0.9, 1.06), Y + 0.74 + v * 2.05 + 0.72, math.min(u + t / 2, z1 - 0.9)), V3(1, rng:NextNumber(1.25, 1.5), t - 0.1), M.Cardboard, FOLD[rng:NextInteger(1, #FOLD)], false)
						f.CastShadow = false
					end
					u += t
				end
			end
			local wl = block(x + s * 1.05, Y, zc, 1.2, 8.8, L - 0.2, M.Metal, GREEN); wl.Name, wl.Transparency, wl.CastShadow = "Solid", 1, false
		end
	end
	local z = (if end_ > 0 then z1 else z0) + end_ * 0.5
	pipe(x, Y + 4.2, z - end_ * 0.5, x, Y + 4.2, z + end_ * 0.1, 0.3, C(60, 60, 58))
	for i = 0, 2 do part(g, P(x, Y + 4.2, z) * CFrame.Angles(0, 0, i * math.pi / 3), V3(1.9, 0.16, 0.16), M.Metal, C(150, 40, 32), false) end
	for i = 0, 11 do local t = i * math.pi / 6; part(g, P(x + math.cos(t) * 0.95, Y + 4.2 + math.sin(t) * 0.95, z) * CFrame.Angles(0, 0, t), V3(0.16, 0.54, 0.2), M.Metal, C(150, 40, 32), false) end
	sign(label, x, Y + 7, (if end_ > 0 then z1 else z0) + end_ * 0.08, if end_ > 0 then 0 else 180, 1.8, 0.9)
end
-- пневмопочта: латунные трубы и станция у стены
local function post(cf: CFrame, top: number)
	part(g, cf * CF(0, 1.6, 0), V3(3.4, 3.2, 1.5), M.Wood, OAK, true)
	for i = -1, 1 do
		rod(g, (cf * CF(i, 3.2, 0)).Position, (cf * CF(i, top, 0)).Position, 0.5, M.Metal, BRASS); rod(g, (cf * CF(i, 3.3, 0)).Position, (cf * CF(i, 4.4, 0)).Position, 0.72, M.Metal, C(120, 92, 50))
	end
	local c = rod(g, (cf * CF(-0.9, 3.35, 0.9)).Position, (cf * CF(0.2, 3.35, 0.9)).Position, 0.42, M.Metal, C(150, 120, 66)); c.CastShadow = false
end

-- ============================================================ Ярус А: комната учёта получает дверь вниз
do
	local old = A:FindFirstChild("Records")
	if old then old:Destroy() end
	for _, m in A:GetChildren() do -- лист бумаг и мебель под новой дверью
		if m:IsA("Model") and m.Name == "PaperSpill" and (m:GetPivot().Position - P(-4.6, YA, 18).Position).Magnitude < 3 then m:Destroy() end
	end
	local S = { D(0, 30, "z", "steel", { flip = true }), D(-4.6, 16, "z", "steel", { flip = true }) }
	room(g, YA, S, -612, -462, -584, -448, 10, "office", { name = "RecordsTop" })
	doorway(g, S[2], YA)
	sign("ЧИТАЛЬНЫЙ ЗАЛ", -4.6, YA + 9.1, 16.9, 0, 4)
end
K.well(-8, 0, YA, 10, { D(-4.6, 16, "z", "steel", { up = 40 }), D(12.6, 0, "z", "steel") }, false, "StairAB")
task.wait()

-- ============================================================ Ярус Б
local B = {
	D(12.6, 0, "z", "steel", { flip = true }), D(13, -22, "z", "gate", { flip = true }), D(-12, -36, "x", "frame", { h = 8 }), D(-12, -62, "x", "steel"),
	D(44, -34, "x", "steel"), D(44, -57, "x", "frame", { h = 8 }),
}
for _, d in B do doorway(g, d, YB) end
do
	local Y = YB
	-- проходная: решётка с калиткой, будка дежурного
	local lo = R(Y, B, -4, -22, 30, 0, 11, "concrete", "Lobby")
	K.grille(1, Y, -11, 8.4, 9, 0); K.grille(14.8, Y, -11, 8.4, 9, 0); block(8, Y + 9, -11, 22.4, 2, 0.5, M.Metal, C(92, 98, 90))
	for _, x in { 5.3, 10.5 } do block(x, Y, -11, 0.5, 9, 0.6, M.CorrodedMetal, C(92, 76, 64)) end
	for i = 0, 5 do pipe(10.6 + i * 0.08, Y, -11.4 - i * 0.7, 10.6 + i * 0.08, Y + 8.6, -11.4 - i * 0.7, 0.2, C(92, 78, 68)) end -- распахнутая калитка
	for _, v in { 0.4, 4.4, 8.4 } do part(g, P(10.8, Y + v, -13.1, 90) * CFrame.Angles(0, -0.11, 0), V3(3.8, 0.3, 0.26), M.CorrodedMetal, C(84, 72, 62), false) end
	local BOOTH = C(84, 104, 88)
	K.partX(Y, 19, 29.2, -11, 11, { { 5.1, 7, 3.3, 4 } }, BOOTH); K.glass(24.1, Y + 3.3, -11, 7, 4, 0); K.partZ(Y, 19, -11, -0.8, 11, { { 3.4, 4.4 } }, BOOTH)
	put(g, "Console", P(24.1, Y, -8.6, 180), { scale = 0.85 }); put(g, "Chair", P(24, Y, -4.8, 8)); furn(g, "Locker", P(28, Y, -3, -90)); den(g, "Mug", P(26.6, Y + 2.7, -9), { solid = false }); put(g, "Fusebox", P(19.5, Y + 1.8, -9, 90))
	body(g, "NPCModels", "Military_Trooper", P(22, Y + 0.9, -3.4) * CFrame.Angles(-math.pi / 2, 0, 1.9))
	den(g, "Bench", P(-2, Y, -6, 90)); den(g, "Bench", P(-2, Y, -16.6, 90)); furn(g, "Sandbags", P(20, Y, -17, 200)); prop(g, "ArmyCrate", P(27.4, Y, -19.4, 6)); prop(g, "ArmyCrate", P(27.2, Y + 2.6, -19.2, -8))
	sign("ПРЕДЪЯВИ ПРОПУСК", 8, Y + 10, -10.7, 0, 5); sign("ХРАНИТЬ ВЕЧНО", 13, Y + 10.2, -21.1, 0, 7, 1, true); sign("ДЕЖУРНЫЙ", 24, Y + 8.6, -11.4, 180, 3); sign("НАВЕРХ", 12.6, Y + 9.4, -0.9, 180, 2.6)
	lamp("bulb", 8, Y + 11, -5.6, WARM, 1.7, 26, 2.6); lamp("bulb", 8, Y + 11, -16.6, WARM, 1.6, 26, 2.6); lamp("cage", 28.9, Y + 8, -6, RED, 1.2, 16, -90); litter(g, lo, rng, { paper = 5, rubble = 2 })

	-- читальный зал
	local ha = R(Y, B, -12, -68, 44, -22, 18, "office", "Hall")
	local GALLERY = C(96, 70, 50)
	K.slab(-11.2, -67.2, 43.2, -60, Y + 9, 0.7, GALLERY, M.WoodPlanks); K.slab(36, -60, 43.2, -22.8, Y + 9, 0.7, GALLERY, M.WoodPlanks)
	for _, q in { { 6, -60.3 }, { 16, -60.3 }, { 26, -60.3 }, { 36.3, -60.3 }, { 36.3, -47 }, { 36.3, -40 }, { 36.3, -26 } } do
		pipe(q[1], Y, q[2], q[1], Y + 18, q[2], 1, C(70, 78, 70), true); pipe(q[1], Y, q[2], q[1], Y + 0.6, q[2], 1.9, C(60, 58, 54)); pipe(q[1], Y + 7.5, q[2], q[1], Y + 8.3, q[2], 1.7, C(60, 66, 60)); pipe(q[1], Y + 16.8, q[2], q[1], Y + 18, q[2], 1.9, C(60, 66, 60))
	end
	local GY = Y + 9
	K.rail(P(-0.8, GY, -60.2).Position, P(36.2, GY, -60.2).Position); K.rail(P(36.2, GY, -60.2).Position, P(36.2, GY, -23).Position); K.rail(P(-11, GY, -60.2).Position, P(-6.2, GY, -60.2).Position, 2.4)
	K.stairs(P(-3.5, Y, -43).Position, P(-3.5, GY, -60).Position, 5, M.WoodPlanks, C(116, 84, 58))
	for _, x in { -6.1, -0.9 } do -- поручни лестницы
		for _, v in { 1.8, 3.4 } do pipe(x, Y + v, -43, x, GY + v, -60, 0.24) end
		for i = 0, 4 do pipe(x, Y + i * 2.25, -43 - i * 4.25, x, Y + i * 2.25 + 3.4, -43 - i * 4.25, 0.26) end
		local a, b = P(x, Y + 2, -43).Position, P(x, GY + 2, -60).Position
		local w = part(g, CFrame.lookAt((a + b) / 2, b), V3(0.3, 3.8, (b - a).Magnitude), M.Metal, OAK, true); w.Name, w.Transparency, w.CastShadow = "Guard", 1, false
	end
	for i = 0, 9 do put(g, if i == 4 then "Shelving" else "Bookcase", P(-8 + i * 5.1, GY, -66.3)) end
	for i = 0, 4 do put(g, "Bookcase", P(42.3, GY, -56 + i * 6, -90)) end
	prop(g, "WoodCrate", P(-9.2, GY, -63.4, 8)); put(g, "PaperSpill", P(20, GY, -63, 40)); put(g, "PaperSpill", P(39, GY, -44, 100)); put(g, "Chair", P(30, GY, -62.4, 150))
	for i = 0, 11 do put(g, "Files", P(2 + i * 2.1 + (if i > 5 then 4 else 0), Y, -65.9), { tint = STEEL }) end
	-- картотека: два острова с буквами
	for i, q in { { 22.4, -27.4, "А–Г" }, { 27.5, -27.4, "Д–И" }, { 22.4, -35.4, "К–П" }, { 27.5, -35.4, "Р–С" } } do
		catalog(P(q[1] :: any, Y, (q[2] :: any) + 1), q[3] :: any, i == 4); catalog(P(q[1] :: any, Y, (q[2] :: any) - 1, 180), q[3] :: any)
	end
	den(g, "Lamp", P(29.4, Y + 6.2, -34.2, 180), { solid = false }) -- лампа над ящиком «С»
	do local a = part(g, P(28.5, Y + 6.9, -32), V3(0.2, 0.2, 0.2), M.Neon, WARM, false); a.Transparency, a.CastShadow = 1, false; light(a, C(255, 220, 160), 1.7, 15) end
	for _, q in { { 0.5, -27.4, "Т–Ф" }, { 5.6, -27.4, "Х–Я" } } do catalog(P(q[1] :: any, Y, (q[2] :: any) + 1), q[3] :: any, q[1] == 0.5); catalog(P(q[1] :: any, Y, (q[2] :: any) - 1, 180), q[3] :: any) end
	sign("КАРТОТЕКА", 25, Y + 10, -22.9, 180, 5, 1.2); sign("ПОДВИЖНЫЕ СТЕЛЛАЖИ", -11.1, Y + 9.2, -36, 90, 5.6); sign("СПЕЦХРАН. ВХОД ПО СПИСКУ", -11.1, Y + 11.4, -56, 90, 7, 1.1, true); sign("ПЛЁНКА", 43.1, Y + 8.15, -34, -90, 2.6, 0.5)
	-- столы с зелёными лампами
	for i, q in { { 8, -42 }, { 24, -42 }, { 8, -52 }, { 24, -52 } } do
		local x, z = q[1], q[2]
		block(x, Y + 2.7, z, 12, 0.35, 3.6, M.Wood, C(118, 84, 56)); block(x, Y + 3.05, z, 11.2, 0.04, 2.8, M.Fabric, C(42, 74, 56), nil, false)
		for _, s in { -5.2, 5.2 } do block(x + s, Y, z, 0.7, 2.7, 3, M.Wood, C(88, 62, 42)) end
		for _, s in { -3.4, 3.4 } do
			pipe(x + s, Y + 3.05, z, x + s, Y + 4.7, z, 0.16, BRASS, false, M.Metal); pipe(x + s, Y + 3.05, z, x + s, Y + 3.2, z, 0.9, BRASS, false, M.Metal)
			local on = (i + (if s > 0 then 1 else 0)) % 3 ~= 0
			local sh = part(g, P(x + s, Y + 4.8, z), V3(1.9, 0.5, 0.8), if on then M.Neon else M.Glass, if on then C(26, 92, 54) else C(34, 62, 46), false); sh.CastShadow = false
			if on and s > 0 then light(sh, C(190, 224, 160), 1.1, 15) end
			if rng:NextNumber() > 0.3 then put(g, "Chair", P(x + s + rng:NextNumber(-0.5, 0.5), Y, z + 3.2, 180 + rng:NextNumber(-30, 30))) end
			if rng:NextNumber() > 0.4 then put(g, "Chair", P(x + s, Y, z - 3.2, rng:NextNumber(-30, 30))) end
		end
		furn(g, "Papers", P(x + 1, Y + 3.1, z + 0.4, i * 50), { solid = false }); den(g, "BookPile", P(x - 1.2, Y + 3.08, z, i * 30), { solid = false })
	end
	body(g, "NPCModels", "Researcher_Scientist", P(16, Y + 0.9, -56) * CFrame.Angles(-math.pi / 2, 0, 0.8))
	post(P(33, Y, -23.8), 18); part(g, P(13, Y + 0.03, -40), V3(4.4, 0.06, 34), M.Fabric, C(104, 46, 38), false)
	part(g, P(16, Y + 14.2, -67.05), V3(22, 2.2, 0.12), M.Fabric, C(126, 38, 32), false); plate(g, "БУМАГА ПОМНИТ ВСЁ", P(16, Y + 14.2, -66.9), 18, 1.5, C(126, 38, 32), C(222, 200, 150))
	for i, q in { { 13, -32 }, { 13, -50 }, { 30, -48 }, { -6, -32 } } do lamp("bulb", q[1], Y + 18, q[2], WARM, if i == 3 then 1.3 else 2, 36, 6) end
	lamp("cage", 20, GY + 6.4, -66.9, ORANGE, 1.2, 20, 0); lamp("cage", 42.9, GY + 6.4, -38, ORANGE, 1.2, 20, -90); lamp("cage", -11.1, Y + 7.4, -52, RED, 1.2, 18, 90)
	litter(g, ha, rng, { paper = 12, rubble = 2 })
	task.wait()

	-- подвижные стеллажи на рельсах
	local mo = R(Y, B, -46, -50, -12, -22, 11, "concrete", "Mobile")
	for _, z in { -47.5, -41, -31, -25 } do for _, s in { -0.4, 0.4 } do part(g, P(-29, Y + 0.06, z + s), V3(32, 0.14, 0.16), M.Metal, C(120, 116, 108), false) end end
	for i, q in { { -43.4, false, false }, { -40, false, false }, { -36.6, false, true }, { -26.8, true, false }, { -23.4, false, true }, { -17.4, true, false } } do
		stack(q[1] :: any, -33, -23.2, q[2] :: any, q[3] :: any, -1, tostring(1960 + i * 4)); stack((q[1] :: any) + (if i == 5 then 0.6 else 0), -48.8, -39, q[2] :: any, q[3] :: any, 1, tostring(1959 + i * 4))
	end
	body(g, "NPCModels", "Drifter_Leather", P(-20.6, Y + 0.9, -28) * CFrame.Angles(-math.pi / 2, 0, 0.1)) -- зажало между рядами
	put(g, "Rail", P(-31.6, Y, -48, 90), { scale = 0.8 }); for _, q in { { -32, -28, 12 }, { -30.4, -44, -20 } } do for n = 0, 1 do part(g, P(q[1], Y + 0.85 + n * 1.7, q[2], q[3] + n * 9), V3(2.6, 1.7, 2), M.Cardboard, C(150, 118, 82), true) end end
	lamp("tube", -31.7, Y + 11, -28, COLD, 1.4, 26, 90); lamp("tube", -31.7, Y + 11, -44, COLD, 0.9, 24, 90); lamp("tube", -19, Y + 11, -36, COLD, 1.3, 26, 0); lamp("cage", -45.1, Y + 8, -36, RED, 1.3, 20, 90)
	sign("НЕ СТОЙ МЕЖДУ РЯДАМИ", -45.1, Y + 9.6, -36, 90, 6, 1, true); litter(g, mo, rng, { paper = 9, puddle = 1 })
	task.wait()

	-- плёнкохранилище: проектор ещё крутит кадр
	local fi = R(Y, B, 44, -46, 66, -22, 11, "dark", "Film")
	local screen = part(g, P(63.9, Y + 5.6, -34), V3(0.1, 6, 9), M.SmoothPlastic, C(208, 200, 176), false); screen.Name = "Screen"
	plate(g, "ФОНД 17 · КАДР 0412", P(63.76, Y + 5.6, -34, -90), 7, 1.6, C(208, 200, 176), C(70, 62, 50))
	for _, v in { 2.4, 8.8 } do block(63.9, Y + v, -34, 0.3, 0.3, 9.6, M.Wood, C(60, 46, 36), nil, false) end
	block(54, Y, -34, 2.4, 3, 2.4, M.Metal, C(84, 92, 86)); block(54, Y + 3, -34, 2.6, 1.5, 1.3, M.Metal, C(52, 56, 54)); pipe(55.3, Y + 3.8, -34, 56.2, Y + 3.8, -34, 0.6, C(40, 40, 40)); for _, s in { -0.9, 0.9 } do pipe(54 + s, Y + 5.3, -34.1, 54 + s, Y + 5.3, -33.8, 1.6, C(70, 72, 70)) end
	local lens = part(g, P(56.3, Y + 3.8, -34, -90), V3(0.4, 0.4, 0.1), M.Neon, C(240, 232, 204), false)
	local sp = Instance.new("SpotLight"); sp.Face, sp.Angle, sp.Range, sp.Brightness, sp.Color = Enum.NormalId.Front, 58, 16, 2.2, C(240, 226, 186); sp.Parent = lens
	for i = 0, 2 do put(g, "Shelving", P(49 + i * 6.2, Y, -44.4), { tint = STEEL }) end
	for i = 0, 1 do put(g, "Files", P(61 + i * 2.1, Y, -24, 180), { tint = STEEL }) end
	for i = 0, 6 do local t = i * 2.4; pipe(48 + t * 0.9, Y + 3.18, -25 + math.sin(t) * 0.6, 48 + t * 0.9, Y + 3.34, -25 + math.sin(t) * 0.6, 1.1, C(104, 108, 100), false, M.Metal) end
	put(g, "LabBench", P(51, Y, -24.6, 180)); put(g, "LabBench", P(59, Y, -24.6, 180), { solid = true }); put(g, "Scope", P(59, Y + 3.1, -24.6, 180)); put(g, "Chair", P(51, Y, -34.4, -90)); put(g, "Chair", P(50.6, Y, -37.6, -70))
	sign("ОГНЕОПАСНО", 55, Y + 8.8, -45.1, 0, 3.6, 0.9, true); lamp("cage", 55, Y + 7.4, -22.9, RED, 1.9, 24, 180); lamp("cage", 46, Y + 8, -45.1, RED, 1.3, 20, 0); litter(g, fi, rng, { paper = 3, rubble = 1 })

	-- реставрация: листы сохнут на верёвках, пресс
	local re = R(Y, B, 44, -68, 66, -46, 11, "tile", "Repair")
	for i, z in { -50, -53, -61, -64 } do
		pipe(45, Y + 7.6, z, 65, Y + 7.6, z, 0.07, C(60, 54, 46), false, M.Fabric)
		for k = 0, 7 do if rng:NextNumber() > 0.25 then local p = part(g, P(47 + k * 2.3, Y + 6.55, z) * CFrame.Angles(rng:NextNumber(-0.12, 0.12), rng:NextNumber(-0.1, 0.1), rng:NextNumber(-0.06, 0.06)), V3(1.5, 2, 0.03), M.SmoothPlastic, PAPER:Lerp(C(150, 128, 92), rng:NextNumber()), false); p.CastShadow = false end end
		if i == 2 then put(g, "LabBench", P(56, Y, z)); put(g, "Glassware", P(56, Y + 3.1, z)) end
	end
	put(g, "LabBench", P(56, Y, -62)); furn(g, "Papers", P(55, Y + 3.12, -62), { solid = false }); put(g, "FumeHood", P(63.8, Y, -57, -90)); prop(g, "Barrel", P(63.6, Y, -49, 10), C(96, 104, 84)); prop(g, "Barrel", P(61.2, Y, -48.4, 70), C(96, 74, 58))
	block(48.4, Y, -65.6, 4, 2.6, 3, M.CorrodedMetal, C(74, 78, 72)); for _, s in { -1.7, 1.7 } do block(48.4 + s, Y + 2.6, -65.6, 0.4, 4.2, 0.8, M.CorrodedMetal, C(74, 78, 72)) end; block(48.4, Y + 6.8, -65.6, 4.2, 0.7, 1.2, M.CorrodedMetal, C(74, 78, 72)); block(48.4, Y + 3.8, -65.6, 2.8, 0.4, 2.4, M.Metal, C(90, 94, 88), nil, false); pipe(48.4, Y + 4, -65.6, 48.4, Y + 8.6, -65.6, 0.5, C(130, 124, 112), false, M.Metal); pipe(47.2, Y + 8.6, -65.6, 49.6, Y + 8.6, -65.6, 0.26, C(150, 40, 32), false, M.Metal)
	lamp("tube", 55, Y + 11, -56, COLD, 1.5, 28, 0); sign("РЕСТАВРАЦИЯ", 55, Y + 9.4, -67.1, 0, 4.4); litter(g, re, rng, { paper = 6, puddle = 2, shard = 10 })
end
K.well(-36, -68, YB, 11, { D(-12, -62, "x", "steel", { up = 40 }), D(-33, -52, "z", "steel") }, true, "StairBC")
task.wait()

-- ============================================================ Ярус В
local V = { D(-33, -52, "z", "steel", { flip = true }), D(-24, -46, "x", "steel"), D(48, -40, "x", "frame", { h = 8 }) }
for _, d in V do doorway(g, d, YC) end
do
	local Y = YC
	-- шлюз охраны: пульт круглой двери
	local lk = R(Y, V, -46, -52, -24, -34, 11, "steel", "GuardLock")
	put(g, "Console", P(-43, Y, -43, 90)); put(g, "Chair", P(-39.4, Y, -43, -90)); put(g, "Mainframe", P(-43.4, Y, -37.6, 90)); put(g, "Fusebox", P(-45.1, Y + 1.8, -49, 90)); furn(g, "Locker", P(-36, Y, -35.6, 180)); furn(g, "Locker", P(-33.2, Y, -35.6, 180))
	furn(g, "Sandbags", P(-38, Y, -48.6, 190)); body(g, "NPCModels", "Military_Trooper", P(-36, Y + 0.9, -46.6) * CFrame.Angles(-math.pi / 2, 0, -0.7))
	sign("ПОСТ ХРАНИЛИЩА", -45.1, Y + 9.2, -43, 90, 4.6); sign("СПЕЦХРАН", -24.9, Y + 9.3, -46, -90, 3.6, 0.9, true); lamp("bulb", -35, Y + 11, -44, WARM, 1.8, 28, 2.6); lamp("cage", -45.1, Y + 7.6, -40, RED, 1, 14, 90); litter(g, lk, rng, { paper = 4, rubble = 1 })

	-- спецхран: три камеры с изъятым
	local sp = R(Y, V, -24, -52, 12, -26, 11, "concrete", "Cells")
	for _, x in { -12, 0 } do K.partZ(Y, x, -40, -26.8, 11, {}, C(112, 112, 104), M.Concrete) end
	for i = 0, 2 do -- над решётками балка
		block(-18 + i * 12, Y + 9, -40, 12, 2, 0.8, M.Concrete, C(104, 104, 98)); sign("ЯЧЕЙКА " .. tostring(14 + i), -18 + i * 12, Y + 10, -40.5, 180, 3.4)
	end
	K.grille(-20, Y, -40, 6.4, 9, 0); K.grille(-13.1, Y, -40, 1.5, 9, 0); K.grille(-6, Y, -40, 11.3, 9, 0); K.grille(3.4, Y, -40, 6.2, 9, 0); K.grille(11, Y, -40, 0.8, 9, 0) -- камеры 14 и 16 открыты
	put(g, "Shelving", P(-20.2, Y, -27.9, 180), { tint = STEEL }); put(g, "Shelving", P(-15.2, Y, -27.9, 180), { tint = STEEL }); prop(g, "WoodCrateIron", P(-21.4, Y, -36.6, 8)); prop(g, "WoodCrate", P(-21.2, Y, -32.8, -12)); prop(g, "Backpack", P(-16, Y, -31, 30), nil, false)
	exhibit(g, P(-6, Y, -31), "art_stormheart"); furn(g, "Bed", P(-10, Y, -33)); body(g, "NPCModels", "Drifter_Gasmask", P(-2.6, Y + 0.9, -34) * CFrame.Angles(-math.pi / 2, 0, 0.3)); sign("НЕ ВСКРЫВАТЬ", -6, Y + 7.6, -26.9, 180, 3.6, 0.9, true)
	for i = 0, 2 do put(g, "Files", P(3 + i * 2.1, Y, -28.2, 180), { tint = STEEL }) end; prop(g, "ArmyCrate", P(9.6, Y, -36.6, 84))
	post(P(-6, Y, -50.6), 11); den(g, "Bench", P(-16, Y, -50.6))
	lamp("bulb", -18, Y + 11, -46, WARM, 1.5, 26, 2.6); lamp("bulb", 2, Y + 11, -46, WARM, 1.7, 28, 2.6); lamp("cage", -6, Y + 6, -26.9, TEAL, 1.5, 18, 180); lamp("cage", -18, Y + 9.4, -26.9, ORANGE, 1, 16, 180); lamp("cage", 6, Y + 8.4, -26.9, ORANGE, 1.2, 18, 180); litter(g, sp, rng, { paper = 6, rubble = 2, puddle = 2 })
	task.wait()

	-- хранилище: стены из ячеек, сейфы рядами, дело на столе в центре
	local va = R(Y, V, 12, -64, 48, -28, 16, "steel", "Vault", { noPipe = true })
	local BOX, TAG = C(120, 128, 120), C(196, 184, 150)
	local n = 101
	block(30, Y + 0.5, -62.95, 31.4, 12.7, 0.5, M.Metal, C(84, 92, 86)); block(30, Y + 0.5, -29.05, 31.4, 12.7, 0.5, M.Metal, C(84, 92, 86)); block(46.95, Y + 0.5, -54.9, 0.5, 12.7, 12.6, M.Metal, C(84, 92, 86))
	for i = 0, 4 do for _, v in { 0, 1 } do drawers(P(17.6 + i * 6.2, Y + 3.6 + v * 6.4, -62.66), 6, 6, 6, 5, BOX, TAG, n); drawers(P(17.6 + i * 6.2, Y + 3.6 + v * 6.4, -29.34, 180), 6, 6, 6, 5, BOX, TAG, n + 300); n += 30 end end
	for i = 0, 1 do for _, v in { 0, 1 } do drawers(P(46.66, Y + 3.6 + v * 6.4, -58 + i * 6.2, -90), 6, 6, 6, 5, BOX, TAG, n + 300); n += 30 end end
	for _, q in { { 20.4, 4.6, -62.4 }, { 33.1, 8.2, -62.4 }, { 24.2, 3.2, -62.4 } } do block(q[1], Y + q[2], q[3], 0.8, 0.9, 1.2, M.Metal, C(96, 104, 98), nil, false) end -- выдвинутые ячейки
	for i = 0, 3 do for _, z in { -56, -36 } do
		local x = 18 + i * 7.4
		if not (i == 3 and z == -36) then put(g, "Safe", P(x, Y, z, (if z == -56 then 0 else 180) + (if i == 1 then 12 else 0)), { scale = 1.6 }) end
	end end
	-- круглая площадка
	local CX, CZ = 29, -46
	pipe(CX, Y, CZ, CX, Y + 0.5, CZ, 15, C(96, 100, 94), true, M.DiamondPlate); pipe(CX, Y + 0.5, CZ, CX, Y + 1, CZ, 12, C(110, 112, 104), true, M.Concrete)
	for i = 0, 3 do local t = math.rad(45 + i * 90); pipe(CX + math.cos(t) * 5.2, Y + 1, CZ + math.sin(t) * 5.2, CX + math.cos(t) * 5.2, Y + 16, CZ + math.sin(t) * 5.2, 0.9, BRASS, true, M.Metal) end
	for i = 0, 15 do local t = i * math.pi / 8; part(g, P(CX + math.cos(t) * 5.2, Y + 12.4, CZ + math.sin(t) * 5.2) * CFrame.Angles(0, -t, 0), V3(0.5, 0.7, 2.15), M.Metal, BRASS, false) end
	put(g, "Office", P(CX, Y + 1, CZ, -90)); put(g, "Chair", P(CX + 3, Y + 1, CZ, -96))
	sign("ХРАНИТЬ ВЕЧНО", 46.9, Y + 13.6, -46, -90, 9, 1.6, true); sign("К ПЕЧИ", 46.9, Y + 9.1, -40, -90, 2.6); sign("ЯЧЕЙКИ 101–400", 30, Y + 14.3, -62.6, 0, 7, 1.1)
	lamp("bulb", CX, Y + 16, CZ, WARM, 2.2, 30, 5); lamp("bulb", 18, Y + 16, -56, ORANGE, 1.1, 24, 4); lamp("bulb", 41, Y + 16, -56, TEAL, 1.2, 26, 4); lamp("bulb", 20, Y + 16, -35, TEAL, 1.2, 26, 4); lamp("cage", 46.9, Y + 7, -34, RED, 1.2, 18, -90); litter(g, va, rng, { paper = 9 })
	task.wait()

	-- печь: сюда везли то, чего не должно быть
	local bu = R(Y, V, 48, -52, 68, -28, 13, "brick", "Furnace", { noPipe = true })
	block(58, Y, -48.6, 12, 9, 5.2, M.Brick, C(112, 70, 54)); block(58, Y + 9, -48.9, 7, 4, 4, M.Brick, C(98, 62, 48)); block(58, Y, -45.8, 13, 0.7, 1.4, M.Concrete, C(92, 88, 80))
	for _, s in { -3, 3 } do
		local f = part(g, P(58 + s, Y + 3.6, -45.96), V3(3, 2.8, 0.12), M.Neon, C(206, 74, 20), false); f.CastShadow = false
		if s > 0 then light(f, C(255, 138, 62), 2.4, 26, 0.3) end
		for k = -2, 2 do pipe(58 + s + k * 0.65, Y + 2.2, -45.8, 58 + s + k * 0.65, Y + 5, -45.8, 0.16, C(40, 38, 36)) end
		for _, v in { 2.1, 5.1 } do block(58 + s, Y + v - 0.15, -45.9, 3.5, 0.3, 0.4, M.CorrodedMetal, C(52, 46, 42), nil, false) end
		part(g, P(58 + s + (if s > 0 then 2.9 else -2.9), Y + 3.6, -44.6) * CFrame.Angles(0, if s > 0 then -1.1 else 1.1, 0), V3(3, 2.9, 0.3), M.CorrodedMetal, C(58, 50, 46), false)
	end
	for i, q in { { 52, -43, 0.7 }, { 63, -42.6, 0.6 }, { 57, -42.4, 0.45 } } do furn(g, "Rubble", P(q[1], Y - 0.15, q[2], i * 70), { solid = false, scale = q[3], tint = { Concrete = C(52, 50, 48), Brick = C(60, 52, 48) } }) end
	for i, q in { { 51, -32, 10 }, { 54, -31, -14 }, { 51.6, -35.4, 30 } } do for k = 0, 1 + i % 2 do part(g, P(q[1], Y + 0.85 + k * 1.7, q[2], q[3] + k * 11), V3(2.6, 1.7, 2), M.Cardboard, C(140, 108, 76):Lerp(C(44, 36, 30), 0.2 * i), true) end end
	sign("СЖЕЧЬ ПРИ ДВУХ СВИДЕТЕЛЯХ", 58, Y + 10.4, -46.8, 0, 6.6, 1, true); put(g, "Duct", P(58, Y + 11, -30, 90), { scale = 0.9 }); lamp("bulb", 57, Y + 13, -35, ORANGE, 1.5, 26, 3.4); litter(g, bu, rng, { paper = 7, rubble = 2 })
end
-- круглая дверь: диск, спицы, засовы; s: в какую сторону лицом
local function disk(x: number, z: number, s: number)
	local y = YC + 4.8
	pipe(x, y, z, x + s * 0.5, y, z, 10.6, C(84, 90, 86), false, M.Metal); pipe(x + s * 0.5, y, z, x + s * 1.3, y, z, 8.8, C(118, 124, 118), true, M.Metal); pipe(x + s * 1.3, y, z, x + s * 1.5, y, z, 6.4, C(96, 102, 98), false, M.Metal)
	for i = 0, 11 do local t = i * math.pi / 6; pipe(x + s * 0.9, y + math.sin(t) * 3.9, z + math.cos(t) * 3.9, x + s * 1.1, y + math.sin(t) * 5.1, z + math.cos(t) * 5.1, 0.55, C(160, 160, 150), false, M.Metal) end
	for i = 0, 2 do part(g, P(x + s * 2.1, y, z) * CFrame.Angles(i * math.pi / 3, 0, 0), V3(0.3, 4.4, 0.3), M.Metal, BRASS, false) end
	for i = 0, 15 do local t = i * math.pi / 8; part(g, P(x + s * 2.1, y + math.sin(t) * 2.2, z + math.cos(t) * 2.2) * CFrame.Angles(-t, 0, 0), V3(0.32, 0.9, 0.3), M.Metal, BRASS, false) end
	pipe(x + s * 1.4, y, z, x + s * 2.4, y, z, 0.8, BRASS, false, M.Metal)
	for _, v in { -2.6, 2.6 } do block(x + s * 0.9, y + v - 0.6, z + 5.4, 1.4, 1.2, 1.6, M.Metal, C(70, 74, 70), nil, false) end
end
disk(11.2, -46, -1); disk(12.8, -46, 1)
sign("ХРАНИЛИЩЕ", 11.1, YC + 10.4, -46, -90, 3.6, 0.8)
-- клеть подъёмника: рама, створки, трос; cf: середина порога, лицо в +Z
local function lift(cf: CFrame, title: string)
	part(g, cf * CF(0, 4.2, -0.1), V3(5.6, 8.4, 0.3), M.Metal, C(30, 32, 30), true)
	for _, s in { -1, 1 } do part(g, cf * CF(s * 2.9, 4.3, 0.2), V3(0.6, 8.6, 1), M.CorrodedMetal, C(112, 84, 64), true); part(g, cf * CF(s * 1.3, 4, 0.16), V3(2.5, 7.8, 0.16), M.DiamondPlate, C(104, 108, 100), false) end
	part(g, cf * CF(0, 8.7, 0.2), V3(6.4, 0.7, 1), M.CorrodedMetal, C(112, 84, 64), true); part(g, cf * CF(0, 4, 0.28), V3(0.1, 7.8, 0.1), M.Metal, C(24, 24, 24), false)
	for i = -2, 2 do part(g, cf * CF(i * 1.1, 0.35, 0.3), V3(0.55, 0.6, 0.06), M.Metal, if i % 2 == 0 then C(190, 150, 40) else C(34, 34, 32), false) end
	plate(g, title, cf * CF(0, 8.7, 0.75), 4.8, 0.6, C(150, 132, 74), C(28, 26, 22)); put(g, "Fusebox", cf * CF(4.6, 2.4, 0), { scale = 0.5 })
end
lift(P(67.1, YC, -35, -90), "ПОДЪЁМНИК ДЛЯ БУМАГ"); lift(P(20.9, YA, 22, 90), "ПОДЪЁМНИК ДЛЯ БУМАГ")
task.wait()

-- ============================================================ Метки
do
	local function volume(tag: string, name: string, parent: Instance, attrs: any, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number)
		mark(parent, tag, name, CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V3(x1 - x0, y1 - y0, z1 - z0), attrs)
	end
	region("Region_WorksArchive", -616, -548, -466, -382, YA - 4, YA + 20) -- шахта коллектора начинается у z -385: имя места там не наше
	volume("Zone_RegionVolume", "Region_WorksArchiveDeep", WORLD.WorldMarkers, { RegionId = ID, DisplayName = "Архив завода", AmbientProfile = "underground", FogDensityBias = 0.25, DangerTier = 2 }, -650, -528, YC - 5, YA + 12, -552, -461)
	volume("Zone_BlowoutShelter", "Shelter_WorksArchiveDeep", G, { RegionId = ID, ShelterId = "shelter_works_archive_deep", DisplayName = "Архив завода" }, -650, -528, YC - 5, YA + 12, -552, -461)
end
K.lever("Quest_archive_card", P(28.5, YB + 4.3, -32.2), "read_archive_card", QUEST, "Ящик «С»", "Найти карточку")
K.lever("Quest_archive_vault", P(-42.2, YC + 3.9, -43), "open_archive_vault", QUEST, "Пульт хранилища", "Отвести засовы")
shift("WorksArchive", "Quest_strelok_file", P(28.8, YC + 4.1, -46.4, 76))
mutant("WorksArchive", "archive_gnawers_01", "MutantSpawn_ArchiveHall", -600 + 16, YB, -478 - 47, "Gnawer", 3, 18, 2, 600)
mutant("WorksArchive", "archive_crawlers_03", "MutantSpawn_ArchiveMobile", -600 - 32, YB, -478 - 36, "Crawler", 2, 12, 2, 900)
mutant("WorksArchive", "archive_shade_01", "MutantSpawn_ArchiveVault", -600 + 40, YC, -478 - 46, "Shade", 1, 14, 3, 900)
K.box("Loot_archive_gallery", P(40, YB + 9, -24.4, 180), "works_archive_02", "Шкаф хранителя", "factory_industrial", 3)
K.box("Loot_archive_film", P(63.6, YB, -42, -90), "works_archive_03", "Шкаф лаборанта", "lab_classified", 3)
K.box("Loot_archive_guard", P(-27, YC, -36.2, 180), "works_archive_04", "Оружейный шкаф поста", "military_armory", 3)
K.box("Loot_archive_cell", P(4, YC, -36.6, 0), "works_archive_05", "Изъятое. Ячейка 16", "military_armory", 3)
copy(G, "Anomaly_fac_burner_01", "Anomaly_archive_burner_01", P(58, YC + 2.2, -41), { AnomalyId = "archive_burner_01", RegionId = ID, Radius = 4, Damage = 20, ArtifactSpawnChance = 0.5, ArtifactTier = 3 })
local SHUT = "Двенадцать засовов. Пульт на посту, у лестницы"
K.gate("Portal_ArchiveVaultOuter", "Войти", "Хранилище", "portal_archive_vault_outer", "portal_archive_vault_inner", P(9.6, YC + 4.2, -46), V3(1, 7.6, 7), P(5, YC + 3.6, -46, 90), "open_archive_vault", SHUT)
K.gate("Portal_ArchiveVaultInner", "Выйти", "Спецхран", "portal_archive_vault_inner", "portal_archive_vault_outer", P(14.4, YC + 4.2, -46), V3(1, 7.6, 7), P(17, YC + 3.6, -46, -90), "open_archive_vault", SHUT)
K.gate("Portal_ArchiveLiftLow", "Подняться", "Кладовая архива", "portal_archive_lift_low", "portal_archive_lift_top", P(66.4, YC + 4.2, -35), V3(1.4, 7.6, 5), P(61, YC + 3.6, -35, 90), "take_strelok_file", "Подъёмник для бумаг. Щиток требует номер дела, которое вывозят")
K.gate("Portal_ArchiveLiftTop", "Спуститься", "Печь под архивом", "portal_archive_lift_top", "portal_archive_lift_low", P(21.6, YA + 4.2, 22), V3(1.4, 7.6, 5), P(27, YA + 3.6, 22.5, -90), "take_strelok_file", "Подъёмник для бумаг стоит внизу. Отсюда его не вызвать")
return ("Архив: новая площадь %d, деталей %d"):format(K.area, #g:GetDescendants())
