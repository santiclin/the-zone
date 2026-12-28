-- ART:under_control
-- Управление Монолитом: старая лаборатория под ЧАЭС. Тёмные бетонные коридоры с трубами, операторы в колбах,
-- аппаратная, казарма «Монолита», зал управления с пси-установкой.
local Y = -134.2
local g = clean("ChoirControl")
local rng = Random.new(180)
local D = {
	door(180, -1388, "z", "gate"), door(180, -1420, "z", "none", { w = 8, h = 9.5 }), door(174, -1404, "x", "steel", { flip = true }), door(186, -1404, "x", "steel"),
	door(152, -1444, "x", "steel", { flip = true }), door(208, -1444, "x", "steel"),
}
for _, d in D do doorway(g, d, Y) end
local e = room(g, Y, D, 166, -1388, 194, -1360, 13, "dark", { name = "Entry" })
furn(g, "Sandbags", CF(172, Y, -1381)); furn(g, "Sandbags", CF(188, Y, -1381)); prop(g, "ArmyCrate", CF(191, Y, -1364)); prop(g, "ArmyCrate", CF(191, Y + 2.6, -1364) * yaw(15)); prop(g, "Barrel", CF(168.6, Y, -1363)); put(g, "PipeRun", CF(189.4, Y + 8, -1360.9) * yaw(180)); plate(g, "ОБЪЕКТ «О-СОЗНАНИЕ»", CF(180, Y + 11.8, -1387.1), 11, 1.3, C(150, 132, 74), C(28, 26, 22)); bulb(g, 180, Y + 13, -1372, 3.4, COLD, 1.6, 28); litter(g, e, rng, { rubble = 2, puddle = 1 })
local c = room(g, Y, D, 174, -1420, 186, -1388, 11, "dark", { name = "Corridor" })
cage(g, 185.1, Y + 7.4, -1396, -90, ORANGE, 1.4, 20); cage(g, 174.9, Y + 7.4, -1413, 90, RED, 1.2, 20); put(g, "PipeRun", CF(174.9, Y + 6, -1394) * yaw(90)); put(g, "PipeRun", CF(185.1, Y + 6, -1414) * yaw(-90)); litter(g, c, rng, { puddle = 2, rubble = 1 })
local a = room(g, Y, D, 138, -1420, 174, -1390, 12, "lab", { name = "Lab" })
for i = 0, 2 do put(g, "LabBench", CF(146 + i * 9, Y, -1392.6) * yaw(180)); put(g, ({ "Microscope", "Glassware", "Scope" })[i + 1], CF(145 + i * 9, Y + 3.1, -1393.2) * yaw(180)) end
put(g, "OpTable", CF(156, Y, -1406) * yaw(90)); put(g, "OpLamp", CF(156, Y + 9.6, -1406)); put(g, "Bookcase", CF(140, Y, -1400) * yaw(90)); put(g, "Bookcase", CF(140, Y, -1405.4) * yaw(90)); put(g, "MedCabinet", CF(148, Y, -1418.2)); put(g, "Shelving", CF(156, Y, -1417.8)); put(g, "FumeHood", CF(164, Y, -1417.4)); put(g, "Blackboard", CF(138.9, Y + 4, -1412.6) * yaw(90))
tube(g, 150, Y + 12, -1400, COLD, 1.4, 28); tube(g, 164, Y + 12, -1410, COLD, 1.1, 26); litter(g, a, rng, { paper = 4, shard = 8, puddle = 1 })
local b = room(g, Y, D, 186, -1420, 222, -1390, 12, "steel", { name = "Barracks" })
for i = 0, 3 do furn(g, "Bed", CF(198 + i * 5.4, Y, -1395)) end; furn(g, "Rack", CF(208, Y, -1417.9)); for i = 0, 2 do furn(g, "Locker", CF(219.6, Y, -1402 - i * 2.4) * yaw(-90)) end; prop(g, "ArmyCrate", CF(191, Y, -1417)); prop(g, "ArmyCrate", CF(195, Y, -1417) * yaw(6)); prop(g, "ArmyCrate", CF(193, Y + 2.6, -1417) * yaw(-8)); den(g, "Bench", CF(204, Y, -1406)); put(g, "Fusebox", CF(221.1, Y + 1.8, -1414) * yaw(-90)); bulb(g, 204, Y + 12, -1405, 3, ORANGE, 1.7, 30); litter(g, b, rng, { paper = 2, rubble = 2 })
-- зал управления
local h = room(g, Y, D, 152, -1482, 208, -1420, 24, "dark", { name = "ControlHall" })
for _, s in { -1, 1 } do
	for i = 0, 2 do vat(g, CF(180 + s * 21, Y, -1430 - i * 10 - (if i > 0 then 6 else 0)) * yaw(-s * 90), ({ "Drifter_Gasmask", "Researcher_Scientist", "Military_Trooper" })[i + 1], C(150, 170, 150), 0.95) end
	put(g, "Console", CF(180 + s * 9.6, Y, -1466) * yaw(-s * 24)); for i = 0, 2 do put(g, "Mainframe", CF(180 + s * (12 + i * 4.6), Y, -1479.6)) end
	for i = 0, 2 do rod(g, V3(180 + s * 27, Y + 17 + i * 2, -1420), V3(180 + s * 27, Y + 17 + i * 2, -1482), 1.4 - i * 0.4, M.CorrodedMetal, C(112, 88, 70)) end
end
put(g, "BrainRig", CF(180, Y, -1474), { scale = 0.62 }); local glow = part(g, CF(180, Y + 7, -1466), V3(1, 0.2, 1), M.Neon, TEAL, false); glow.Transparency = 1; light(glow, C(140, 220, 214), 2.4, 40, 0.15)
put(g, "Office", CF(180, Y, -1455)); put(g, "Terminal", CF(180, Y + 3, -1455))
-- экраны над залом
for i = -1, 1 do local cf = CF(180 + i * 13, Y + 16, -1480.6) * CFrame.Angles(0.12, 0, 0); part(g, cf, V3(11.6, 7, 0.5), M.Metal, C(60, 66, 64), false); local scr = part(g, cf * CF(0, 0, 0.28), V3(10.8, 6.2, 0.1), M.Neon, if i == 0 then C(70, 120, 126) else C(52, 84, 74), false); for q = 1, 5 do part(g, cf * CF(rng:NextNumber(-4, 4), -2.6 + q * 0.9, 0.36), V3(rng:NextNumber(1, 4), 0.18, 0.04), M.Neon, C(150, 200, 190), false) end end
bulb(g, 166, Y + 24, -1440, 5, TEAL, 1.3, 34); bulb(g, 194, Y + 24, -1440, 5, TEAL, 1.3, 34); cage(g, 180, Y + 12, -1420.9, 180, RED, 1.3, 22); for i = 0, 3 do rod(g, V3(180, Y + 0.3, -1468), V3(160 + i * 13, Y + 0.3, -1422), 0.5, M.Rubber, C(32, 32, 30)) end; litter(g, h, rng, { puddle = 3, rubble = 2, paper = 2 })
local m = room(g, Y, D, 122, -1462, 152, -1428, 12, "office", { name = "Archive" })
for i = 0, 3 do put(g, "Bookcase", CF(127 + i * 5.2, Y, -1430) * yaw(180)); put(g, "Files", CF(126 + i * 2, Y, -1460.2)) end; put(g, "Office", CF(134, Y, -1446) * yaw(90)); put(g, "Chair", CF(130.6, Y, -1446) * yaw(90)); put(g, "Safe", CF(124.4, Y, -1454) * yaw(90)); put(g, "Bookcase", CF(142, Y, -1460.4)); bulb(g, 137, Y + 12, -1446, 3, WARM, 1.6, 26); litter(g, m, rng, { paper = 6 })
local r = room(g, Y, D, 208, -1462, 238, -1428, 13, "steel", { name = "Power" })
put(g, "Generator", CF(224, Y, -1434)); put(g, "Generator", CF(224, Y, -1456)); prop(g, "Transformer", CF(234, Y, -1445) * yaw(-90)); put(g, "Fusebox", CF(237.1, Y + 1.8, -1451.4) * yaw(-90)); prop(g, "Barrel", CF(211, Y, -1459)); prop(g, "Barrel", CF(213.4, Y, -1459.6)); bulb(g, 223, Y + 13, -1445, 3, ORANGE, 1.8, 30); litter(g, r, rng, { puddle = 3, liquid = C(24, 20, 16) })
shift("ChoirControl", "Quest_hologram_choice", CF(180, Y + 3.4, -1453.4))
shift("ChoirControl", "Shelter_ChoirControl", CF(180, Y + 11, -1421), V3(120, 30, 126))
region("Region_ChoirControl", 118, 242, -1486, -1356, Y - 4, Y + 28)
return #g:GetDescendants()
