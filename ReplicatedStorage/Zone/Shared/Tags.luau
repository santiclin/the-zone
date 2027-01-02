--!strict
-- The Zone: теги CollectionService.
-- Схема мировых тегов и атрибутов принадлежит Неону (CONTRACTS.md, раздел 2).
-- Сервер (Claude) только читает их. Теги с пометкой [server] ставит сервер — их читают клиент и мир.

local Tags = {
	-- Мировые маркеры (ставит Неон) ---------------------------------------
	PlayerSpawn = "Zone_PlayerSpawn", -- SpawnId, RegionId, IsDefault, FacingYaw
	SafeZone = "Zone_SafeZone", -- ZoneId, DisplayName, HealPerSec, RadClearPerSec, DisableCombat, BlowoutShelter
	BlowoutShelter = "Zone_BlowoutShelter", -- ShelterId, DisplayName
	RadiationZone = "Zone_RadiationZone", -- ZoneId, RadPerSec, FalloffRadius, DangerTier
	Anomaly = "Zone_Anomaly", -- AnomalyId, AnomalyType, Radius, Damage, TriggerCooldown, ArtifactSpawnChance, ArtifactTier, IsActive*, LastTriggeredAt*
	LootContainer = "Zone_LootContainer", -- ContainerId, DisplayName, LootTable, Tier, RespawnSeconds, IsHiddenStash, Locked, RequiredKeyId
	Chest = "Zone_Chest", -- DisplayName: личный ящик, у каждого игрока своё содержимое (профиль)
	Trader = "Zone_Trader", -- TraderId, DisplayName, Faction, InventoryPool, BuyMultiplier, SellMultiplier, CanRepair
	NpcSpawn = "Zone_NpcSpawn", -- SpawnId, Faction, NpcArchetype, Count, RespawnSeconds, PatrolRadius, DangerTier
	MutantSpawn = "Zone_MutantSpawn", -- SpawnId, MutantType, Count, RespawnSeconds, TerritoryRadius, DangerTier
	QuestObject = "Zone_QuestObject", -- QuestId, ObjectiveId, ObjectType, DisplayName, InteractionText
	RegionVolume = "Zone_RegionVolume", -- RegionId, DisplayName, DangerTier, AmbientProfile
	Campfire = "Zone_Campfire", -- CampfireId, RegionId, IsLit, WarmthRadius
	ArtifactSpawn = "Zone_ArtifactSpawn", -- SpawnId, AnomalyType, Tier, RespawnSeconds
	Portal = "Zone_Portal", -- PortalId, TargetPortalId, DisplayName, InteractionText, RequiresKeyId

	-- Дополнения сервера (запрошены у Неона, CONTRACTS.md §5.7) ------------
	Actor = "Zone_Actor", -- персонаж карты с анимацией: Gait, [server] ZoneAct
	ActorPost = "Zone_ActorPost", -- место, где персонаж карты чем-то занят: Actor, Order, Act, Stay
	QuestGiver = "Zone_QuestGiver", -- GiverId, DisplayName
	Arena = "Zone_Arena", -- объём ринга: ArenaId, RegionId; внутри звуки Gong и Cheer
	ArenaPoint = "Zone_ArenaPoint", -- Role = "Gate"|"Player"|"Foe"|"Leave"|"Exit"
	FinalePoint = "Zone_FinalePoint", -- Role = "Start"|"Portal"|"Final"|"Hall"|"Capsule", Order; [server] Open, Pulse, Broken, Struck
	Captive = "Zone_Captive", -- пленный: GuestId, QuestId, TakeId, FreeId, Garrison, HomeAt, HomeAct
	Poltergeist = "Zone_Poltergeist", -- объём, где живёт полтергейст: GhostId, RegionId, RespawnSeconds
	PolterProp = "Zone_PolterProp", -- вещь, которую он бросает: GhostId. Только отдельные ящики и бочки
	EventPoint = "Zone_EventPoint", -- EventPointId (точки сброса припасов и появления стай)

	-- [server] Ставит сервер ---------------------------------------------------------
	Npc = "Zone_Npc", -- модель живого NPC: NpcId, Archetype, Faction, DisplayName, ZoneState, ZoneHealth, ZoneMaxHealth
	Ghost = "Zone_Ghost", -- сам полтергейст: From, To, Began, Seconds (место), Lifting (держит вещь до), Hurt (счётчик попаданий)
	Corpse = "Zone_Corpse", -- модель убитого NPC: ZoneFall, ZoneFallAt, ZoneFallHead; падение считает клиент
	ArtifactPickup = "Zone_ArtifactPickup", -- артефакт на земле: ItemId
	Stash = "Zone_Stash", -- тайник с предметами: StashKind = "Corpse"|"Death"|"Drop"|"Supply"|"Ground"
	EventWreck = "Zone_EventWreck", -- обломки вертолёта из события: Fire — откуда клиент рисует огонь и столб дыма
	Dev = "Zone_Dev", -- объекты отладочного полигона (только Studio)
}

return Tags
