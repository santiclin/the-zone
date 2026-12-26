-- ART:far_quests
-- Задания «Затона» и «Радара»: Борода в кубрике «Скадовска», находки и пси-поля перед антенной.
-- Запуск: Edit, world_kit.luau впереди, после zaton.luau и radar.luau. Можно повторять.
local rng = Random.new(2612)

-- Человек: root стоит на полу, остальное на нём
local function person(parent: Instance, look: string, name: string, cf: CFrame, attrs: { [string]: any }): Model
	local src = ASSETS.NPCModels:FindFirstChild(look)
	assert(src, "нет модели " .. look)
	local m = src:Clone() :: any
	m.Name = name
	local root, hum = m.HumanoidRootPart, m:FindFirstChildOfClass("Humanoid")
	m.PrimaryPart = root
	m:PivotTo(cf * CF(0, hum.HipHeight + root.Size.Y / 2, 0) * root.CFrame:ToObjectSpace(m:GetPivot()))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.Massless = d == root, d == root, d ~= root end
	end
	root.Transparency = 1
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	m:SetAttribute("FloorY", cf.Position.Y)
	m:SetAttribute("Gait", "Calm")
	for k, v in attrs do m:SetAttribute(k, v) end
	m.Parent = parent
	m:AddTag("Zone_Actor")
	return m
end
-- пол под точкой: палуба, доски или земля
local function floorAt(p: Vector3): Vector3
	local hit = workspace:Raycast(p + V3(0, 2, 0), V3(0, -14, 0))
	assert(hit, "нет пола под точкой " .. tostring(p))
	return hit.Position
end
local function stand(p: Vector3, deg: number): CFrame return CF(floorAt(p)) * yaw(deg) end
-- находка: образец с карты под новым именем
local function find(parent: Instance, from: string, name: string, cf: CFrame, id: string, region: string, label: string, act: string, quest: string)
	return copy(parent, from, name, cf, { ObjectiveId = id, RegionId = region, DisplayName = label, InteractionText = act, QuestId = quest })
end
-- положить находку на то, что под ней: стол, ящик, тумба
local function rest(m: Instance)
	local cf, size = (m :: Model):GetBoundingBox()
	local skip = RaycastParams.new()
	skip.FilterDescendantsInstances = { m }
	local hit = workspace:Raycast(cf.Position + V3(0, 1, 0), V3(0, -6, 0), skip)
	assert(hit, "под находкой пусто: " .. m.Name);
	(m :: Model):PivotTo((m :: Model):GetPivot() + V3(0, hit.Position.Y + size.Y / 2 - cf.Position.Y, 0))
end
-- брошенная стоянка: потухший костёр, брёвна, лежанки, ящик. Возвращает точку для находки.
local function deadCamp(parent: Instance, x: number, z: number, turn: number): CFrame
	local c = CF(x, ground(x, z), z) * yaw(turn)
	local function at(dx: number, dz: number, deg: number): CFrame
		local p = (c * CF(dx, 0, dz)).Position
		return CF(p.X, ground(p.X, p.Z), p.Z) * yaw(turn + deg)
	end
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		local p = at(math.cos(a) * 1.5, math.sin(a) * 1.5, i * 50)
		part(parent, p * CF(0, 0.15, 0) * CFrame.Angles(i * 1.3, i * 0.7, i * 2.1), V3(0.7 + i % 3 * 0.12, 0.6, 0.55 + i % 2 * 0.15), M.Slate, C(74, 70, 66), false)
	end
	for i = 0, 2 do part(parent, at(0, 0, i * 62) * CF(0, 0.3, 0), V3(0.35, 0.35, 2.2), M.Wood, C(28, 25, 23), false) end
	furn(parent, "Log", at(0, 5, 6), { scale = 1.1 })
	furn(parent, "Log", at(-5.4, 0, 84), { scale = 1 })
	for _, q in { { 6, -2.4, 82 }, { 6.4, 1.8, 97 } } do
		local flat = at(q[1], q[2], q[3])
		local _, _, up = ground(flat.X, flat.Z)
		local b = CFrame.fromMatrix(flat.Position, up:Cross(-flat.LookVector).Unit, up)
		part(parent, b * CF(0, 0.12, 0), V3(2.4, 0.24, 5.6), M.Fabric, C(76, 78, 58), false)
		part(parent, b * CF(0, 0.4, -2.2), V3(2, 0.5, 1), M.Fabric, C(92, 88, 70), false)
	end
	prop(parent, "ArmyCrate", at(1.4, -5.6, 12), C(86, 92, 70))
	prop(parent, "Backpack", at(3.4, -5, -30))
	return at(-1.4, 5, 0)
end

-- 1. «Затон»
do
	local ID = "zaton"
	local R = WORLD.Regions.Zaton
	local Q = fresh(R, "QuestHooks")
	local ship = CF(376, 3.6, -1405) * yaw(-90) * CFrame.Angles(0, 0, math.rad(1.2))
	local c = ship * CF(41, 15, 0)
	local HOST = "Trader_Skadovsk"
	-- стол отодвинут от борта, хозяин за ним, полка у него под рукой
	local host = person(Q, "Drifter_Skipper", HOST, stand((c * CF(-2, 0.3, -3.4)).Position, 180), {
		TraderId = "trader_skadovsk", DisplayName = "Борода", Faction = "Drifters", RegionId = ID,
		InventoryPool = "skadovsk_supply", BuyMultiplier = 1.2, SellMultiplier = 0.5, CanRepair = true,
	})
	host:AddTag("Zone_Trader")
	for i, p in { { -2, -3.6, -90, "Work", 22 }, { 3.4, 4.4, 90, "Think", 10 }, { -7, 4.6, 90, "Work", 14 }, { -10.5, -7, -90, "Think", 12 } } do
		mark(Q, "Zone_ActorPost", HOST .. "_" .. i, stand((c * CF(p[1], 0.3, p[2])).Position, p[3]), V3(1, 0.2, 1), { Actor = HOST, Order = i, Act = p[4], Stay = p[5] })
	end
	-- постояльцы: один у койки, другой курит на палубе
	person(Q, "Drifter_Leather", "SkadovskGuest_1", stand((c * CF(8.6, 0.3, -1.4)).Position, 40), { ZoneAct = "Think" })
	person(Q, "Drifter_Vest", "SkadovskGuest_2", stand((ship * CF(8, 15.2, 9.4)).Position, 0), {})
	-- накладная: планшет на ящике перед рубкой баржи
	local barge = CF(500, 0, -1312) * yaw(14)
	local spot = floorAt((barge * CF(19, 14, 3)).Position)
	local box = furn(Q, "Pallets", CF(spot) * yaw(20), { scale = 0.7 })
	local top = box:GetPivot().Position.Y
	for _, d in box:GetDescendants() do if d:IsA("BasePart") then top = math.max(top, d.Position.Y + d.Size.Y / 2) end end
	find(Q, "Quest_depot_logbook", "Quest_barge_manifest", CF(spot.X, top + 0.25, spot.Z) * yaw(-30), "find_barge_manifest", ID, "Накладная баржи", "Забрать накладную", "side_zaton_barge")
	-- стоянка вахтенных на северном берегу
	local p = deadCamp(Q, 536, -1552, 30)
	find(Q, "Quest_ural_pda", "Quest_watch_pda", p * CF(0, 1.9, 0), "find_watch_pda", ID, "КПК Гребня", "Подобрать КПК", "side_zaton_watch")
end
task.wait()

-- 2. «Радар»
do
	local ID, Y = "radar", 24
	local R = WORLD.Regions.Radar
	local Q = fresh(R, "QuestHooks")
	local p = deadCamp(Q, -520, -1128, -20)
	find(Q, "Quest_for_drifter_beacon", "Quest_group_recorder", p * CF(0, 1.9, 0), "find_group_recorder", ID, "Рация группы Лося", "Прослушать запись", "side_radar_group")
	-- пульт на столе аппаратной, рубильник на стене щитовой, журнал в казарме
	local hall = CF(-545, Y, -1262)
	rest(find(Q, "Quest_hologram_choice", "Quest_radar_console", hall * CF(-1, 4, 0.6) * yaw(172), "stop_radar_console", ID, "Пульт антенны", "Остановить передачу", "side_radar_burner"))
	local feeder = CF(-478, Y, -1296)
	part(Q, feeder * CF(3.6, 1.7, -4.2), V3(2, 3.4, 1.9), M.CorrodedMetal, C(118, 96, 78)).Name = "FeederBox"
	part(Q, feeder * CF(3.6, 1.8, -3.22), V3(1.6, 2.6, 0.1), M.Metal, C(96, 104, 98), false)
	rest(find(Q, "Quest_gamma_lever", "Quest_radar_feeder", feeder * CF(3.6, 4, -4.2), "cut_radar_feeder", ID, "Рубильник питания антенны", "Обесточить антенну", "side_radar_burner"))
	local barracks = CF(-438, Y, -1252) * yaw(-90)
	rest(find(Q, "Quest_depot_logbook", "Quest_radar_roster", barracks * CF(-14, 4, -6), "find_radar_roster", ID, "Ротный журнал", "Забрать журнал", "side_radar_roster"))
	-- пси-поля: гаснут, когда игрок снимет питание. Между двумя у щитовой остаётся просвет.
	for i, f in { { -501, -1276, 17 }, { -460, -1277, 17 }, { -541, -1229, 15 }, { -492, -1222, 14 } } do
		local id = "radar_field_" .. i
		copy(Q, "Anomaly_prip_psi_01", "Anomaly_" .. id, CF(f[1], ground(f[1], f[2]) + 2.2, f[2]), {
			AnomalyId = id, RegionId = ID, Radius = f[3], Damage = 10, ArtifactSpawnChance = 0, ArtifactTier = 4, QuietAfter = "cut_radar_feeder",
		})
	end
	local old = R.GameplayHooks:FindFirstChild("Anomaly_radar_psi_01")
	if old then old:SetAttribute("QuietAfter", "cut_radar_feeder") end
end
local n = 0
for _, r in { "Zaton", "Radar" } do n += #WORLD.Regions[r].QuestHooks:GetChildren() end
return "Задания: меток и моделей " .. n
