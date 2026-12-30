-- ART:scrap_hills
-- «Свалка»: холмы радиоактивного мусора восточнее колонны техники, копатели, бульдозер, тайники на вершинах.
-- Модели: scripts/blender/town.py -- scrap. Запуск: Edit, world_kit.luau впереди. Можно повторять.
library(90869385878785)
library(99370587092543, { "DigShack" })
local ID = "vehicle_graveyard"
local R = WORLD.Regions.VehicleGraveyard
local A, H = fresh(R, "ScrapHills"), fresh(R, "ScrapHooks")
local rng = Random.new(1987)
-- холм: x, z, радиус, высота, радиация в секунду
local HILLS = { { 502, -304, 44, 21, 9 }, { 566, -236, 50, 28, 14 }, { 484, -184, 38, 16, 7 }, { 598, -326, 38, 18, 9 }, { 556, -140, 40, 20, 10 } }
local BASE = 19

-- ровные площадки: стоянка копателей, грузовик, бульдозер. x, z, радиус, переход к склону
local PADS = { { 466, -219, 17, 12 }, { 503, -226, 9, 8 }, { 516, -262, 8, 7 } }
local function level(x: number, z: number): number -- 0 на площадке, 1 за ней
	local k = 1
	for _, q in PADS do
		local t = math.clamp((math.sqrt((x - q[1]) ^ 2 + (z - q[2]) ^ 2) - q[3]) / q[4], 0, 1)
		k = math.min(k, t * t * (3 - 2 * t))
	end
	return k
end
local FLOOR = 18
local function lift(x: number, z: number): number
	local top = 0
	for _, q in HILLS do
		local d = math.sqrt((x - q[1]) ^ 2 + (z - q[2]) ^ 2) / q[3] + math.noise(x / 17, z / 17, q[1]) * 0.12
		local t = math.clamp((1 - d) / 0.78, 0, 1) -- вершина плоская: там стоит куча
		top = math.max(top, q[4] * t * t * (3 - 2 * t))
	end
	return top * level(x, z)
end
-- под будкой, машинами и кучами деревьев быть не должно: x, z, радиус
local CLEAR = { { 462, -226, 15 }, { 466, -212, 9 }, { 446, -286, 8 }, { 452, -274, 9 }, { 538, -186, 9 }, { 560, -290, 9 }, { 516, -262, 11 }, { 503, -226, 10 }, { 530, -272, 13 }, { 524, -210, 13 }, { 444, -234, 7 }, { 440, -212, 9 }, { 546, -330, 7 }, { 468, -212, 14 }, { 552, -308, 9 }, { 513, -129, 9 } }
local function clear(x: number, z: number): boolean
	for _, q in CLEAR do
		if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < q[3] ^ 2 then return true end
	end
	return false
end
sculpt(424, 648, -380, -88, function(x, z, was)
	local h, k = lift(x, z), level(x, z)
	local n = math.noise(x / 11, z / 11, 7)
	if k < 1 then return FLOOR + (BASE + h + n * 0.9 - FLOOR) * k, if k < 0.3 then M.Ground else nil end
	if h < 0.4 then return was, nil end
	return math.max(was, BASE + h + n * 0.9), if n > 0.22 then M.Slate elseif n < -0.24 then M.Mud else M.Ground
end, function(x, z) return lift(x, z) < 1.2 and not clear(x, z) end)
paint({ V3(424, 0, -262), V3(456, 0, -250), V3(520, 0, -242) }, 11, M.Ground)
paint({ V3(456, 0, -250), V3(520, 0, -190), V3(520, 0, -150) }, 8, M.Mud)
paint({ V3(520, 0, -244), V3(552, 0, -288), V3(556, 0, -340) }, 8, M.Mud)
task.wait()

-- 1. Лом. На склонах вещи лежат по наклону, большие кучи стоят на вершинах и у подножий.
local RUST = { C(122, 78, 56), C(108, 72, 54), C(132, 92, 66) }
local function flat(x: number, z: number, deg: number): CFrame return CF(x, ground(x, z), z) * yaw(deg) end
local function lean(x: number, z: number, deg: number): CFrame
	local y, _, up = ground(x, z)
	local side = up:Cross(Vector3.zAxis).Unit
	return CFrame.fromMatrix(V3(x, y, z), side, up) * yaw(deg)
end
-- Вещь ложится по склону: плоскость по замерам земли вокруг, низ опущен до самой низкой точки, поэтому края не висят.
local function lie(x: number, z: number, r: number, deg: number): CFrame
	local px, mx, pz, mz = ground(x + r, z), ground(x - r, z), ground(x, z + r), ground(x, z - r)
	local up = V3((mx - px) / (2 * r), 1, (mz - pz) / (2 * r)).Unit
	local y = ground(x, z)
	for a = 0, 7 do
		local dx, dz = math.cos(a * math.pi / 4) * r, math.sin(a * math.pi / 4) * r
		y = math.min(y, ground(x + dx, z + dz) + (up.X * dx + up.Z * dz) / up.Y)
	end
	local side = up:Cross(Vector3.zAxis).Unit
	return CFrame.fromMatrix(V3(x, y, z), side, up) * yaw(deg)
end
-- Занятые круги: кучи не лезут друг на друга, на технику, тайники и столбы.
local busy: { { number } } = {
	{ 466, -219, 19 }, { 503, -226, 12 }, { 516, -262, 9 }, { 446, -286, 7 }, { 452, -274, 7 }, { 538, -186, 7 }, { 560, -290, 7 }, { 444, -234, 7 }, { 440, -212, 7 }, { 546, -330, 7 },
	{ 549, -233, 3 }, { 570, -144, 3 }, { 581, -245, 3 }, { 552, -308, 8 }, { 513, -129, 8 },
	{ 474, -262, 4 }, { 490, -238, 3 }, { 512, -176, 4 }, { 566, -310, 3 }, { 530, -346, 4 }, { 470, -282, 3 }, { 512, -240, 3 }, { 447, -204, 3 }, { 562, -282, 3 }, { 528, -160, 3 },
}
local function take(x: number, z: number, r: number): boolean
	for _, q in busy do
		if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < (r + q[3]) ^ 2 then return false end
	end
	table.insert(busy, { x, z, r })
	return true
end
local function tints(): { [string]: Color3 }
	return { CorrodedMetal = RUST[rng:NextInteger(1, 3)], Metal = C(118, 122, 116), Plaster = C(168, 160, 138), Ground = C(126, 96, 70), Rubber = C(44, 43, 42), Slate = C(30, 29, 28), Concrete = C(128, 124, 114), WoodPlanks = C(96, 82, 64) }
end
for i, q in HILLS do
	local big = q[3] > 41
	take(q[1], q[2], if big then 13 else 10)
	place(A, if big then "ScrapHeapA" else "ScrapHeapB", flat(q[1], q[2], i * 71) - V3(0, 1.6, 0), { far = true, tint = tints() })
end
for _, q in { { 530, -276, 20 }, { 528, -208, 140 } } do
	if take(q[1], q[2], 9.5) then place(A, "ScrapHeapB", lie(q[1], q[2], 7, q[3]) * CF(0, -1.3, 0), { far = true, tint = tints() }) end
end
for i, q in HILLS do
	for j = 0, 59 do
		local a, d = j * 2.4 + rng:NextNumber(-0.25, 0.25), q[3] * (0.4 + 0.6 * j / 59)
		local x, z = q[1] + math.cos(a) * d, q[2] + math.sin(a) * d
		local k = rng:NextNumber(0.55, 1)
		local wide = j % 5 == 1
		if take(x, z, (if wide then 9 else 7) * k) then
			place(A, if wide then "ScrapHeapB" else "ScrapHeapC", lie(x, z, (if wide then 7 else 5) * k, rng:NextInteger(0, 359)) * CF(0, -0.9 * k, 0), { scale = k, tint = tints() })
		end
	end
	task.wait()
end
place(A, "CarStack", lie(446, -286, 3.4, 12), { tint = tints() })
place(A, "CarStack", lie(452, -274, 3.4, 100), { tint = tints() })
place(A, "CarStack", lie(538, -186, 3.4, 60), { tint = tints() })
place(A, "CarStack", lie(560, -290, 3.4, 24), { tint = tints() })
place(A, "TyrePile", lie(444, -234, 4.5, 30), { tint = { Rubber = C(44, 43, 42) } })
place(A, "TyrePile", lie(546, -330, 4.5, 200), { tint = { Rubber = C(44, 43, 42) } })
place(A, "ConcreteRings", lie(440, -212, 6, 64))
place(A, "Dozer", flat(516, -262, -70), { far = true, tint = { Metal = C(158, 122, 54), CorrodedMetal = C(104, 78, 62), Slate = C(36, 34, 33) } })
prop(A, "Truck", flat(503, -226, 128), C(92, 98, 80))
for i, q in { { 474, -262 }, { 490, -238 }, { 512, -176 }, { 566, -310 }, { 530, -346 } } do
	if i % 2 == 0 then prop(A, "Barrel", lie(q[1], q[2], 0.9, i * 40), RUST[1]) else furn(A, "Rubble", lie(q[1], q[2], 2.2, i * 63)) end
end

-- 2. Стоянка копателей у дороги
local camp = flat(462, -226, 24)
place(A, "DigShack", camp, { tint = { Metal = C(118, 122, 116), CorrodedMetal = C(120, 80, 58), Wood = C(88, 74, 58), WoodPlanks = C(104, 88, 68), Rubber = C(44, 43, 42) } })
furn(A, "Mattress", camp * CF(-4.6, 0.3, -2) * yaw(90), { solid = false })
furn(A, "Mattress", camp * CF(4.8, 0.3, -2.4) * yaw(82), { solid = false })
furn(A, "Lantern", camp * CF(-1, 0.3, -4.6), { solid = false })
prop(A, "Backpack", camp * CF(1.4, 0.3, -4.4) * yaw(200), nil, false)
prop(A, "Detector", camp * CF(-2.6, 0.3, -4.6) * yaw(40), nil, false)
local function outside(dx: number, dz: number, deg: number): CFrame
	local p = (camp * CF(dx, 0, dz)).Position
	return CF(p.X, ground(p.X, p.Z), p.Z) * yaw(24 + deg)
end
copy(H, "Campfire_CrossroadsHub", "Campfire_ScrapDiggers", outside(1, 14, 0), { CampfireId = "cf_scrap_diggers", RegionId = ID, WarmthRadius = 14 })
furn(A, "Log", outside(1, 19.6, 4), { scale = 1 })
furn(A, "Log", outside(-4.8, 14, 88), { scale = 1 })
furn(A, "Spool", outside(8, 12, 0))
-- столбы со знаками радиации на подходах
for _, q in { { 470, -282, 60 }, { 512, -240, 90 }, { 447, -204, 120 }, { 562, -282, 40 }, { 528, -160, 100 } } do
	local g = flat(q[1], q[2], q[3])
	part(A, g * CF(0, 2.6, 0), V3(0.3, 6, 0.3), M.CorrodedMetal, C(110, 84, 66))
	local s = part(A, g * CF(0, 5.2, 0.2) * CFrame.Angles(0, 0, math.pi / 4), V3(1.9, 1.9, 0.12), M.Metal, C(176, 148, 52), false)
	s.Name = "RadPlate"
	part(A, g * CF(0, 5.2, 0.28), V3(0.5, 0.5, 0.1), M.Metal, C(30, 28, 26), false).Shape = Enum.PartType.Block
end
task.wait()

-- 3. Метки
for i, q in HILLS do
	local y = ground(q[1], q[2])
	mark(H, "Zone_RadiationZone", "RadZone_ScrapHill_" .. i, CF(q[1], y - 2, q[2]), V3(q[3], 20, q[3]), { ZoneId = "rad_scrap_hill_" .. i, RegionId = ID, RadPerSec = q[5], FalloffRadius = q[3] * 0.4, DangerTier = 2, GeigerClickIntensity = 0.7 })
end
local function top(i: number, dx: number, dz: number): CFrame
	local x, z = HILLS[i][1] + dx, HILLS[i][2] + dz
	return CF(x, ground(x, z), z)
end
copy(H, "Loot_prip_stash_ferris", "Loot_scrap_stash_hill_big", top(2, -17, 3), { ContainerId = "scrap_stash_hill_big", RegionId = ID, Tier = 3, LootTable = "scrap_hill", DisplayName = "Рюкзак на вершине" })
copy(H, "Loot_prip_stash_ferris", "Loot_scrap_stash_hill_far", top(5, 14, -4), { ContainerId = "scrap_stash_hill_far", RegionId = ID, Tier = 3, LootTable = "scrap_hill", DisplayName = "Свёрток под листом" })
copy(H, "Loot_scrap_hangar_crate", "Loot_scrap_diggers_crate", camp * CF(-5.6, 0.3, 3.4) * yaw(90), { ContainerId = "scrap_diggers_crate", RegionId = ID, DisplayName = "Ящик копателей" })
copy(H, "Quest_mil_flight_recorder", "Quest_hot_container", top(2, 15, -9) * CF(0, 0.5, 0), { ObjectiveId = "find_hot_container", RegionId = ID, DisplayName = "Свинцовый контейнер", InteractionText = "Забрать контейнер", QuestId = "side_scrap_hot" })
-- аномалии только на ровном: на склоне кольцо обломков висело одним краем
local function anomaly(from: string, id: string, x: number, z: number, attrs: { [string]: any })
	local y = ground(x, z)
	attrs.AnomalyId, attrs.RegionId = id, ID
	copy(H, "Anomaly_" .. from, "Anomaly_" .. id, CF(x, y + 2.2, z), attrs)
	copy(H, "ArtifactSpawn_" .. from, "ArtifactSpawn_" .. id, CF(x + 4, y + 2.2, z + 3), { SpawnId = "art_" .. id, RegionId = ID, Tier = attrs.ArtifactTier })
end
anomaly("scrap_burner_01", "scrap_hill_burner", 552, -308, { ArtifactTier = 2 })
anomaly("scrap_electro_01", "scrap_hill_electro", 513, -129, { ArtifactTier = 2 })
local function spawnAt(tag: string, name: string, x: number, z: number, attrs: { [string]: any })
	attrs.RegionId = ID
	mark(H, tag, name, CF(x, ground(x, z) + 2, z), V3(2, 1, 2), attrs)
end
local fire = outside(6, 18, 0).Position
spawnAt("Zone_NpcSpawn", "NpcSpawn_ScrapDiggers", fire.X, fire.Z, { SpawnId = "scrap_diggers_01", Faction = "Scavengers", NpcArchetype = "bandit_scout", Count = 2, RespawnSeconds = 600, PatrolRadius = 16, PatrolRouteId = "", DangerTier = 2 }) -- третий здесь главарь: ringleaders.luau
do -- секачи жили у самой стоянки и выгрызали копателей: теперь держатся за дальним холмом, вне слуха от тайников
	local boars = R.GameplayHooks.MutantSpawn_ScrapDogs
	boars.CFrame = CF(645, ground(645, -195) + 2, -195)
	boars:SetAttribute("TerritoryRadius", 14)
	boars:SetAttribute("Count", 2) -- трое убивали игрока с обрезом раньше, чем он успевал перезарядиться
end
spawnAt("Zone_MutantSpawn", "MutantSpawn_ScrapHillRats", 552, -352, { SpawnId = "scrap_hill_rats", MutantType = "Gnawer", Count = 4, RespawnSeconds = 300, TerritoryRadius = 35, DangerTier = 1 })
mark(WORLD.WorldMarkers, "Zone_RegionVolume", "Region_VehicleGraveyard", CF(440, 55, -246), V3(410, 140, 306), { RegionId = ID, DisplayName = "Свалка" })

do -- костёр у ангара врезался в бетонную плиту
	local fire_ = R.GameplayHooks.Campfire_ScrapBandits
	fire_:PivotTo(CF(330, ground(330, -302), -302))
end
task.wait()

-- 4. Чахлые кусты и бурьян у подножий
local count = 0
do
	local G = fresh(A, "Greenery")
	for i = 1, 420 do
		local x, z = rng:NextNumber(446, 646), rng:NextNumber(-376, -92)
		local h, y = lift(x, z), ground(x, z)
		if h > 0.2 and h < 15 and level(x, z) > 0.5 and free(x, y + 0.6, z, 1.6) then
			local r = rng:NextNumber()
			if r < 0.05 then plant(G, "Dead" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.4, 0.7), rng)
			elseif r < 0.2 then plant(G, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.5, 0.9), rng, C(120, 92, 50))
			elseif r < 0.6 then plant(G, "Weed" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1), rng)
			else plant(G, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.6, 1.1), rng, C(118, 98, 58)) end
			count += 1
		end
		if i % 60 == 0 then task.wait() end
	end
end
return "Свалка: растений " .. count .. ", деталей " .. #A:GetDescendants()
