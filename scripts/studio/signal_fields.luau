-- ART:signal_fields
-- «Чужая азбука» и «Выжигатель»: радиоузел на сцене ДК в Припяти, пришедший на сигнал патруль Хора,
-- пси-поле над всей ЧАЭС, которое гаснет вместе с антенной. Запуск: Edit, world_kit.luau и lab_kit.luau впереди. Можно повторять.
local P = WORLD.Regions.ResidentialDistrict
local G, H = fresh(P.Architecture, "RadioNode"), fresh(P.GameplayHooks, "RadioNode")
local S = 24.9 -- пол сцены
local STEEL = { Metal = C(104, 116, 108) }
put(G, "Mainframe", CF(228.8, S, -1158) * yaw(90)); put(G, "Mainframe", CF(228.8, S, -1163) * yaw(90)); put(G, "Console", CF(231, S, -1153) * yaw(90)); put(G, "Generator", CF(230.6, S, -1138) * yaw(90), { scale = 0.8 })
furn(G, "Relay", CF(228.4, S, -1143) * yaw(90)); put(G, "Chair", CF(234.4, S, -1153) * yaw(-80)); put(G, "Files", CF(228.6, S, -1133) * yaw(90), { tint = STEEL }); put(G, "PaperSpill", CF(233.6, S, -1159) * yaw(30))
for i = 0, 2 do rod(G, V3(232.2 + i * 0.3, S + 0.12, -1140), V3(232.2 + i * 0.3, S + 0.12, -1158), 0.22, M.Rubber, C(34, 34, 32)) end
cage(G, 226.9, S + 9, -1153, 90, TEAL, 1.6, 26); cage(G, 226.9, S + 9, -1138, 90, WARM, 1, 20)
plate(G, "УЗЕЛ СВЯЗИ", CF(226.9, S + 7.2, -1160.5) * yaw(90), 6, 1.1, C(64, 74, 62), C(220, 212, 180))
local q = copy(H, "Quest_swamp_eco_beacon", "Quest_test_decoder", CF(232.2, S + 3.8, -1153), { ObjectiveId = "test_decoder", RegionId = "residential_district", QuestId = "story_08_decoder", DisplayName = "Радиоузел", InteractionText = "Подключить декодер" })
for _, d in q:GetDescendants() do
	if d:IsA("BasePart") then d.Transparency, d.CanCollide, d.CastShadow = 1, false, false elseif d:IsA("Light") or d:IsA("ParticleEmitter") then d.Enabled = false end
end
mark(H, "Zone_NpcSpawn", "NpcSpawn_pripyat_echo", CF(244, ground(244, -1088) + 2, -1088), V3(2, 1, 2), {
	SpawnId = "pripyat_echo", RegionId = "residential_district", Faction = "Choir", NpcArchetype = "military_patrol", Count = 3, PatrolRadius = 10, PatrolRouteId = "",
	RespawnSeconds = 900, DangerTier = 4, WakeAfter = "test_decoder", Assault = true, Garrison = "pripyat_echo",
})

-- ЧАЭС: наружное поле предупреждает, внутреннее не пускает
local N = WORLD.Regions.CentralZone
local F, A = fresh(N.GameplayHooks, "BurnerField"), fresh(N.Architecture, "BurnerSigns")
for i, f in { { 252, 34 }, { 212, 170 } } do
	local a = mark(F, "Zone_Anomaly", "Anomaly_npp_field_" .. i, CF(0, 28, -1420), V3(1, 1, 1), {
		AnomalyId = "npp_field_" .. i, AnomalyType = "Psi", RegionId = "central_zone", Radius = f[1], Damage = f[2], TriggerCooldown = 3,
		ArtifactSpawnChance = 0, ArtifactTier = 5, IsActive = true, LastTriggeredAt = 0, QuietAfter = "cut_radar_feeder",
	})
	a.CanQuery = false
end
-- щиты там, где дороги входят в поле
for _, s in { { 53, -1166, -6 }, { -44, -1160, 8 } } do
	local b = CF(s[1], ground(s[1], s[2]), s[2]) * yaw(s[3])
	for _, x in { -2.6, 2.6 } do part(A, b * CF(x, 2.6, 0), V3(0.4, 6.4, 0.4), M.Wood, C(86, 74, 60), true) end
	plate(A, "СТОЙ! ПСИ-ПОЛЕ", b * CF(0, 5.2, 0.28), 6.4, 1.3, C(150, 40, 32), C(232, 222, 196))
	plate(A, "Держит антенна «Радара»", b * CF(0, 3.9, 0.28), 6.4, 0.9, C(196, 184, 150), C(40, 34, 28))
end
return "Радиоузел: " .. #G:GetDescendants()
