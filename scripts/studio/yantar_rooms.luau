-- ART:yantar_rooms
-- Комнаты завода «Янтарь»: заводоуправление (вестибюль, кадры, директор, бухгалтерия, архив, зал совещаний), склад, верстаки цеха.
-- Запуск: Edit, world_kit.luau и lab_kit.luau впереди, после yantar_factory.luau. Можно повторять.
local R = WORLD.Regions.Yantar
local F = R.Factory
local S = fresh(R, "FactoryRooms")
local rng = Random.new(31)
local PAD = 17
local office, depot, hall = CF(-523, PAD, 212) * yaw(90), CF(-418, PAD, 200) * yaw(-90), CF(-470, PAD, 268) * yaw(180)
do -- прежняя редкая мебель (ставил yantar_factory.luau до 02.01.2027)
	local DROP = {}
	for n in ("Desk Locker Mattress Rubble Office Chair Safe Files Bookcase PaperSpill Blackboard Shelving Pallets WoodCrate Barrel"):gmatch("%w+") do DROP[n] = true end
	for _, o in F:GetChildren() do
		if DROP[o.Name] then
			local p = (o :: any):GetPivot().Position
			local a, b, c = office:PointToObjectSpace(p), depot:PointToObjectSpace(p), hall:PointToObjectSpace(p)
			if (math.abs(a.X) < 28 and math.abs(a.Z) < 10) or (math.abs(b.X) < 25 and math.abs(b.Z) < 7) or (o.Name == "Rubble" and math.abs(c.X - 24) < 3 and math.abs(c.Z - 9) < 3) then o:Destroy() end
		elseif o.Name == "ArmyCrate" then
			local c = hall:PointToObjectSpace((o :: any):GetPivot().Position)
			if math.abs(c.X - 16) < 2 and math.abs(c.Z - 8) < 2 then o:Destroy() end
		end
	end
end
do -- подход к крыльцу заводоуправления и к складу: без грузовика и кустов
	for _, o in F:GetChildren() do
		local p = (o :: any):IsA("PVInstance") and (o :: any):GetPivot()
		if o.Name == "Truck" and p and (p.Position - V3(-500, p.Position.Y, 214)).Magnitude < 3 then (o :: any):PivotTo(p + V3(3, ground(-497, 228) - ground(-500, 214), 14)) end
	end
	local green = F:FindFirstChild("Greenery", true)
	for _, o in if green then green:GetChildren() else {} do
		local p = (o :: any):GetPivot().Position
		local a, b = office:PointToObjectSpace(p), depot:PointToObjectSpace(p)
		if (a.X > -1 and a.X < 13 and a.Z > 9 and a.Z < 24) or (b.X > -24 and b.X < -14 and b.Z > 6 and b.Z < 20) then o:Destroy() end
	end
end
local function off(x: number, z: number, deg: number?, fl: number?, up: number?): CFrame return office * CF(x, 0.85 + (fl or 0) * 11 + (up or 0), z) * yaw(deg or 0) end
local function lamp(x: number, z: number, fl: number, color: Color3, b: number, dead: boolean?)
	local p = off(x, z, 0, fl, 10.2).Position
	tube(S, p.X, p.Y, p.Z, color, b, 24, 90, dead)
end
local function workplace(x: number, z: number, deg: number, fl: number) -- стол со стулом: человек сидит с задней стороны
	local cf = off(x, z, deg, fl)
	put(S, "Office", cf)
	put(S, "Chair", cf * CF(rng:NextNumber(-0.6, 0.6), 0, -3) * yaw(rng:NextNumber(-25, 25)))
end

-- ============================================================ 1 этаж: вестибюль и кадры
do
	local w = office * CF(-9, 0.85, 9.2) * yaw(90)
	wall(S, w, 18.4, 10.4, { { 9.2, 0, 4.2, 8 } }, C(176, 172, 156), M.Plaster, 0.6)
	for _, s in { -1, 1 } do part(S, w * CF(9.2 + s * 2.1, 4, 0), V3(0.4, 8, 1), M.Wood, C(150, 142, 120), false) end
	part(S, w * CF(9.2, 8, 0), V3(4.6, 0.4, 1), M.Wood, C(150, 142, 120), false)
	plate(S, "ОТДЕЛ КАДРОВ", off(-8.66, 0, 90, 0, 9.2), 4.6, 0.8)
	-- вахта
	furn(S, "Desk", off(12.2, -4.4)); put(S, "Chair", off(12.2, -7, 8)); furn(S, "Radio", off(14, -4.4, 0, 0, 3), { solid = false }); furn(S, "Papers", off(11.6, -4.2, 30, 0, 3.02), { solid = false }); den(S, "Mug", off(10.4, -4.9, 0, 0, 3), { solid = false })
	furn(S, "Locker", off(15.2, -8)); plate(S, "ВАХТА", off(12.2, -2.62, 0, 0, 2), 3, 0.8)
	furn(S, "Mailboxes", off(-8.6, -5.9, 90, 0, 2.8), { solid = false, scale = 0.82 })
	den(S, "Bench", off(-4.6, -7.6)); den(S, "Bench", off(3, -7.6)); furn(S, "Sandbags", off(-1.4, 3.4, 12)); furn(S, "Rubble", off(-6.4, 6.6, 40), { solid = false, scale = 0.6 }); put(S, "PaperSpill", off(4, -1, 40)); put(S, "PaperSpill", off(10.6, 2, 130), { scale = 0.8 })
	local b = off(-0.6, 9.05, 180, 0, 5.2) -- доска почёта между окном и дверью
	part(S, b, V3(6, 4.6, 0.2), M.Wood, C(120, 46, 36), false); plate(S, "ДОСКА ПОЧЁТА", b * CF(0, 1.8, 0.16), 5, 0.7, C(120, 46, 36), C(226, 196, 110))
	for i = 0, 7 do if i ~= 2 and i ~= 5 then part(S, b * CF(-2.1 + (i % 4) * 1.4, 0.55 - math.floor(i / 4) * 1.6, 0.14) * CFrame.Angles(0, 0, if i == 6 then 0.2 else 0), V3(1, 1.3, 0.05), M.Plaster, C(188, 180, 156), false).CastShadow = false end end
	lamp(4, 0, 0, WARM, 1.2); lamp(-4, 3, 0, COLD, 1, true)
	-- кадры
	workplace(-22.6, -4, 0, 0); workplace(-15.4, -4, 0, 0); workplace(-22.6, 4.4, 180, 0); workplace(-15.4, 4.4, 180, 0)
	for i = 0, 2 do put(S, "Files", off(-10.4, -8 + i * 2.1, -90)) end
	put(S, "Bookcase", off(-26.4, 0, 90)); put(S, "PaperSpill", off(-18.6, 0, 70)); furn(S, "Locker", off(-10.6, 8, -90)); lamp(-18.6, 0, 0, COLD, 1)
end
-- ============================================================ 2 этаж: директор и бухгалтерия
do
	part(S, off(-19, 0, 0, 1, 0.03), V3(12, 0.06, 9), M.Fabric, C(104, 42, 36), false)
	put(S, "Office", off(-19, -3.4, 0, 1)); put(S, "Chair", off(-18.6, -6.4, 12, 1)); put(S, "Safe", off(-25.4, -7.4, 45, 1), { scale = 0.85 })
	prop(S, "Armchair", off(-21.6, 3, 190, 1)); prop(S, "Armchair", off(-16.4, 3, 165, 1)); put(S, "Bookcase", off(-10.2, -5.6, -90, 1)); put(S, "Bookcase", off(-10.2, 5.8, -90, 1)); put(S, "Files", off(-26, -2, 90, 1)); put(S, "PaperSpill", off(-13.6, 0, 40, 1))
	plate(S, "ДИРЕКТОР", off(-8.5, 0, 90, 1, 9.2), 3.4, 0.8); lamp(-18.6, 0, 1, WARM, 1.2)
	for i = 0, 2 do workplace(-4.4 + i * 7.2, -4.2, 0, 1) end
	workplace(-4.4, 4.6, 180, 1); workplace(2.8, 4.6, 180, 1)
	for i = 0, 2 do put(S, "Files", off(15.6, -8 + i * 2.1, -90, 1)) end
	put(S, "PaperSpill", off(7, 1, 10, 1)); put(S, "PaperSpill", off(-1, 0, 200, 1)); furn(S, "Rubble", off(10, 7, 80, 1), { solid = false, scale = 0.45 }); plate(S, "БУХГАЛТЕРИЯ", off(16.28, 7, -90, 1, 9), 4.6, 0.8)
	lamp(0, 0, 1, COLD, 1); lamp(9, 0, 1, COLD, 1, true)
end
-- ============================================================ 3 этаж: архив и зал совещаний
do
	put(S, "Shelving", off(-25.9, -5.4, 90, 2)); put(S, "Shelving", off(-25.9, 5.2, 90, 2)); put(S, "Shelving", off(-19.8, -5.4, 90, 2)); put(S, "Shelving", off(-10.3, -5.6, -90, 2)); put(S, "PaperSpill", off(-22.8, -3, 20, 2)); put(S, "PaperSpill", off(-22.6, 3, 120, 2))
	furn(S, "Mattress", off(-12.2, 6, 4, 2), { solid = false }); furn(S, "Lantern", off(-15, 7.6, 0, 2), { solid = false }); furn(S, "Can", off(-15.4, 5, 0, 2), { solid = false }); furn(S, "Can", off(-15, 4.4, 0, 2), { solid = false }); prop(S, "ArmyCrate", off(-18, 7.4, 6, 2), C(92, 98, 76)); prop(S, "Backpack", off(-15.4, 2.6, 60, 2)) -- чья-то стоянка
	plate(S, "АРХИВ", off(-8.5, 0, 90, 2, 9.2), 3, 0.8); lamp(-16, 0, 2, WARM, 0.9)
	for i = 0, 1 do den(S, "Desk", off(-1.6 + i * 9.6, 0, 0, 2)) end
	for i = 0, 4 do
		put(S, "Chair", off(-4.8 + i * 3.7, -3.2, rng:NextNumber(-14, 14), 2))
		if i ~= 2 then put(S, "Chair", off(-4.8 + i * 3.7, 3.2, 180 + rng:NextNumber(-14, 14), 2)) end
	end
	put(S, "Chair", off(3.4, 5.8, 50, 2) * CF(0, 0.9, 0) * CFrame.Angles(math.pi / 2, 0, 0), { solid = false })
	put(S, "Blackboard", off(-8.5, -5.6, 90, 2, 3.4)); put(S, "Files", off(15.6, -8, -90, 2)); put(S, "Bookcase", off(15.9, -4.4, -90, 2)); furn(S, "Papers", off(2, 0.2, 30, 2, 2.84), { solid = false }); put(S, "PaperSpill", off(10.4, 5.6, 0, 2), { scale = 0.8 })
	plate(S, "ЗАЛ СОВЕЩАНИЙ", off(16.28, 7, -90, 2, 9), 4.8, 0.8); lamp(3.4, 0, 2, COLD, 1.1)
end
for fl = 0, 2 do local p = off(27.1, 6.6, -90, fl, 9).Position cage(S, p.X, p.Y, p.Z, 0, if fl == 1 then RED else ORANGE, 1.3, 20) end

-- ============================================================ склад: стеллажи вдоль стены, выдача за решёткой
do
	local function dep(x: number, z: number, deg: number?, up: number?): CFrame return depot * CF(x, 0.55 + (up or 0), z) * yaw(deg or 0) end
	local STEEL = { Metal = C(104, 112, 104) }
	for i = 0, 4 do put(S, "Shelving", dep(-20.6 + i * 6.5, -5.3), { tint = if i % 2 == 0 then STEEL else nil }) end
	furn(S, "Pallets", dep(10.4, -3.8, 6)); prop(S, "WoodCrate", dep(9.6, -3.8, 12, 2.7)); prop(S, "WoodCrateIron", dep(12, -3.4, -6, 2.7)); prop(S, "WoodCrate", dep(-10, 4.6, 8)); prop(S, "WoodCrate", dep(-6.2, 4.8, -4)); prop(S, "WoodCrate", dep(-8, 4.7, 14, 2.4))
	prop(S, "Barrel", dep(9.4, 5.2), C(112, 84, 58)); prop(S, "Barrel", dep(11.8, 5.4, 40), C(96, 90, 72)); prop(S, "Barrel", dep(10.6, 3.2, 80), C(104, 112, 104))
	for _, z in { -5, 5 } do part(S, dep(15.4, z * 0.94, 0, 4.9), V3(0.3, 9.8, 0.3), M.CorrodedMetal, C(104, 82, 64), false) end
	put(S, "Bars", dep(15.4, -2.5, 90)); part(S, dep(15.4, 0.2, 0, 9.4), V3(0.4, 0.5, 13), M.CorrodedMetal, C(104, 82, 64), false)
	plate(S, "ВЫДАЧА", dep(15.2, 4, -90, 8.6), 3, 0.8)
	furn(S, "Desk", dep(20.4, -4.8)); put(S, "Chair", dep(20.2, -2, 176)); furn(S, "Papers", dep(19.6, -4.6, 20, 3.02), { solid = false }); furn(S, "Lantern", dep(23, -5, 0, 3), { solid = false }); furn(S, "Locker", dep(23.4, 5, -90)); put(S, "Files", dep(18, 5.4, 180))
	for _, q in { { -14, WARM, 1.3 }, { 2, WARM, 1 }, { 20, ORANGE, 1.1 } } do local p = dep(q[1] :: number, 0.5, 0, 10.2).Position bulb(S, p.X, p.Y, p.Z, 2.2, q[2] :: Color3, q[3] :: number, 24) end
	put(S, "PaperSpill", dep(-2, 1, 30), { scale = 0.8 }); furn(S, "Rubble", dep(5.6, 5.6, 10), { solid = false, scale = 0.45 })
end

-- ============================================================ цех: верстаки у стены, стеллаж, свет над станками
do
	local function inside(x: number, z: number, deg: number?, y: number?): CFrame return hall * CF(x, 0.5 + (y or 0), z) * yaw(deg or 0) end
	prop(S, "ArmyCrate", inside(39.6, 18, 4), C(92, 98, 76)); prop(S, "ArmyCrate", inside(39.4, 18, -12, 2.6), C(86, 92, 72))
	furn(S, "Rubble", inside(40.4, -8, 120), { solid = false, scale = 0.7 })
	furn(S, "Rack", inside(25, 19.8, 180), { scale = 0.9 }); furn(S, "Spool", inside(33, -15.4, 20)); furn(S, "Locker", inside(7.8, -19.6))
	for _, x in { 0, 11, 30 } do local p = inside(x, 14, 0, 17).Position bulb(S, p.X, p.Y, p.Z, 5, if x == 30 then ORANGE else WARM, 1.3, 30) end
end
return ("Комнаты: деталей %d"):format(#S:GetDescendants())
