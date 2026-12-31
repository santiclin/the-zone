-- ART:home_kit
-- Обстановка советской квартиры из обычных деталей, без новых сеток. Сам ничего не строит: ставится после world_kit и lab_kit,
-- перед скриптом дома (run_kit.sh home_kit <скрипт>). Предмет стоит на cf, спиной к стене, лицом в +Z.
local HOME: { [string]: any } = {}
do
	local ENAMEL, GRIME, DARK, WOODEN, OLD = C(186, 182, 166), C(150, 142, 120), C(26, 26, 26), C(104, 74, 50), C(126, 96, 66)
	-- набор деталей одного предмета: b(x, y, z, sx, sy, sz, материал, цвет, твёрдая?)
	local function kit(parent: Instance, name: string, cf: CFrame)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = parent
		m.WorldPivot = cf
		return m, function(x: number, y: number, z: number, sx: number, sy: number, sz: number, mat: Enum.Material, color: Color3, solid: boolean?): Part
			local p = part(m, cf * CF(x, y, z), V3(sx, sy, sz), mat, color, solid == true)
			p.CastShadow = sx * sy + sy * sz + sx * sz > 8
			return p
		end
	end
	HOME.kit = kit
	function HOME.fridge(parent: Instance, cf: CFrame, open: boolean?)
		local _, b = kit(parent, "Fridge", cf)
		b(0, 2.5, 1.1, 2.3, 4.8, 2.1, M.Metal, ENAMEL, true)
		b(0, 0.14, 1.1, 2, 0.28, 1.8, M.Metal, DARK)
		if open then
			b(0, 2.6, 2.17, 2, 4.2, 0.06, M.Metal, C(70, 68, 60))
			for _, y in { 1.5, 2.6, 3.6 } do b(0, y, 2.2, 2, 0.08, 0.1, M.Metal, GRIME) end
			b(1.35, 2.5, 3.1, 0.24, 4.7, 2.1, M.Metal, ENAMEL)
			b(1.18, 1.6, 3.1, 0.16, 0.5, 1.7, M.Plastic, GRIME)
		else
			b(0, 2.5, 2.24, 2.3, 4.7, 0.2, M.Metal, ENAMEL)
			b(-0.9, 3.1, 2.42, 0.14, 1, 0.18, M.Metal, C(110, 108, 100))
			b(0.5, 4.3, 2.36, 0.8, 0.22, 0.05, M.Metal, C(120, 60, 50))
		end
		b(0.3, 1, if open then 2.24 else 2.36, 1.3, 1.2, 0.03, M.CorrodedMetal, C(116, 78, 52))
	end
	function HOME.stove(parent: Instance, cf: CFrame)
		local _, b = kit(parent, "Stove", cf)
		b(0, 1.5, 1.1, 2.3, 3, 2.1, M.Metal, ENAMEL, true)
		b(0, 3.05, 1.1, 2.3, 0.1, 2.1, M.CorrodedMetal, C(58, 50, 44))
		b(0, 3.5, 0.1, 2.3, 0.8, 0.1, M.Metal, GRIME)
		b(0, 1.2, 2.2, 1.9, 1.7, 0.1, M.Metal, GRIME)
		b(0, 1.3, 2.26, 1.2, 0.9, 0.06, M.Glass, DARK)
		b(0, 2.2, 2.32, 1.7, 0.1, 0.12, M.Metal, C(96, 94, 88))
		for i = 0, 3 do
			local ring = b(-0.55 + (i % 2) * 1.1, 3.14, 0.65 + math.floor(i / 2) * 0.95, 0.1, 0.75, 0.75, M.Metal, DARK)
			ring.Shape = Enum.PartType.Cylinder
			ring.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
			b(-0.8 + i * 0.5, 2.6, 2.24, 0.2, 0.2, 0.14, M.Plastic, DARK)
		end
	end
	function HOME.sink(parent: Instance, cf: CFrame)
		local _, b = kit(parent, "Sink", cf)
		b(0, 1.35, 1, 2.8, 2.7, 1.9, M.Wood, C(150, 146, 128), true)
		b(0, 1.35, 1.98, 0.06, 2.5, 0.05, M.Wood, C(80, 72, 60))
		for _, x in { -0.25, 0.25 } do b(x, 1.7, 2, 0.1, 0.5, 0.1, M.Metal, C(104, 100, 90)) end
		b(0, 2.78, 0.2, 2.8, 0.24, 0.3, M.Metal, ENAMEL) b(0, 2.78, 1.85, 2.8, 0.24, 0.3, M.Metal, ENAMEL)
		for _, x in { -1.2, 1.2 } do b(x, 2.78, 1, 0.4, 0.24, 1.6, M.Metal, ENAMEL) end
		b(0, 2.72, 1, 2, 0.08, 1.4, M.CorrodedMetal, C(110, 84, 62))
		b(0, 3.5, 0.08, 0.14, 1.4, 0.14, M.Metal, C(120, 118, 110)) b(0, 3.7, 0.6, 0.14, 0.14, 1.1, M.Metal, C(120, 118, 110))
	end
	function HOME.table(parent: Instance, cf: CFrame, w: number?, d: number?, color: Color3?, h: number?)
		local _, b = kit(parent, "Table", cf)
		local sx, sz, sy = w or 4, d or 2.6, h or 2.7
		b(0, sy - 0.1, 0, sx, 0.2, sz, M.WoodPlanks, color or OLD, true)
		b(0, sy - 0.4, 0, sx - 0.5, 0.4, sz - 0.5, M.Wood, WOODEN)
		for _, x in { -1, 1 } do for _, z in { -1, 1 } do b(x * (sx / 2 - 0.25), sy / 2 - 0.1, z * (sz / 2 - 0.25), 0.26, sy - 0.2, 0.26, M.Wood, WOODEN, true) end end
	end
	function HOME.stool(parent: Instance, cf: CFrame, color: Color3?)
		local _, b = kit(parent, "Stool", cf)
		b(0, 1.55, 0, 1.4, 0.18, 1.4, M.Wood, color or C(140, 60, 46), true)
		for _, x in { -0.5, 0.5 } do for _, z in { -0.5, 0.5 } do b(x, 0.73, z, 0.18, 1.46, 0.18, M.Wood, OLD) end end
	end
	function HOME.sofa(parent: Instance, cf: CFrame, color: Color3?)
		local _, b = kit(parent, "Sofa", cf)
		local c = color or C(112, 78, 52)
		local dark = c:Lerp(Color3.new(), 0.3)
		b(0, 0.65, 1.5, 6, 0.9, 2.6, M.Wood, C(74, 54, 40), true)
		for _, x in { -1.35, 1.35 } do b(x, 1.35, 1.65, 2.62, 0.55, 2.3, M.Fabric, c, true) end
		b(0, 2.3, 0.45, 5.4, 1.9, 0.7, M.Fabric, dark, true).CFrame *= CFrame.Angles(-0.12, 0, 0)
		for _, x in { -2.85, 2.85 } do b(x, 1.35, 1.5, 0.5, 1.5, 2.6, M.Fabric, dark, true) end
		b(1.2, 1.64, 1.9, 1.1, 0.06, 0.8, M.Grass, C(150, 134, 92)).CFrame *= CFrame.Angles(0, 0.5, 0)
	end
	function HOME.wardrobe(parent: Instance, cf: CFrame, open: number?, color: Color3?)
		local g, b = kit(parent, "Wardrobe", cf)
		local c = color or C(104, 70, 46)
		b(0, 3.5, 0.95, 5, 6.8, 1.7, M.WoodPlanks, c:Lerp(Color3.new(), 0.25), true)
		b(0, 7, 1, 5.2, 0.2, 2, M.Wood, c)
		for i = -1, 1 do
			if i == 1 and open then
				local h = cf * CF(2.45, 3.6, 1.85) * yaw(-180 + open)
				part(g, h * CF(0.8, 0, 0), V3(1.6, 6.3, 0.14), M.Wood, c, false)
				b(1.6, 3.6, 1.83, 1.5, 6.2, 0.05, M.Wood, DARK)
				for k = 0, 2 do b(1.1 + k * 0.45, 4.4, 1.9, 0.36, 3.2 - k * 0.5, 0.2, M.Fabric, ({ C(76, 84, 92), C(110, 92, 70), C(92, 56, 50) })[k + 1]) end
			else
				b(i * 1.63, 3.6, 1.86, 1.56, 6.3, 0.12, M.Wood, c)
				b(i * 1.63 + 0.6, 3.6, 1.97, 0.1, 0.6, 0.12, M.Metal, C(130, 116, 76))
			end
		end
	end
	function HOME.tv(parent: Instance, cf: CFrame)
		local g, b = kit(parent, "Television", cf)
		b(0, 1.1, 1, 3.2, 0.16, 1.9, M.Wood, WOODEN, true)
		for _, x in { -1.3, 1.3 } do for _, z in { 0.35, 1.65 } do b(x, 0.52, z, 0.16, 1.04, 0.16, M.Wood, WOODEN) end end
		b(0, 2.25, 0.95, 2.9, 2.1, 1.6, M.Wood, C(92, 58, 38), true)
		b(-0.4, 2.3, 1.78, 1.9, 1.6, 0.08, M.Glass, C(40, 48, 46))
		b(1, 2.3, 1.78, 0.6, 1.7, 0.08, M.Metal, C(120, 112, 90))
		for _, y in { 1.8, 2.3, 2.8 } do b(1, y, 1.86, 0.26, 0.26, 0.14, M.Plastic, DARK) end
		for _, s in { -1, 1 } do rod(g, (cf * CF(0, 3.3, 0.9)).Position, (cf * CF(s * 1.1, 5, 0.9)).Position, 0.06, M.Metal, C(150, 148, 140)) end
	end
	function HOME.bath(parent: Instance, cf: CFrame)
		local _, b = kit(parent, "Bath", cf)
		b(0, 0.7, 1.2, 5, 0.3, 2.2, M.Metal, GRIME, true)
		b(0, 1.2, 0.2, 5.2, 1.3, 0.24, M.Metal, ENAMEL, true) b(0, 1.2, 2.2, 5.2, 1.3, 0.24, M.Metal, ENAMEL, true)
		for _, x in { -2.5, 2.5 } do b(x, 1.2, 1.2, 0.24, 1.3, 2.2, M.Metal, ENAMEL, true) end
		b(0.6, 0.88, 1.2, 3.4, 0.08, 1.6, M.CorrodedMetal, C(104, 70, 48))
		for _, x in { -2, 2 } do for _, z in { 0.5, 1.9 } do b(x, 0.28, z, 0.24, 0.56, 0.24, M.Metal, C(70, 66, 60)) end end
		b(-2.2, 2.6, 0.1, 0.12, 1.6, 0.12, M.Metal, C(120, 118, 110)) b(-2.2, 2.5, 0.5, 0.12, 0.12, 0.8, M.Metal, C(120, 118, 110))
	end
	function HOME.toilet(parent: Instance, cf: CFrame)
		local _, b = kit(parent, "Toilet", cf)
		b(0, 0.6, 1.3, 0.8, 1.2, 1.1, M.Metal, ENAMEL, true)
		local bowl = b(0, 1.25, 1.4, 0.34, 1.5, 1.7, M.Metal, ENAMEL)
		bowl.Shape = Enum.PartType.Cylinder
		bowl.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		b(0, 2.1, 0.45, 1.5, 1.2, 0.7, M.Metal, ENAMEL, true)
		b(0, 2.75, 0.45, 1.6, 0.12, 0.8, M.Metal, GRIME)
	end
	function HOME.radiator(parent: Instance, cf: CFrame, n: number?)
		local _, b = kit(parent, "Radiator", cf)
		local count = n or 8
		for i = 1, count do b((i - (count + 1) / 2) * 0.36, 1.35, 0.3, 0.26, 1.7, 0.34, M.Metal, if i % 3 == 0 then GRIME else C(164, 158, 138)) end
		for _, y in { 0.75, 1.95 } do b(0, y, 0.3, count * 0.36 + 0.8, 0.16, 0.16, M.Metal, GRIME) end
	end
	-- ковёр: cf в центре, лицо в +Z; лежит, если повернуть на −90° вокруг X
	function HOME.carpet(parent: Instance, cf: CFrame, w: number, h: number, base: Color3?, line: Color3?)
		local g, b = kit(parent, "Carpet", cf)
		local a, c = base or C(118, 36, 34), line or C(178, 148, 92)
		b(0, 0, 0, w, h, 0.1, M.Fabric, a)
		b(0, 0, 0.03, w - 0.6, h - 0.6, 0.1, M.Fabric, c)
		b(0, 0, 0.06, w - 0.9, h - 0.9, 0.1, M.Fabric, a:Lerp(C(20, 24, 40), 0.45))
		b(0, 0, 0.09, w - 1.8, h - 1.8, 0.1, M.Fabric, a)
		local n = math.max(1, math.floor((math.max(w, h) - 1.8) / 1.9))
		for i = 1, n do
			local at = (i - (n + 1) / 2) * 1.9
			for k, s in { 1.05, 0.6 } do
				local p = b(if w >= h then at else 0, if w >= h then 0 else at, 0.1 + k * 0.02, s, s, 0.1, M.Fabric, if k == 1 then c else C(44, 40, 60))
				p.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
			end
		end
		return g
	end
	function HOME.curtain(parent: Instance, cf: CFrame, w: number, h: number, color: Color3?)
		local _, b = kit(parent, "Curtain", cf)
		local c = color or C(120, 112, 84)
		local n = math.max(3, math.floor(w / 0.45))
		for i = 1, n do
			local x = (i - (n + 1) / 2) * w / n
			b(x, -h / 2 + ((i * 7) % 3) * 0.12, (i % 2) * 0.12, w / n + 0.06, h - ((i * 7) % 3) * 0.24, 0.1, M.Fabric, if i % 2 == 0 then c else c:Lerp(Color3.new(), 0.14))
		end
	end
	-- полка на стене: book: книги, иначе банки
	function HOME.shelf(parent: Instance, cf: CFrame, w: number, book: boolean?, seed: number?)
		local _, b = kit(parent, "Shelf", cf)
		local r = Random.new(seed or math.floor(cf.X * 7 + cf.Z * 13 + cf.Y))
		b(0, 0, 0.5, w, 0.14, 1, M.Wood, OLD)
		local x = -w / 2 + 0.3
		while x < w / 2 - 0.35 do
			local k = if book then r:NextNumber(0.16, 0.34) else r:NextNumber(0.4, 0.55)
			if r:NextNumber() < (if book then 0.86 else 0.6) then
				local tall = if book then r:NextNumber(0.85, 1.2) else r:NextNumber(0.5, 0.85)
				local color = if book then Color3.fromHSV(r:NextNumber(0, 0.16), r:NextNumber(0.2, 0.55), r:NextNumber(0.22, 0.5)) else Color3.fromHSV(r:NextNumber(0.08, 0.3), 0.2, r:NextNumber(0.35, 0.6))
				if book then
					b(x + k / 2, 0.07 + tall / 2, 0.5, k, tall, 0.75, M.Fabric, color)
				else
					for _, q in { { 0.07 + tall / 2, tall, k, M.Glass, color }, { 0.1 + tall, 0.1, k * 0.84, M.Metal, C(120, 108, 84) } } do
						local jar = b(x + k / 2, q[1], 0.5, q[2], q[3], q[3], q[4], q[5])
						jar.Shape = Enum.PartType.Cylinder
						jar.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
					end
				end
			end
			x += k + (if book then 0.02 else 0.12)
		end
	end
	function HOME.lampshade(parent: Instance, x: number, y: number, z: number, drop: number, color: Color3?, on: { number }?)
		local g, b = kit(parent, "Lampshade", CF(x, y, z))
		b(0, -drop / 2, 0, 0.06, drop, 0.06, M.Rubber, DARK)
		local c = color or C(170, 116, 60)
		for k, s in { 1.1, 1.7, 2.1 } do b(0, -drop - k * 0.3, 0, s, 0.3, s, M.Fabric, c:Lerp(Color3.new(), 0.12 * k)) end
		if on then
			local p = b(0, -drop - 1.2, 0, 0.3, 0.3, 0.3, M.Neon, WARM)
			light(p, WARM, on[1], on[2])
		end
		return g
	end
	-- отставшие обои и проплешины штукатурки: cf в левом нижнем углу стены, X вдоль стены, лицо в +Z
	function HOME.peel(parent: Instance, cf: CFrame, w: number, h: number, color: Color3, seed: number, n: number?)
		local r = Random.new(seed)
		for _ = 1, n or 4 do
			local sx, sy = r:NextNumber(0.7, 1.8), r:NextNumber(1.4, h * 0.55)
			local x, y = r:NextNumber(sx, w - sx), r:NextNumber(sy / 2 + 0.2, h - sy / 2 - 0.1)
			local p = part(parent, cf * CF(x, y, 0.035), V3(sx, sy, 0.03), M.Concrete, color, false)
			p.CastShadow = false
			local curl = part(parent, cf * CF(x, y - sy / 2, 0.22) * CFrame.Angles(0.55, 0, r:NextNumber(-0.12, 0.12)), V3(sx * 0.94, sy * 0.45, 0.04), M.Fabric, C(150, 140, 112), false)
			curl.CastShadow = false
		end
	end
	-- дверь: cf посередине проёма на полу, лицо в +Z; turn: угол створки, nil — створки нет
	function HOME.door(parent: Instance, cf: CFrame, w: number, h: number, turn: number?, color: Color3?, num: string?, solid: boolean?)
		local g, b = kit(parent, "Door", cf)
		local c = color or C(128, 98, 66)
		local frame = c:Lerp(Color3.new(1, 1, 1), 0.12)
		for _, s in { -1, 1 } do b(s * (w / 2 - 0.12), h / 2, 0, 0.24, h, 0.84, M.Wood, frame) end
		b(0, h - 0.12, 0, w - 0.4, 0.24, 0.84, M.Wood, frame)
		if turn then
			local lw, lh = w - 0.5, h - 0.32
			local at = cf * CF(-lw / 2, 0.06, 0) * yaw(turn)
			local leaf = part(g, at * CF(lw / 2, lh / 2, 0), V3(lw, lh, 0.22), M.Wood, c, solid ~= false)
			leaf.Name = "Leaf"
			for _, y in { lh * 0.27, lh * 0.72 } do for _, z in { -0.13, 0.13 } do part(g, at * CF(lw / 2, y, z), V3(lw - 0.9, lh * 0.34, 0.06), M.Wood, c:Lerp(Color3.new(), 0.14), false) end end
			for _, z in { -0.2, 0.2 } do part(g, at * CF(lw - 0.35, lh * 0.46, z), V3(0.5, 0.13, 0.2), M.Metal, C(140, 126, 86), false) end
			if num then plate(g, num, at * CF(lw / 2, lh * 0.84, 0.18), 0.8, 0.5, C(70, 60, 44), C(226, 206, 150)) end
		end
		return g
	end
	-- мелкий сор на полу: доски, штукатурка, бумага
	function HOME.debris(parent: Instance, x0: number, x1: number, y: number, z0: number, z1: number, n: number, seed: number)
		local r = Random.new(seed)
		for _ = 1, n do
			local k = r:NextInteger(1, 4)
			local s = if k == 1 then V3(r:NextNumber(1.2, 2.8), 0.12, 0.35) elseif k == 2 then V3(0.75, 0.03, 1.05) elseif k == 3 then V3(r:NextNumber(0.4, 1), r:NextNumber(0.12, 0.35), r:NextNumber(0.4, 0.9)) else V3(r:NextNumber(0.8, 1.6), 0.08, r:NextNumber(0.7, 1.4))
			local p = part(parent, CF(r:NextNumber(x0, x1), y + s.Y / 2 + 0.01, r:NextNumber(z0, z1)) * CFrame.Angles(0, r:NextNumber(0, 6.28), 0), s, if k == 1 then M.WoodPlanks elseif k == 2 then M.Fabric elseif k == 3 then M.Brick else M.Plaster, if k == 1 then C(98, 74, 52) elseif k == 2 then C(176, 168, 140) elseif k == 3 then C(120, 84, 68) else C(150, 146, 132), false)
			p.CastShadow = false
		end
	end
	-- марш лестницы: a — низ, b — верх (точки посередине ширины на уровне пола), ступени и гладкий скат под ногами
	function HOME.flight(parent: Instance, a: Vector3, b2: Vector3, w: number, n: number, color: Color3, mat: Enum.Material?)
		local flat = V3(b2.X - a.X, 0, b2.Z - a.Z)
		local run, rise = flat.Magnitude, b2.Y - a.Y
		local base = CFrame.lookAt(a, a + flat) -- вперёд по −Z
		for i = 1, n do
			local top = rise * i / n
			part(parent, base * CF(0, top - rise / n / 2 - 0.06, -run * (i - 0.5) / n), V3(w, rise / n + 0.12, run / n + 0.08), mat or M.Concrete, color, false).CastShadow = false
		end
		local len = math.sqrt(run * run + rise * rise)
		local tilt = base * CFrame.Angles(math.atan2(rise, run), 0, 0)
		local slab = part(parent, tilt * CF(0, -0.62, -len / 2), V3(w, 0.5, len), mat or M.Concrete, color:Lerp(Color3.new(), 0.15), false)
		slab.Name = "Under"
		local ramp = part(parent, tilt * CF(0, -0.16, -len / 2), V3(w, 0.3, len), mat or M.Concrete, color, true)
		ramp.Name, ramp.Transparency, ramp.CastShadow = "Ramp", 1, false
	end
	-- перила вдоль отрезка a–b на высоте h
	function HOME.rail(parent: Instance, a: Vector3, b2: Vector3, h: number, n: number, solid: boolean?)
		local up = V3(0, h, 0)
		rod(parent, a + up, b2 + up, 0.24, M.Wood, C(96, 62, 42))
		for i = 0, n do
			local p = a:Lerp(b2, i / n)
			part(parent, CF(p + up / 2), V3(0.12, h, 0.12), M.Metal, C(84, 90, 84), false).CastShadow = false
		end
		rod(parent, a + V3(0, 0.5, 0), b2 + V3(0, 0.5, 0), 0.1, M.Metal, C(84, 90, 84))
		if solid ~= false then
			local d = b2 - a
			local p = part(parent, CFrame.lookAt((a + b2) / 2 + up / 2, b2 + up / 2), V3(0.2, h, d.Magnitude), M.Metal, C(84, 90, 84), true)
			p.Name, p.Transparency, p.CanQuery, p.CastShadow = "Solid", 1, false, false
		end
	end
end
