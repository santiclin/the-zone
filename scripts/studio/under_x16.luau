-- ART:under_x16
-- Бункер «Бета», он же лаборатория Х-16: круглая шахта с пси-мозгом, два яруса, пультовая, камеры, лаборатория,
-- кабинет руководителя на верхнем ярусе. Запуск: world_kit + lab_kit + этот скрипт.
local Y = -89.2
local g = clean("VaultBeta")
local rng = Random.new(16)
local D = {
	door(-380, -86, "z", "gate"), door(-394, -76, "x", "steel", { flip = true }), door(-366, -76, "x", "steel"),
	door(-380, -98, "z", "none", { w = 9, h = 9.4 }), door(-408, -126, "x", "steel", { flip = true }), door(-352, -126, "x", "steel"), door(-380, -154, "z", "steel", { flip = true }), door(-352, -126, "x", "steel", { up = 10 }),
}
for _, d in D do doorway(g, d, Y) end
local low, high = {}, {}
for _, d in D do table.insert(if d.up then high else low, if d.up then door(d.x, d.z, d.axis, d.kind) else d) end

local e = room(g, Y, low, -394, -86, -366, -58, 12, "concrete", { name = "Entry" })
furn(g, "Sandbags", CF(-387, Y, -80)); furn(g, "Sandbags", CF(-373, Y, -80)); prop(g, "ArmyCrate", CF(-391, Y, -62)); prop(g, "ArmyCrate", CF(-391, Y + 2.6, -62) * yaw(12)); furn(g, "Locker", CF(-368, Y, -62) * yaw(-90)); furn(g, "Locker", CF(-368, Y, -64.4) * yaw(-90))
plate(g, "ЛАБОРАТОРИЯ Х-16", CF(-380, Y + 11, -85.1), 11, 1.4, C(150, 132, 74), C(28, 26, 22)); bulb(g, -380, Y + 12, -72, 3, WARM, 1.8, 28); cage(g, -374, Y + 10.2, -85.1, 0, RED, 1, 14)
litter(g, e, rng, { rubble = 2, puddle = 1 })
local gd = room(g, Y, low, -418, -86, -394, -60, 10, "office", { name = "Guard" })
furn(g, "Bed", CF(-415, Y, -66)); furn(g, "Bed", CF(-409.6, Y, -66)); put(g, "Office", CF(-405, Y, -83)); put(g, "Chair", CF(-405, Y, -79.6) * yaw(180)); for i = 0, 3 do furn(g, "Locker", CF(-416 + i * 2.35, Y, -61.9) * yaw(180)) end; furn(g, "Rack", CF(-403, Y, -61.6) * yaw(180), { scale = 0.8 }); put(g, "Terminal", CF(-407, Y + 3, -83), { scale = 0.8 })
tube(g, -406, Y + 10, -73, WARM, 1.5, 26); litter(g, gd, rng, { paper = 2, rubble = 1 })
local of = room(g, Y, low, -366, -86, -342, -60, 10, "office", { name = "Office" })
put(g, "Office", CF(-350, Y, -70) * yaw(-90)); put(g, "Chair", CF(-347, Y, -70) * yaw(-95)); put(g, "Bookcase", CF(-344, Y, -80) * yaw(-90)); put(g, "Bookcase", CF(-344, Y, -74.6) * yaw(-90)); for i = 0, 3 do put(g, "Files", CF(-362 + i * 2, Y, -84.2)) end; put(g, "Blackboard", CF(-354, Y + 4, -60.9) * yaw(180)); put(g, "Bookcase", CF(-352, Y, -84.4)); furn(g, "Cabinet", CF(-361, Y, -62.4) * yaw(180))
tube(g, -354, Y + 10, -73, WARM, 1.5, 26); litter(g, of, rng, { paper = 5 })
local c = room(g, Y, low, -386, -98, -374, -86, 10, "steel", { name = "Lock", noPipe = true }); tube(g, -380, Y + 10, -92, RED, 1.3, 18); litter(g, c, rng, { puddle = 1 })

-- шахта: пси-установка, кольцо мостков, лестница
drum(g, -380, -126, Y, 27.2, 46, { [0] = { { 4.7, 8.2, 0 }, { 4.7, 8.2, 10 } }, [4] = { { 9, 9.4, 0 } }, [8] = { { 4.7, 8.2, 0 } }, [12] = { { 4.7, 8.2, 0 } } }, M.Concrete, C(104, 108, 102))
put(g, "BrainRig", CF(-380, Y, -126))
rod(g, V3(-380, Y + 30, -126), V3(-380, Y + 46, -126), 3.2, M.CorrodedMetal, C(112, 88, 70))
local core = part(g, CF(-380, Y + 6.4, -126), V3(6, 0.2, 6), M.Neon, C(150, 208, 124), false); core.Name, core.Transparency = "BrainGlow", 0.6; light(core, C(168, 226, 130), 2.6, 44, 0.12)
for i = 0, 15 do
	local t = i * math.pi / 8
	local out = V3(math.cos(t), 0, math.sin(t))
	local at = V3(-380, Y + 10, -126) + out * 24.2
	put(g, "Grating", CFrame.lookAt(at, at + out), { scale = 1.22 })
	local inner = V3(-380, Y + 10, -126) + out * 21.9
	if i ~= 6 then put(g, "Rail", CFrame.lookAt(inner, inner + out), { scale = 1.08 }) end
	if i % 4 ~= 0 then rod(g, at + out * 2 - V3(0, 10, 0), at + out * 2, 0.4, M.CorrodedMetal, C(104, 82, 66), true) end -- напротив дверей стоек нет
	if i % 4 == 2 then local w = V3(-380, Y + 18, -126) + out * 26; cage(g, w.X, w.Y, w.Z, 90 - math.deg(t) + 180, ORANGE, 1.8, 30) end
end
do
	local out = V3(math.cos(6 * math.pi / 8), 0, math.sin(6 * math.pi / 8))
	local at = V3(-380, Y, -126) + out * 16.8
	put(g, "Stair", CFrame.lookAt(at, at + out), { scale = 1.25 })
end
for i, a in { 40, 140, 215, 320 } do local t = math.rad(a); local p = V3(-380 + math.cos(t) * 15, Y, -126 + math.sin(t) * 15); if i ~= 2 then put(g, "Console", CFrame.lookAt(p, V3(-380, Y, -126)) , { scale = 0.75 }) end end
for i = 0, 7 do local t = i * math.pi / 4 + 0.2; rod(g, V3(-380 + math.cos(t) * 7, Y + 0.3, -126 + math.sin(t) * 7), V3(-380 + math.cos(t + 0.2) * 26, Y + 0.3, -126 + math.sin(t + 0.2) * 26), 0.5, M.Rubber, C(36, 36, 34)) end
litter(g, { x0 = -398, x1 = -362, z0 = -144, z1 = -108, y = Y }, rng, { paper = 3, puddle = 3, liquid = C(60, 80, 44) })

-- лаборатория
local l = room(g, Y, low, -442, -142, -408, -110, 11, "lab", { name = "Lab" })
for i = 0, 2 do put(g, "LabBench", CF(-435 + i * 9, Y, -112.6) * yaw(180)); put(g, ({ "Glassware", "Microscope", "Scope" })[i + 1], CF(-436 + i * 9, Y + 3.1, -113.2) * yaw(180)) end
put(g, "OpTable", CF(-424, Y, -127) * yaw(90)); body(g, "NPCModels", "Drifter_Rookie", CF(-424, Y + 3.7, -127) * yaw(90) * CFrame.Angles(-math.pi / 2, 0, 0), 0.9); put(g, "OpLamp", CF(-424, Y + 8.6, -127)); put(g, "Gurney", CF(-436, Y, -124) * yaw(3)); put(g, "MedCabinet", CF(-440, Y, -133) * yaw(90)); put(g, "MedCabinet", CF(-440, Y, -128.6) * yaw(90)); put(g, "Vat", CF(-435, Y, -137), { scale = 0.8 }); put(g, "Shelving", CF(-420, Y, -139.8)); put(g, "FumeHood", CF(-413, Y, -139.4)); body(g, "MutantModels", "Shade", CF(-435, Y + 4.2, -137), 0.7, C(150, 170, 130))
local ol = part(g, CF(-424, Y + 8.4, -127), V3(0.4, 0.1, 0.4), M.Neon, COLD, false); ol.Transparency = 1; light(ol, COLD, 1.7, 20); tube(g, -424, Y + 11, -117, COLD, 1.4, 26); tube(g, -436, Y + 11, -130, TEAL, 1, 22, 90)
litter(g, l, rng, { paper = 3, shard = 10, puddle = 2, liquid = C(66, 28, 22) })

-- камеры
local k = room(g, Y, low, -352, -140, -322, -112, 9, "tile", { name = "Cells", noPipe = true, thin = true })
for i = 0, 2 do local z = -117 - i * 9; put(g, "Bars", CF(-334, Y, z) * yaw(90)); if i < 2 then part(g, CF(-328.6, Y + 4.5, z - 4.4), V3(11, 9, 0.6), M.CeramicTiles, C(92, 122, 116), true) end; furn(g, "Bed", CF(-326, Y, z), { scale = 0.85 }); furn(g, "Can", CF(-331, Y, z + 1), { solid = false }) end
body(g, "NPCModels", "Bandit_Scout", CF(-330, Y + 0.9, -127) * CFrame.Angles(-math.pi / 2, 0, 1)); put(g, "Office", CF(-347, Y, -137) ); put(g, "Chair", CF(-347, Y, -133.6) * yaw(180)); put(g, "Gurney", CF(-342, Y, -118) * yaw(12))
tube(g, -343, Y + 9, -126, TEAL, 1.4, 24, 90); tube(g, -328, Y + 9, -126, RED, 0.8, 16, 90); plate(g, "ПОДОПЫТНЫЕ 1-3", CF(-338, Y + 7.8, -139.1), 5, 0.9)
litter(g, k, rng, { puddle = 2, shard = 8, liquid = C(66, 28, 22) })

-- кабинет руководителя на верхнем ярусе
local u = room(g, Y + 10, high, -352, -142, -322, -110, 11, "office", { name = "ChiefOffice", thin = true })
put(g, "Office", CF(-331, Y + 10, -126) * yaw(-90)); put(g, "Chair", CF(-328, Y + 10, -126) * yaw(-90)); for i = 0, 3 do put(g, "Bookcase", CF(-346 + i * 5.2, Y + 10, -111.8) * yaw(180)) end; put(g, "Pedestal", CF(-345, Y + 10, -138.4)); put(g, "Safe", CF(-325, Y + 10, -139.6)); put(g, "Mainframe", CF(-337, Y + 10, -140.2)); put(g, "Mainframe", CF(-332.6, Y + 10, -140.2)); den(g, "Bench", CF(-342, Y + 10, -116)); put(g, "Blackboard", CF(-322.9, Y + 14, -120) * yaw(-90)); put(g, "Terminal", CF(-331, Y + 13, -127.8) * yaw(-90), { scale = 0.8 })
bulb(g, -337, Y + 21, -126, 2.6, WARM, 1.8, 28); litter(g, u, rng, { paper = 5 })

-- пультовая с рубильником
local p = room(g, Y, low, -398, -180, -362, -154, 12, "concrete", { name = "PsiControl" })
put(g, "Console", CF(-387, Y, -176.6)); put(g, "Console", CF(-373, Y, -176.6)); put(g, "Fusebox", CF(-380, Y + 1.4, -179.1), { scale = 1.2 }); for i = 0, 2 do put(g, "Mainframe", CF(-396, Y, -172 + i * 4.4) * yaw(90)); put(g, "Mainframe", CF(-364, Y, -172 + i * 4.4) * yaw(-90)) end; put(g, "Office", CF(-389, Y, -157) * yaw(180)); put(g, "Chair", CF(-387, Y, -172) * yaw(170)); put(g, "Chair", CF(-372, Y, -171.6) * yaw(200))
bulb(g, -380, Y + 12, -167, 3, WARM, 1.8, 28); cage(g, -380, Y + 9.6, -179.1, 0, RED, 1, 14); litter(g, p, rng, { paper = 4, puddle = 1 })

shift("VaultBeta", "Quest_beta_shutdown", CF(-380, Y + 3.4, -177.6))
shift("VaultBeta", "MutantSpawn_BetaPuppeteer", CF(-366, Y + 1.7, -136))
shift("VaultBeta", "Shelter_VaultBeta", CF(-382, Y + 22, -119), V3(124, 50, 128))
region("Region_VaultBeta", -446, -318, -184, -54, Y - 4, Y + 50)
local G = hooks("VaultBeta")
copy(G, "Loot_valley_office_01", "Loot_beta_chief", CF(-325.6, Y + 10, -132) * yaw(-90), { ContainerId = "beta_chief_01", RegionId = "vault_beta", DisplayName = "Шкаф руководителя Х-16", Tier = 4, LootTable = "military_armory" })
return #g:GetDescendants()
