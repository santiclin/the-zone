-- ART:auto_depot
-- Автопарк у лагеря: земля подходит к стенам, фундамент уходит в грунт, на настил ведёт лестница.
-- Запуск: Edit, world_kit.luau впереди (loadstring(world_kit .. "\n" .. этот файл)). Можно повторять.
local T = workspace.Terrain
local CAMP = WORLD.Regions.DriftersCamp
local D = CAMP.Architecture.East_AutoDepot
local old = D:FindFirstChild("Repair")
if old then old:Destroy() end
local R = Instance.new("Model")
R.Name = "Repair"
local CONC, WOOD = C(122, 120, 112), C(96, 78, 58)

-- 1. Рельеф: внутри ниже пола, снаружи вровень с цоколем и плавно вниз
local X0, X1, Z0, Z1 = 138.3, 194.7, -125.7, -82.3 -- наружные грани стен
local FLOOR, EDGE = 13.15, 12.7
local function outside(x: number, z: number): number
	return V3(math.max(X0 - x, 0, x - X1), 0, math.max(Z0 - z, 0, z - Z1)).Magnitude
end
local shift: { [string]: number } = {}
local lo = V3(116, -4, -148)
local region = Region3.new(lo, lo + V3(104, 60, 92))
local mm, oo = T:ReadVoxels(region, 4)
for a = 1, 26 do
	for c = 1, 23 do
		local x, z = lo.X + a * 4 - 2, lo.Z + c * 4 - 2
		local was = ground(x, z)
		local d = outside(x, z)
		local h = was
		if d == 0 then
			local inner = math.min(x - X0, X1 - x, z - Z0, Z1 - z)
			h = if inner > 1.5 then 10.6 else math.max(was, EDGE)
		elseif d < 22 then
			h = math.max(was, EDGE - math.max(0, d - 4) * 0.3 + math.noise(x / 9, z / 9) * 0.25)
		end
		if math.abs(h - was) > 0.05 then
			shift[x .. "," .. z] = h - was
			for b = 1, 15 do
				local y = lo.Y + (b - 1) * 4
				if y + 4 > math.min(h, was) - 6 then
					local occ = math.clamp((h - 2 - y) / 4, 0, 1)
					if occ > 0.02 then
						if mm[a][b][c] == M.Air then mm[a][b][c] = M.Ground end
						oo[a][b][c] = occ
					else
						mm[a][b][c], oo[a][b][c] = M.Air, 0
					end
				end
			end
		end
	end
end
T:WriteVoxels(region, 4, mm, oo)

-- 2. Всё, что стояло на земле рядом, поднимается с ней; деревья от стен отходят
local moved, pushed = 0, 0
local function settle(m: Instance)
	if not m:IsA("PVInstance") or m:IsDescendantOf(D) then return end
	local p = m:GetPivot().Position
	local d = outside(p.X, p.Z)
	if d > 26 then return end
	local tree = m.Name:match("^Prop_%a+Tree$") or m.Name:match("^Pine%d") or m.Name:match("^Birch%d") or m.Name:match("^Dead%d")
	if tree and d < 11 then
		local near = V3(math.clamp(p.X, X0, X1), 0, math.clamp(p.Z, Z0, Z1))
		local dir = if d > 0.1 then (V3(p.X, 0, p.Z) - near).Unit elseif p.Z < -104 then V3(0.3, 0, -1).Unit else V3(0.3, 0, 1).Unit
		local at = near + dir * 13
		local base = p.Y - ground(p.X, p.Z) + (shift[(math.floor(p.X / 4) * 4 + 2) .. "," .. (math.floor(p.Z / 4) * 4 + 2)] or 0)
		m:PivotTo(CF(at.X, ground(at.X, at.Z) + math.clamp(base, -1, 0.2), at.Z) * m:GetPivot().Rotation)
		pushed += 1
	elseif d > 0 then
		local up = shift[(math.floor(p.X / 4) * 4 + 2) .. "," .. (math.floor(p.Z / 4) * 4 + 2)]
		if up and up > 0.05 and p.Y < 30 then
			m:PivotTo(m:GetPivot() + V3(0, up, 0))
			moved += 1
		end
	elseif m.Name:match("^Bush") or m.Name:match("^Tuft") or m.Name:match("^Pine%d") then
		m:Destroy()
	end
end
local groups = { CAMP.Props, CAMP.Foliage, WORLD.Undergrowth }
for _, b in WORLD.Wilds:GetChildren() do if b.Name:match("^Batch") then table.insert(groups, b) end end
for _, b in WORLD.Roadside:GetChildren() do if b.Name ~= "Details" then table.insert(groups, b) end end
for _, g in groups do for _, m in g:GetChildren() do settle(m) end end
for _, m in CAMP.GameplayHooks:GetChildren() do if not m.Name:match("^NpcSpawn") and not m.Name:match("^Rad") and not m.Name:match("^Safe") and not m.Name:match("^Shelter") then settle(m) end end
-- ящик бандитов был утоплен в плиту двора
local crate = CAMP:FindFirstChild("Loot_vil_crate_bandit01", true)
local skin = crate:FindFirstChild("Skin", true)
crate:PivotTo(crate:GetPivot() + V3(0, FLOOR + skin.Size.Y / 2 - skin.Position.Y, 0))

-- 3. Фундамент до грунта по всему контуру
local function base(x: number, z: number, w: number, l: number)
	part(R, CF(x, 9.4, z), V3(w, 7.4, l), M.Concrete, CONC)
end
base((X0 + X1) / 2, Z1 - 0.8, X1 - X0 + 0.5, 2.1)
base((X0 + X1) / 2, Z0 + 0.8, X1 - X0 + 0.5, 2.1)
base(X0 + 0.8, -104, 2.1, Z1 - Z0 + 0.5)
base(X1 - 0.8, -104, 2.1, Z1 - Z0 + 0.5)

-- 4. Лестница на настил: доска LoftRamp поднималась к окну, а не к нему
local ramp = D:FindFirstChild("LoftRamp")
if ramp then ramp:Destroy() end
local loft = D.LoftFloor
local top, foot = loft.Position.Y + loft.Size.Y / 2, 13.7
local edge = loft.Position.Z + loft.Size.Z / 2 -- к югу от настила пусто
local x, W, N = 190.4, 4.4, 11
local rise = (top - foot) / N
local tread = 1.05
local run = tread * (N - 1)
for i = 1, N - 1 do
	part(R, CF(x, foot + rise * i - 0.12, edge + run - tread * (i - 0.5)), V3(W - 0.3, 0.24, tread + 0.16), M.WoodPlanks, WOOD)
end
local pitch = math.atan2(top - foot - rise * 0.5, run)
local length = run / math.cos(pitch) + 0.6
local middle = V3(x, (foot + top - rise) / 2 - 0.1, edge + run / 2)
for _, s in { -1, 1 } do
	part(R, CF(middle + V3(s * W / 2, 0, 0)) * CFrame.Angles(pitch, 0, 0), V3(0.24, 0.95, length), M.Wood, C(78, 62, 46))
	-- поручень и стойки
	local side = V3(s * W / 2, 0, 0)
	part(R, CF(middle + side + V3(0, 3.1, 0)) * CFrame.Angles(pitch, 0, 0), V3(0.22, 0.22, length), M.Wood, C(88, 70, 52), false)
	for k = 0, 2 do
		local t = 0.06 + k * 0.44
		part(R, CF(x + s * W / 2, foot + (top - foot) * t + 1.6, edge + run * (1 - t)), V3(0.22, 3.1, 0.22), M.Wood, C(88, 70, 52), false)
	end
end
-- невидимый скат: по ступеням персонаж и NPC идут без рывков
local slope = part(R, CF(V3(x, (foot + top) / 2 - 0.14, edge + run / 2 + 0.3)) * CFrame.Angles(math.atan2(top - foot, run + 0.6), 0, 0), V3(W - 0.4, 0.2, math.sqrt((run + 0.6) ^ 2 + (top - foot) ^ 2)), M.Wood, WOOD)
slope.Transparency, slope.CastShadow, slope.Name = 1, false, "StairSlope"
-- столбы под настилом и перила по его краям
local west = loft.Position.X - loft.Size.X / 2
for _, q in { { west + 0.4, edge - 0.4 }, { x - W / 2 - 0.4, edge - 0.4 }, { west + 0.4, edge - 11 } } do
	part(R, CF(q[1], (foot + top) / 2 - 0.35, q[2]), V3(0.5, top - foot - 0.7, 0.5), M.Wood, C(78, 62, 46))
end
part(R, CF(loft.Position.X, top - 0.95, edge - 0.3), V3(loft.Size.X, 0.5, 0.35), M.Wood, C(78, 62, 46))
local open = x - W / 2
local function rail(a: Vector3, b: Vector3)
	for _, h in { 1.5, 3 } do
		part(R, CFrame.lookAt((a + b) / 2 + V3(0, h, 0), b + V3(0, h, 0)), V3(0.16, 0.3, (b - a).Magnitude), M.Wood, C(88, 70, 52))
	end
	local n = math.ceil((b - a).Magnitude / 4)
	for i = 0, n do part(R, CF(a:Lerp(b, i / n) + V3(0, 1.6, 0)), V3(0.24, 3.2, 0.24), M.Wood, C(88, 70, 52)) end
end
rail(V3(west + 0.15, top, edge - 0.15), V3(open, top, edge - 0.15))
rail(V3(west + 0.15, top, edge - 0.15), V3(west + 0.15, top, loft.Position.Z - loft.Size.Z / 2 + 0.2))
R.Parent = D
return ("автопарк: клеток земли %d, поднято %d, деревьев отодвинуто %d"):format((function() local n = 0 for _ in shift do n += 1 end return n end)(), moved, pushed)
