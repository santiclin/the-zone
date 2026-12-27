-- ART:under_depth
-- Объект «Глубина» под заводом: тамбур, коридор, санпропускник, генераторная, архив, препараторская, зал колб, хранилище
-- артефактов, лаборатория анализов, вычислительный центр, пульт с сейфом. Запуск: world_kit + lab_kit + этот скрипт.
local Y = -74.2
local g = clean("UndergroundLab")
local rng = Random.new(440)
local D = {
	door(440, -648, "z", "gate"), door(440, -696, "z", "frame", { w = 7 }),
	door(434, -658, "x", "steel", { flip = true }), door(446, -660, "x", "steel"), door(434, -682, "x", "steel", { flip = true }), door(446, -684, "x", "steel"),
	door(440, -748, "z", "gate", { flip = true }), door(468, -722, "x", "steel"), door(424, -760, "x", "steel", { flip = true }), door(456, -760, "x", "steel"),
}
for _, d in D do doorway(g, d, Y) end

-- тамбур: люк наверх, шлагбаум из мешков, пост охраны
local a = room(g, Y, D, 426, -648, 454, -622, 13, "concrete", { name = "Airlock" })
furn(g, "Sandbags", CF(431, Y, -640) * yaw(0)); furn(g, "Sandbags", CF(449, Y, -640) * yaw(0))
furn(g, "Locker", CF(428.6, Y, -630) * yaw(90)); furn(g, "Locker", CF(428.6, Y, -627.6) * yaw(90))
put(g, "Office", CF(449.5, Y, -627) * yaw(180)); put(g, "Chair", CF(449.5, Y, -623.6) * yaw(200)); put(g, "Fusebox", CF(453.1, Y + 1.6, -635) * yaw(-90))
plate(g, "ОБЪЕКТ «ГЛУБИНА»", CF(440, Y + 11.2, -646.9), 13, 1.6, C(150, 132, 74), C(28, 26, 22)); plate(g, "ВХОД ТОЛЬКО ПО ПРОПУСКАМ ФОРМЫ 1", CF(431, Y + 7, -647), 6, 1.2)
bulb(g, 440, Y + 13, -634, 3.4, WARM, 1.9, 30); cage(g, 445.6, Y + 10.4, -647.1, 0, RED, 1.1, 16)
litter(g, a, rng, { rubble = 2, paper = 1, puddle = 1 })

-- коридор: трубы, каталки, перевёрнутая мебель
local c = room(g, Y, D, 434, -696, 446, -648, 11, "tile", { name = "Corridor" })
for i, z in { -654, -667, -680, -691 } do tube(g, 440, Y + 11, z, if i == 3 then RED else COLD, if i == 3 then 1.3 else 1.7, 26, 90, i == 2) end
put(g, "Gurney", CF(436.6, Y, -670) * yaw(6)); put(g, "PipeRun", CF(445.2, Y + 7.6, -672) * yaw(-90)); furn(g, "Rubble", CF(444, Y - 0.1, -692), { scale = 0.5, solid = false })
plate(g, "САНПРОПУСКНИК", CF(434.95, Y + 9, -658) * yaw(90), 4.6, 0.9); plate(g, "ДИЗЕЛЬНАЯ", CF(445.05, Y + 9, -660) * yaw(-90), 4, 0.9)
plate(g, "АРХИВ", CF(434.95, Y + 9, -682) * yaw(90), 3, 0.9); plate(g, "ПРЕПАРАТОРСКАЯ", CF(445.05, Y + 9, -684) * yaw(-90), 4.6, 0.9)
litter(g, c, rng, { paper = 2, puddle = 2, shard = 16, rubble = 1 })

-- санпропускник: шкафчики, скамья, душевые
local s = room(g, Y, D, 408, -670, 434, -648, 10, "tile", { name = "Showers" })
for i = 0, 5 do furn(g, "Locker", CF(411 + i * 2.35, Y, -650) * yaw(180)) end
den(g, "Bench", CF(417, Y, -655)); den(g, "Bench", CF(425, Y, -655.4) * yaw(5))
for i = 0, 3 do
	local x = 411.5 + i * 5
	part(g, CF(x + 2.5, Y + 3.6, -666.6), V3(0.3, 7.2, 5), M.CeramicTiles, C(150, 164, 156), true)
	rod(g, V3(x, Y + 3, -669), V3(x, Y + 8.4, -669), 0.18, M.CorrodedMetal, C(120, 88, 66)); rod(g, V3(x, Y + 8.4, -669), V3(x, Y + 8.2, -667), 0.18, M.CorrodedMetal, C(120, 88, 66))
	part(g, CF(x, Y + 8.1, -667), V3(0.7, 0.16, 0.7), M.Metal, C(150, 150, 146), false)
	part(g, CF(x, Y + 0.04, -667), V3(1, 0.06, 1), M.DiamondPlate, C(50, 50, 48), false)
end
tube(g, 421, Y + 10, -659, TEAL, 1.6, 28)
litter(g, s, rng, { puddle = 3, shard = 14, liquid = C(40, 52, 46) })

-- дизельная
local d = room(g, Y, D, 446, -672, 480, -648, 13, "steel", { name = "Generator" })
put(g, "Generator", CF(464, Y, -655.5) * yaw(0)); put(g, "Generator", CF(464, Y, -665.5) * yaw(0), { tint = { Metal_g = C(104, 96, 78) } })
put(g, "Fusebox", CF(479, Y + 1.8, -656) * yaw(-90)); put(g, "Fusebox", CF(479, Y + 1.8, -661) * yaw(-90)); put(g, "PipeRun", CF(456, Y + 8, -671.1)); put(g, "PipeRun", CF(464, Y + 8, -671.1))
for i, q in { { 474, -669 }, { 476.4, -668.6 }, { 475, -666.4 }, { 449, -650 } } do prop(g, "Barrel", CF(q[1], Y, q[2]) * yaw(i * 50), if i == 2 then C(120, 60, 46) else C(84, 96, 82)) end
prop(g, "Transformer", CF(474, Y, -651.4)); plate(g, "НЕ ВКЛЮЧАТЬ! РАБОТАЮТ ЛЮДИ", CF(478.95, Y + 7.6, -658.5) * yaw(-90), 5, 1.2, C(196, 186, 160), C(140, 30, 24))
bulb(g, 464, Y + 13, -660.5, 3, ORANGE, 2, 34)
litter(g, d, rng, { puddle = 3, liquid = C(24, 20, 16), rubble = 1 })

-- архив
local ar = room(g, Y, D, 408, -696, 434, -670, 10, "office", { name = "Archive" })
for i = 0, 3 do put(g, "Bookcase", CF(411.8 + i * 5.2, Y, -694.4)) end
for i = 0, 2 do put(g, "Bookcase", CF(409.6, Y, -689 + i * 5.3) * yaw(90)) end
put(g, "Bookcase", CF(421, Y, -684.5) * yaw(180)); put(g, "Bookcase", CF(421, Y, -682.9))
put(g, "Office", CF(415, Y, -675) * yaw(180)); put(g, "Chair", CF(415, Y, -672) * yaw(190)); for i = 0, 3 do put(g, "Files", CF(424 + i * 2, Y, -671.9) * yaw(180)) end
put(g, "Terminal", CF(412.6, Y + 3, -675) * yaw(180), { scale = 0.9 }); den(g, "BookPile", CF(428, Y, -690) * yaw(30))
bulb(g, 419, Y + 10, -677, 2.6, WARM, 1.7, 26); tube(g, 418, Y + 10, -689, WARM, 1, 22, 0)
litter(g, ar, rng, { paper = 5 })

-- препараторская: микроскопы, холодильный шкаф, стол с образцом
local p = room(g, Y, D, 446, -696, 480, -672, 11, "lab", { name = "Prep" })
put(g, "LabBench", CF(455, Y, -674.5) * yaw(180)); put(g, "Glassware", CF(456.6, Y + 3.1, -675.2) * yaw(180)); put(g, "Microscope", CF(453, Y + 3.1, -675.4) * yaw(170))
put(g, "LabBench", CF(464, Y, -674.5) * yaw(180)); put(g, "Scope", CF(462, Y + 3.1, -675) * yaw(180)); put(g, "Microscope", CF(465, Y + 3.1, -675.5) * yaw(200)); put(g, "Glassware", CF(467, Y + 3.1, -675) * yaw(180), { scale = 0.7 })
put(g, "MedCabinet", CF(473, Y, -674) * yaw(180)); put(g, "MedCabinet", CF(477.4, Y, -674) * yaw(180)); put(g, "FumeHood", CF(477.6, Y, -682) * yaw(-90)); put(g, "FumeHood", CF(477.6, Y, -688.4) * yaw(-90))
put(g, "OpTable", CF(462, Y, -686) * yaw(90)); body(g, "MutantModels", "Gnawer", CF(462, Y + 4, -686) * CFrame.Angles(0, 1.5, 0) * CFrame.Angles(0, 0, math.pi * 0.94), 0.95); put(g, "OpLamp", CF(462, Y + 8.6, -686))
put(g, "Shelving", CF(452, Y, -693.9)); put(g, "Shelving", CF(470, Y, -693.9)); put(g, "Gurney", CF(454, Y, -688) * yaw(-70))
local op = part(g, CF(462, Y + 8.4, -686), V3(0.4, 0.1, 0.4), M.Neon, COLD, false); op.Transparency = 1; light(op, COLD, 1.8, 20)
tube(g, 460, Y + 11, -678, COLD, 1.5, 26); tube(g, 474, Y + 11, -685, COLD, 1.2, 22, 90)
litter(g, p, rng, { paper = 2, puddle = 1, shard = 8, liquid = C(60, 26, 20) })

-- зал колб
local h = room(g, Y, D, 412, -748, 468, -696, 20, "tile", { name = "VatHall" })
for i, z in { -704, -715, -729, -740 } do
	for _, side in { -1, 1 } do
		local x = 440 + side * 20
		local broken = (i == 2 and side == 1) or (i == 3 and side == -1)
		put(g, if broken then "VatBroken" else "Vat", CF(x, Y, z) * yaw(-side * 90))
		if not broken then
			local who = ({ "Crawler", "Shade", "Gnawer", "Crawler" })[i]
			body(g, "MutantModels", who, CF(x, Y + 5.2, z) * yaw(-side * 90) * (if who == "Gnawer" then CFrame.Angles(1.3, 0, 0) else CFrame.identity), if who == "Gnawer" then 0.75 else 0.85, C(150, 170, 130))
			local glow = part(g, CF(x, Y + 2.4, z), V3(3, 0.2, 3), M.Neon, C(120, 176, 104), false)
			glow.Name, glow.CastShadow, glow.Transparency = "VatGlow", false, 0.6
			light(glow, C(150, 214, 130), 1.5, 18, 0.15)
		end
		rod(g, V3(x, Y + 13.4, z), V3(440 + side * 27, Y + 17, z), 0.9, M.CorrodedMetal, C(112, 88, 70))
	end
end
-- середина зала: сток с решёткой, над ним аномалия; пульты наблюдения по краям
for i = -2, 1 do put(g, "Grating", CF(440, Y + 0.12, -720 + i * 4), { solid = false }) end
put(g, "Console", CF(431, Y, -701) * yaw(20), { scale = 0.8 }); put(g, "Console", CF(449.5, Y, -742.5) * yaw(200), { scale = 0.8 })
for _, z in { -706, -722, -738 } do bulb(g, 440, Y + 20, z, 4, if z == -722 then ACID else TEAL, 1.7, 34) end
for _, x in { 414, 466 } do put(g, "Duct", CF(x, Y + 16, -712) * yaw(90), { scale = 1.4 }); put(g, "Duct", CF(x, Y + 16, -723) * yaw(90), { scale = 1.4 }); put(g, "Duct", CF(x, Y + 16, -734) * yaw(90), { scale = 1.4 }) end
plate(g, "СЕКТОР Б. БИОМАТЕРИАЛ", CF(440, Y + 11.6, -697), 12, 1.6, C(150, 132, 74), C(28, 26, 22))
litter(g, h, rng, { puddle = 5, liquid = C(66, 88, 44), shard = 30, rubble = 3, paper = 1 })

-- хранилище артефактов: пьедесталы под колпаками
local st = room(g, Y, D, 468, -736, 492, -708, 11, "steel", { name = "ArtifactStore" })
local arts = game.ReplicatedStorage.Zone.WorldAssets.Artifacts
for i, q in { { 474, -712.5, "art_moonglass" }, { 484, -712.5, "art_battery" }, { 488, -722, "art_soul" }, { 484, -731.5, "art_twist" }, { 474, -731.5, "art_bubble" } } do
	local cf = CF(q[1] :: number, Y, q[2] :: number)
	put(g, "Pedestal", cf * yaw(({ 0, 0, -90, 180, 180 })[i]))
	local art = arts[q[3] :: string]:Clone() :: Model
	art.Name = "Exhibit"
	for _, x in art:GetDescendants() do
		if x:IsA("BasePart") then x.Anchored, x.CanCollide, x.CanTouch, x.CanQuery = true, false, false, false elseif x:IsA("Light") or x:IsA("ParticleEmitter") or x:IsA("LuaSourceContainer") then x:Destroy() end
	end
	art:PivotTo(cf * CF(0, 4.1, 0)); art.Parent = g
	local e = part(g, cf * CF(0, 3.5, 0), V3(0.5, 0.1, 0.5), M.Neon, C(140, 200, 210), false); e.CastShadow = false; light(e, C(150, 210, 220), 1.2, 11, 0.1)
end
put(g, "Mainframe", CF(490, Y, -714) * yaw(-90), { scale = 0.9 }); put(g, "Safe", CF(490, Y, -729.6) * yaw(-90)); tube(g, 479, Y + 11, -722, COLD, 0.9, 24)
plate(g, "ОБРАЗЦЫ. БЕЗ КОНТЕЙНЕРА НЕ ВЫНОСИТЬ", CF(467.1, Y + 9.6, -722) * yaw(-90), 7, 1)

-- лаборатория анализов
local an = room(g, Y, D, 392, -776, 424, -748, 11, "lab", { name = "Analysis" })
for i, x in { 398, 407.6, 417.2 } do put(g, "LabBench", CF(x, Y, -750.6) * yaw(180)); put(g, (({ "Glassware", "Scope", "Microscope" })[i]), CF(x - 1, Y + 3.1, -751.2) * yaw(180)) end
put(g, "LabBench", CF(402, Y, -763)); put(g, "LabBench", CF(402, Y, -765.9) * yaw(180)); put(g, "Glassware", CF(400.5, Y + 3.1, -762.6)); put(g, "Glassware", CF(403.6, Y + 3.1, -766.3) * yaw(180)); put(g, "Microscope", CF(404.6, Y + 3.1, -762.4)); put(g, "Chair", CF(403, Y, -759.4) * yaw(170)); put(g, "Chair", CF(411.6, Y, -757) * yaw(30))
put(g, "Blackboard", CF(393, Y + 3.6, -760) * yaw(90)); put(g, "Bookcase", CF(394, Y, -768.6) * yaw(90)); put(g, "FumeHood", CF(400, Y, -773.6)); put(g, "MedCabinet", CF(406, Y, -774.2)); put(g, "Shelving", CF(413, Y, -774)); put(g, "Files", CF(419, Y, -773.8))
tube(g, 402, Y + 11, -756, COLD, 1.6, 28); tube(g, 414, Y + 11, -767, COLD, 1.3, 26, 90)
litter(g, an, rng, { paper = 4, shard = 6, puddle = 1 })

-- вычислительный центр
local vc = room(g, Y, D, 456, -776, 488, -748, 11, "lab", { name = "Computers" })
for i = 0, 4 do put(g, "Mainframe", CF(461 + i * 4.6, Y, -774)) end
for i = 0, 3 do put(g, "Mainframe", CF(463 + i * 4.6, Y, -749.9) * yaw(180)) end
put(g, "Office", CF(480, Y, -761) * yaw(-90)); put(g, "Chair", CF(477, Y, -761) * yaw(80)); put(g, "Terminal", CF(480, Y + 3, -762.6) * yaw(-90), { scale = 0.9 }); put(g, "Console", CF(468, Y, -762) * yaw(90), { scale = 0.8 })
put(g, "Fusebox", CF(487.1, Y + 1.8, -768) * yaw(-90)); tube(g, 468, Y + 11, -756, COLD, 1.2, 26, 0); tube(g, 474, Y + 11, -768, TEAL, 1.3, 26, 0)
litter(g, vc, rng, { paper = 3, puddle = 1 })

-- пульт: документы на столе начальника, сейф
local k = room(g, Y, D, 424, -784, 456, -748, 13, "concrete", { name = "Control" })
put(g, "Office", CF(440, Y, -768) * yaw(0)); put(g, "Chair", CF(440.4, Y, -771) * yaw(10)); put(g, "Console", CF(433, Y, -781)); put(g, "Console", CF(443, Y, -781)); put(g, "Mainframe", CF(426.4, Y, -774) * yaw(90)); put(g, "Mainframe", CF(426.4, Y, -769.4) * yaw(90))
put(g, "Files", CF(453.6, Y, -774) * yaw(-90)); put(g, "Files", CF(453.6, Y, -776) * yaw(-90)); put(g, "Bookcase", CF(453.9, Y, -770) * yaw(-90)); put(g, "Blackboard", CF(425, Y + 3.8, -764.6) * yaw(90), { scale = 0.9 })
bulb(g, 440, Y + 13, -766, 3.6, WARM, 1.9, 32); tube(g, 440, Y + 13, -754, RED, 1.2, 24)
plate(g, "ПУЛЬТ. НАЧАЛЬНИК СМЕНЫ", CF(440, Y + 11.4, -748.95) * yaw(180), 9, 1.2)
litter(g, k, rng, { paper = 4, rubble = 2, puddle = 1 })

shift("UndergroundLab", "Quest_lab_depth_docs", CF(439.4, Y + 3.2, -767.6))
shift("UndergroundLab", "Loot_lab_safe_01", CF(452.8, Y, -780))
shift("UndergroundLab", "Shelter_UndergroundLab", CF(442, Y + 10, -703), V3(104, 24, 166))
shift("UndergroundLab", "MutantSpawn_LabShade", CF(436, Y + 1.7, -757))
region("Region_UndergroundLab", 390, 494, -788, -618, Y - 4, Y + 24)
return #g:GetDescendants()
