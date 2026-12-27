-- ART:under_sarcophagus
-- Внутри Саркофага: зал четвёртого блока с Монолитом под проваленной кровлей, крышка реактора, топливо, плиточные
-- коридоры с проломами, двухэтажный склад «Монолита», щитовая с тайной дверью к Управлению Монолитом.
local Y = -94.2
local g = clean("SilentReactorInterior")
local rng = Random.new(4)
local D = {
	door(0, -1386, "z", "breach"), door(-14, -1373, "x", "none", { w = 7, h = 9 }), door(14, -1373, "x", "none", { w = 7, h = 9 }),
	door(-52, -1386, "z", "none", { w = 8, h = 9 }), door(52, -1386, "z", "none", { w = 8, h = 9 }), door(-44, -1420, "x", "breach"), door(-44, -1462, "x", "breach"), door(44, -1412, "x", "breach"), door(44, -1458, "x", "breach"),
	door(-60, -1408, "x", "gate", { flip = true }), door(60, -1450, "x", "steel"),
}
for _, d in D do doorway(g, d, Y) end
-- вход и коридоры
local e = room(g, Y, D, -14, -1386, 14, -1358, 12, "orange", { name = "Entry" })
furn(g, "Sandbags", CF(-8, Y, -1380)); furn(g, "Sandbags", CF(9, Y, -1379) * yaw(6)); prop(g, "Barrel", CF(11, Y, -1361)); prop(g, "Barrel", CF(8.6, Y, -1360.8)); prop(g, "WoodCrate", CF(-10.4, Y, -1362) * yaw(9)); bulb(g, 0, Y + 12, -1368, 3, ORANGE, 1.9, 28); litter(g, e, rng, { rubble = 4, shard = 16, shardColor = C(170, 150, 116) })
plate(g, "БЛОК № 4", CF(0, Y + 11, -1385.1), 7, 1.4, C(150, 132, 74), C(28, 26, 22))
local n1 = room(g, Y, D, -60, -1386, -14, -1360, 11, "orange", { name = "CorridorNW" }); local n2 = room(g, Y, D, 14, -1386, 60, -1360, 11, "orange", { name = "CorridorNE" })
for _, s in { -1, 1 } do
	for i = 0, 2 do put(g, "Duct", CF(s * (22 + i * 11.4), Y + 9, -1364) , { scale = 1.42 }) end
	bulb(g, s * 26, Y + 11, -1373, 2.6, ORANGE, 1.7, 26); cage(g, s * 52, Y + 7.6, -1360.9, 180, ORANGE, 1.3, 20); furn(g, "Rubble", CF(s * 38, Y - 0.1, -1379) * yaw(40), { scale = 0.8 }); put(g, "PipeRun", CF(s * 38, Y + 5, -1385.1))
end
body(g, "NPCModels", "Military_Trooper", CF(30, Y + 0.9, -1380) * CFrame.Angles(-math.pi / 2, 0, 1.2)); put(g, "Bars", CF(-34, Y, -1373) * yaw(90), { scale = 1.1, solid = false })
litter(g, n1, rng, { shard = 26, rubble = 3, shardColor = C(170, 150, 116), puddle = 2 }); litter(g, n2, rng, { shard = 26, rubble = 3, shardColor = C(170, 150, 116), puddle = 2 })
local w = room(g, Y, D, -60, -1486, -44, -1386, 13, "orange", { name = "CorridorW" }); local ee = room(g, Y, D, 44, -1486, 60, -1386, 13, "orange", { name = "CorridorE" })
for _, s in { -1, 1 } do
	for i, z in { -1400, -1428, -1450, -1476 } do bulb(g, s * 52, Y + 13, z, 3, if i == 3 then RED else ORANGE, if i == 3 then 1.2 else 1.7, 26) end
	for i = 0, 5 do put(g, "PipeRun", CF(s * 59.1, Y + 8.6, -1394 - i * 15.6) * yaw(-s * 90)) end
	put(g, "Pump", CF(s * 55, Y, -1480) * yaw(if s < 0 then 90 else -90)); prop(g, "Barrel", CF(s * 46.6, Y, -1440)); prop(g, "Barrel", CF(s * 46.4, Y, -1442.6)); furn(g, "Pallets", CF(s * 56, Y, -1434) * yaw(80))
end
litter(g, w, rng, { shard = 34, rubble = 4, puddle = 3, shardColor = C(170, 150, 116) }); litter(g, ee, rng, { shard = 34, rubble = 4, puddle = 3, shardColor = C(170, 150, 116) })

-- реакторный зал: стены 52, кровля с дырами
local h = room(g, Y, D, -44, -1486, 44, -1386, 52, "dark", { name = "ReactorHall", noCeil = true })
local R = rng
for ix = 0, 5 do for iz = 0, 6 do
	local x, z = -44 + (ix + 0.5) * 14.67, -1486 + (iz + 0.5) * 14.29
	local hole = (ix == 2 and iz == 2) or (ix == 3 and iz == 2) or (ix == 3 and iz == 3) or (ix == 1 and iz == 5) or (ix == 4 and iz == 5)
	if not hole then part(g, CF(x, Y + 52.5 + R:NextNumber(-0.2, 0.2), z), V3(14.8, 1, 14.4), M.CorrodedMetal, C(88, 76, 66), true) end
end end
for i = 0, 6 do part(g, CF(0, Y + 50.6, -1486 + i * 16.6), V3(87, 2.4, 1.2), M.CorrodedMetal, C(74, 60, 50), false); for s = -1, 1, 2 do rod(g, V3(s * 40, Y + 42, -1486 + i * 16.6), V3(s * 26, Y + 50, -1486 + i * 16.6), 0.8, M.CorrodedMetal, C(74, 60, 50)) end end
-- хмурое небо над дырами и столбы света
local sky = part(g, CF(0, Y + 66, -1436), V3(100, 0.4, 110), M.Neon, C(58, 66, 68), false); sky.CastShadow = false
for _, q in { { -7.3, -1450, 16 }, { 7.3, -1443, 18 }, { -22, -1407, 10 }, { 22, -1407, 10 } } do
	local top, foot = V3(q[1], Y + 52, q[2]), V3(q[1] * 0.8, Y, q[2] + 5)
	local beam = part(g, CFrame.lookAt((top + foot) / 2, foot) * CFrame.Angles(0, math.pi / 2, 0), V3((top - foot).Magnitude, q[3] * 0.6, q[3] * 0.6), M.Neon, C(186, 204, 208), false)
	beam.Shape, beam.Transparency, beam.CastShadow = Enum.PartType.Cylinder, 0.985, false
	local src = part(g, CFrame.lookAt(top - V3(0, 2, 0), foot), V3(1, 1, 1), M.Metal, C(120, 120, 120), false); src.Transparency = 1; src.Name = "SkyLight"
	local s = Instance.new("SpotLight"); s.Face, s.Angle, s.Range, s.Brightness, s.Color, s.Shadows = Enum.NormalId.Front, 46, 60, 2.2, C(196, 214, 220), false; s:SetAttribute("Bounce", 0); s.Parent = src
end
-- кратер: наплыв, глыбы графита, Монолит
for i, q in { { 0, -1460, 2.6 }, { -13, -1452, 1.6 }, { 14, -1454, 1.7 }, { 0, -1472, 2 } } do local c = furn(g, "Crust", CF(q[1], Y - 0.6, q[2]) * yaw(i * 77), { scale = q[3], solid = false, tint = { Slate = C(48, 40, 36) } }) end
put(g, "Monolith", CF(0, Y + 0.6, -1462), { scale = 1.35 })
local mono = part(g, CF(0, Y + 14, -1457), V3(1, 1, 1), M.Neon, C(200, 232, 246), false); mono.Transparency = 1; light(mono, C(176, 222, 246), 3.4, 58, 0.18)
put(g, "ReactorLid", CF(-19, Y + 21, -1470) * CFrame.Angles(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(66)), { scale = 1.05 })
part(g, CF(-19, Y + 6, -1474) * yaw(28), V3(20, 12, 6), M.Concrete, C(96, 94, 88), true)
put(g, "FuelRods", CF(20, Y + 0.6, -1466), { scale = 1.4 }); put(g, "FuelRods", CF(-24, Y + 0.3, -1440)); put(g, "FuelRods", CF(26, Y + 0.3, -1436) * yaw(70))
for i = 1, 26 do local a, r = R:NextNumber(0, 6.28), R:NextNumber(14, 36); local x, z = math.cos(a) * r, -1450 + math.sin(a) * r * 0.9; if z > -1484 and z < -1396 and math.abs(x) < 40 and not (math.abs(x) < 9 and z > -1450) then local s = R:NextNumber(1.6, 5); part(g, CF(x, Y + s * 0.2, z) * CFrame.Angles(R:NextNumber(-0.5, 0.5), a, R:NextNumber(-0.5, 0.5)), V3(s * 1.5, s * 0.5, s), M.Concrete, C(104, 102, 96), s > 2.4) end end
for _, q in { { -34, -1398, 0.9, 20 }, { 33, -1400, 0.8, 70 }, { -36, -1478, 1.1, 0 }, { 36, -1478, 1, 130 }, { 12, -1424, 0.5, 10 }, { -14, -1420, 0.6, 44 } } do furn(g, "Rubble", CF(q[1], Y - 0.2, q[2]) * yaw(q[4]), { scale = q[3] * 1.6 }) end
-- балки, рухнувшие с кровли
for _, q in { { -30, 0, -1430, -12, 22, -1470 }, { 34, 0, -1424, 22, 26, -1462 }, { 26, 0, -1398, 40, 30, -1404 } } do rod(g, V3(q[1], Y + q[2], q[3]), V3(q[4], Y + q[5], q[6]), 1.6, M.CorrodedMetal, C(92, 70, 56), true) end
-- мостки по стенам на высоте 14 с лестницей
for _, s in { -1, 1 } do for i = 0, 10 do put(g, "Grating", CF(s * 41, Y + 14, -1482 + i * 8 + 4) * yaw(90)); if i ~= 1 then put(g, "Rail", CF(s * 39, Y + 14, -1482 + i * 8 + 4) * yaw(90)) end end end
put(g, "Stair", CF(-32, Y, -1470) * yaw(90), { scale = 1.75 }); for _, s in { -1, 1 } do for _, z in { -1476, -1452, -1430, -1406 } do rod(g, V3(s * 39.4, Y, z), V3(s * 39.4, Y + 14, z), 0.7, M.CorrodedMetal, C(84, 66, 54), true) end end
for _, s in { -1, 1 } do cage(g, s * 43.1, Y + 20, -1434, -s * 90, ORANGE, 1.6, 34); cage(g, s * 43.1, Y + 20, -1400, -s * 90, ORANGE, 1.2, 28) end
copy(g, "Campfire_DarkValley", "Decor_Fire", CF(26, Y, -1412), {}); CS:RemoveTag(g.Decor_Fire, "Zone_Campfire")

-- склад «Монолита»: два яруса
local s = room(g, Y, D, -104, -1440, -60, -1388, 20, "concrete", { name = "Warehouse" })
for i = 0, 4 do put(g, "Grating", CF(-100 + i * 8, Y + 9.4, -1435.4)); put(g, "Grating", CF(-100 + i * 8, Y + 9.4, -1431.4)); if i < 4 then put(g, "Rail", CF(-100 + i * 8, Y + 9.4, -1429.4)) end end
put(g, "Stair", CF(-65, Y, -1424.8), { scale = 1.17 }); for _, x in { -101, -88, -75 } do rod(g, V3(x, Y, -1430), V3(x, Y + 9.4, -1430), 0.6, M.CorrodedMetal, C(84, 66, 54), true) end
for i, q in { { -98, -1394 }, { -94, -1394 }, { -98, -1398 }, { -86, -1400 }, { -82, -1412 }, { -98, -1416 }, { -94.4, -1418 } } do prop(g, if i % 3 == 0 then "ArmyCrate" else "WoodCrateIron", CF(q[1], Y, q[2]) * yaw(i * 9)); if i < 4 then prop(g, "WoodCrate", CF(q[1], Y + 2.5, q[2]) * yaw(-i * 12)) end end
for i = 0, 2 do put(g, "Bars", CF(-74, Y, -1393 - i * 8.6) * yaw(90), { solid = false }) end; for i = 0, 3 do prop(g, "ArmyCrate", CF(-98 + i * 7, Y + 9.5, -1436) * yaw(i * 20)) end; furn(g, "Rack", CF(-92, Y, -1389.8) * yaw(180)); for i = 0, 3 do prop(g, "Barrel", CF(-101.6, Y, -1404 - i * 2.4)) end
put(g, "Shelving", CF(-88, Y, -1438)); put(g, "Shelving", CF(-80, Y, -1438)); rod(g, V3(-104, Y + 17, -1410), V3(-60, Y + 17, -1410), 2.4, M.CorrodedMetal, C(112, 88, 70)); bulb(g, -90, Y + 20, -1404, 4, ORANGE, 1.8, 34); bulb(g, -76, Y + 20, -1426, 4, ORANGE, 1.4, 30); litter(g, s, rng, { rubble = 3, puddle = 2, paper = 2 })

-- щитовая: пульт энергоблока и тайная дверь
local k = room(g, Y, D, 60, -1470, 96, -1430, 13, "lab", { name = "SwitchRoom" })
put(g, "Console", CF(72, Y, -1436) * yaw(180)); put(g, "Console", CF(82, Y, -1436) * yaw(180)); for i = 0, 5 do put(g, "Mainframe", CF(66 + i * 4.4, Y, -1467.8)) end; put(g, "Office", CF(92, Y, -1440) * yaw(-90)); put(g, "Chair", CF(77, Y, -1440) * yaw(170)); for i = 0, 1 do put(g, "Fusebox", CF(95.1, Y + 1.8, -1464 + i * 4) * yaw(-90)) end
part(g, CF(95, Y + 4.6, -1452), V3(0.5, 9.2, 8.4), M.CorrodedMetal, C(96, 78, 66), true); plate(g, "ПОСТОРОННИМ ВХОД ЗАПРЕЩЁН", CF(94.6, Y + 9.8, -1452) * yaw(-90), 6, 0.9, C(196, 186, 160), C(140, 30, 24))
tube(g, 72, Y + 13, -1444, COLD, 1.3, 28); tube(g, 86, Y + 13, -1456, TEAL, 1.2, 28); cage(g, 95.1, Y + 11.4, -1452, -90, RED, 1.2, 16); litter(g, k, rng, { paper = 4, shard = 10, puddle = 1 })

shift("SilentReactorInterior", "Quest_reactor_heart", CF(0, Y + 2.2, -1450))
shift("SilentReactorInterior", "Portal_ReactorToControl", CF(88, Y + 0.9, -1452))
shift("SilentReactorInterior", "NpcSpawn_ReactorChoir", CF(-16, Y + 1, -1432))
shift("SilentReactorInterior", "NpcSpawn_ReactorExo", CF(18, Y + 1, -1430))
shift("SilentReactorInterior", "Shelter_SilentReactorInterior", CF(-4, Y + 28, -1422), V3(204, 62, 132))
region("Region_SilentReactorInterior", -108, 100, -1490, -1354, Y - 4, Y + 62)
return #g:GetDescendants()
