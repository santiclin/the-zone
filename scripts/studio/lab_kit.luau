-- ART:lab_kit
-- Детали лабораторий и подземелий. Сам ничего не строит: ставится после world_kit и перед скриптом локации
-- (loadstring(world_kit .. "\n" .. lab_kit .. "\n" .. underground.luau)). Сетки: lab_library.luau, модели: scripts/blender/lab.py.
local LAB = ASSETS.Lab
local SHADE: { [string]: Color3 } = {
	Metal = C(150, 154, 150), Metal_g = C(98, 116, 104), Metal_d = C(58, 64, 62), Metal_l = C(206, 200, 176), Metal_r = C(150, 40, 32), Metal_y = C(200, 156, 62),
	Plastic = C(172, 170, 150), Plastic_k = C(30, 30, 30), Plastic_w = C(200, 198, 182), Plastic_r = C(150, 38, 30), Plastic_y = C(200, 160, 44), Plastic_g = C(116, 128, 114),
	Glass = C(176, 194, 194), Glass_a = C(190, 124, 40), Glass_b = C(62, 128, 74), Glass_c = C(92, 48, 24), Glass_p = C(184, 206, 206), Glass_v = C(104, 146, 78), Glass_m = C(150, 200, 226),
	Neon_g = C(96, 168, 104), Neon_r = C(190, 52, 40), Neon_w = C(255, 238, 204), Neon_c = C(120, 196, 206), Neon_o = C(240, 150, 60), Neon_b = C(110, 160, 190), Neon_m = C(112, 158, 186),
	Fabric = C(118, 46, 38), Fabric_b = C(48, 70, 90), Fabric_c = C(66, 84, 60), Fabric_d = C(44, 44, 46), Fabric_w = C(190, 186, 170),
	Leather = C(78, 52, 40), Leather_s = C(44, 34, 28), Cardboard = C(158, 124, 86), Cardboard_b = C(94, 104, 90), Cardboard_c = C(126, 60, 46),
	Wood = C(134, 102, 70), WoodPlanks = C(112, 84, 58), Slate = C(44, 44, 44), Slate_b = C(38, 62, 52), CeramicTiles = C(184, 190, 180), CorrodedMetal = C(118, 92, 74), CorrodedMetal_r = C(136, 50, 38),
	Rubber = C(40, 40, 38), Plaster = C(212, 206, 188), Brick = C(140, 86, 66), Concrete = C(138, 136, 128), Mud = C(170, 122, 114),
}
local SEE: { [string]: number } = { Glass = 0.55, Glass_a = 0.25, Glass_b = 0.25, Glass_c = 0.15, Glass_p = 0.8, Glass_v = 0.72, Glass_m = 0.35 }
-- столкновения: центр и размер в осях предмета, лицо в +Z. Чего нет в таблице, получает одну коробку по габаритам; false: без столкновений
local BODY: { [string]: any } = {
	Glassware = false, Microscope = false, Scope = false, Terminal = false, PaperSpill = false, OpLamp = false, CageLamp = false, PipeLamp = false, Duct = false, PipeRun = false, Blackboard = false,
	Emblem = false, HotelSign = false, NiiSign = false, FuelRods = false, Tubing = { { -5.6, 4, 0, 1, 9, 8 }, { 5.6, 4, 0, 1, 9, 8 } }, Vault = { { -5.3, 4, 0, 0.6, 9, 8 }, { 5.3, 4, 0, 0.6, 9, 8 } },
	SteelDoor = { { -2.35, 4.1, 0, 0.4, 8.2, 1.5 }, { 2.35, 4.1, 0, 0.4, 8.2, 1.5 }, { -2.76, 4, 2.54, 0.4, 7.8, 4, -0.33 } },
	BlastGate = { { -4.8, 4.8, 0, 0.6, 9.6, 2 }, { 4.8, 4.8, 0, 0.6, 9.6, 2 }, { -6.4, 4.6, 1.4, 6.4, 9, 0.8 } },
	Breach = { { -4.7, 4, 0, 1.6, 8, 1.8 }, { 4.7, 4, 0, 1.6, 8, 1.8 } }, LabBench = { { 0, 1.55, 0, 8, 3.1, 3 } }, Console = { { 0, 2, -0.2, 9, 4, 3.4 } }, Chair = { { 0, 1, 0, 1.8, 2, 1.8 } },
	Vat = { { 0, 5.3, 0, 5.4, 10.6, 5.4 } }, VatBroken = { { 0, 1.2, 0, 5.4, 2.4, 5.4 } }, BrainRig = { { 0, 9, 0, 11, 18, 11 }, { 0, 1.2, 0, 13, 2.4, 13 } }, Scorcher = { { 0, 12, 0, 11.6, 24, 11.6 }, { 0, 12, 0, 11.6, 24, 11.6, 0.785 } },
	Monolith = { { 0, 9, 0, 7, 18, 7 }, { 0, 1.4, 0, 12, 2.8, 11 } }, Grating = { { 0, -0.1, 0, 8, 0.3, 4 } }, Generator = { { 0, 2.3, 0, 10, 4.6, 3.6 }, { 0.7, 1.4, -2.9, 3.6, 2, 2 } },
	Pump = { { 0, 1.5, 0, 7, 3, 3.2 }, { -1.3, 3.5, 0, 1.4, 7, 1.4 } }, FumeHood = { { 0, 4, 0, 5.6, 8, 2.8 } }, OpTable = { { 0, 1.5, 0, 2.4, 3, 5.6 } }, Fusebox = { { 0, 2.3, 0.35, 3.2, 4.6, 0.7 } },
	Files = { { 0, 2.6, -0.1, 1.9, 5.2, 2.2 } }, Pedestal = { { 0, 2.6, 0, 2.7, 5.2, 2.7 } }, Office = { { 0, 1.5, 0, 6, 3, 2.8 } }, ReactorLid = false,
	Stair = { { 0, 3.72, 0, 4, 0.5, 11.3, 0, math.pi / 4 } },
}
-- предмет из библиотеки Lab: низ на cf, лицо в +Z
local function put(parent: Instance, item: string, cf: CFrame, o: any?): Model
	local opt = o or {}
	local k = opt.scale or 1
	local m = Instance.new("Model")
	m.Name = item
	local lo, hi = V3(1, 1, 1) * 1e4, V3(1, 1, 1) * -1e4
	for _, src in LAB:GetChildren() do
		local n, var = src.Name:match("^(%w+)__(.+)$")
		if n == item then
			local s = src :: MeshPart
			lo, hi = lo:Min(s.Position - s.Size / 2), hi:Max(s.Position + s.Size / 2)
			local c = s:Clone()
			c.Name = var
			c.Size = s.Size * k
			c.CFrame = cf * CF(s.Position * k) * CFrame.Angles(0, math.pi, 0)
			c.Material = (M :: any)[(var:match("^%w+")) :: string]
			c.Color = (opt.tint and opt.tint[var]) or SHADE[var] or SHADE[var:match("^%w+")]
			c.Transparency = SEE[var] or 0
			if c.Material == M.Glass then c.Reflectance = 0.05 end
			if var:find("Neon") and opt.off then c.Material, c.Color = M.Glass, C(40, 44, 42) end
			c.CastShadow = c.Size.Magnitude > 5 and c.Transparency == 0
			c.Parent = m
		end
	end
	assert(#m:GetChildren() > 0, "нет в библиотеке: " .. item)
	local body = BODY[item]
	if body == nil then
		body = { { (lo.X + hi.X) / 2, (lo.Y + hi.Y) / 2, (lo.Z + hi.Z) / 2, hi.X - lo.X, hi.Y - lo.Y, hi.Z - lo.Z } }
	end
	if opt.solid ~= false and body then
		for _, b in body do
			local p = part(m, cf * CF(b[1] * k, b[2] * k, b[3] * k) * CFrame.Angles(0, b[7] or 0, 0) * CFrame.Angles(b[8] or 0, 0, 0), V3(b[4], b[5], b[6]) * k, M.Metal, C(120, 120, 114), true)
			p.Name, p.Transparency, p.CastShadow = "Solid", 1, false
		end
	end
	m.WorldPivot = cf
	m.Parent = parent
	return m
end
-- одиночная сетка из ZoneWorldAssets.Den
local function den(parent: Instance, name: string, cf: CFrame, o: any?): MeshPart
	local c = ASSETS.Den[name]:Clone() :: MeshPart
	c.Anchored, c.CanTouch = true, false
	c.CanCollide = not (o and o.solid == false)
	c.CanQuery = c.CanCollide
	c.CFrame = cf * CF(0, c.Size.Y / 2, 0)
	c.Parent = parent
	return c
end
local function light(at: BasePart, color: Color3, b: number, range: number, bounce: number?): PointLight
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = color, b * 0.62, range * 0.82, false -- в игре к лампе добавляется отражённый свет (LightController)
	if bounce then l:SetAttribute("Bounce", bounce) end
	l.Parent = at
	return l
end
local COLD, WARM, ORANGE, RED, ACID, TEAL = C(206, 226, 214), C(255, 214, 160), C(255, 168, 92), C(255, 92, 74), C(150, 226, 96), C(130, 204, 196)
-- чужое тело как предмет: в колбе, на столе, на полу
local function body(parent: Instance, folder: string, name: string, cf: CFrame, scale: number?, tint: Color3?): Model
	local m = Instance.new("Model")
	m.Name = "Body"
	local src = (ASSETS :: any)[folder][name] :: Model
	local box, size = src:GetBoundingBox()
	local k = scale or 1
	for _, q in src:GetDescendants() do
		if q:IsA("MeshPart") and q.Transparency < 1 then
			local c = q:Clone()
			for _, x in c:GetDescendants() do
				if x:IsA("SurfaceAppearance") then
					if tint then x.Color = tint end
				elseif x.Parent then
					x:Destroy()
				end
			end
			local rel = box:ToObjectSpace(q.CFrame)
			c.Size = q.Size * k
			c.CFrame = cf * CF(rel.Position * k) * rel.Rotation
			c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery, c.CastShadow = true, false, false, false, false
			c.Parent = m
		end
	end
	m:SetAttribute("Height", size.Y * k)
	m.Parent = parent
	return m
end
local function rod(parent: Instance, a: Vector3, b: Vector3, d: number, mat: Enum.Material, color: Color3, solid: boolean?): Part
	local p = part(parent, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), V3((b - a).Magnitude, d, d), mat, color, solid == true)
	p.Shape = Enum.PartType.Cylinder
	p.CastShadow = d > 0.8
	return p
end
-- табличка с надписью на стене: cf смотрит лицом в +Z
local function plate(parent: Instance, text: string, cf: CFrame, w: number, h: number, back: Color3?, ink: Color3?): Part
	local p = part(parent, cf, V3(w, h, 0.1), M.Metal, back or C(188, 182, 160), false)
	p.Name, p.CastShadow = "Plate", false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = Enum.SurfaceGuiSizingMode.PixelsPerStud, 50, 1, 70
	local t = Instance.new("TextLabel")
	t.Size, t.Position, t.BackgroundTransparency = UDim2.fromScale(0.92, 0.84), UDim2.fromScale(0.04, 0.08), 1
	t.Font, t.TextScaled, t.TextColor3, t.Text = Enum.Font.Oswald, true, ink or C(44, 42, 36), text
	t.Parent = g
	g.Parent = p
	return p
end

-- ================================================= комнаты
-- Стили: верх стены, панель понизу (высота), пол, потолок, балки, пилястры, трубы
local STYLE: { [string]: any } = {
	lab = { wall = { M.Plaster, C(176, 176, 160) }, dado = { M.CeramicTiles, C(98, 132, 124), 5 }, floor = { M.CeramicTiles, C(136, 138, 126) }, ceil = { M.Concrete, C(120, 120, 112) }, beam = true, pipe = true },
	tile = { wall = { M.CeramicTiles, C(106, 140, 134) }, dado = { M.CeramicTiles, C(78, 108, 102), 2.4 }, floor = { M.CeramicTiles, C(118, 122, 112) }, ceil = { M.Concrete, C(104, 106, 100) }, beam = true, pipe = true },
	office = { wall = { M.Plaster, C(182, 172, 140) }, dado = { M.Plaster, C(84, 104, 88), 4.6 }, floor = { M.WoodPlanks, C(120, 92, 66) }, ceil = { M.Plaster, C(176, 172, 156) }, beam = false, pipe = false },
	concrete = { wall = { M.Concrete, C(124, 122, 114) }, dado = { M.Concrete, C(88, 94, 88), 4 }, floor = { M.Concrete, C(104, 104, 98) }, ceil = { M.Concrete, C(104, 104, 98) }, beam = true, pipe = true, post = true },
	dark = { wall = { M.Concrete, C(92, 92, 88) }, floor = { M.Concrete, C(80, 80, 76) }, ceil = { M.Concrete, C(76, 76, 72) }, beam = true, pipe = true, post = true },
	brick = { wall = { M.Brick, C(140, 92, 74) }, floor = { M.Concrete, C(92, 88, 80) }, ceil = { M.Concrete, C(96, 92, 84) }, beam = true, pipe = true, post = false },
	orange = { wall = { M.CeramicTiles, C(178, 158, 120) }, dado = { M.CeramicTiles, C(126, 98, 70), 3 }, floor = { M.CeramicTiles, C(124, 112, 92) }, ceil = { M.Concrete, C(110, 102, 90) }, beam = true, pipe = true },
	steel = { wall = { M.Metal, C(104, 112, 106) }, dado = { M.CorrodedMetal, C(104, 86, 72), 3 }, floor = { M.DiamondPlate, C(94, 94, 90) }, ceil = { M.Concrete, C(92, 92, 88) }, beam = true, pipe = true, post = true },
}
-- Проём: x, z на осевой линии стены; axis: вдоль какой оси проходят; w, h; kind: steel, gate, breach, frame, none; up: высота порога
type Door = { x: number, z: number, axis: string, w: number, h: number, kind: string, up: number?, flip: boolean? }
local W2 = 0.8 -- половина толщины стены: осевая линия общая у соседних комнат
local function door(x: number, z: number, axis: string, kind: string, o: any?): Door
	local size = ({ steel = { 4.7, 8.2 }, gate = { 9.2, 9.4 }, breach = { 8.4, 8.4 }, frame = { 6, 8.6 }, none = { 6, 9 } } :: any)[kind]
	return { x = x, z = z, axis = axis, kind = kind, w = (o and o.w) or size[1], h = (o and o.h) or size[2], up = o and o.up, flip = o and o.flip }
end
local function doorway(g: Instance, d: Door, y: number)
	local base = CF(d.x, y + (d.up or 0), d.z) * yaw((if d.axis == "x" then 90 else 0) + (if d.flip then 180 else 0))
	if d.kind == "steel" then
		put(g, "SteelDoor", base)
	elseif d.kind == "gate" then
		put(g, "BlastGate", base)
	elseif d.kind == "breach" then
		put(g, "Breach", base)
		for s = -1, 1, 2 do part(g, base * CF(s * 4, 8, 0) * CFrame.Angles(0, 0, math.pi / 4), V3(3.4, 3.4, 1.5), M.Concrete, C(120, 118, 110), true) end -- углы проёма за рваным краем
	elseif d.kind == "frame" then
		for s = -1, 1, 2 do part(g, base * CF(s * (d.w / 2 - 0.2), d.h / 2, 0), V3(0.5, d.h, 2), M.CorrodedMetal, C(104, 86, 72), true) end
		part(g, base * CF(0, d.h - 0.2, 0), V3(d.w, 0.5, 2), M.CorrodedMetal, C(104, 86, 72), false)
	end
end
-- r = { x0, z0, x1, z1, h, style, opts }: границы по осевым линиям, y: пол
local function room(g: Instance, y: number, doors: { Door }, x0: number, z0: number, x1: number, z1: number, h: number, styleName: string, o: any?): any
	local opt = o or {}
	local st = STYLE[styleName]
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local f = Instance.new("Model")
	f.Name = opt.name or "Room"
	f.Parent = g
	-- thin: этажи друг над другом с шагом h + 1, плиты не совпадают
	local ft, ct = if opt.thin then 0.5 else 1, if opt.thin then 0.45 else 1
	if not opt.noFloor then part(f, CF(cx, y - ft / 2, cz), V3(x1 - x0, ft, z1 - z0), st.floor[1], st.floor[2], true).Name = "Floor" end
	if not opt.noCeil then part(f, CF(cx, y + h + ct / 2, cz), V3(x1 - x0, ct, z1 - z0), st.ceil[1], st.ceil[2], true).Name = "Ceiling" end
	for _, s in { { "z", z0, 1, x0, x1 }, { "z", z1, -1, x0, x1 }, { "x", x0, 1, z0, z1 }, { "x", x1, -1, z0, z1 } } do
		local axis, at, sign, a, b = s[1] :: any, s[2] :: any, s[3] :: any, s[4] :: any, s[5] :: any
		local len = b - a
		-- u вдоль стены от a, v вверх, n внутрь комнаты
		local function seg(u0: number, u1: number, v0: number, v1: number, n0: number, n1: number, mat: Enum.Material, color: Color3, solid: boolean): Part?
			if u1 - u0 < 0.05 or v1 - v0 < 0.05 then return nil end
			local u, v, n = a + (u0 + u1) / 2, y + (v0 + v1) / 2, at + sign * (n0 + n1) / 2
			local p
			if axis == "z" then
				p = part(f, CF(u, v, n), V3(u1 - u0, v1 - v0, n1 - n0), mat, color, solid)
			else
				p = part(f, CF(n, v, u), V3(n1 - n0, v1 - v0, u1 - u0), mat, color, solid)
			end
			p.CastShadow = solid
			return p
		end
		local cuts: { { number } } = {}
		for _, d in doors do
			local along, across = if axis == "z" then d.x else d.z, if axis == "z" then d.z else d.x
			if d.axis == axis and math.abs(across - at) < 0.5 and along > a and along < b then
				table.insert(cuts, { along - a - d.w / 2, along - a + d.w / 2, d.up or 0, (d.up or 0) + d.h })
			end
		end
		for _, q in opt.windows or {} do -- { axis, x, z, w, низ, высота }
			local along, across = if axis == "z" then q[2] else q[3], if axis == "z" then q[3] else q[2]
			if q[1] == axis and math.abs(across - at) < 0.5 then
				table.insert(cuts, { along - a - q[4] / 2, along - a + q[4] / 2, q[5], q[5] + q[6] })
			end
		end
		table.sort(cuts, function(p, q) return p[1] < q[1] end)
		-- полоса стены с вырезами
		local function band(v0: number, v1: number, n0: number, n1: number, mat: Enum.Material, color: Color3, solid: boolean)
			local u = 0
			for _, q in cuts do
				seg(u, q[1], v0, v1, n0, n1, mat, color, solid)
				seg(q[1], q[2], v0, math.min(v1, q[3]), n0, n1, mat, color, solid)
				seg(q[1], q[2], math.max(v0, q[4]), v1, n0, n1, mat, color, solid)
				u = math.max(u, q[2])
			end
			seg(u, len, v0, v1, n0, n1, mat, color, solid)
		end
		if opt.open ~= axis .. (if sign > 0 then "0" else "1") then
			band(0, h, 0, W2, st.wall[1], st.wall[2], true)
			if st.dado then
				band(0, st.dado[3], W2, W2 + 0.07, st.dado[1], st.dado[2], false)
				band(st.dado[3], st.dado[3] + 0.14, W2, W2 + 0.12, M.Plaster, C(64, 60, 50), false)
			end
			band(0, 0.4, W2, W2 + 0.16, M.Concrete, C(70, 70, 66), false)
			band(h - 0.5, h, W2, W2 + 0.3, M.Concrete, st.ceil[2], false)
			if st.post then
				local n = math.floor(len / 9)
				for i = 1, n - 1 do
					local u = len * i / n
					local clear = true
					for _, q in cuts do if u > q[1] - 1.2 and u < q[2] + 1.2 then clear = false end end
					if clear then seg(u - 0.6, u + 0.6, 0, h, W2, W2 + 0.45, st.wall[1], st.wall[2]:Lerp(C(0, 0, 0), 0.12), true) end
				end
			end
		end
	end
	local alongX = x1 - x0 > z1 - z0
	if st.beam and not opt.noCeil then
		local L = if alongX then x1 - x0 else z1 - z0
		local n = math.max(1, math.floor(L / 9))
		for i = 1, n - 1 do
			local t = L * i / n
			local size = if alongX then V3(0.9, 0.9, z1 - z0 - 1.6) else V3(x1 - x0 - 1.6, 0.9, 0.9)
			local p = part(f, if alongX then CF(x0 + t, y + h - 0.45, cz) else CF(cx, y + h - 0.45, z0 + t), size, st.ceil[1], st.ceil[2]:Lerp(C(0, 0, 0), 0.15), false)
			p.CastShadow = false
		end
	end
	if st.pipe and not opt.noPipe and not opt.noCeil then
		for i, q in { { 1.7, 1.7, 1.0, M.CorrodedMetal, C(112, 88, 70) }, { 2.8, 1.5, 0.55, M.Metal, C(108, 116, 106) }, { 1.35, 3.0, 0.4, M.CorrodedMetal, C(126, 64, 48) } } do
			local yy = y + h - q[2] :: number
			local n = q[1] :: number
			if alongX then
				rod(f, V3(x0 + W2, yy, z0 + n), V3(x1 - W2, yy, z0 + n), q[3] :: number, q[4] :: any, q[5] :: any)
			else
				rod(f, V3(x0 + n, yy, z0 + W2), V3(x0 + n, yy, z1 - W2), q[3] :: number, q[4] :: any, q[5] :: any)
			end
		end
	end
	return { model = f, x0 = x0 + W2, x1 = x1 - W2, z0 = z0 + W2, z1 = z1 - W2, y = y, h = h, cx = cx, cz = cz }
end

-- ================================================= свет
local function tube(g: Instance, x: number, y: number, z: number, color: Color3, b: number, range: number, turn: number?, off: boolean?)
	local m = furn(g, "Tube", CF(x, y - 0.5, z) * yaw(turn or 0), { solid = false, scale = 1.7, tint = { Metal = C(140, 144, 136) } })
	local p = part(m, CF(x, y - 0.62, z) * yaw(turn or 0), V3(3.6, 0.16, 0.5), if off then M.Glass else M.Neon, if off then C(70, 72, 68) else color:Lerp(C(255, 255, 255), 0.35), false)
	p.Name, p.CastShadow = "Tube", false
	if not off then light(p, color, b, range) end
end
local function bulb(g: Instance, x: number, y: number, z: number, drop: number, color: Color3, b: number, range: number)
	put(g, "PipeLamp", CF(x, y - drop, z))
	if drop > 2 then rod(g, V3(x, y - drop + 2, z), V3(x, y, z), 0.12, M.Metal, C(80, 84, 80)) end
	local p = part(g, CF(x, y - drop - 0.1, z), V3(0.3, 0.2, 0.3), M.Neon, color, false)
	p.Name, p.Transparency, p.CastShadow = "Bulb", 1, false -- колба есть в самой модели лампы
	light(p, color, b, range)
end
-- лампа-клетка на стене: x, z на внутренней грани, turn: куда смотрит (0: +Z)
local function cage(g: Instance, x: number, y: number, z: number, turn: number, color: Color3, b: number, range: number)
	local cf = CF(x, y, z) * yaw(turn)
	put(g, "CageLamp", cf, { tint = { Neon_w = color } })
	local p = part(g, cf * CF(0, 0, 0.6), V3(0.2, 0.2, 0.2), M.Neon, color, false)
	p.Name, p.Transparency, p.CastShadow = "Cage", 1, false
	light(p, color, b, range)
end
-- мусор: битый кирпич, бумаги, лужи, осколки плитки
local function litter(g: Instance, r: any, rng: Random, o: any?)
	local opt = o or {}
	for _ = 1, opt.rubble or 0 do
		local side = rng:NextInteger(0, 1) == 0
		local x = if side then (if rng:NextInteger(0, 1) == 0 then r.x0 + 1.6 else r.x1 - 1.6) else rng:NextNumber(r.x0 + 2, r.x1 - 2)
		local z = if side then rng:NextNumber(r.z0 + 2, r.z1 - 2) else (if rng:NextInteger(0, 1) == 0 then r.z0 + 1.6 else r.z1 - 1.6)
		furn(g, "Rubble", CF(x, r.y - 0.15, z) * yaw(rng:NextNumber(0, 360)), { solid = false, scale = rng:NextNumber(0.3, 0.6) })
	end
	for _ = 1, opt.paper or 0 do put(g, "PaperSpill", CF(rng:NextNumber(r.x0 + 3, r.x1 - 3), r.y, rng:NextNumber(r.z0 + 3, r.z1 - 3)) * yaw(rng:NextNumber(0, 360)), { scale = rng:NextNumber(0.7, 1) }) end
	for _ = 1, opt.puddle or 0 do
		local m = furn(g, "Puddle", CF(rng:NextNumber(r.x0 + 4, r.x1 - 4), r.y - 0.1, rng:NextNumber(r.z0 + 4, r.z1 - 4)) * yaw(rng:NextNumber(0, 360)), { solid = false, scale = rng:NextNumber(0.35, 0.7), tint = { Slate = opt.liquid or C(34, 38, 34) } })
		for _, p in m:GetChildren() do (p :: any).Material, (p :: any).Transparency = M.SmoothPlastic, 0.12 end -- стекло отражало небо и белело
	end
	for _ = 1, opt.shard or 0 do
		local s = rng:NextNumber(0.4, 1.3)
		local p = part(g, CF(rng:NextNumber(r.x0 + 1, r.x1 - 1), r.y + 0.04, rng:NextNumber(r.z0 + 1, r.z1 - 1)) * CFrame.Angles(rng:NextNumber(-0.08, 0.08), rng:NextNumber(0, 6), rng:NextNumber(-0.08, 0.08)), V3(s, 0.12, s * rng:NextNumber(0.5, 1)), opt.shardMat or M.CeramicTiles, opt.shardColor or C(120, 142, 134), false)
		p.CastShadow = false
	end
end
-- метка с игровыми данными: сдвинуть готовый крючок, модель едет целиком
local function shift(region: string, name: string, cf: CFrame, size: Vector3?)
	local h = WORLD.Regions[region].GameplayHooks:FindFirstChild(name)
	assert(h, "нет крючка " .. name)
	h:PivotTo(cf)
	if size then h.Size = size end
end
local function region(name: string, x0: number, x1: number, z0: number, z1: number, y0: number, y1: number)
	local v = WORLD.WorldMarkers[name]
	v.Size, v.CFrame = V3(x1 - x0, y1 - y0, z1 - z0), CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
end
-- чистая папка для архитектуры локации
local function clean(regionName: string): Folder
	local r = WORLD.Regions[regionName]
	local a = r:FindFirstChild("Architecture")
	if a then a:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Architecture"
	f.Parent = r
	return f
end
-- тоннель из сегментов по 8: Vault (кирпичный свод, проём 9.2 x 8.8), Tubing (бетонная труба, проём 7.4 x 8.6)
local function tunnel(g: Instance, kind: string, a: Vector3, b: Vector3, floorColor: Color3?): any
	local L = (b - a).Magnitude
	local n = math.max(1, math.round(L / 8))
	local turn = CFrame.lookAt(a, b).Rotation
	for i = 1, n do
		local m = put(g, kind, CF(a:Lerp(b, (i - 0.5) / n)) * turn)
		for _, p in m:GetChildren() do
			if p:IsA("MeshPart") then p.Size += V3(0, 0, L / n - 8) end
		end
	end
	local w = if kind == "Vault" then 11 else 8.4
	part(g, CF((a + b) / 2) * turn * CF(0, -0.5, 0), V3(w, 1, L), M.Concrete, floorColor or C(92, 90, 82), true).Name = "Floor"
	part(g, CF((a + b) / 2) * turn * CF(0, 11.4, 0), V3(w + 3, 1, L), M.Concrete, C(60, 60, 58), true).Name = "Cover"
	local lo, hi = a:Min(b), a:Max(b)
	local s = if kind == "Vault" then 4.4 else 3
	return { x0 = lo.X - (if a.X == b.X then s else 0), x1 = hi.X + (if a.X == b.X then s else 0), z0 = lo.Z - (if a.Z == b.Z then s else 0), z1 = hi.Z + (if a.Z == b.Z then s else 0), y = a.Y }
end
-- круглая шахта из 16 граней; cuts[номер грани] = { { ширина, высота, порог } }, грань 0 смотрит на +X, 4 на +Z
local function drum(g: Instance, cx: number, cz: number, y: number, R: number, h: number, cuts: { [number]: { { number } } }, mat: Enum.Material, color: Color3)
	local w = 2 * (R + 0.8) * math.tan(math.pi / 16) + 0.1
	for i = 0, 15 do
		local t = i * math.pi / 8
		local cf = CF(cx + math.cos(t) * (R + 0.4), y, cz + math.sin(t) * (R + 0.4)) * CFrame.Angles(0, -t - math.pi / 2, 0)
		local holes = {}
		for _, q in cuts[i] or {} do table.insert(holes, { w / 2, q[3] or 0, q[1], q[2] }) end
		wall(g, cf * CF(-w / 2, 0, 0), w, h, holes, color, mat, 0.8)
		for _, v in { 0.3, h * 0.33, h * 0.66, h - 0.3 } do
			if #holes == 0 or v > 24 then part(g, cf * CF(0, v, 0.55), V3(w - 0.1, 0.5, 0.4), M.CorrodedMetal, C(104, 82, 66), false) end
		end
		if i % 2 == 1 then rod(g, (cf * CF(0, 0, 1)).Position, (cf * CF(0, h, 1)).Position, if i % 4 == 1 then 0.9 else 0.5, M.CorrodedMetal, C(112, 86, 68)) end
	end
	for i = 0, 3 do
		local d = 2 * (R + 1)
		part(g, CF(cx, y - 0.5 - i * 0.004, cz) * CFrame.Angles(0, i * math.pi / 4, 0), V3(d, 1, d * 0.4143), M.Concrete, C(96, 98, 94), true).Name = "Floor"
		part(g, CF(cx, y + h + 0.5 + i * 0.004, cz) * CFrame.Angles(0, i * math.pi / 4, 0), V3(d, 1, d * 0.4143), M.Concrete, C(70, 72, 70), true).Name = "Ceiling"
	end
end
local function hooks(regionName: string): Folder
	local r = WORLD.Regions[regionName]
	return r.GameplayHooks
end
local function mutant(regionName: string, id: string, name: string, x: number, y: number, z: number, kind: string, count: number, radius: number, tier: number, seconds: number)
	mark(hooks(regionName), "Zone_MutantSpawn", name, CF(x, y + 1.7, z), V3(4, 2, 4), { SpawnId = id, MutantType = kind, Count = count, TerritoryRadius = radius, DangerTier = tier, RespawnSeconds = seconds, RegionId = hooks(regionName):GetAttribute("RegionId") or error("у папки нет RegionId") })
end
-- колба с телом и подсветкой снизу
local function vat(g: Instance, cf: CFrame, who: string?, tint: Color3?, scale: number?)
	local k = scale or 1
	put(g, if who then "Vat" else "VatBroken", cf, { scale = k })
	if not who then return end
	local low = who == "Gnawer" or who == "Tusker" or who == "Howler"
	body(g, if who:find("_") then "NPCModels" else "MutantModels", who, cf * CF(0, 5.2 * k, 0) * (if low then CFrame.Angles(1.3, 0, 0) else CFrame.identity), (if low then 0.72 else 0.85) * k, tint or C(150, 170, 130))
	local glow = part(g, cf * CF(0, 2.4 * k, 0), V3(3, 0.2, 3) * k, M.Neon, C(120, 176, 104), false)
	glow.Name, glow.CastShadow, glow.Transparency = "VatGlow", false, 0.6
	light(glow, C(150, 214, 130), 1.5, 18, 0.15)
end
-- артефакт под колпаком
local function exhibit(g: Instance, cf: CFrame, art: string)
	put(g, "Pedestal", cf)
	local a = game.ReplicatedStorage.Zone.WorldAssets.Artifacts[art]:Clone() :: Model
	a.Name = "Exhibit"
	for _, x in a:GetDescendants() do
		if x:IsA("BasePart") then x.Anchored, x.CanCollide, x.CanTouch, x.CanQuery = true, false, false, false elseif x:IsA("Light") or x:IsA("ParticleEmitter") or x:IsA("LuaSourceContainer") then x:Destroy() end
	end
	a:PivotTo(cf * CF(0, 4.1, 0))
	a.Parent = g
	local e = part(g, cf * CF(0, 3.5, 0), V3(0.5, 0.1, 0.5), M.Neon, C(140, 200, 210), false)
	e.CastShadow = false
	light(e, C(150, 210, 220), 1.2, 11, 0.1)
end
-- оголовок на поверхности: бетонная будка с открытой стальной дверью, люк остаётся внутри. cf: центр пола, вход в +Z
local function headhouse(parent: Instance, name: string, cf: CFrame, title: string): Model
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local m = Instance.new("Model")
	m.Name = name
	local gray, dark = C(122, 120, 112), C(92, 92, 86)
	part(m, cf * CF(0, -1.45, 0), V3(16, 3, 15), M.Concrete, dark, true).Name = "Pad"
	for _, s in { -1, 1 } do part(m, cf * CF(s * 7, 5, 0), V3(1, 10, 13), M.Concrete, gray, true) end
	part(m, cf * CF(0, 5, -6), V3(13, 10, 1), M.Concrete, gray, true)
	for _, s in { -1, 1 } do part(m, cf * CF(s * 4.45, 5, 6), V3(4.1, 10, 1), M.Concrete, gray, true) end
	part(m, cf * CF(0, 9.1, 6), V3(4.9, 1.8, 1), M.Concrete, gray, true)
	part(m, cf * CF(0, 10.4, 0.5), V3(16.4, 0.9, 15.4), M.Concrete, dark, true)
	part(m, cf * CF(0, 11, 0), V3(14, 0.4, 12), M.Slate, C(44, 44, 42), false)
	put(m, "SteelDoor", cf * CF(0, 0, 6))
	put(m, "PipeRun", cf * CF(-7.5, 6, 0) * yaw(-90), { scale = 0.9 })
	put(m, "Fusebox", cf * CF(5.6, 2, -5.4), { scale = 0.8 })
	rod(m, (cf * CF(4.6, 10.8, -3)).Position, (cf * CF(4.6, 14.4, -3)).Position, 1.6, M.CorrodedMetal, C(112, 88, 70), true)
	rod(m, (cf * CF(4.6, 14.4, -3)).Position, (cf * CF(4.6, 14.9, -3)).Position, 2.6, M.CorrodedMetal, C(96, 74, 60), true)
	for i = -3, 3 do part(m, cf * CF(i * 2, 10, 8.15), V3(1, 0.7, 0.1), M.Metal, if i % 2 == 0 then C(190, 150, 40) else C(34, 34, 32), false) end
	plate(m, title, cf * CF(0, 9.1, 6.56), 4.6, 1.1, C(150, 132, 74), C(28, 26, 22))
	local at = cf * CF(0, 9.2, -5.4)
	put(m, "CageLamp", at)
	local b = part(m, at * CF(0, 0, 0.6), V3(0.2, 0.2, 0.2), M.Neon, ORANGE, false)
	b.Transparency, b.CastShadow = 1, false
	light(b, ORANGE, 1.6, 20)
	m.WorldPivot = cf
	m.Parent = parent
	return m
end
-- новая область: папки, объём, пара люков, укрытие
local function newRegion(folder: string, id: string, title: string, tier: number, x0: number, x1: number, z0: number, z1: number, y0: number, y1: number)
	local r = WORLD.Regions:FindFirstChild(folder)
	if not r then
		r = Instance.new("Folder")
		r.Name = folder
		r.Parent = WORLD.Regions
	end
	local h = r:FindFirstChild("GameplayHooks")
	if h then h:Destroy() end
	h = Instance.new("Folder")
	h.Name = "GameplayHooks"
	h:SetAttribute("RegionId", id)
	h.Parent = r
	local cf, size = CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V3(x1 - x0, y1 - y0, z1 - z0)
	mark(WORLD.WorldMarkers, "Zone_RegionVolume", "Region_" .. folder, cf, size, { RegionId = id, DisplayName = title, AmbientProfile = "underground", FogDensityBias = 0.25, DangerTier = tier })
	mark(h, "Zone_BlowoutShelter", "Shelter_" .. folder, cf, size, { RegionId = id, ShelterId = "shelter_" .. id, DisplayName = title })
end
local function hatch(parent: Instance, name: string, cf: CFrame, o: any)
	copy(parent, "Portal_YantarToX16", name, cf, o)
end

-- ================================================= нижние ярусы
-- Общие помощники для ярусов Б и В: свои координаты от (ox, oz), папка Deep, метки. Под ними строят under_*_deep.luau
local function deepKit(regionName: string, id: string, ox: number, oz: number): any
	local K: any = { area = 0 }
	local g = fresh(WORLD.Regions[regionName], "Deep")
	local G = hooks(regionName)
	G:SetAttribute("RegionId", id)
	K.g, K.G = g, G
	local RUST = C(112, 84, 64)
	local function P(x: number, y: number, z: number, deg: number?): CFrame return CF(ox + x, y, oz + z) * yaw(deg or 0) end
	K.P = P
	function K.D(x: number, z: number, axis: string, kind: string, o: any?): Door return door(ox + x, oz + z, axis, kind, o) end
	function K.R(y: number, doors: { Door }, x0: number, z0: number, x1: number, z1: number, h: number, style: string, name: string, o: any?): any
		local opt = o or {}
		opt.name = name
		K.area += (x1 - x0) * (z1 - z0)
		return room(g, y, doors, ox + x0, oz + z0, ox + x1, oz + z1, h, style, opt)
	end
	-- kind: bulb (последнее число: длина провода), tube и cage (последнее число: поворот)
	function K.lamp(kind: string, x: number, y: number, z: number, color: Color3, b: number, range: number, turn: number?)
		if kind == "tube" then tube(g, ox + x, y, oz + z, color, b, range, turn) elseif kind == "bulb" then bulb(g, ox + x, y, oz + z, turn or 3, color, b, range) else cage(g, ox + x, y, oz + z, turn or 0, color, b, range) end
	end
	function K.sign(text: string, x: number, y: number, z: number, deg: number, w: number, h: number?, red: boolean?)
		plate(g, text, P(x, y, z, deg), w, h or 0.9, if red then C(150, 40, 32) else C(150, 132, 74), if red then C(232, 222, 196) else C(28, 26, 22))
	end
	function K.pipe(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, d: number, color: Color3?, solid: boolean?, mat: Enum.Material?): Part
		return rod(g, P(x0, y0, z0).Position, P(x1, y1, z1).Position, d, mat or M.CorrodedMetal, color or RUST, solid)
	end
	function K.block(x: number, y: number, z: number, sx: number, sy: number, sz: number, mat: Enum.Material, color: Color3, deg: number?, solid: boolean?): Part
		return part(g, P(x, y + sy / 2, z, deg), V3(sx, sy, sz), mat, color, solid ~= false)
	end
	function K.slab(x0: number, z0: number, x1: number, z1: number, top: number, t: number, color: Color3, mat: Enum.Material?): Part
		local p = part(g, P((x0 + x1) / 2, top - t / 2, (z0 + z1) / 2), V3(x1 - x0, t, z1 - z0), mat or M.Concrete, color, true)
		p.Name = "Floor"
		return p
	end
	function K.water(x0: number, z0: number, x1: number, z1: number, y: number, clear: number?, color: Color3?)
		local w = part(g, P((x0 + x1) / 2, y - 0.05, (z0 + z1) / 2), V3(x1 - x0, 0.1, z1 - z0), M.SmoothPlastic, color or C(30, 40, 36), false)
		w.Name, w.Transparency, w.Reflectance, w.CastShadow = "Water", clear or 0.22, 0.08, false
	end
	-- перегородки: вдоль X от x0, вдоль Z от z1 вниз; проёмы { центр от начала, ширина, порог, высота }
	function K.partX(y: number, x0: number, x1: number, z: number, h: number, gaps: { { number } }, color: Color3, mat: Enum.Material?)
		local holes = {}
		for _, q in gaps do table.insert(holes, { q[1], q[3] or 0, q[2], q[4] or 8.4 }) end
		wall(g, P(x0, y, z), x1 - x0, h, holes, color, mat or M.Plaster, 0.7)
	end
	function K.partZ(y: number, x: number, z0: number, z1: number, h: number, gaps: { { number } }, color: Color3, mat: Enum.Material?)
		local holes = {}
		for _, q in gaps do table.insert(holes, { q[1], q[3] or 0, q[2], q[4] or 8.4 }) end
		wall(g, P(x, y, z1, 90), z1 - z0, h, holes, color, mat or M.Plaster, 0.7)
	end
	function K.glass(x: number, y: number, z: number, w: number, h: number, deg: number, broken: boolean?)
		if not broken then
			local p = part(g, P(x, y + h / 2, z, deg), V3(w, h, 0.14), M.Glass, C(150, 176, 170), true)
			p.Transparency, p.CastShadow = 0.7, false
		end
		local n = math.max(1, math.floor(w / 5))
		for i = 0, n do part(g, P(x, y + h / 2, z, deg) * CF(-w / 2 + i * w / n, 0, 0), V3(0.3, h, 0.5), M.CorrodedMetal, C(104, 86, 72), false) end
		for _, v in { 0, h } do part(g, P(x, y + v, z, deg), V3(w, 0.3, 0.6), M.CorrodedMetal, C(104, 86, 72), false) end
	end
	-- решётка от пола до h: вдоль X (deg 0) или Z (deg 90), x и z: середина
	function K.grille(x: number, y: number, z: number, w: number, h: number, deg: number)
		local n = math.floor(w / 0.75)
		for i = 0, n do rod(g, (P(x, y, z, deg) * CF(-w / 2 + i * w / n, 0, 0)).Position, (P(x, y + h, z, deg) * CF(-w / 2 + i * w / n, 0, 0)).Position, 0.2, M.CorrodedMetal, C(92, 78, 68)) end
		for _, v in { 0.3, h / 2, h - 0.2 } do part(g, P(x, y + v, z, deg), V3(w, 0.35, 0.3), M.CorrodedMetal, C(84, 72, 62), false) end
		local s = part(g, P(x, y + h / 2, z, deg), V3(w, h, 0.4), M.Metal, RUST, true)
		s.Name, s.Transparency, s.CastShadow = "Solid", 1, false
	end
	-- перила между двумя точками, с невидимой стенкой
	function K.rail(a: Vector3, b: Vector3, step: number?)
		for _, v in { 1.8, 3.4 } do rod(g, a + V3(0, v, 0), b + V3(0, v, 0), 0.24, M.CorrodedMetal, RUST) end
		local n = math.max(1, math.round((b - a).Magnitude / (step or 5)))
		for i = 0, n do local p = a:Lerp(b, i / n); rod(g, p, p + V3(0, 3.5, 0), 0.26, M.CorrodedMetal, RUST) end
		local w = part(g, CFrame.lookAt((a + b) / 2, b) * CF(0, 1.9, 0), V3(0.3, 4.2, (b - a).Magnitude), M.Metal, RUST, true)
		w.Name, w.Transparency, w.CastShadow = "Guard", 1, false
	end
	-- прямая лестница: a низ, b верх (середины кромок), w ширина
	function K.stairs(a: Vector3, b: Vector3, w: number, mat: Enum.Material?, color: Color3?)
		local rise = b.Y - a.Y
		local n = math.round(rise / 0.6)
		local flat = V3(b.X - a.X, 0, b.Z - a.Z)
		local dir = CFrame.lookAt(V3(), flat).Rotation
		for i = 1, n do
			local at = a + flat * ((i - 0.5) / n) + V3(0, rise * i / n - 0.25, 0)
			part(g, CF(at) * dir, V3(w, 0.5, flat.Magnitude / n + 0.1), mat or M.Concrete, color or C(118, 116, 108), false)
		end
		for s = -1, 1, 2 do -- косоуры
			local o = dir.RightVector * (s * (w / 2 - 0.15))
			part(g, CFrame.lookAt((a + b) / 2 + o, b + o) * CF(0, -0.55, 0), V3(0.3, 1.1, (b - a).Magnitude), M.CorrodedMetal, C(92, 76, 64), false)
		end
		local ramp = part(g, CFrame.lookAt((a + b) / 2, b) * CF(0, -0.25, 0), V3(w, 0.5, (b - a).Magnitude), M.Concrete, C(118, 116, 108), true)
		ramp.Transparency, ramp.CastShadow, ramp.Name = 1, false, "Ramp"
	end
	-- лестничная клетка 24 x 16: пять маршей по 8 вниз. flip: верхняя площадка у стены +X; внизу выход с другого конца. Пол комнаты внизу: верхней двери нужен { up = 40 }
	function K.well(x0: number, z0: number, top: number, h: number, doors: { Door }, flip: boolean, name: string)
		local bottom = top - 40
		K.R(bottom, doors, x0, z0, x0 + 24, z0 + 16, 40 + h, "concrete", name, { noPipe = true })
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
			cage(g, ox + cx + dir * 11, y + 6.6, oz + cz, if dir > 0 then -90 else 90, if i == 3 then RED else ORANGE, 1.4, 24)
			K.sign(if i < 5 then "-" .. tostring(i) else "НИЗ", cx + dir * 11.1, y + 9, cz, if dir > 0 then -90 else 90, 1.8, 1)
		end
		local e = cx - s * 6.1
		K.rail(P(e, top, cz + 0.4).Position, P(e, top, cz + 7.1).Position, 3.4)
	end

	-- закрытая гермодверь: плита, рёбра, штурвал; cf: середина порога, лицо в +Z
	function K.hermo(cf: CFrame, text: string)
		part(g, cf * CF(0, 4.8, 0.2), V3(9, 9.6, 0.6), M.CorrodedMetal, C(92, 100, 92), true)
		for _, s in { -1, 1 } do part(g, cf * CF(s * 4.9, 5, 0.3), V3(0.9, 10.2, 1.3), M.CorrodedMetal, RUST, true); for _, v in { 2, 5, 8 } do part(g, cf * CF(s * 3.9, v, 0.7), V3(1.5, 0.7, 0.5), M.Metal, C(74, 78, 74), false) end end
		part(g, cf * CF(0, 10, 0.3), V3(10.6, 0.9, 1.3), M.CorrodedMetal, RUST, true)
		for _, v in { 1.2, 3.4, 6.6, 8.6 } do part(g, cf * CF(0, v, 0.6), V3(7.4, 0.4, 0.3), M.CorrodedMetal, C(74, 80, 74), false) end
		for i = 0, 2 do part(g, cf * CF(0, 5, 1.1) * CFrame.Angles(0, 0, i * math.pi / 3), V3(2.6, 0.22, 0.22), M.Metal, C(160, 48, 36), false) end
		for i = 0, 11 do local t = i * math.pi / 6; part(g, cf * CF(math.cos(t) * 1.3, 5 + math.sin(t) * 1.3, 1.1) * CFrame.Angles(0, 0, t), V3(0.2, 0.74, 0.24), M.Metal, C(160, 48, 36), false) end
		rod(g, (cf * CF(0, 5, 0.5)).Position, (cf * CF(0, 5, 1.2)).Position, 0.5, M.Metal, C(74, 78, 74))
		for i = -3, 3 do part(g, cf * CF(i * 1.2, 0.4, 0.54), V3(0.62, 0.7, 0.06), M.Metal, if i % 2 == 0 then C(190, 150, 40) else C(34, 34, 32), false) end
		plate(g, text, cf * CF(0, 10, 1), 7, 0.7, C(150, 132, 74), C(28, 26, 22))
	end
	-- клеть подъёмника: рама, сетка, трос
	function K.lift(cf: CFrame, title: string, bare: boolean?)
		part(g, cf * CF(0, 4.4, -0.1), V3(7.6, 8.8, 0.3), M.Metal, C(26, 28, 26), true)
		for _, s in { -1, 1 } do part(g, cf * CF(s * 3.9, 4.6, 0.3), V3(0.7, 9.2, 1.2), M.CorrodedMetal, RUST, true) end
		part(g, cf * CF(0, 9.3, 0.3), V3(8.5, 0.8, 1.2), M.CorrodedMetal, RUST, true)
		for i = -5, 5 do rod(g, (cf * CF(i * 0.68, 0.3, 0.4)).Position, (cf * CF(i * 0.68, 8.9, 0.4)).Position, 0.14, M.CorrodedMetal, C(120, 96, 76)) end
		for _, v in { 0.5, 3.2, 6, 8.6 } do part(g, cf * CF(0, v, 0.42), V3(7.2, 0.26, 0.2), M.CorrodedMetal, C(104, 82, 66), false) end
		plate(g, title, cf * CF(0, 9.3, 0.96), 6, 0.7, C(150, 132, 74), C(28, 26, 22))
		if not bare then put(g, "Fusebox", cf * CF(6, 2.6, 0), { scale = 0.6 }) end
	end
	-- трап в люке. top: люк в полу верхнего этажа, иначе лестница к дыре в потолке высотой h; лицо лестницы в +Z
	function K.ladder(cf: CFrame, h: number, top: boolean?)
		for _, s in { -1, 1 } do rod(g, (cf * CF(s * 1.1, 0, 0)).Position, (cf * CF(s * 1.1, if top then 3.4 else h, 0)).Position, 0.3, M.CorrodedMetal, RUST) end
		for v = 0.8, if top then 3.2 else h - 0.4, 1.2 do rod(g, (cf * CF(-1.1, v, 0)).Position, (cf * CF(1.1, v, 0)).Position, 0.22, M.CorrodedMetal, C(120, 96, 76)) end
		local y = if top then 0.04 else h - 0.04
		part(g, cf * CF(0, y, 1.7), V3(4.4, 0.06, 3.8), M.Concrete, C(10, 10, 10), false)
		for _, q in { { 0, -0.2, 5.2, 0.5 }, { 0, 3.6, 5.2, 0.5 }, { -2.4, 1.7, 0.5, 3.8 }, { 2.4, 1.7, 0.5, 3.8 } } do part(g, cf * CF(q[1], y, q[2]), V3(q[3], 0.4, q[4]), M.CorrodedMetal, C(104, 82, 66), false) end
		if top then part(g, cf * CF(0, 1.9, -0.9) * CFrame.Angles(-0.25, 0, 0), V3(4.6, 4, 0.3), M.DiamondPlate, C(96, 92, 84), true) end
	end

	-- метки с игровыми данными
	function K.lever(name: string, cf: CFrame, objective: string, quest: string, title: string, act: string)
		local q = copy(G, "Quest_swamp_eco_beacon", name, cf, { ObjectiveId = objective, RegionId = id, QuestId = quest, DisplayName = title, InteractionText = act })
		for _, d in q:GetDescendants() do
			if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
		end
	end
	function K.box(name: string, cf: CFrame, container: string, title: string, loot: string, tier: number)
		copy(G, "Loot_valley_office_01", name, cf, { ContainerId = container, RegionId = id, DisplayName = title, Tier = tier, LootTable = loot })
	end
	function K.gate(name: string, act: string, title: string, portal: string, to: string, cf: CFrame, size: Vector3, arrival: CFrame, step: string, locked: string)
		local p = copy(G, "Portal_X18ToValley", name, cf, { PortalId = portal, TargetPortalId = to, RegionId = id, InteractionText = act, DisplayName = title, RequiresObjective = step, LockedText = locked, RequiresKeyId = "" })
		p:ClearAllChildren()
		local t = part(p, cf, size, M.SmoothPlastic, C(128, 128, 128), false)
		t.Name, t.Transparency, t.CastShadow, t.CanQuery = "Hatch", 1, false, true;
		(p :: any).PrimaryPart = t
		p:SetAttribute("Arrival", arrival)
	end
	return K
end
