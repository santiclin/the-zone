-- ART:zaton_lake
-- Озеро «Затона»: вода доходит до берега по всей кромке, дно ровной чашей, илистая полоса, пояс камыша, затонувшая техника, сваи, бакены.
-- Запуск: Edit, world_kit.luau и lab_kit.luau впереди, после zaton.luau и skadovsk.luau. Можно повторять: рельеф начинается со снимка ZatonBefore.
local T = workspace.Terrain
local R = WORLD.Regions.Zaton
local rng = Random.new(77)
local X0, X1, Y0, Y1, Z0, Z1 = 300, 700, -24, 24, -1560, -1268 -- кратно 4
local LEVEL = 8 -- верх водяных ячеек
local corner = Vector3int16.new(X0 / 4, Y0 / 4, Z0 / 4)
local saved = ASSETS:FindFirstChild("ZatonBefore")
if saved then
	T:PasteRegion(saved, corner, true)
	task.wait(2)
else
	saved = T:CopyRegion(Region3int16.new(corner, Vector3int16.new(X1 / 4 - 1, Y1 / 4 - 1, Z1 / 4 - 1)))
	saved.Name = "ZatonBefore"
	saved.Parent = ASSETS
end
local region = Region3.new(V3(X0, Y0, Z0), V3(X1, Y1, Z1))
local ch = T:ReadVoxelChannels(region, 4, { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" })
local mat, occ, liq = ch.SolidMaterial, ch.SolidOccupancy, ch.LiquidOccupancy
local NX, NY, NZ = (X1 - X0) / 4, (Y1 - Y0) / 4, (Z1 - Z0) / 4
local top = (LEVEL - Y0) / 4 -- верхняя водяная ячейка
local h = {}
for x = 1, NX do
	h[x] = {}
	for z = 1, NZ do
		local y = Y0
		for k = NY, 1, -1 do
			if occ[x][k][z] > 0.02 then y = Y0 + (k - 1 + occ[x][k][z]) * 4 break end
		end
		h[x][z] = y
	end
end
-- разлив от середины озера по низким клеткам
local wet: { [number]: number } = {}
local queue = { { math.floor((500 - X0) / 4), math.floor((-1420 - Z0) / 4) } }
wet[queue[1][1] * 1000 + queue[1][2]] = 0
local at = 1
while queue[at] do
	local x, z = queue[at][1], queue[at][2]
	at += 1
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local a, b = x + d[1], z + d[2]
		local key = a * 1000 + b
		if a >= 1 and a <= NX and b >= 1 and b <= NZ and wet[key] == nil and h[a][b] < LEVEL - 0.7 then
			wet[key] = 1
			table.insert(queue, { a, b })
		end
	end
end
-- расстояние до берега
local dist: { [number]: number } = {}
local edge = {}
for key in wet do
	local x, z = math.floor(key / 1000), key % 1000
	if not (wet[key + 1] and wet[key - 1] and wet[key + 1000] and wet[key - 1000]) then dist[key] = 0 table.insert(edge, key) end
	if x == 0 or z == 0 then dist[key] = 0 end
end
at = 1
while edge[at] do
	local key = edge[at]
	at += 1
	for _, d in { 1, -1, 1000, -1000 } do
		if wet[key + d] and dist[key + d] == nil then dist[key + d] = dist[key] + 1 table.insert(edge, key + d) end
	end
end
local cells = 0
local function height(x: number, z: number, y: number)
	for k = 1, NY do
		local base = Y0 + (k - 1) * 4
		local o = math.clamp((y - base) / 4, 0, 1)
		occ[x][k][z] = if o < 0.02 then 0 else o
		mat[x][k][z] = if o < 0.02 then M.Air elseif mat[x][k][z] == M.Air or y - base < 9 then M.Mud else mat[x][k][z]
	end
end
for key in wet do
	local x, z = math.floor(key / 1000), key % 1000
	local d = dist[key] or 0
	local wx, wz = X0 + x * 4 - 2, Z0 + z * 4 - 2
	local keep = wx < 398 and wz > -1475 and wz < -1335 or (wx - 500) ^ 2 + (wz + 1312) ^ 2 < 48 ^ 2 or wx > 612 and wz < -1400 -- под кораблём, баржей и лодкой Доктора дно прежнее
	if not keep then
		local want = 6.6 - math.min(d, 9) * 1.25 + math.noise(wx / 26, wz / 26, 4) * 1.6
		if d == 0 then want = math.max(math.min(h[x][z], 6.6), 4.4) end
		height(x, z, math.max(math.min(want, if d == 0 then 6.6 else 6), -6))
	else
		for k = 1, NY do if occ[x][k][z] > 0 and Y0 + k * 4 > h[x][z] - 9 then mat[x][k][z] = M.Mud end end
	end
	for k = 1, top do if occ[x][k][z] < 1 then liq[x][k][z] = 1 end end
	cells += 1
end
-- кромка: вода заходит в соседнюю клетку берега, поэтому край ложится на грунт, а не висит над ним; берег у воды илистый
for key in wet do
	if dist[key] == 0 then
		for dx = -2, 2 do for dz = -2, 2 do
			local x, z = math.floor(key / 1000) + dx, key % 1000 + dz
			if x >= 1 and x <= NX and z >= 1 and z <= NZ and not wet[x * 1000 + z] and h[x][z] < 14 then
				if math.abs(dx) <= 1 and math.abs(dz) <= 1 then
					for k = 1, top do if occ[x][k][z] > 0 or k == top then liq[x][k][z] = 1 end end
				end
				local wx, wz = X0 + x * 4 - 2, Z0 + z * 4 - 2
				for k = 1, NY do if occ[x][k][z] > 0 and math.noise(wx / 9, wz / 9, 2) < 0.28 - math.max(math.abs(dx), math.abs(dz)) * 0.12 then mat[x][k][z] = if math.noise(wx / 14, wz / 14) > 0.1 then M.Sand else M.Mud end end
			end
		end end
	end
end
T:WriteVoxelChannels(region, 4, { SolidMaterial = mat, SolidOccupancy = occ, LiquidOccupancy = liq })
task.wait(2)

-- камыш поясом у воды, на мелководье выше
local A = fresh(R, "Lake")
local V = fresh(A, "Reeds")
local count = 0
local rim = {}
for key, d in dist do if d <= 2 then table.insert(rim, key) end end
table.sort(rim)
for _, key in rim do
	local d = dist[key]
	local wx, wz = X0 + math.floor(key / 1000) * 4 - 2, Z0 + (key % 1000) * 4 - 2
	local clump = math.noise(wx / 21, wz / 21, 9)
	local clear = wx < 372 and wz > -1425 and wz < -1395 or wx < 374 and wz < -1462 or wx > 630 and wz < -1420 and wz > -1450 -- сходни, причал, лодка Доктора
	if clump > 0.02 and not clear and rng:NextNumber() < 0.75 - d * 0.2 then
		plant(V, "Tuft" .. rng:NextInteger(1, 2), wx + rng:NextNumber(-1.6, 1.6), wz + rng:NextNumber(-1.6, 1.6), rng:NextNumber(2, 3.1), rng, C(rng:NextInteger(122, 142), rng:NextInteger(112, 124), 66))
		count += 1
		if count % 60 == 0 then task.wait() end
	end
end
-- затонувшие катер и грузовик, сваи старого причала, бакены, топляк
do
	local w = place(A, "Barge", CF(566, 1.6, -1478) * yaw(-52) * CFrame.Angles(math.rad(-9), 0, math.rad(16)), { name = "Wreck", scale = 0.62, far = true, tint = { CorrodedMetal = C(104, 66, 48), Plaster = C(134, 126, 104) } })
	w:SetAttribute("Prop", true)
	prop(A, "Truck", CF(618, 2.4, -1338) * yaw(118) * CFrame.Angles(math.rad(14), 0, math.rad(-7)), C(96, 84, 62))
	for i = 0, 6 do
		for s = 0, 1 do
			local x, z = 432 + i * 6, -1528 + i * 2.2 + s * 7
			local y = ground(x, z)
			local up = 9.4 + rng:NextNumber(0, 2.6) - i * 0.25
			if up > y then part(A, CF(x, (y - 2 + up) / 2, z) * CFrame.Angles(rng:NextNumber(-0.06, 0.06), 0, rng:NextNumber(-0.08, 0.08)), V3(0.9, up - y + 2, 0.9), M.Wood, C(82, 68, 54)) end
		end
	end
	for _, q in { { 452, -1470 }, { 545, -1392 }, { 470, -1372 } } do
		local b = Instance.new("Model")
		b.Name = "Buoy"
		local c = CF(q[1], 7.6, q[2]) * CFrame.Angles(rng:NextNumber(-0.16, 0.16), 0, rng:NextNumber(-0.16, 0.16))
		local body = part(b, c * CFrame.Angles(0, 0, math.pi / 2), V3(1.6, 3.4, 3.4), M.CorrodedMetal, C(136, 66, 46))
		body.Shape = Enum.PartType.Cylinder
		for k = 0, 3 do part(b, c * CFrame.Angles(0, k * math.pi / 2, 0) * CF(0.8, 2.4, 0) * CFrame.Angles(0, 0, 0.22), V3(0.18, 3.6, 0.18), M.CorrodedMetal, C(112, 72, 54), false) end
		part(b, c * CF(0, 4.3, 0), V3(1.1, 0.9, 1.1), M.Metal, C(170, 128, 44), false)
		b.Parent = A
	end
	for i = 1, 9 do
		local a = rng:NextNumber(0, 6.28)
		local x, z = 500 + math.cos(a) * 96, -1410 + math.sin(a) * 74
		furn(A, "Log", CF(x, 7, z) * yaw(rng:NextNumber(0, 360)) * CFrame.Angles(0.05, 0, 0.05), { scale = rng:NextNumber(0.9, 1.5) })
	end
end
-- рюкзак на дальнем берегу оказался под водой: выше по склону
local far = R.GameplayHooks:FindFirstChild("Loot_zaton_stash_far")
if far then far:PivotTo(CF(655, ground(655, -1347), -1347) * far:GetPivot().Rotation) end
return ("Озеро: клеток воды %d, камыша %d"):format(cells, count)
