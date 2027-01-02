-- ART:under_gamma
-- Узел «Гамма» под Мёртвым лесом: бункер связи. Казарма, столовая, архив, дизельная, радиорубка, склад, антенный зал.
local Y = -89.2
local g = clean("VaultGamma")
local rng = Random.new(77)
local D = {
	door(-140, -766, "z", "gate"), door(-140, -842, "z", "gate", { flip = true }),
	door(-146, -778, "x", "steel", { flip = true }), door(-134, -778, "x", "steel"), door(-146, -804, "x", "steel", { flip = true }), door(-134, -806, "x", "steel"), door(-146, -830, "x", "steel", { flip = true }), door(-134, -830, "x", "breach"),
}
for _, d in D do doorway(g, d, Y) end
local e = room(g, Y, D, -154, -766, -126, -740, 12, "concrete", { name = "Entry" })
furn(g, "Sandbags", CF(-147, Y, -760)); furn(g, "Locker", CF(-151.6, Y, -744) * yaw(90)); furn(g, "Locker", CF(-151.6, Y, -746.4) * yaw(90)); prop(g, "ArmyCrate", CF(-129, Y, -744)); prop(g, "ArmyCrate", CF(-129, Y, -748) * yaw(10)); put(g, "Fusebox", CF(-126.9, Y + 1.8, -755) * yaw(-90))
plate(g, "УЗЕЛ СВЯЗИ «ГАММА»", CF(-140, Y + 11, -765.1), 11, 1.3, C(150, 132, 74), C(28, 26, 22)); bulb(g, -140, Y + 12, -752, 3, WARM, 1.8, 28); litter(g, e, rng, { rubble = 2, puddle = 1 })
local c = room(g, Y, D, -146, -842, -134, -766, 10.5, "concrete", { name = "Corridor" })
for i, z in { -773, -787, -800, -813, -826, -837 } do tube(g, -140, Y + 10.5, z, if i == 4 then RED else COLD, 1.5, 24, 90, i == 2 or i == 5) end
put(g, "PipeRun", CF(-134.9, Y + 7, -792) * yaw(-90)); put(g, "PipeRun", CF(-134.9, Y + 7, -818) * yaw(-90)); prop(g, "WoodCrate", CF(-143.4, Y, -790) * yaw(7)); body(g, "NPCModels", "Military_Trooper", CF(-137, Y + 0.9, -820) * CFrame.Angles(-math.pi / 2, 0, 0.6))
for _, q in { { "КАЗАРМА", -145.05, -778, 90 }, { "ДИЗЕЛЬНАЯ", -134.95, -778, -90 }, { "СТОЛОВАЯ", -145.05, -804, 90 }, { "РАДИОРУБКА", -134.95, -806, -90 }, { "АРХИВ СВЯЗИ", -145.05, -830, 90 } } do plate(g, q[1], CF(q[2], Y + 9, q[3]) * yaw(q[4]), 4.4, 0.8) end
litter(g, c, rng, { puddle = 4, rubble = 2, paper = 2 })
local b = room(g, Y, D, -178, -792, -146, -764, 10, "office", { name = "Barracks" })
for i = 0, 4 do furn(g, "Bed", CF(-175 + i * 5, Y, -769)); if i ~= 2 then furn(g, "Bed", CF(-175 + i * 5, Y, -787)) else furn(g, "Mattress", CF(-164, Y, -786) * yaw(20)) end end
for i = 0, 2 do furn(g, "Locker", CF(-150.6 + i * 0, Y, -770 + i * -2.4 + 3) * yaw(-90)) end; den(g, "Bench", CF(-163, Y, -778)); tube(g, -168, Y + 10, -778, WARM, 1.4, 26); tube(g, -154, Y + 10, -778, WARM, 0.9, 20); litter(g, b, rng, { paper = 2, puddle = 1 })
local m = room(g, Y, D, -178, -818, -146, -792, 10, "tile", { name = "Canteen" })
for i = 0, 2 do local x = -171 + i * 8; part(g, CF(x, Y + 2.7, -803), V3(3.4, 0.24, 8), M.Wood, C(140, 116, 88), true); for _, s in { -1, 1 } do part(g, CF(x, Y + 1.3, -803 + s * 3), V3(2.6, 2.6, 0.3), M.CorrodedMetal, C(98, 84, 74), true); den(g, "Bench", CF(x + s * 2.7, Y, -803) * yaw(90), { solid = false }) end; furn(g, "Can", CF(x - 0.6, Y + 2.8, -801), { solid = false }); den(g, "Mug", CF(x + 0.8, Y + 2.8, -804), { solid = false }) end
put(g, "LabBench", CF(-172, Y, -815.4)); furn(g, "StoveFront", CF(-164, Y, -816.8), { scale = 1.6 }); put(g, "Shelving", CF(-157, Y, -815.8)); tube(g, -164, Y + 10, -804, COLD, 1.4, 28); litter(g, m, rng, { puddle = 2, shard = 14, paper = 1 })
local a = room(g, Y, D, -178, -844, -146, -818, 10, "office", { name = "Archive" })
for i = 0, 4 do put(g, "Bookcase", CF(-174 + i * 5.2, Y, -820) * yaw(180)) end; for i = 0, 5 do put(g, "Files", CF(-176 + i * 2, Y, -842.2)) end; put(g, "Office", CF(-157, Y, -838)); put(g, "Chair", CF(-157, Y, -834.4) * yaw(170)); put(g, "Shelving", CF(-176.4, Y, -831) * yaw(90)); bulb(g, -162, Y + 10, -832, 2.6, WARM, 1.6, 26); litter(g, a, rng, { paper = 6 })
local d = room(g, Y, D, -134, -794, -102, -764, 13, "steel", { name = "Diesel" })
put(g, "Generator", CF(-116, Y, -771)); put(g, "Generator", CF(-116, Y, -785)); prop(g, "Transformer", CF(-106, Y, -778) * yaw(-90)); put(g, "Fusebox", CF(-102.9, Y + 1.8, -788) * yaw(-90)); for i = 0, 3 do prop(g, "Barrel", CF(-131 + i * 2.4, Y, -791.4 + (i % 2)), if i % 2 == 0 then C(120, 60, 46) else C(84, 96, 82)) end
bulb(g, -118, Y + 13, -778, 3, ORANGE, 1.9, 34); litter(g, d, rng, { puddle = 3, liquid = C(24, 20, 16) })
local r = room(g, Y, D, -134, -820, -102, -794, 11, "lab", { name = "RadioRoom" })
for i = 0, 4 do furn(g, "Relay", CF(-129 + i * 3.4, Y, -796.4) * yaw(180), { scale = 1.6 }) end; put(g, "Console", CF(-117, Y, -808) * yaw(180)); put(g, "Chair", CF(-117, Y, -811.5) * yaw(180)); den(g, "ArmyRadio", CF(-126, Y, -817.4)); den(g, "Receiver", CF(-122, Y, -817.4)); for i = 0, 2 do put(g, "Mainframe", CF(-104, Y, -800 - i * 4.4) * yaw(-90)) end; put(g, "Office", CF(-112, Y, -817)); furn(g, "Radio", CF(-112, Y + 3, -817), { solid = false }); put(g, "Scope", CF(-114, Y + 3, -816.6))
tube(g, -118, Y + 11, -802, COLD, 1.4, 28); tube(g, -118, Y + 11, -814, TEAL, 1, 24); litter(g, r, rng, { paper = 4 })
local s = room(g, Y, D, -134, -844, -102, -820, 11, "dark", { name = "Store" })
for i = 0, 2 do put(g, "Shelving", CF(-124 + i * 7, Y, -822) * yaw(180)); put(g, "Shelving", CF(-124 + i * 7, Y, -841.8)) end; for i, q in { { -108, -832 }, { -111.8, -831 }, { -109.6, -836 } } do prop(g, if i == 2 then "ArmyCrate" else "WoodCrateIron", CF(q[1], Y, q[2]) * yaw(i * 14)) end; furn(g, "Spool", CF(-126, Y, -836)); bulb(g, -117, Y + 11, -832, 3, ORANGE, 1.4, 26); litter(g, s, rng, { rubble = 4, paper = 2 })
local h = room(g, Y, D, -166, -882, -114, -842, 17, "concrete", { name = "ArrayHall" })
for i = 0, 5 do for _, z in { -851, -872 } do local x = -161 + i * 8.4 + (if i > 2 then 0 else 0); if math.abs(x + 140) > 4 then furn(g, "Relay", CF(x, Y, z) * yaw(if z == -851 then 0 else 180), { scale = 2.6 }); rod(g, V3(x, Y + 8.4, z), V3(x, Y + 17, z), 0.5, M.Rubber, C(40, 40, 38)) end end end
prop(g, "Transformer", CF(-162, Y, -861.5) * yaw(90)); prop(g, "Transformer", CF(-118, Y, -861.5) * yaw(-90)); put(g, "Console", CF(-140, Y, -876) * yaw(0), { scale = 1.1 }); put(g, "Fusebox", CF(-131.6, Y + 1.8, -881.1)); put(g, "Fusebox", CF(-148.4, Y + 1.8, -881.1))
for i = 0, 3 do local x = -160 + i * 13.4; rod(g, V3(x, Y + 13.6, -843), V3(x, Y + 13.6, -881), 0.7, M.CorrodedMetal, C(112, 88, 70)) end
bulb(g, -152, Y + 17, -861, 4, ACID, 1.4, 30); bulb(g, -128, Y + 17, -861, 4, ACID, 1.4, 30); cage(g, -140, Y + 11, -881.1, 0, RED, 1.6, 26); litter(g, h, rng, { puddle = 3, rubble = 3, paper = 2 })
shift("VaultGamma", "Quest_gamma_lever", CF(-140, Y + 4.6, -874.4))
shift("VaultGamma", "MutantSpawn_GammaShades", CF(-134, Y + 1.7, -862))
WORLD.Regions.VaultGamma.GameplayHooks.MutantSpawn_GammaShades:SetAttribute("Count", 1) -- было двое, владелец попросил одного (02.01.2027)
shift("VaultGamma", "Shelter_VaultGamma", CF(-140, Y + 8, -811), V3(80, 22, 148))
region("Region_VaultGamma", -182, -98, -886, -736, Y - 4, Y + 22)
return #g:GetDescendants()
