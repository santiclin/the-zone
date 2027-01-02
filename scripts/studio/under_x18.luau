-- ART:under_x18
-- Лаборатория Х-18 под Тёмной долиной: клетки, большой зал с колбами, прозекторская, лаборатория артефактов, кабинет
-- заведующего с журналом опытов. Оголовок с люком стоит за коровником. Запуск: world_kit + lab_kit + этот скрипт.
-- После него снова: hatches.luau (лестница в прихожей) и under_x18_deep.luau (этажи Б и В, дверь на складе, место журнала).
local Y = -74.2
newRegion("LabX18", "lab_x18", "Лаборатория Х-18", 4, 566, 712, -758, -574, Y - 4, Y + 26)
local g = clean("LabX18")
local rng = Random.new(18)
local D = {
	door(640, -608, "z", "gate"), door(634, -622, "x", "steel", { flip = true }), door(646, -624, "x", "steel"), door(640, -648, "z", "frame", { w = 8 }),
	door(604, -677, "x", "steel", { flip = true }), door(676, -677, "x", "steel"), door(640, -708, "z", "gate", { flip = true }), door(640, -724, "z", "steel", { flip = true }), door(620, -738, "x", "steel", { flip = true }), door(660, -738, "x", "steel"),
}
for _, d in D do doorway(g, d, Y) end
local e = room(g, Y, D, 626, -608, 654, -580, 12, "concrete", { name = "Entry" })
furn(g, "Sandbags", CF(632, Y, -602)); prop(g, "WoodCrate", CF(650, Y, -584) * yaw(8)); prop(g, "Barrel", CF(629, Y, -584)); prop(g, "Barrel", CF(631.4, Y, -583)); put(g, "Fusebox", CF(653.1, Y + 1.8, -596) * yaw(-90)); body(g, "NPCModels", "Bandit_Scout", CF(646, Y + 0.9, -603) * CFrame.Angles(-math.pi / 2, 0, 1.4))
plate(g, "ЛАБОРАТОРИЯ Х-18", CF(640, Y + 11, -607.1), 11, 1.4, C(150, 132, 74), C(28, 26, 22)); bulb(g, 640, Y + 12, -594, 3, WARM, 1.7, 28); litter(g, e, rng, { rubble = 3, puddle = 1, paper = 1 })
local c = room(g, Y, D, 634, -648, 646, -608, 11, "tile", { name = "Corridor" })
for i, z in { -615, -628, -641 } do tube(g, 640, Y + 11, z, if i == 2 then RED else COLD, 1.5, 24, 90, i == 3) end; put(g, "Gurney", CF(643.4, Y, -636) * yaw(-4)); put(g, "PipeRun", CF(634.9, Y + 7.4, -638) * yaw(90)); litter(g, c, rng, { shard = 18, puddle = 2, paper = 2, rubble = 1 })
plate(g, "ДЕЖУРНАЯ", CF(634.95, Y + 9, -622) * yaw(90), 3.6, 0.8); plate(g, "ВИВАРИЙ", CF(645.05, Y + 9, -624) * yaw(-90), 3.6, 0.8)
local d = room(g, Y, D, 606, -642, 634, -610, 10, "office", { name = "Duty" })
put(g, "Office", CF(622, Y, -613) * yaw(180)); put(g, "Chair", CF(622, Y, -616.4) * yaw(10)); furn(g, "Bed", CF(610, Y, -617)); for i = 0, 3 do furn(g, "Locker", CF(611 + i * 2.35, Y, -640)) end; put(g, "Files", CF(630, Y, -611.9) * yaw(180)); put(g, "Bookcase", CF(626, Y, -640.4)); furn(g, "Rack", CF(608, Y, -630) * yaw(90), { scale = 0.8 }); den(g, "Bench", CF(620, Y, -628)); bulb(g, 620, Y + 10, -625, 2.6, WARM, 1.5, 26); litter(g, d, rng, { paper = 4 })
local v = room(g, Y, D, 646, -642, 680, -608, 10, "tile", { name = "Vivarium" })
for i = 0, 3 do local x = 653.5 + i * 7.6; put(g, "Bars", CF(x, Y, -633), { scale = 0.92 }); part(g, CF(x + 3.7, Y + 4.4, -637.3), V3(0.4, 8.8, 8), M.CorrodedMetal, C(96, 78, 66), true); if i == 1 or i == 2 then body(g, "MutantModels", if i == 1 then "Gnawer" else "Howler", CF(x, Y + 1.2, -637.4) * CFrame.Angles(0, i, 0) * CFrame.Angles(0, 0, math.pi / 2), 0.9) else furn(g, "Can", CF(x, Y, -636), { solid = false }) end end
put(g, "LabBench", CF(660, Y, -610.6) * yaw(180)); put(g, "Glassware", CF(661, Y + 3.1, -611) * yaw(180)); put(g, "MedCabinet", CF(668, Y, -610.2) * yaw(180)); put(g, "Shelving", CF(674.6, Y, -610.4) * yaw(180), { scale = 0.9 }); tube(g, 658, Y + 10, -620, TEAL, 1.4, 24); tube(g, 672, Y + 10, -622, RED, 0.9, 20); litter(g, v, rng, { shard = 14, puddle = 3, liquid = C(66, 28, 22) })
-- зал с колбами
local h = room(g, Y, D, 604, -708, 676, -648, 22, "tile", { name = "VatHall" })
local who = { "Crawler", false, "Shade", "Bloater", "Puppeteer", "Crawler", false, "Gnawer" }
for i = 0, 7 do
	local side, row = if i < 4 then -1 else 1, i % 4
	local x, z = 640 + side * 13 + side * (if row % 2 == 0 then 0 else 11), -656 - row * 14.4
	vat(g, CF(x, Y, z) * yaw(-side * 90), who[i + 1] or nil, C(150, 170, 130), 1.12)
	rod(g, V3(x, Y + 15.4, z), V3(x, Y + 22, z), 1.4, M.CorrodedMetal, C(112, 88, 70)); rod(g, V3(x, Y + 0.3, z), V3(640 + side * 4, Y + 0.3, -678), 0.5, M.Rubber, C(34, 34, 32))
end
for _, s in { -1, 1 } do for i = 0, 5 do put(g, "Grating", CF(640 + s * 33, Y + 12, -652.5 - i * 9.4) * yaw(90), { scale = 1.17 }); put(g, "Rail", CF(640 + s * 30.6, Y + 12, -652.5 - i * 9.4) * yaw(90), { scale = 1.17 }) end; for _, z in { -656, -678, -700 } do rod(g, V3(640 + s * 31, Y, z), V3(640 + s * 31, Y + 12, z), 0.6, M.CorrodedMetal, C(84, 66, 54), true) end; cage(g, 640 + s * 35.1, Y + 16, -678, -s * 90, ORANGE, 1.2, 28) end
put(g, "Console", CF(640, Y, -697) * yaw(180)); put(g, "Mainframe", CF(608, Y, -704) * yaw(90)); put(g, "Mainframe", CF(608, Y, -699.6) * yaw(90)); put(g, "Mainframe", CF(672, Y, -704) * yaw(-90))
bulb(g, 640, Y + 22, -662, 5, TEAL, 1.6, 36); bulb(g, 640, Y + 22, -680, 5, ACID, 1.3, 34); bulb(g, 640, Y + 22, -700, 5, TEAL, 1.6, 36); litter(g, h, rng, { shard = 44, puddle = 6, liquid = C(66, 88, 44), rubble = 3, paper = 2 })
-- прозекторская
local p = room(g, Y, D, 570, -694, 604, -660, 11, "lab", { name = "Autopsy" })
put(g, "OpTable", CF(588, Y, -670) * yaw(90)); body(g, "MutantModels", "Crawler", CF(588, Y + 3.7, -670) * yaw(90) * CFrame.Angles(-math.pi / 2, 0, 0), 0.9); put(g, "OpLamp", CF(588, Y + 8.6, -670)); put(g, "OpTable", CF(588, Y, -683) * yaw(90)); body(g, "NPCModels", "Researcher_Scientist", CF(588, Y + 3.7, -683) * yaw(90) * CFrame.Angles(-math.pi / 2, 0, 0), 0.9); put(g, "OpLamp", CF(588, Y + 8.6, -683))
for _, z in { -670, -683 } do local q = part(g, CF(588, Y + 8.4, z), V3(0.4, 0.1, 0.4), M.Neon, COLD, false); q.Transparency = 1; light(q, COLD, 1.5, 18) end
put(g, "LabBench", CF(580, Y, -662.6) * yaw(180)); put(g, "Microscope", CF(578, Y + 3.1, -663) * yaw(180)); put(g, "Glassware", CF(581, Y + 3.1, -663) * yaw(180)); put(g, "MedCabinet", CF(572, Y, -672) * yaw(90)); put(g, "MedCabinet", CF(572, Y, -676.4) * yaw(90)); put(g, "Gurney", CF(598, Y, -689) * yaw(80)); put(g, "Shelving", CF(582, Y, -691.8)); put(g, "Blackboard", CF(570.9, Y + 4, -685) * yaw(90)); tube(g, 594, Y + 11, -666, COLD, 0.9, 22); litter(g, p, rng, { shard = 10, puddle = 3, paper = 2, liquid = C(66, 28, 22) })
-- лаборатория артефактов
local a = room(g, Y, D, 676, -694, 710, -660, 11, "lab", { name = "Artifacts" })
exhibit(g, CF(686, Y, -664.6) * yaw(180), "art_stormheart"); exhibit(g, CF(697, Y, -664.6) * yaw(180), "art_droplet"); exhibit(g, CF(706, Y, -672) * yaw(-90), "art_nightstar"); exhibit(g, CF(706, Y, -683) * yaw(-90), "art_goldfish")
put(g, "LabBench", CF(692, Y, -678)); put(g, "Scope", CF(690, Y + 3.1, -677.6)); put(g, "Glassware", CF(693.4, Y + 3.1, -677.6)); prop(g, "Detector", CF(695.4, Y + 3.1, -677.4)); put(g, "Chair", CF(692, Y, -674.6) * yaw(180)); put(g, "Mainframe", CF(686, Y, -691.8)); put(g, "Mainframe", CF(690.4, Y, -691.8)); put(g, "FumeHood", CF(698, Y, -691.4)); put(g, "Safe", CF(705, Y, -691.4)); tube(g, 692, Y + 11, -670, COLD, 1, 24); tube(g, 692, Y + 11, -686, TEAL, 1, 24); litter(g, a, rng, { paper = 3, shard = 6 })
-- задний коридор, кабинет, дизель, склад
local k = room(g, Y, D, 634, -724, 646, -708, 11, "concrete", { name = "Lock" }); cage(g, 645.1, Y + 7.6, -716, -90, RED, 1.4, 20); litter(g, k, rng, { puddle = 1, rubble = 1 })
local o = room(g, Y, D, 620, -754, 660, -724, 11, "office", { name = "Chief" })
put(g, "Office", CF(640, Y, -744) * yaw(180)); put(g, "Chair", CF(640, Y, -747.4) * yaw(10)); put(g, "Terminal", CF(638, Y + 3, -744) * yaw(180), { scale = 0.85 }); for i = 0, 4 do put(g, "Bookcase", CF(630 + i * 5.2, Y, -752.4)) end; put(g, "Safe", CF(657.4, Y, -750) * yaw(-90)); put(g, "Files", CF(622.2, Y, -746) * yaw(90)); put(g, "Files", CF(622.2, Y, -748) * yaw(90)); put(g, "Blackboard", CF(630, Y + 3.8, -724.9) * yaw(180)); prop(g, "Armchair", CF(652, Y, -729) * yaw(200)); bulb(g, 640, Y + 11, -740, 2.8, WARM, 1.7, 30); litter(g, o, rng, { paper = 6 })
local s = room(g, Y, D, 660, -752, 692, -724, 12, "steel", { name = "Diesel" })
put(g, "Generator", CF(677, Y, -731)); put(g, "Generator", CF(677, Y, -745)); put(g, "Fusebox", CF(691.1, Y + 1.8, -738) * yaw(-90)); prop(g, "Barrel", CF(663, Y, -749)); prop(g, "Barrel", CF(665.4, Y, -749.6)); put(g, "PipeRun", CF(676, Y + 7, -751.1)); bulb(g, 676, Y + 12, -738, 3, ORANGE, 1.7, 30); litter(g, s, rng, { puddle = 2, liquid = C(24, 20, 16) })
local w = room(g, Y, D, 588, -752, 620, -724, 11, "dark", { name = "Store" })
for i = 0, 3 do put(g, "Shelving", CF(593 + i * 7, Y, -749.8)); if i < 3 then put(g, "Shelving", CF(593 + i * 7, Y, -726.2) * yaw(180)) end end; prop(g, "WoodCrateIron", CF(602, Y, -738) * yaw(12)); prop(g, "ArmyCrate", CF(606, Y, -737)); prop(g, "WoodCrate", CF(603, Y + 2.4, -738) * yaw(-14)); bulb(g, 604, Y + 11, -738, 2.8, ORANGE, 1.3, 26); litter(g, w, rng, { rubble = 3, paper = 3 })

local G = hooks("LabX18")
hatch(G, "Portal_X18ToValley", CF(640, Y + 0.9, -594), { PortalId = "portal_x18_valley_exit", TargetPortalId = "portal_valley_x18_entry", RegionId = "lab_x18", InteractionText = "Подняться в Тёмную долину", DisplayName = "Выход в Тёмную долину", RequiresKeyId = "" })
mutant("LabX18", "x18_crawlers_01", "MutantSpawn_X18Crawlers", 640, Y, -684, "Crawler", 2, 30, 4, 420)
mutant("LabX18", "x18_shade_01", "MutantSpawn_X18Shade", 604, Y, -736, "Shade", 1, 24, 4, 420)
copy(G, "Quest_lab_depth_docs", "Quest_x18_journal", CF(641.4, Y + 3.2, -743.6), { ObjectiveId = "recover_x18_journal", RegionId = "lab_x18", QuestId = "side_x18_journal", DisplayName = "Журнал опытов Х-18", InteractionText = "Забрать" })
copy(G, "Loot_valley_office_01", "Loot_x18_store", CF(592, Y, -738) * yaw(90), { ContainerId = "x18_store_01", RegionId = "lab_x18", DisplayName = "Шкаф на складе Х-18", Tier = 4, LootTable = "military_armory" })
copy(G, "Anomaly_lab_electro_01", "Anomaly_x18_electro_01", CF(690, Y + 2.2, -684), { AnomalyId = "x18_electro_01", RegionId = "lab_x18", Radius = 4, Damage = 30 })
mark(G, "Zone_ArtifactSpawn", "ArtifactSpawn_x18_01", CF(694, Y + 2.2, -686), V3(2, 2, 2), { SpawnId = "art_x18_01", AnomalyType = "Arc", RegionId = "lab_x18", Tier = 4, RespawnSeconds = 900 })
-- вход в долине
local dv = WORLD.Regions.DarkValley
local gy = ground(648, -716)
for _, p in workspace:GetPartBoundsInBox(CF(648, gy + 6, -716), V3(20, 14, 20)) do local m = p:FindFirstAncestorOfClass("Model"); if m and ASSETS.Vegetation:FindFirstChild(m.Name) then m:Destroy() end end
headhouse(dv.Architecture, "X18Head", CF(648, gy + 0.5, -716) * yaw(90), "Х-18")
hatch(dv.GameplayHooks, "Portal_ValleyToX18", CF(648, gy + 1.1, -717), { PortalId = "portal_valley_x18_entry", TargetPortalId = "portal_x18_valley_exit", RegionId = "dark_valley", InteractionText = "Спуститься в лабораторию Х-18", DisplayName = "Люк в лабораторию Х-18", RequiresKeyId = "" })
return #g:GetDescendants() .. " y " .. gy
