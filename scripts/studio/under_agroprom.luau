-- ART:under_agroprom
-- Катакомбы под НИИ (подземелье Агропрома): кирпичные своды, зал со сломанными плитами и кислотой, нора Стрелка,
-- бетонный коллектор, насосная, логово кукловода, тепловой пункт. Запуск: world_kit + lab_kit + этот скрипт.
-- После него снова: hatches.luau (лестница в прихожей) и under_agroprom_deep.luau (ярусы Б и В, дверь в насосной, место флешки).
local Y = -74.2
local g = clean("InstituteCollector")
local rng = Random.new(12)
local D = {
	door(-440, -328, "z", "none", { w = 9.2, h = 8.8 }), door(-440, -352, "z", "none", { w = 9.2, h = 8.8 }), door(-440, -388, "z", "none", { w = 9.2, h = 8.8 }), door(-440, -412, "z", "none", { w = 9.2, h = 8.8 }),
	door(-462, -370, "x", "none", { w = 7.4, h = 8.6 }), door(-494, -370, "x", "none", { w = 7.4, h = 8.6 }), door(-418, -364, "x", "breach"), door(-416, -428, "x", "steel"),
}
for _, d in D do doorway(g, d, Y) end

local e = room(g, Y, D, -454, -328, -426, -300, 12, "brick", { name = "Entry" })
prop(g, "WoodCrate", CF(-450, Y, -304) * yaw(12)); prop(g, "WoodCrate", CF(-446, Y, -303.4) * yaw(-8)); prop(g, "WoodCrateIron", CF(-449, Y + 2.4, -304) * yaw(20)); prop(g, "Barrel", CF(-429, Y, -304)); prop(g, "Barrel", CF(-431.6, Y, -303))
put(g, "PipeRun", CF(-440, Y + 7.4, -300.9)); put(g, "PipeRun", CF(-448, Y + 7.4, -300.9)); put(g, "Fusebox", CF(-426.9, Y + 1.8, -310) * yaw(-90))
bulb(g, -440, Y + 12, -314, 3, WARM, 1.9, 30); cage(g, -434, Y + 10, -327.1, 180, ORANGE, 1.4, 18)
plate(g, "ТЕПЛОТРАССА  ← 200 м", CF(-447.6, Y + 6.4, -327.1) * yaw(180), 5, 1.1)
litter(g, e, rng, { rubble = 3, puddle = 1, paper = 1 })

local v1 = tunnel(g, "Vault", V3(-440, Y, -328), V3(-440, Y, -352))
cage(g, -444.4, Y + 6, -340, 90, ORANGE, 1.7, 22)
rod(g, V3(-436, Y + 1.2, -328), V3(-436, Y + 1.2, -352), 1.2, M.CorrodedMetal, C(112, 88, 70)); rod(g, V3(-436.2, Y + 2.5, -328), V3(-436.2, Y + 2.5, -352), 0.6, M.CorrodedMetal, C(126, 64, 48))
litter(g, v1, rng, { puddle = 1, rubble = 1 })

-- зал: сток посередине, вздыбленные плиты, кислотное свечение
local h = room(g, Y, D, -462, -388, -418, -352, 15, "concrete", { name = "Hall" })
for _, q in { { -452, -362, 8, 5, 14, 20 }, { -454, -378, 7, 6, -12, 60 }, { -430, -381, 8, 5, 10, -30 }, { -426, -372, 6, 5, -9, 10 }, { -449, -356, 5, 4, 7, 80 } } do
	part(g, CF(q[1], Y + 0.35, q[2]) * yaw(q[6]) * CFrame.Angles(math.rad(q[5]), 0, 0), V3(q[3], 0.7, q[4]), M.Concrete, C(116, 114, 106), true)
end
for i, z in { -358, -366, -374, -382 } do
	local m = furn(g, "Puddle", CF(-441 + (i % 2) * 2, Y - 0.12, z) * yaw(i * 70), { solid = false, scale = 0.75, tint = { Slate = C(112, 168, 62) } })
	for _, p in m:GetChildren() do (p :: any).Material, (p :: any).Transparency = M.Glass, 0.15 end
	local glow = part(g, CF(-441, Y + 0.8, z), V3(0.4, 0.2, 0.4), M.Neon, ACID, false); glow.Transparency = 1
	if i % 2 == 0 then light(glow, ACID, 1.7, 22, 0.1) end
end
for _, z in { -360, -380 } do for _, x in { -455, -425 } do part(g, CF(x, Y + 7.5, z), V3(2.2, 15, 2.2), M.Concrete, C(112, 110, 102), true) end end
bulb(g, -441, Y + 15, -370, 4, ACID, 1.2, 34); cage(g, -461.1, Y + 7, -358, 90, ORANGE, 1.2, 20)
put(g, "Duct", CF(-459.6, Y + 11, -378) * yaw(90), { scale = 1.5 }); put(g, "Rail", CF(-436, Y, -360) * yaw(90)); put(g, "Rail", CF(-436, Y, -381) * yaw(94))
litter(g, h, rng, { rubble = 6, puddle = 2 })

-- нора Стрелка: лежанка, стол с картой, трофеи
local s = room(g, Y, D, -418, -378, -392, -350, 9.5, "brick", { name = "Hideout" })
furn(g, "Mattress", CF(-396, Y, -372) * yaw(4)); furn(g, "Bed", CF(-396, Y, -355) * yaw(0)); den(g, "Desk", CF(-405, Y, -352.9)); furn(g, "Radio", CF(-408, Y + 2.7, -353), { solid = false }); furn(g, "Lantern", CF(-402, Y + 2.7, -352.6), { solid = false }); furn(g, "Papers", CF(-405, Y + 2.7, -353.2) * yaw(20), { solid = false })
put(g, "Chair", CF(-405, Y, -356.6) * yaw(160)); furn(g, "Guitar", CF(-393.8, Y, -362) * yaw(-70), { solid = false }); put(g, "Shelving", CF(-410, Y, -376) , { scale = 0.95 }); prop(g, "ArmyCrate", CF(-401, Y, -375.4) * yaw(8)); prop(g, "ArmyCrate", CF(-401, Y + 2.6, -375.4) * yaw(-14)); furn(g, "Can", CF(-399.6, Y, -369.6), { solid = false }); furn(g, "Can", CF(-399.1, Y, -370.4), { solid = false })
-- карта на стене с нитками маршрутов
part(g, CF(-405, Y + 6, -350.9), V3(8, 4.4, 0.1), M.Cardboard, C(176, 156, 116), false)
for i, q in { { -2.8, 0.8, 1.6, -1 }, { 1.6, -1, 2.8, 1.2 }, { -2.8, 0.8, -1, -1.4 } } do rod(g, V3(-405 + q[1], Y + 6 + q[2], -351), V3(-405 + q[3], Y + 6 + q[4], -351), 0.07, M.Fabric, C(150, 40, 32)) end
plate(g, "ЦЕЛЬ: МОНОЛИТ", CF(-405, Y + 8.7, -350.95) * yaw(180), 4, 0.7, C(96, 74, 62), C(212, 200, 170))
bulb(g, -404, Y + 9.5, -362, 2.6, WARM, 1.7, 24)
litter(g, s, rng, { paper = 3 })

-- бетонный коллектор и насосная
local t = tunnel(g, "Tubing", V3(-462, Y, -370), V3(-494, Y, -370), C(74, 78, 70))
for i = 0, 3 do put(g, "Grating", CF(-466 - i * 8, Y + 0.14, -370), { solid = false }) end
cage(g, -474, Y + 8.6, -375.1, 0, TEAL, 1.5, 20); cage(g, -488, Y + 8.6, -375.1, 0, TEAL, 0.9, 16)
local p = room(g, Y, D, -530, -390, -494, -350, 14, "steel", { name = "Pumps" })
for i, z in { -357, -365, -375, -383 } do put(g, "Pump", CF(-520, Y, z) * yaw(if i % 2 == 0 then 0 else 180)) end
for _, z in { -357, -365, -375, -383 } do rod(g, V3(-521.3, Y + 6.8, z), V3(-521.3, Y + 6.8, -351), 0.9, M.CorrodedMetal, C(112, 88, 70)) end
put(g, "Console", CF(-505, Y, -387.4), { scale = 0.85 }); put(g, "Fusebox", CF(-513, Y + 1.8, -389.1)); put(g, "Fusebox", CF(-517, Y + 1.8, -389.1)); furn(g, "Locker", CF(-496.6, Y, -354) * yaw(-90)); furn(g, "Locker", CF(-496.6, Y, -356.4) * yaw(-90)); prop(g, "Barrel", CF(-497, Y, -385)); prop(g, "Barrel", CF(-499.4, Y, -386))
bulb(g, -511, Y + 14, -362, 3.4, ORANGE, 1.8, 30); bulb(g, -511, Y + 14, -379, 3.4, TEAL, 1.3, 30)
litter(g, p, rng, { puddle = 5, rubble = 2 })

-- логово кукловода: свод, костровище, стулья в кругу
tunnel(g, "Vault", V3(-440, Y, -388), V3(-440, Y, -412)); cage(g, -435.6, Y + 6, -400, -90, RED, 1.4, 20)
local c = room(g, Y, D, -466, -448, -416, -412, 16, "brick", { name = "Den" })
for _, x in { -456, -426 } do for _, z in { -421, -439 } do part(g, CF(x, Y + 8, z), V3(3, 16, 3), M.Brick, C(126, 82, 66), true); part(g, CF(x, Y + 0.6, z), V3(3.8, 1.2, 3.8), M.Concrete, C(98, 94, 86), true) end end
for i = 0, 5 do local q = i * math.pi / 3; put(g, "Chair", CF(-441 + math.cos(q) * 7, Y, -432 + math.sin(q) * 7) * yaw(math.deg(-q) - 90 + 180)) end
body(g, "NPCModels", "Drifter_Rookie", CF(-450, Y + 0.9, -444) * CFrame.Angles(-math.pi / 2, 0, 0.4)); body(g, "NPCModels", "Bandit_Scout", CF(-424, Y + 0.9, -417) * CFrame.Angles(-math.pi / 2, 0, 2))
put(g, "Gurney", CF(-461, Y, -430) * yaw(8)); put(g, "Bookcase", CF(-446, Y, -446.4)); put(g, "Files", CF(-434, Y, -446)); put(g, "Blackboard", CF(-441, Y + 5, -447.1))
bulb(g, -441, Y + 16, -432, 5, RED, 1.7, 34); cage(g, -465.1, Y + 7, -424, 90, ORANGE, 1.1, 18)
litter(g, c, rng, { paper = 4, rubble = 4, puddle = 2 })

local r = room(g, Y, D, -416, -444, -388, -414, 12, "steel", { name = "HeatPoint" })
put(g, "Generator", CF(-402, Y, -438)); for i = 0, 2 do put(g, "PipeRun", CF(-411 + i * 8, Y + 6, -414.9) * yaw(180)) end; put(g, "PipeRun", CF(-388.9, Y + 5, -428) * yaw(-90)); put(g, "Pump", CF(-400, Y, -420) * yaw(180)); put(g, "Fusebox", CF(-388.9, Y + 1.8, -436) * yaw(-90))
prop(g, "Barrel", CF(-413, Y, -441)); prop(g, "Barrel", CF(-410.8, Y, -441.6)); bulb(g, -402, Y + 12, -429, 3, ORANGE, 1.7, 28)
litter(g, r, rng, { puddle = 2, rubble = 1 })

shift("InstituteCollector", "Quest_col_flashdrive", CF(-407.4, Y + 3.1, -353.2))
shift("InstituteCollector", "Loot_col_pioneer_stash", CF(-395, Y, -365.6) * yaw(-90))
shift("InstituteCollector", "MutantSpawn_ColPuppeteer", CF(-441, Y + 1.7, -432))
shift("InstituteCollector", "Shelter_InstituteCollector", CF(-459, Y + 8, -374), V3(148, 24, 152))
region("Region_InstituteCollector", -536, -384, -452, -296, Y - 4, Y + 24)
local G = hooks("InstituteCollector")
copy(G, "Anomaly_inst_acid_01", "Anomaly_col_acid_01", CF(-454, Y + 2.2, -383), { AnomalyId = "col_acid_01", RegionId = "institute_collector", Radius = 5, Damage = 20 })
return #g:GetDescendants()
