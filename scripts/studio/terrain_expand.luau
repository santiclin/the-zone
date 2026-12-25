-- ART:terrain_expand
-- Рельеф новой карты: x -800..800, z -1800..400. Пустоты засыпаются, по краю идёт гряда,
-- под Припять, ЧАЭС и «Радар» ровные площадки, у станции пруд-охладитель.
-- Предметы на изменённой земле сдвигаются вместе с ней. Повторный запуск почти ничего не меняет.
-- Запуск: Studio, режим Edit. Занимает около минуты.
local T = workspace.Terrain
local M = Enum.Material
local X0, Z0, NX, NZ, S = -800, -1800, 400, 550, 4
local Y0, NY = -16, 44
local WATER = 8
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { T }
rp.IgnoreWater = true
local N = NX * NZ
local function wx(i: number): number return X0 + (i + 0.5) * S end
local function wz(k: number): number return Z0 + (k + 0.5) * S end
local function smooth(a: number, b: number, v: number): number
	local t = math.clamp((v - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- 1. Высоты как есть
local old = table.create(N, false) :: { any }
local mat = table.create(N, M.Grass) :: { any }
for k = 0, NZ - 1 do
	for i = 0, NX - 1 do
		local h = workspace:Raycast(Vector3.new(wx(i), 400, wz(k)), Vector3.new(0, -420, 0), rp)
		if h then
			old[k * NX + i + 1] = h.Position.Y
			mat[k * NX + i + 1] = h.Material
		end
	end
	if k % 60 == 0 then task.wait() end
end

-- 2. Пустота снаружи (внутренние дыры, то есть спуски под землю, не трогаем)
local void = table.create(N, false)
local queue = {}
local function push(i: number, k: number)
	if i < 0 or k < 0 or i >= NX or k >= NZ then return end
	local q = k * NX + i + 1
	if void[q] or old[q] then return end
	void[q] = true
	queue[#queue + 1] = q
end
for i = 0, NX - 1 do push(i, 0) push(i, NZ - 1) end
for k = 0, NZ - 1 do push(0, k) push(NX - 1, k) end
local head = 1
while head <= #queue do
	local q = queue[head] - 1
	head += 1
	local i, k = q % NX, q // NX
	push(i - 1, k) push(i + 1, k) push(i, k - 1) push(i, k + 1)
end
-- рваная кромка в две клетки тоже считается пустотой
for _ = 1, 2 do
	local add = {}
	for q = 1, N do
		if not void[q] and old[q] then
			local i, k = (q - 1) % NX, (q - 1) // NX
			if (i > 0 and void[q - 1]) or (i < NX - 1 and void[q + 1]) or (k > 0 and void[q - NX]) or (k < NZ - 1 and void[q + NX]) then add[#add + 1] = q end
		end
	end
	for _, q in add do void[q] = true end
end
task.wait()

-- 3. Продолжение ближайшей земли в пустоту и расстояние до неё
local near = table.create(N, 14)
local dist = table.create(N, 0)
local seen = table.create(N, false)
queue = {}
for q = 1, N do
	if not void[q] then
		seen[q] = true
		near[q] = old[q] or 14
		if old[q] then queue[#queue + 1] = q end
	end
end
local any = #queue > 0
head = 1
while any and head <= #queue do
	local q = queue[head]
	head += 1
	local i, k = (q - 1) % NX, (q - 1) // NX
	for d = 1, 4 do
		local a, b = i + (if d == 1 then 1 elseif d == 2 then -1 else 0), k + (if d == 3 then 1 elseif d == 4 then -1 else 0)
		if a >= 0 and b >= 0 and a < NX and b < NZ then
			local p = b * NX + a + 1
			if not seen[p] then
				seen[p] = true
				near[p] = near[q]
				dist[p] = dist[q] + S * 0.85
				queue[#queue + 1] = p
			end
		end
	end
end
for pass = 1, 6 do
	local r = if pass < 4 then 5 else 2
	for _, step in { 1, NX } do
		local out = table.clone(near)
		for q = 1, N do
			if void[q] then
				local s, c = 0, 0
				for d = -r, r do
					local p = q + d * step
					if p >= 1 and p <= N then s += near[p] c += 1 end
				end
				out[q] = s / c
			end
		end
		near = out
	end
	task.wait()
end

-- 4. Новые высоты
local function rect(x: number, z: number, x0: number, x1: number, z0: number, z1: number, fall: number): number
	local dx, dz = math.max(x0 - x, 0, x - x1), math.max(z0 - z, 0, z - z1)
	return 1 - smooth(0, fall, math.sqrt(dx * dx + dz * dz))
end
local plant = 27.6
do
	local h = workspace:Raycast(Vector3.new(0, 400, -1300), Vector3.new(0, -420, 0), rp)
	if h then plant = h.Position.Y end
end
local new = table.create(N, 0)
for k = 0, NZ - 1 do
	local z = wz(k)
	for i = 0, NX - 1 do
		local q, x = k * NX + i + 1, wx(i)
		local h = old[q]
		if void[q] then
			local wild = 15 + math.noise(x / 170, z / 170, 3.1) * 16 + math.noise(x / 60, z / 60, 7.7) * 5 + math.noise(x / 22, z / 22, 1.3) * 1.2
			h = near[q] + (wild - near[q]) * smooth(0, 110, dist[q])
			local edge = math.min(x - X0, X0 + NX * S - x, z - Z0, Z0 + NZ * S - z)
			local top = 62 + math.noise(x / 120, z / 120, 11) * 34 + math.noise(x / 40, z / 40, 5) * 9
			h += (top - h) * (1 - smooth(18, 135, edge)) * smooth(0, 50, dist[q])
			h = math.max(h, 5)
		end
		if h then
			-- площадки
			local w = rect(x, z, 75, 440, -1245, -885, 45)
			h += (20 - h) * w
			w = rect(x, z, -232, 238, -1562, -1258, 52)
			h += (plant - h) * w
			w = rect(x, z, -625, -375, -1335, -1185, 60)
			h += (24 - h) * w
			-- пруд: пологий западный берег, глубина к середине
			w = rect(x, z, 296, 372, -1480, -1310, 30)
			h += (10.5 + math.noise(x / 18, z / 18, 2) - h) * w
			local r = math.sqrt(((x - 495) / 158) ^ 2 + ((z + 1410) / 118) ^ 2) + math.noise(x / 45, z / 45, 9) * 0.16
			if r < 1.35 then
				local bed = if r < 1 then WATER - 1 - 9 * (1 - r) else WATER + (r - 1) * 9
				h += (bed - h) * (1 - smooth(1.02, 1.35, r))
			end
			new[q] = h
		else
			new[q] = -1e4 -- спуск под землю
		end
	end
	if k % 60 == 0 then task.wait() end
end
-- 5. Запись блоками 50 x 50 клеток
local changed = 0
local AIR, WET = M.Air, M.Water
local function wet(x: number, z: number): boolean return x > 300 and x < 690 and z > -1560 and z < -1260 end
for bk = 0, NZ - 1, 50 do
	for bi = 0, NX - 1, 50 do
		local touch = false
		for k = bk, bk + 49 do
			for i = bi, bi + 49 do
				local q = k * NX + i + 1
				if new[q] > -1e3 and (void[q] or math.abs(new[q] - old[q]) > 0.3) then touch = true break end
			end
			if touch then break end
		end
		if touch then
			local lo = Vector3.new(X0 + bi * S, Y0, Z0 + bk * S)
			local region = Region3.new(lo, lo + Vector3.new(50 * S, NY * S, 50 * S))
			local mm, oo = T:ReadVoxels(region, S)
			for a = 1, 50 do
				for c = 1, 50 do
					local i, k = bi + a - 1, bk + c - 1
					local q = k * NX + i + 1
					local h, was = new[q], old[q]
					if h > -1e3 and (void[q] or math.abs(h - was) > 0.3) then
						changed += 1
						local x, z = wx(i), wz(k)
						local hx = if i < NX - 1 and new[q + 1] > -1e3 then new[q + 1] else h
						local hz = if k < NZ - 1 and new[q + NX] > -1e3 then new[q + NX] else h
						local slope = math.max(math.abs(hx - h), math.abs(hz - h)) / S
						local n = math.noise(x / 26, z / 26, 4) + math.noise(x / 9, z / 9, 8) * 0.4
						local m = mat[q]
						if void[q] or wet(x, z) then
							m = if slope > 0.95 then M.Rock elseif slope > 0.7 then M.Ground elseif n > 0.28 then M.LeafyGrass elseif n < -0.36 then M.Mud else M.Grass
						end
						if wet(x, z) and h < WATER + 1.5 then m = if n > 0 then M.Mud else M.Ground end
						local base = if void[q] then Y0 else math.min(h, was) - 10
						for b = 1, NY do
							local y = Y0 + (b - 1) * S
							if y + S > base then
								local occ = math.clamp((h - 2 - y) / S, 0, 1) -- видимая поверхность на 2 выше заполнения
								if occ > 0.02 then
									mm[a][b][c], oo[a][b][c] = m, occ
								elseif wet(x, z) and y < WATER then
									mm[a][b][c], oo[a][b][c] = WET, 1
								else
									mm[a][b][c], oo[a][b][c] = AIR, 0
								end
							end
						end
					end
				end
			end
			T:WriteVoxels(region, S, mm, oo)
			task.wait()
		end
	end
end
-- 6. Деревья, камни и мелочи следуют за землёй
local moved = 0
local function follow(m: Instance)
	if not m:IsA("PVInstance") then return end
	local p = m:GetPivot().Position
	local i, k = (p.X - X0) // S, (p.Z - Z0) // S
	if i < 0 or k < 0 or i >= NX or k >= NZ then return end
	local q = k * NX + i + 1
	local was = old[q]
	if not was or new[q] < -1e3 or math.abs(p.Y - was) > 14 then return end
	local d = new[q] - was
	if math.abs(d) < 0.3 then return end
	m:PivotTo(m:GetPivot() + Vector3.new(0, d, 0))
	moved += 1
end
for _, region in workspace.ZoneWorld.Regions:GetChildren() do
	for _, group in region:GetChildren() do
		for _, m in group:GetChildren() do follow(m) end
	end
end
for _, m in workspace.ZoneWorld.Undergrowth:GetChildren() do follow(m) end
return ("клеток изменено %d, предметов сдвинуто %d, площадка станции %.2f"):format(changed, moved, plant)
