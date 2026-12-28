-- ART:under_works
-- Архив под заводом «Агропром»: тамбур, зал со стеллажами, комната учёта с делом группы Стрелка.
-- Оголовок стоит за конторой, дверь ждёт тока (Zone_Portal: RequiresObjective). Запуск: world_kit + lab_kit + этот скрипт.
local Y = -74.2
newRegion("WorksArchive", "works_archive", "Архив завода", 2, -616, -548, -466, -376, Y - 4, Y + 20)
local g = clean("WorksArchive")
local rng = Random.new(17)
local PAPER, STEEL = C(182, 172, 140), { Metal = C(104, 116, 108) }
local D = { door(-582, -404, "z", "steel"), door(-582, -416, "z", "frame"), door(-600, -448, "z", "steel", { flip = true }), door(-566, -448, "z", "frame") }
for _, d in D do doorway(g, d, Y) end
-- тамбур
local e = room(g, Y, D, -594, -404, -570, -382, 11, "concrete", { name = "Entry" })
furn(g, "Desk", CF(-574.6, Y, -392) * yaw(-90)); furn(g, "Papers", CF(-574.6, Y + 3, -391) * yaw(-70), { solid = false }); put(g, "Chair", CF(-577.4, Y, -392) * yaw(84)); furn(g, "Locker", CF(-592, Y, -386) * yaw(90)); furn(g, "Locker", CF(-592, Y, -388.8) * yaw(90)); put(g, "Fusebox", CF(-593.1, Y + 1.8, -398) * yaw(90))
plate(g, "АРХИВ", CF(-582, Y + 9.6, -403.1), 5, 1.1, C(64, 74, 62), C(220, 212, 180)); plate(g, "ОГОНЬ НЕ ЗАЖИГАТЬ", CF(-589, Y + 5.6, -403.1), 4.4, 0.8, C(150, 40, 32), C(226, 216, 190))
bulb(g, -582, Y + 11, -392, 2.4, WARM, 1.6, 26); litter(g, e, rng, { paper = 2, rubble = 1 })
local k = room(g, Y, D, -588, -416, -576, -404, 10, "concrete", { name = "Lock" })
cage(g, -587.1, Y + 7.2, -410, 90, RED, 1.2, 18); litter(g, k, rng, { puddle = 1, paper = 1 })
-- зал: стеллажи рядами, один ряд упал на соседний
local h = room(g, Y, D, -612, -448, -552, -416, 13, "lab", { name = "Stacks" })
for i = 0, 6 do
	local x = -606 + i * 8
	for j = 0, 2 do
		local z = -423 - j * 7.4
		if i == 3 or (i == 1 and j == 1) then continue end -- средний проход и дыра в ряду
		local lean = if i == 5 and j == 1 then CFrame.Angles(0, 0, 0.36) else CFrame.identity
		local cf = CF(x, Y, z) * yaw(90) * lean
		if (i + j) % 3 == 0 then put(g, "Bookcase", cf) else put(g, "Shelving", cf, { tint = STEEL }) end
	end
end
for _, q in { { -607.6, -446, 0 }, { -605.4, -446, 0 }, { -575, -446, 0 }, { -572.8, -446, 0 }, { -590, -446, 0 }, { -587.8, -446, 0 } } do put(g, "Files", CF(q[1], Y, q[2]) * yaw(q[3]), { tint = STEEL }) end
for _, q in { { -598, -430, 12 }, { -577.6, -444.4, -20 }, { -570, -421, 40 }, { -560, -443, 0 } } do -- коробки с делами
	local b = CF(q[1], Y, q[2]) * yaw(q[3])
	for n = 0, rng:NextInteger(1, 2) do part(g, b * CF(n * 0.15, 0.85 + n * 1.7, n * -0.1) * yaw(n * 9), V3(2.6, 1.7, 2), M.Cardboard, C(150, 118, 82), true) end
end
for i, x in { -602, -582, -562 } do tube(g, x, Y + 13, -432, COLD, if i == 3 then 0.6 else 1.5, 30, 0, i == 3) end
cage(g, -552.9, Y + 8, -432, -90, ORANGE, 1.1, 22)
plate(g, "1978 — 1986", CF(-611.1, Y + 8, -424) * yaw(90), 4, 0.9, PAPER, C(44, 42, 36)); plate(g, "ЛИЧНЫЕ ДЕЛА", CF(-600, Y + 10, -447.1), 5, 0.9, PAPER, C(44, 42, 36))
litter(g, h, rng, { paper = 9, puddle = 3, rubble = 3, shard = 12 })
-- комната учёта: стол под лампой, на нём дело
local o = room(g, Y, D, -612, -462, -584, -448, 10, "office", { name = "Records" })
put(g, "Office", CF(-598, Y, -457.6)); put(g, "Chair", CF(-598, Y, -460) * yaw(170)); den(g, "Lamp", CF(-600, Y + 3, -457.8) * yaw(30), { solid = false })
for i = 0, 1 do put(g, "Bookcase", CF(-609.6, Y, -453 - i * 5) * yaw(90)) end
put(g, "Safe", CF(-587, Y, -459.6) * yaw(-30), { scale = 0.9 }); put(g, "Files", CF(-586, Y, -453) * yaw(-90), { tint = STEEL }); put(g, "Files", CF(-586, Y, -451) * yaw(-90), { tint = STEEL })
bulb(g, -598, Y + 10, -455, 2.6, WARM, 1.5, 22); litter(g, o, rng, { paper = 4 })
-- кладовая с ящиком
local s = room(g, Y, D, -580, -462, -552, -448, 10, "dark", { name = "Store" })
put(g, "Shelving", CF(-572, Y, -460)); put(g, "Shelving", CF(-564, Y, -460)); prop(g, "WoodCrate", CF(-576, Y, -452) * yaw(12)); prop(g, "Barrel", CF(-555, Y, -459), C(96, 74, 58)); bulb(g, -566, Y + 10, -455, 2.6, ORANGE, 1, 18); litter(g, s, rng, { rubble = 2, paper = 2 })

local G = hooks("WorksArchive")
hatch(G, "Portal_ArchiveToWorks", CF(-582, Y + 0.9, -388), { PortalId = "portal_archive_works_exit", TargetPortalId = "portal_works_archive_entry", RegionId = "works_archive", InteractionText = "Подняться во двор завода", DisplayName = "Выход к заводу", RequiresKeyId = "" })
mutant("WorksArchive", "archive_crawlers_01", "MutantSpawn_ArchiveNear", -566, Y, -436, "Crawler", 1, 12, 2, 900)
mutant("WorksArchive", "archive_crawlers_02", "MutantSpawn_ArchiveFar", -600, Y, -438, "Crawler", 2, 12, 2, 900)
local dossier = copy(G, "Quest_depot_logbook", "Quest_strelok_file", CF(-597, Y + 3.1, -457.4) * yaw(164), { ObjectiveId = "take_strelok_file", RegionId = "works_archive", QuestId = "main_struck", DisplayName = "Дело № 17", InteractionText = "Прочесть и забрать" })
for _, d in dossier:GetDescendants() do
	if d.Name == "BeaconLED" then d.Transparency = 1 end
end
copy(G, "Loot_swamp_hut_01", "Loot_archive_store", CF(-557, Y, -451) * yaw(-90), { ContainerId = "works_archive_01", RegionId = "works_archive", Tier = 3, LootTable = "factory_industrial", DisplayName = "Шкаф архивариуса" })

-- вход во дворе и щит у трансформатора
local yard = WORLD.Regions.AgropromWorks
local cx, cz = -582, -400
for _, m in workspace:GetPartBoundsInBox(CF(cx, 25, cz), V3(20, 16, 22)) do
	local v = m:FindFirstAncestorOfClass("Model")
	if v and ASSETS.Vegetation:FindFirstChild(v.Name) then v:Destroy() end
end
local green = yard.Architecture:FindFirstChild("Greenery")
for _, v in if green then green:GetChildren() else {} do -- трава без столкновений в коробку не попадает
	local p = v:GetPivot().Position
	if (math.abs(p.X - cx) < 10 and math.abs(p.Z - cz) < 11) or (math.abs(p.X + 555) < 6 and math.abs(p.Z + 389) < 5) then v:Destroy() end
end
local gy = ground(cx, cz)
local base = CF(cx, gy + 0.5, cz) -- дверь к конторе
headhouse(yard.Architecture, "ArchiveHead", base, "АРХИВ")
hatch(yard.GameplayHooks, "Portal_WorksToArchive", base * CF(0, 0.6, -1), { PortalId = "portal_works_archive_entry", TargetPortalId = "portal_archive_works_exit", RegionId = "agroprom_works", InteractionText = "Спуститься в архив", DisplayName = "Архив завода", RequiresKeyId = "", RequiresObjective = "start_archive_power", LockedText = "Замок без тока. Щит стоит у трансформатора, в углу двора" })
local F = fresh(yard.Architecture, "ArchivePower")
local t = CF(-552.6, ground(-552.6, -389), -389) * yaw(-90) -- лицом к конторе
part(F, t * CF(0, 1.4, -0.5), V3(0.4, 6.6, 0.4), M.CorrodedMetal, C(104, 80, 64), true)
put(F, "Fusebox", t * CF(0, 1.4, -0.3))
rod(F, (t * CF(0.8, 4, -0.5)).Position, V3(-548.6, ground(-548.6, -390) + 3, -390), 0.24, M.Rubber, C(34, 34, 32))
local prev = (t * CF(-0.8, 1.6, -0.5)).Position
for _, q in { V3(-558, 0, -396), V3(-566, 0, -399), V3(-574, 0, -400) } do -- кабель по земле к оголовку
	local p = V3(q.X, ground(q.X, q.Z) + 0.12, q.Z)
	rod(F, prev, p, 0.24, M.Rubber, C(34, 34, 32))
	prev = p
end
local q = copy(yard.GameplayHooks, "Quest_swamp_eco_beacon", "Quest_archive_power", t * CF(0, 3.6, 0.4), { ObjectiveId = "start_archive_power", RegionId = "agroprom_works", QuestId = "main_struck", DisplayName = "Щит архива", InteractionText = "Дать ток" })
for _, d in q:GetDescendants() do
	if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
end
return ("Архив: деталей %d, вход на высоте %.1f"):format(#g:GetDescendants(), gy)
