--!strict
-- Только Studio: отладочный полигон (если на карте нет маркеров) и чат-команды.
-- Полигон строится в Workspace.ZoneDev далеко от мира Неона и использует те же теги, что и карта.

local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Zone.Shared
local Config = require(Shared.Config)
local Tags = require(Shared.Tags)
local Items = require(Shared.Items)

local DevService = {}

local ORIGIN = Vector3.new(3000, 0, 3000)
local folder: Folder? = nil

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = folder
	return p
end

local function tag(inst: Instance, tagName: string, attrs: { [string]: any })
	for k, v in attrs do
		inst:SetAttribute(k, v)
	end
	CollectionService:AddTag(inst, tagName)
end

local function at(x: number, y: number, z: number): Vector3
	return ORIGIN + Vector3.new(x, y, z)
end

local function marker(name: string, pos: Vector3): Part
	return part({
		Name = name,
		Size = Vector3.new(1, 1, 1),
		Position = pos,
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	})
end

local function volume(name: string, pos: Vector3, size: Vector3, color: Color3, visible: boolean): Part
	return part({
		Name = name,
		Size = size,
		Position = pos,
		Transparency = if visible then 0.9 else 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = true,
		CastShadow = false,
		Color = color,
		Material = Enum.Material.ForceField,
	})
end

local function npcDummy(name: string, pos: Vector3, color: Color3): Model
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 5, 1.2)
	root.Color = color
	root.Anchored = true
	root.CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0))
	root.Parent = model
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.2, 1.2, 1.2)
	head.Color = Color3.fromRGB(220, 190, 160)
	head.Anchored = true
	head.CFrame = root.CFrame * CFrame.new(0, 3.1, 0)
	head.Parent = model
	local humanoid = Instance.new("Humanoid")
	humanoid.DisplayName = name
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Parent = model
	model.PrimaryPart = root
	model.Parent = folder
	return model
end

local function hasWorldMarkers(): boolean
	for _, inst in CollectionService:GetTagged(Tags.PlayerSpawn) do
		if inst:IsDescendantOf(Workspace) then
			return true
		end
	end
	return false
end

local function anomaly(name: string, typ: string, pos: Vector3, color: Color3, radius: number, chance: number)
	local core = part({
		Name = name,
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2, 2, 2),
		Position = pos,
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.3,
		CanCollide = false,
		CanQuery = false,
	})
	local ring = part({
		Name = name .. "_Ring",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, radius * 2, radius * 2),
		CFrame = CFrame.new(pos.X, 0.15, pos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.75,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	})
	ring:SetAttribute("Decor", true)
	tag(core, Tags.Anomaly, {
		AnomalyId = name,
		AnomalyType = typ,
		Radius = radius,
		ArtifactSpawnChance = chance,
		ArtifactTier = 2,
	})
end

-- Построить отладочный полигон с полным набором механик.
function DevService.buildTestMap()
	local f = Instance.new("Folder")
	f.Name = "ZoneDev"
	f.Parent = Workspace
	folder = f
	CollectionService:AddTag(f, Tags.Dev)

	-- земля и дорога к депо
	part({
		Name = "Ground",
		Size = Vector3.new(600, 2, 600),
		Position = at(0, -1, 0),
		Color = Color3.fromRGB(78, 84, 62),
		Material = Enum.Material.Grass,
	})
	part({
		Name = "Road",
		Size = Vector3.new(16, 0.2, 260),
		Position = at(0, 0.1, -150),
		Color = Color3.fromRGB(90, 80, 70),
		Material = Enum.Material.Ground,
	})

	-- лагерь
	tag(
		volume("SafeZone_Village", at(0, 10, 0), Vector3.new(90, 30, 90), Color3.fromRGB(80, 200, 120), false),
		Tags.SafeZone,
		{
			ZoneId = "safe_dev_village",
			RegionId = "drifters_camp",
			DisplayName = "Лагерь бродяг",
			HealPerSec = 0.5,
			RadClearPerSec = 3,
			DisableCombat = true,
			BlowoutShelter = false,
		}
	)
	tag(
		volume("Region_Village", at(0, 20, 0), Vector3.new(160, 60, 160), Color3.new(1, 1, 1), false),
		Tags.RegionVolume,
		{
			RegionId = "drifters_camp",
			DisplayName = "Лагерь бродяг",
			DangerTier = 0,
		}
	)
	tag(marker("Spawn_Village", at(0, 1, 10)), Tags.PlayerSpawn, {
		SpawnId = "dev_village",
		RegionId = "drifters_camp",
		IsDefault = true,
		FacingYaw = 180,
	})

	-- бункер-укрытие
	local concrete = Color3.fromRGB(110, 110, 105)
	local function wall(name: string, size: Vector3, pos: Vector3)
		part({ Name = name, Size = size, Position = pos, Color = concrete, Material = Enum.Material.Concrete })
	end
	wall("BunkerRoof", Vector3.new(24, 1, 20), at(-30, 9, 20))
	wall("BunkerWallN", Vector3.new(24, 9, 1), at(-30, 4.5, 10))
	wall("BunkerWallS", Vector3.new(24, 9, 1), at(-30, 4.5, 30))
	wall("BunkerWallW", Vector3.new(1, 9, 20), at(-42, 4.5, 20))
	wall("BunkerWallE1", Vector3.new(1, 9, 7), at(-18, 4.5, 13.5))
	wall("BunkerWallE2", Vector3.new(1, 9, 7), at(-18, 4.5, 26.5))
	tag(
		volume("Shelter_Bunker", at(-30, 4.5, 20), Vector3.new(22, 8, 18), Color3.fromRGB(80, 120, 220), true),
		Tags.BlowoutShelter,
		{
			ShelterId = "dev_bunker",
			DisplayName = "Бункер",
		}
	)

	-- костёр
	local fire = part({
		Name = "Campfire",
		Size = Vector3.new(3, 0.6, 3),
		Position = at(8, 0.3, -4),
		Color = Color3.fromRGB(80, 50, 30),
		Material = Enum.Material.Wood,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 150, 60)
	light.Range = 18
	light.Parent = fire
	tag(fire, Tags.Campfire, { CampfireId = "dev_fire", RegionId = "drifters_camp", IsLit = true, WarmthRadius = 16 })

	-- торговцы и квестодатели
	tag(npcDummy("Пидорович", at(-12, 0, -10), Color3.fromRGB(120, 100, 70)), Tags.Trader, {
		TraderId = "trader_yakov",
		DisplayName = "Пидорович",
		Faction = "Drifters",
		InventoryPool = "village_starter",
	})
	tag(npcDummy("Доктор Вельц", at(-22, 0, -24), Color3.fromRGB(90, 170, 190)), Tags.Trader, {
		TraderId = "trader_lab",
		DisplayName = "Доктор Вельц",
		Faction = "Researchers",
		InventoryPool = "research_lab",
	})
	tag(
		npcDummy("Мама македонки", at(14, 0, 12), Color3.fromRGB(200, 200, 200)),
		Tags.QuestGiver,
		{ GiverId = "giver_medic" }
	)
	tag(
		npcDummy("Связист Гена", at(20, 0, -14), Color3.fromRGB(90, 110, 90)),
		Tags.QuestGiver,
		{ GiverId = "giver_tower" }
	)

	-- контейнеры
	tag(
		part({
			Name = "Crate1",
			Size = Vector3.new(3, 2, 2),
			Position = at(26, 1, 26),
			Color = Color3.fromRGB(120, 95, 60),
			Material = Enum.Material.WoodPlanks,
		}),
		Tags.LootContainer,
		{
			ContainerId = "dev_crate_1",
			DisplayName = "Ящик",
			LootTable = "village_basic",
			RespawnSeconds = 120,
		}
	)
	tag(
		part({
			Name = "MedBox",
			Size = Vector3.new(2, 1.5, 1),
			Position = at(16, 0.75, 16),
			Color = Color3.fromRGB(200, 60, 60),
			Material = Enum.Material.Metal,
		}),
		Tags.LootContainer,
		{
			ContainerId = "dev_med",
			DisplayName = "Аптечный шкаф",
			LootTable = "medical_box",
			RespawnSeconds = 180,
		}
	)

	-- аномалии к северо-западу
	anomaly("Thermal_1", "Thermal", at(-80, 1.5, -60), Color3.fromRGB(255, 120, 40), 6, 0.9)
	anomaly("Arc_1", "Arc", at(-100, 1.5, -80), Color3.fromRGB(90, 180, 255), 7, 0.6)
	anomaly("Gravity_1", "Gravity", at(-70, 1.5, -100), Color3.fromRGB(120, 90, 160), 8, 0.6)
	anomaly("Acid_1", "Acid", at(-110, 0.5, -50), Color3.fromRGB(120, 255, 80), 6, 0.6)
	tag(
		volume("RadSpot_1", at(-140, 5, -90), Vector3.new(30, 10, 30), Color3.fromRGB(200, 220, 60), true),
		Tags.RadiationZone,
		{
			ZoneId = "dev_rad",
			RadPerSec = 20,
			FalloffRadius = 15,
			DangerTier = 2,
		}
	)
	tag(marker("ArtifactSpawn_1", at(-140, 1, -90)), Tags.ArtifactSpawn, {
		SpawnId = "dev_art_1",
		AnomalyType = "Gravity",
		Tier = 3,
		RespawnSeconds = 300,
	})

	-- мутанты к востоку
	tag(marker("MutantSpawn_Gnawers", at(110, 1, 20)), Tags.MutantSpawn, {
		SpawnId = "dev_gnawers",
		MutantType = "Gnawer",
		Count = 4,
		RespawnSeconds = 90,
		TerritoryRadius = 30,
	})
	tag(marker("MutantSpawn_Tusker", at(150, 1, 120)), Tags.MutantSpawn, {
		SpawnId = "dev_tusker",
		MutantType = "Tusker",
		Count = 1,
		RespawnSeconds = 240,
		TerritoryRadius = 25,
	})

	-- «депо» с падальщиками на юге
	tag(
		volume("Region_Depot", at(0, 20, -250), Vector3.new(140, 60, 100), Color3.new(1, 1, 1), false),
		Tags.RegionVolume,
		{
			RegionId = "railway_station",
			DisplayName = "Старое депо",
			DangerTier = 1,
		}
	)
	for i = 1, 3 do
		part({
			Name = "Wagon" .. i,
			Size = Vector3.new(10, 8, 30),
			Position = at(-40 + i * 25, 4, -260),
			Color = Color3.fromRGB(100, 60, 50),
			Material = Enum.Material.CorrodedMetal,
		})
	end
	tag(marker("NpcSpawn_Scavengers", at(0, 1, -240)), Tags.NpcSpawn, {
		SpawnId = "dev_scavs",
		Faction = "Scavengers",
		NpcArchetype = "bandit_scout",
		Count = 3,
		RespawnSeconds = 180,
		PatrolRadius = 30,
	})
	tag(
		part({
			Name = "ArmoryCrate",
			Size = Vector3.new(4, 2, 2),
			Position = at(10, 1, -275),
			Color = Color3.fromRGB(70, 80, 60),
			Material = Enum.Material.Metal,
		}),
		Tags.LootContainer,
		{
			ContainerId = "dev_armory",
			DisplayName = "Армейский ящик",
			LootTable = "military_armory",
			RespawnSeconds = 600,
		}
	)

	-- вышка с ретранслятором
	part({
		Name = "TowerLeg",
		Size = Vector3.new(2, 40, 2),
		Position = at(160, 20, -120),
		Color = Color3.fromRGB(140, 60, 50),
		Material = Enum.Material.Metal,
	})
	tag(
		part({
			Name = "RelayBox",
			Size = Vector3.new(2, 2, 1),
			Position = at(158, 1, -120),
			Color = Color3.fromRGB(60, 60, 60),
			Material = Enum.Material.Metal,
		}),
		Tags.QuestObject,
		{
			QuestId = "story_05_signal",
			ObjectiveId = "tower_relay",
			ObjectType = "Radio",
			DisplayName = "Ретранслятор",
			InteractionText = "Починить",
		}
	)

	-- точки событий
	tag(marker("EventPoint_1", at(80, 1, -80)), Tags.EventPoint, { EventPointId = "dev_ev_1" })
	tag(marker("EventPoint_2", at(-60, 1, 90)), Tags.EventPoint, { EventPointId = "dev_ev_2" })

	print(
		"[Zone] Отладочный полигон построен в Workspace.ZoneDev (на карте нет Zone_PlayerSpawn)"
	)
end

-- ============================================================ чат-команды (Studio)

local function command(player: Player, text: string)
	local args = string.split(text, " ")
	local cmd = string.lower(args[1] or "")
	-- поздняя загрузка, чтобы не тянуть сервисы в init
	local Services = script.Parent
	local PlayerService = require(Services.PlayerService)
	local s = PlayerService.ready(player)
	if s == nil then
		return
	end
	if cmd == "/give" then
		local id = args[2] or ""
		local n = tonumber(args[3]) or 1
		if Items.exists(id) then
			local InventoryService = require(Services.InventoryService)
			local ok, err = InventoryService.give(s, id, n, { force = true, condition = tonumber(args[4]) })
			PlayerService.notify(
				player,
				"Info",
				if ok then "Выдано: " .. id else "Ошибка: " .. tostring(err)
			)
		else
			PlayerService.notify(player, "Warning", "Нет предмета " .. id)
		end
	elseif cmd == "/money" then
		require(Services.InventoryService).addMoney(s, tonumber(args[2]) or 1000)
	elseif cmd == "/heal" then
		local st = s.profile.stats
		st.health, st.food, st.water, st.stamina, st.radiation, st.bleeding = st.maxHealth, 100, 100, 100, 0, 0
		PlayerService.markDirty(s, "State")
	elseif cmd == "/mend" then -- всё оружие как новое: для замеров боя
		for _, item in s.profile.inventory.items do
			if item.condition then
				item.condition = 1
			end
		end
		table.clear(s.jammed)
		require(Services.InventoryService).changed(s)
	elseif cmd == "/rad" then
		s.profile.stats.radiation = tonumber(args[2]) or 500
	elseif cmd == "/emission" then
		require(Services.WorldEventService).triggerEmission()
	elseif cmd == "/time" then
		game:GetService("Lighting").ClockTime = (tonumber(args[2]) or 12) % 24
	elseif cmd == "/hunt" then
		require(Services.WorldEventService).nightHunt(s)
	elseif cmd == "/event" then
		local ok = require(Services.EventService).force(args[2] or "", s)
		PlayerService.notify(
			player,
			if ok then "Info" else "Warning",
			if ok then "Событие началось" else "Не вышло",
			3
		)
	elseif cmd == "/job" then
		local ok = require(Services.ALifeService).job(args[2] or "")
		PlayerService.notify(
			player,
			if ok then "Info" else "Warning",
			if ok then "Отряд взялся за дело" else "Послать некого",
			3
		)
	elseif cmd == "/war" then
		local ok = require(Services.ALifeService).offensive()
		PlayerService.notify(
			player,
			if ok then "Info" else "Warning",
			if ok then "Наступление" else "Некому наступать",
			3
		)
	elseif cmd == "/rating" then
		require(Services.RatingService).add(s, tonumber(args[2]) or 100)
	elseif cmd == "/kill" then
		require(Services.VitalsService).kill(s, "Bleeding", "отладка")
	elseif cmd == "/rep" then
		require(Services.FactionService).change(s, args[2] or "Drifters", tonumber(args[3]) or 100)
	elseif cmd == "/save" then
		task.spawn(function()
			local ok = PlayerService.save(s, false)
			PlayerService.notify(
				player,
				"Info",
				if ok then "Сохранено" else "Сохранение не удалось"
			)
		end)
	elseif cmd == "/quest" then
		-- /quest reset — начать сюжет заново; /quest id — закрыть всё, что требуется для задания
		if args[2] == "reset" then
			table.clear(s.profile.quests.active)
			table.clear(s.profile.quests.completed)
			s.profile.ending = nil
			player:SetAttribute("ZoneEnding", "")
		end
		local Quests = require(ServerStorage.ZoneServer.Data.Quests)
		local completed = s.profile.quests.completed
		local function open(id: string)
			local def = Quests.get(id)
			local needs: { string } = table.clone(if def and def.requires then def.requires else {})
			local any = def and def.requiresAny
			if any then
				local one = any[1]
				for _, other in any do
					one = if completed[other] then other else one
				end
				table.insert(needs, one)
			end
			for _, need in needs do
				if not completed[need] then
					completed[need] = 1
					s.profile.quests.active[need] = nil
					open(need)
				end
			end
		end
		open(args[2] or "")
		PlayerService.markDirty(s, "Quests")
	elseif cmd == "/take" then
		-- взять задание, не подходя к заказчику
		local def = require(ServerStorage.ZoneServer.Data.Quests).get(args[2] or "")
		if def then
			require(ServerStorage.ZoneServer.Core.QuestLogic).accept(
				s.profile.quests,
				def,
				s.profile.reputation,
				os.time()
			)
			PlayerService.markDirty(s, "Quests")
		end
	elseif cmd == "/done" then
		-- /done id — все цели взятого задания выполнены, осталось сдать
		local id = args[2] or ""
		local def = require(ServerStorage.ZoneServer.Data.Quests).get(id)
		local p = s.profile.quests.active[id]
		if def and p then
			for i, objective in def.objectives do
				p.progress[i] = objective.count
			end
			PlayerService.markDirty(s, "Quests")
		end
	elseif cmd == "/stash" then
		-- /stash id — тайник отмечен на карте, как после записки
		local id = args[2] or ""
		if require(ServerStorage.ZoneServer.Data.Stashes).get(id) then
			local stashes = s.profile.stashes or {}
			stashes[id] = "known"
			s.profile.stashes = stashes
			PlayerService.markDirty(s, "Stashes")
		end
	elseif cmd == "/finale" then
		-- /finale n — сколько бойцов финала уже пало
		local p = s.profile.quests.active.main_refusal
		if p then
			p.progress[1] = tonumber(args[2]) or 0
			PlayerService.markDirty(s, "Quests")
		end
	elseif cmd == "/ending" then
		-- /ending id — показать концовку, /ending — какую сейчас даст Монолит
		local finale: any = require(Services.FinaleService)
		if args[2] then
			task.spawn(finale.play, s, args[2])
		else
			PlayerService.notify(player, "Info", finale.wish(s), 10)
		end
	elseif cmd == "/karma" then
		require(Services.FactionService).deed(s, tonumber(args[2]) or 100)
	elseif cmd == "/alife" then
		print("[Zone] отряды:\n" .. require(Services.ALifeService).describe())
	elseif cmd == "/squad" then
		local ok = require(Services.ALifeService).place(
			args[2] or "",
			args[3] or "",
			tonumber(args[4]) or 0,
			tonumber(args[5]) or 1
		)
		PlayerService.notify(
			player,
			if ok then "Info" else "Warning",
			if ok then "Отряд переставлен" else "Нет такого отряда или региона",
			4
		)
	elseif cmd == "/crowd" then
		-- толпа вокруг игрока до предела MaxActiveNpcs: проверка нагрузки
		local AIService = require(Services.AIService)
		local Npcs = require(ServerStorage.ZoneServer.Data.Npcs)
		local kinds = { "mut_gnawer", "bandit_scout", "rookie_drifter", "mut_gnawer", "veteran_drifter" }
		local root = s.root
		local made = 0
		for i = 1, tonumber(args[2]) or 50 do
			local a = Npcs.get(kinds[i % #kinds + 1])
			local angle, far = i * 2.4, 40 + (i * 37) % 160
			if
				root
				and a
				and AIService.spawn(
					a,
					root.Position + Vector3.new(math.cos(angle) * far, 0, math.sin(angle) * far),
					{ radius = 40, fromSky = true }
				)
			then
				made += 1
			end
			if i % 5 == 0 then
				task.wait()
			end
		end
		print(("[Zone] толпа: добавлено %d, всего NPC %d"):format(made, AIService.count()))
	elseif cmd == "/cull" then
		-- /cull mut_tusker или /cull faction:Mutants
		print(("[Zone] истреблено %d"):format(require(Services.ALifeService).cull(args[2] or "")))
	elseif cmd == "/npc" then
		-- ряд одинаковых NPC перед игроком: посмотреть стойку, оружие, бой
		local AIService = require(Services.AIService)
		local a = require(ServerStorage.ZoneServer.Data.Npcs).get(args[2] or "")
		local root = s.root
		if a and root then
			local count = math.clamp(tonumber(args[3]) or 1, 1, 20)
			for i = 1, count do
				local at = root.CFrame * CFrame.new((i - (count + 1) / 2) * 5, 0, -22)
				AIService.spawn(a, at.Position, { radius = 6 })
			end
		end
	elseif cmd == "/wound" then
		-- /wound 1 — каждый добитый обычным попаданием падает раненым, /wound — как в игре
		require(Services.AIService).fallChance = tonumber(args[2]) or Config.Wounded.Chance
	elseif cmd == "/load" then
		local l = require(Services.AIService).load()
		print(
			("[Zone] нагрузка: NPC %d, шаг ИИ %.2f мс в среднем, %.2f мс худший, шагов %d"):format(
				l.npcs,
				l.average,
				l.worst,
				l.ticks
			)
		)
	elseif cmd == "/help" then
		PlayerService.notify(
			player,
			"Info",
			"/give id n condition, /money n, /heal, /mend, /rad n, /emission, /time h, /hunt, /event id, /war, /rating n, /kill, /rep faction n, /save, /alife, /squad id region finds supplies, /quest id|reset, /finale n, /ending id, /karma n, /take id, /done id, /stash id, /crowd n, /npc id n, /cull id, /wound chance, /load",
			10
		)
	end
end

function DevService.init()
	if not RunService:IsStudio() then
		return
	end
	if not hasWorldMarkers() then
		DevService.buildTestMap()
	end
	local function hook(player: Player)
		player.Chatted:Connect(function(msg)
			if string.sub(msg, 1, 1) == "/" then
				local ok, err = (pcall :: any)(command, player, msg)
				if not ok then
					warn("[Zone] dev command error: " .. tostring(err))
				end
			end
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end

	-- Хук для автотестов через MCP execute_luau (тот выполняется в отдельной VM и не видит состояние модулей).
	local bindable = Instance.new("BindableFunction")
	bindable.Name = "ZoneDevHook"
	bindable.OnInvoke = function(action: string, ...: any): any
		local Services = script.Parent
		local player = Players:GetPlayers()[1]
		if action == "chat" then
			command(player, (...))
			return "ok"
		elseif action == "plans" then -- чем заняты бойцы: id -> план и фаза
			local out: { [string]: string } = {}
			for id, npc in require(Services.AIService).all() do
				local plan, phase = require(Services.TacticsService).plan(npc)
				if plan then
					out[id] = plan .. "/" .. tostring(phase)
				end
			end
			return out
		elseif action == "tactics" then -- выключить или включить тактику: сравнить бой с ней и без неё
			require(Services.TacticsService).enabled = (...) ~= false
			return "ok"
		elseif action == "open" then
			return require(Services.TraderService).open(player, (...))
		elseif action == "session" then
			local s = require(Services.PlayerService).ready(player)
			if s == nil then
				return nil
			end
			return {
				stats = s.profile.stats,
				money = s.profile.inventory.money,
				quests = s.profile.quests,
				reputation = s.profile.reputation,
				kills = s.profile.kills,
				interaction = s.interaction and s.interaction.id,
				region = s.region,
			}
		end
		if action == "metrics" then
			return require(Services.Parent.Lib.Metrics).recent()
		end
		return "unknown action"
	end
	bindable.Parent = game:GetService("ServerStorage")
end

function DevService.start() end

return DevService
