-- ART:under_x10
-- Лаборатория Х-10 под «Радаром»: пульт «Выжигателя мозгов». Караулка, щитовая, зал с башней и мостками, лаборатория,
-- архив, пультовая. Сырость, полумрак, три кровососа. После остановки пульта внизу появляется отряд «Монолита» (WakeAfter).
local Y = -74.2
newRegion("LabX10", "lab_x10", "Лаборатория Х-10", 5, -554, -396, -1240, -1060, Y - 4, Y + 30)
local g = clean("LabX10")
local rng = Random.new(10)
local D = {
	door(-475, -1094, "z", "gate"), door(-481, -1110, "x", "steel", { flip = true }), door(-469, -1110, "x", "steel"), door(-475, -1130, "z", "steel", { flip = true }),
	door(-519, -1165, "x", "steel", { flip = true }), door(-431, -1165, "x", "steel"), door(-475, -1204, "z", "gate", { flip = true }),
}
for _, d in D do doorway(g, d, Y) end
local e = room(g, Y, D, -489, -1094, -461, -1066, 12, "concrete", { name = "Entry" })
furn(g, "Sandbags", CF(-483, Y, -1088)); furn(g, "Sandbags", CF(-467, Y, -1088)); prop(g, "ArmyCrate", CF(-486, Y, -1070)); prop(g, "ArmyCrate", CF(-486, Y + 2.6, -1070) * yaw(9)); prop(g, "Barrel", CF(-464, Y, -1070)); put(g, "PipeRun", CF(-475, Y + 8, -1066.9) * yaw(180))
plate(g, "ЛАБОРАТОРИЯ Х-10", CF(-475, Y + 11, -1093.1), 11, 1.4, C(150, 132, 74), C(28, 26, 22)); bulb(g, -475, Y + 12, -1080, 3, ORANGE, 1.7, 28); litter(g, e, rng, { rubble = 2, puddle = 2 })
local c = room(g, Y, D, -481, -1130, -469, -1094, 10.5, "dark", { name = "Corridor" })
cage(g, -469.9, Y + 7.4, -1101, -90, ORANGE, 1.4, 20); cage(g, -480.1, Y + 7.4, -1121, 90, RED, 1.2, 20); put(g, "PipeRun", CF(-480.1, Y + 5, -1101) * yaw(90)); body(g, "NPCModels", "Military_Trooper", CF(-472, Y + 0.9, -1123) * CFrame.Angles(-math.pi / 2, 0, 0.4)); litter(g, c, rng, { puddle = 3, rubble = 2 })
local a = room(g, Y, D, -511, -1124, -481, -1094, 10, "office", { name = "Guard" })
for i = 0, 2 do furn(g, "Bed", CF(-507 + i * 5.2, Y, -1100)) end; put(g, "Office", CF(-500, Y, -1121)); put(g, "Chair", CF(-500, Y, -1117.6) * yaw(190)); furn(g, "Rack", CF(-509, Y, -1112) * yaw(90), { scale = 0.8 }); for i = 0, 2 do furn(g, "Locker", CF(-490 + i * 2.35, Y, -1096) * yaw(180)) end; den(g, "ArmyRadio", CF(-493, Y, -1121.6)); bulb(g, -496, Y + 10, -1109, 2.6, WARM, 1.3, 26); litter(g, a, rng, { paper = 3, puddle = 1, rubble = 1 })
local s = room(g, Y, D, -469, -1124, -439, -1094, 12, "steel", { name = "Power" })
put(g, "Generator", CF(-453, Y, -1101)); prop(g, "Transformer", CF(-443, Y, -1114) * yaw(-90)); prop(g, "Transformer", CF(-450, Y, -1121)); for i = 0, 2 do put(g, "Fusebox", CF(-463 + i * 4, Y + 1.8, -1123.1)) end; bulb(g, -454, Y + 12, -1110, 3, ORANGE, 1.6, 28); litter(g, s, rng, { puddle = 3, liquid = C(24, 20, 16) })
-- зал башни: мостки вокруг на высоте 9
local h = room(g, Y, D, -519, -1204, -431, -1130, 27, "concrete", { name = "TowerHall" })
put(g, "Scorcher", CF(-475, Y, -1167) * yaw(0), { scale = 1.12 })
for i = 0, 3 do local t = i * math.pi / 2 + 0.785; local p = V3(-475 + math.cos(t) * 8, Y + 25, -1167 + math.sin(t) * 8); rod(g, p, V3(-475 + math.cos(t) * 40, Y + 25, -1167 + math.sin(t) * 33), 1.3, M.CorrodedMetal, C(112, 88, 70)) end
for i = 0, 9 do local x = -514.4 + i * 8.7; for _, q in { { -1133.4, 1 }, { -1200.6, -1 } } do put(g, "Grating", CF(x, Y + 9.6, q[1]), { scale = 1.09 }); put(g, "Rail", CF(x, Y + 9.6, q[1] - q[2] * 2.1), { scale = 1.09 }) end end
for i = 0, 6 do local z = -1141 - i * 8.6; for _, q in { { -515.6, 1 }, { -434.4, -1 } } do put(g, "Grating", CF(q[1], Y + 9.6, z) * yaw(90), { scale = 1.09 }); if not (q[2] == 1 and i == 1) then put(g, "Rail", CF(q[1] + q[2] * 2.1, Y + 9.6, z) * yaw(90), { scale = 1.09 }) end end end
put(g, "Stair", CF(-508.6, Y, -1149.6) * yaw(90), { scale = 1.2 })
for _, x in { -513.4, -492, -475, -458, -436.6 } do for _, z in { -1135.6, -1198.4 } do rod(g, V3(x, Y, z), V3(x, Y + 9.5, z), 0.6, M.CorrodedMetal, C(84, 66, 54), true) end end
-- мосток от стены к башне
for i = 0, 2 do put(g, "Grating", CF(-475, Y + 9.6, -1196 + i * 8) * yaw(90)); for _, q in { -1, 1 } do put(g, "Rail", CF(-475 + q * 2, Y + 9.6, -1196 + i * 8) * yaw(90)) end end
for _, q in { { -500, -1146 }, { -450, -1146 }, { -500, -1188 }, { -450, -1188 } } do bulb(g, q[1], Y + 27, q[2], 6, C(255, 206, 120), 1.7, 38) end
local lamp = part(g, CF(-475, Y + 12.4, -1158.6), V3(0.4, 0.4, 0.4), M.Neon, ORANGE, false); lamp.Transparency = 1; light(lamp, ORANGE, 2, 26)
for _, q in { { -506, -1190, 0 }, { -444, -1144, 180 } } do put(g, "Pump", CF(q[1], Y, q[2]) * yaw(q[3])) end; for i, q in { { -511, -1198 }, { -508.6, -1199 }, { -440, -1198 }, { -442, -1196 } } do prop(g, "Barrel", CF(q[1], Y, q[2]) * yaw(i * 60)) end; prop(g, "WoodCrateIron", CF(-441, Y, -1180) * yaw(9)); prop(g, "ArmyCrate", CF(-441, Y, -1185)); litter(g, h, rng, { puddle = 9, rubble = 5, paper = 2, liquid = C(30, 36, 34) })
-- лаборатория и архив
local l = room(g, Y, D, -553, -1182, -519, -1148, 11, "lab", { name = "Lab" })
for i = 0, 2 do put(g, "LabBench", CF(-545 + i * 9, Y, -1150.6) * yaw(180)); put(g, ({ "Scope", "Microscope", "Glassware" })[i + 1], CF(-546 + i * 9, Y + 3.1, -1151) * yaw(180)) end; vat(g, CF(-547, Y, -1172) * yaw(90), "Puppeteer", nil, 0.85); put(g, "OpTable", CF(-535, Y, -1167) * yaw(90)); put(g, "OpLamp", CF(-535, Y + 8.6, -1167)); put(g, "Gurney", CF(-526, Y, -1172) * yaw(10)); body(g, "NPCModels", "Researcher_Scientist", CF(-526, Y + 3.6, -1172) * yaw(10) * CFrame.Angles(-math.pi / 2, 0, 0), 0.9); put(g, "MedCabinet", CF(-538, Y, -1180.2)); put(g, "Shelving", CF(-530, Y, -1179.8)); put(g, "Blackboard", CF(-552.1, Y + 4, -1160) * yaw(90)); tube(g, -536, Y + 11, -1158, COLD, 1.2, 26, 0); tube(g, -536, Y + 11, -1174, TEAL, 0.9, 22, 0); litter(g, l, rng, { puddle = 2, paper = 3, shard = 8 })
local r = room(g, Y, D, -431, -1182, -397, -1148, 11, "office", { name = "Archive" })
for i = 0, 4 do put(g, "Bookcase", CF(-426 + i * 5.2, Y, -1180.4)) end; for i = 0, 5 do put(g, "Files", CF(-426 + i * 2, Y, -1149.9) * yaw(180)) end; put(g, "Office", CF(-408, Y, -1165) * yaw(-90)); put(g, "Chair", CF(-404.6, Y, -1165) * yaw(-80)); put(g, "Mainframe", CF(-399.2, Y, -1156) * yaw(-90)); put(g, "Mainframe", CF(-399.2, Y, -1160.4) * yaw(-90)); put(g, "Bookcase", CF(-414, Y, -1171)); put(g, "Bookcase", CF(-414, Y, -1172.6) * yaw(180)); bulb(g, -414, Y + 11, -1162, 2.8, WARM, 1.4, 28); litter(g, r, rng, { paper = 7, puddle = 1 })
-- пультовая
local k = room(g, Y, D, -497, -1236, -453, -1204, 13, "lab", { name = "Control" })
for i = -1, 1 do put(g, "Console", CF(-475 + i * 10.4, Y, -1226 + math.abs(i) * 1.6) * yaw(-i * 14)) end; for i = 0, 7 do put(g, "Mainframe", CF(-492 + i * 4.6, Y, -1233.8)) end; for _, x in { -482, -475.6, -466 } do put(g, "Chair", CF(x, Y, -1220.6) * yaw(170 + x % 30)) end; put(g, "Fusebox", CF(-453.9, Y + 1.8, -1216) * yaw(-90)); put(g, "Fusebox", CF(-453.9, Y + 1.8, -1220) * yaw(-90)); put(g, "Office", CF(-491, Y, -1210) * yaw(90)); put(g, "Files", CF(-460, Y, -1206) * yaw(180)); put(g, "Files", CF(-458, Y, -1206) * yaw(180))
plate(g, "ПСИ-УСТАНОВКА. ОСТАНОВ ТОЛЬКО ПО ПРИКАЗУ", CF(-475, Y + 10.6, -1235.1), 12, 1.3, C(196, 186, 160), C(140, 30, 24)); tube(g, -484, Y + 13, -1216, COLD, 1.2, 28); tube(g, -466, Y + 13, -1216, RED, 1.1, 26); litter(g, k, rng, { paper = 5, puddle = 2, shard = 8 })

local G = hooks("LabX10")
hatch(G, "Portal_X10ToRadar", CF(-475, Y + 0.9, -1080), { PortalId = "portal_x10_radar_exit", TargetPortalId = "portal_radar_x10_entry", RegionId = "lab_x10", InteractionText = "Подняться к антенне", DisplayName = "Выход к «Радару»", RequiresKeyId = "" })
mutant("LabX10", "x10_shades_01", "MutantSpawn_X10Shades", -475, Y, -1188, "Shade", 1, 26, 4, 600)
mutant("LabX10", "x10_shade_02", "MutantSpawn_X10ShadeArchive", -412, Y, -1158, "Shade", 1, 14, 4, 600)
mark(G, "Zone_NpcSpawn", "NpcSpawn_X10Choir", CF(-475, Y + 1, -1143), V3(4, 2, 4), { SpawnId = "x10_choir_01", Faction = "Choir", NpcArchetype = "military_patrol", Count = 3, PatrolRadius = 16, PatrolRouteId = "", RespawnSeconds = 1200, DangerTier = 5, RegionId = "lab_x10", WakeAfter = "stop_radar_console" })
copy(G, "Loot_valley_office_01", "Loot_x10_archive", CF(-399.6, Y, -1172) * yaw(-90), { ContainerId = "x10_archive_01", RegionId = "lab_x10", DisplayName = "Шкаф в архиве Х-10", Tier = 4, LootTable = "locked_lab" })
-- пульт антенны переезжает из аппаратной вниз
local console = WORLD.Regions:FindFirstChild("Quest_radar_console", true)
console:PivotTo(CF(-475, Y + 3.7, -1224.6)); console:SetAttribute("RegionId", "lab_x10"); console:SetAttribute("DisplayName", "Пульт «Выжигателя»"); console:SetAttribute("InteractionText", "Остановить пси-установку"); console.Parent = G
-- вход во дворе «Радара», у западного забора
local rd = WORLD.Regions.Radar
local gy = ground(-588, -1246)
headhouse(rd.Architecture, "X10Head", CF(-588, gy + 0.4, -1246) * yaw(90), "Х-10")
hatch(rd.GameplayHooks, "Portal_RadarToX10", CF(-589, gy + 1.0, -1246), { PortalId = "portal_radar_x10_entry", TargetPortalId = "portal_x10_radar_exit", RegionId = "radar", InteractionText = "Спуститься в лабораторию Х-10", DisplayName = "Люк в лабораторию Х-10", RequiresKeyId = "" })
return #g:GetDescendants() .. " y " .. gy
