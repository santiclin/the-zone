--!strict
-- The Zone: баланс и глобальные константы. Читается и сервером, и клиентом.
-- Владелец: Claude (backend).

local Config = {}

Config.ContractVersion = 7

Config.Survival = {
	MaxHealth = 100,
	MaxFood = 100,
	MaxWater = 100,
	MaxStamina = 100,
	MaxRadiation = 1000,
	MaxBleeding = 10,

	FoodDecayPerSecond = 100 / (40 * 60), -- полный голод за 40 мин
	WaterDecayPerSecond = 100 / (28 * 60), -- полная жажда за 28 мин
	SprintFoodWaterMultiplier = 1.6,

	StarvationDamagePerSecond = 0.35,
	DehydrationDamagePerSecond = 0.5,

	StaminaSprintCostPerSecond = 12,
	StaminaRegenPerSecond = 9,
	StaminaRegenDelay = 1.0,
	StaminaJumpCost = 8,
	StaminaMinToSprint = 8,
	StaminaMinToJump = 10,

	RadiationDecayPerSecond = 0.8, -- естественный вывод
	RadiationDamageThreshold = 150,
	RadiationDamagePerSecondAtMax = 4.0,

	BleedDamagePerPointPerSecond = 0.25,
	BleedDecayPerSecond = 0.03, -- кровотечение медленно затихает само

	HealthRegenPerSecond = 0.05, -- только когда сыт и напоен (>60)
	HealthRegenMinFoodWater = 60,

	FallDamageMinVelocity = 55,
	FallDamagePerVelocity = 1.4,

	TickRate = 0.25,
	SyncInterval = 0.5,
}

Config.Movement = {
	WalkSpeed = 12,
	SprintSpeed = 20,
	OverweightSpeed = 7,
	HardOverweightSpeed = 3,
	JumpHeight = 6.5,
	CrouchSpeed = 6,
	CrouchDetectMultiplier = 0.6, -- дальность зрения NPC до присевшего игрока
	CrouchSpreadMultiplier = 0.7, -- разброс стрельбы из приседа на месте
}

Config.Stealth = {
	Refresh = 0.2, -- полоски на экране обновляются не чаще
	Near = 8, -- ближе этого стоящего игрока замечают и спиной
	NearCrouched = 3, -- а крадущегося пригнувшись почти вплотную
	Ear = 100, -- слух обычного человека: по нему полоска показывает, как далеко слышно бег
	StabAngle = 60, -- удар в спину: на столько градусов можно отойти от линии «точно сзади»
	StabNoise = 5, -- слышно не дальше
	Witness = 45, -- свои убитого ближе этого, если видели удар, становятся врагами
}

Config.Bodies = {
	Tick = 0.5,
	See = 45, -- днём свой замечает тело с такого расстояния, ночью ближе
	Underfoot = 3, -- о тело под ногами спотыкаются, куда бы ни смотрели
	Settle = 1.5, -- тело ещё падает
	Fight = 4, -- кто дрался незадолго до смерти товарища или позже, того тело не удивит
	Trip = 25, -- столько секунд на дорогу к телу
	Reach = 5,
	Look = 9, -- осматривается у тела
	Glance = 1.6, -- и столько смотрит в одну сторону
	Neighbours = 45, -- свои ближе этого насторожатся
	Wary = 60,
	Arrived = 1.5, -- настороженный дошёл до точки обхода
	Pause = 6, -- и столько стоит там, глядя по сторонам
	Hear = 60, -- игрок слышит, что тело нашли
	Rope = 3.4, -- тело тянется за игроком на таком расстоянии
	Drag = 0.5, -- множитель скорости того, кто тащит
	Lost = 14, -- игрок оказался дальше: тело выпало из рук
	Follow = 1 / 15, -- шаг, с которым сервер двигает тело
}

Config.Inventory = {
	BaseCarryWeight = 50,
	HardWeightBonus = 20, -- сверх MaxWeight можно нести, но очень медленно
	GridSlots = 40,
	StartingMoney = 500,
	BeltShieldMax = 0.8, -- больше излучения артефактов костюм не гасит
}

Config.Combat = {
	AllowPvP = false,
	MaxOriginOffset = 10, -- допустимое расхождение origin выстрела и головы (лаг)
	FireRateTolerance = 0.8,
	JamChanceAtZeroCondition = 0.25,
	JamConditionThreshold = 0.6,
	MinDamageFalloff = 0.45, -- урон на максимальной дистанции
	PierceArmor = 0.25, -- с такой пулевой защиты бронебойная пуля бьёт в полную силу, без брони слабее
	SpreadScale = 0.6, -- общий множитель разброса оружия
	AimSpreadMultiplier = 0.45, -- при прицеливании
	SprintSpreadMultiplier = 2.2,
	ConditionSpreadMultiplier = 1.5,
	MeleeRange = 7,
	MeleeAngle = 70,
	FistDamage = 8,
	FistRpm = 90,
	NoiseRadiusShot = 120,
	NoiseRadiusMelee = 20,
	HeadshotZoneNames = { "Head" },
	-- Клиент сообщает, что было под прицелом, сервер проверяет. Насколько (studs) разброс
	-- может увести пулю, чтобы она всё же попала.
	HeadRadius = 0.6,
	BodyRadius = 1.15,
	AimTolerance = 7, -- на столько враг мог сместиться, пока выстрел шёл до сервера
	ArmorDegradePerDamage = 0.0025,
}

Config.AI = {
	TickRate = 0.2,
	LoseTargetAfter = 7,
	PatrolIdleMin = 2,
	PatrolIdleMax = 6,
	CorpseLifetime = 180,
	ChiefReturn = 420, -- убитый главарь возвращается через столько секунд, если его ствол не забрали
	HearingMultiplierSprint = 0.35,
	MaxActiveNpcs = 124, -- 100 для точек спавна карты + ALife.MaxOnlineNpcs для отрядов
	NeighbourRange = 18, -- ближе этого жители соседних точек вступают в драку
	FoeScanInterval = 0.6, -- как часто NPC ищет врагов среди других NPC
	PathRange = 220, -- дальше от игрока NPC идут по прямой, маршрут не считается
	PathLookAhead = 10, -- на сколько studs вперёд искать стену
	PathRetry = 1.5, -- пауза между расчётами маршрута одного NPC
	PathJobs = 4, -- одновременных расчётов на весь сервер
	RouteStall = 1.5, -- не сдвинулся на маршруте: построить его заново
	HazardMargin = 2.5, -- на столько studs дальше края NPC обходят аномалию
	HazardRange = 60, -- аномалии ближе этого NPC принимает в расчёт
	HazardDamage = 1.5, -- аномалия бьёт NPC сильнее, чем игрока: у него нет аптечек и брони
	ShelterRange = 160, -- как далеко люди бегут в укрытие от выброса
	StuckAfter = 5, -- погоня без продвижения дольше этого прекращается
	IgnoreDuration = 10, -- сколько не выбирать недостижимую цель снова
	CoverHealth = 0.6, -- ниже этой доли здоровья стрелок ищет укрытие
	CoverDuration = 3.5,
	CoverCooldown = 14,
	-- В бою NPC стоит и стреляет. С места его сгоняют только попадания: шаг в сторону или укрытие.
	HurtMemory = 2, -- столько секунд после попадания NPC хочет уйти с линии огня
	DodgeTime = 0.9,
	DodgeStep = 7, -- studs в сторону
	DodgeCooldown = 3.5,
	HoldTime = 1.2, -- цель пропала из виду ненадолго: ждать на месте, а не бежать к ней
	TurnSpeed = 5, -- рад/с, поворот к цели
	Acceleration = 26, -- studs/с², разгон зверя и смена шага на бег
	HumanAcceleration = 6, -- человек переходит на бег почти секунду, а не рывком
	JogSpeed = 8, -- отставший догоняет своих трусцой, под огнём так же отходит в сторону
	Spacing = 1.7, -- столько studs NPC держат между телами
	SpreadPause = 1.6, -- не чаще этого стоящий отходит от соседа
	-- Бойцы поста (GuardPost на точке появления) достаются игроку: на своём месте они и чужие NPC друг друга не трогают.
	-- Уведённые дальше PostRange дерутся со всеми, поэтому бандитов можно привести к своим.
	PostRange = 75,
	PostTenacity = 2.6, -- во столько раз дальше и дольше они гонятся за обидчиком
	HuntTime = 15, -- столько секунд после потери игрока погоня считается погоней и в мирном лагере
	FaceAngle = 35, -- при большем отклонении от цели не стрелять, сначала довернуться
	RegenDelay = 45, -- столько секунд без ран и врагов, прежде чем зверь начнёт заживлять раны
	RestRange = 30, -- люди, чей дом не дальше от костра, садятся к нему
	RestFirst = 6, -- первый раз садятся почти сразу после появления
	RestMin = 45,
	RestMax = 110,
	RestPauseMin = 25,
	RestPauseMax = 70,
	-- Стрельба по игроку: сначала NPC прицеливается, автоматы бьют очередями, метко стреляет
	-- только первый. Без этого четверо солдат убивали за две секунды из-за границы видимости.
	AimTime = 2.5, -- за сколько секунд меткость доходит до полной
	AimStart = 0.2, -- доля меткости у первого выстрела
	StaggerTime = 0.4, -- столько раненый не стреляет и не бежит
	StaggerPause = 1.1, -- и столько потом его нельзя сбить снова
	AimForget = 2.5, -- столько без выстрелов — прицеливается заново
	BurstCooldown = 0.5, -- оружие с паузой короче этой стреляет очередями
	BurstMin = 3,
	BurstMax = 5,
	BurstPause = 0.9,
	-- Тревога: заметил один, остальные подтягиваются по очереди (Core/Alarm).
	AlarmRange = 80, -- докуда доходит оклик
	AlarmHuman = { first = 0.5, min = 0.7, max = 1.7 }, -- пауза до первого и между следующими
	AlarmBeast = { first = 0.3, min = 0.6, max = 1.5 },
	AlarmMemory = 25, -- столько секунд очередь помнится, потом тревога поднимается заново
	AlarmClose = 14, -- ближе этого игрока замечает каждый
	AlarmLook = 1.1, -- за столько до вступления останавливается и поворачивается
	GrudgeTime = 60, -- столько секунд NPC мстит игроку за выстрел
	FocusLimit = 1,
	FocusMemory = 1.4, -- метким считается тот, кто стрелял не раньше этого
	FocusPenalty = 0.55, -- меткость остальных: они прижимают огнём, а не убивают
	AssaultTime = 90, -- столько секунд облава (Assault на точке) идёт к игроку, не видя его
	DesertRange = 90, -- раненый, убежавший дальше от своей точки, места не держит («Clear:<Garrison>»)
	AssaultRange = 220, -- дальше этого облава игрока не ищет
	AssaultPause = 25, -- столько секунд после гибели игрока облава стоит на месте
	QuietRange = 24, -- QuietAfter: ближе к игроку обитатели не пропадают
	WakeRange = 430, -- ближе к игроку точка карты заселяется
	SleepRange = 540, -- дальше от игрока её NPC убираются до его возвращения
	WakePerTick = 2, -- точек за один TickRate: без рывка при переходе
	SpawnDistance = 70, -- ближе к игроку новая смена на точке не появляется
}

-- Тактика людей в бою (Core/Tactics, TacticsService): укрытия, обход, прижимание огнём, наступление, поиск.
-- Урон и меткость не здесь: умнее становится поведение, а не числа.
Config.Tactics = {
	Range = 130, -- дальше этого стрелок просто сближается
	Find = 26, -- в таком радиусе ищет укрытие
	Far = 42, -- и в таком, когда отступает
	Closest = 11, -- ближе к противнику укрытий не занимает
	Parts = 16, -- столько ближайших предметов проверяет за один поиск
	Tries = 6, -- и столько случайных мест: складки земли, груды из мешей
	Arrive = 1.9,
	Stall = 1.7, -- столько секунд без движения: место недостижимо
	Travel = 9, -- дольше этого до места не бегут
	Bad = 12, -- столько секунд не возвращаться к месту, до которого не дошёл или где достали
	HideMin = 0.5, -- за укрытием
	HideMax = 1.6,
	PeekMin = 2, -- на виду, пока стреляет
	PeekMax = 4,
	Sprint = 9, -- до укрытия ближе этого бежит не отстреливаясь
	Cycles = 3, -- столько раз выглядывает из одного места, потом меняет его
	StandMin = 0.5, -- без укрытия: пауза между перебежками
	StandMax = 1.3,
	StepMin = 5, -- и длина перебежки
	StepMax = 10,
	HoldMin = 2, -- ждёт, держа угол на прицеле
	HoldMax = 4.5,
	SprayMin = 1.6, -- прижимает огнём
	SprayMax = 3.4,
	SprayGap = 6, -- очередь ложится не дальше этого от угла, за которым противник
	Retreat = 5, -- столько отсиживается отступивший
	Share = 75, -- свои ближе этого показывают друг другу, где противник
	ShareDelay = 0.8,
	Steady = 2, -- столько секунд прицеливания сохраняет тот, кто держит угол на мушке
	HearBusy = 45, -- за углом слышно, что противник перезаряжается, не дальше этого
	Search = 24, -- столько ищет потерянного противника
	SearchRing = 9, -- круги поиска вокруг последнего места
	SearchFar = 34,
	GlanceMin = 1.2,
	GlanceMax = 2.6,
	-- опыт: чаще берёт укрытие и обходит; нрав: чаще наступает
	Skill = {
		rookie_drifter = 0.25,
		campfire_drifter = 0.25,
		scientist = 0.2,
		bandit_scout = 0.35,
		village_guard = 0.45,
		bandit_raider = 0.55,
		deserter = 0.65,
		veteran_drifter = 0.75,
		military_patrol = 0.8,
		choir_exo = 0.85,
		leader = 0.95,
	} :: { [string]: number },
	Nerve = {
		rookie_drifter = 0.3,
		campfire_drifter = 0.3,
		scientist = 0.1,
		bandit_scout = 0.55,
		bandit_raider = 0.75,
		choir_exo = 0.85,
	} :: { [string]: number },
	-- звери: стая заходит с разных сторон, кровосос и ползун после удара отскакивают
	PackAngle = 48, -- на столько градусов вбок уходит заходящий с фланга
	PackNear = 15, -- ближе этого бросается прямо
	DartChance = 0.55,
	DartTime = 1.1,
	DartStep = 15,
	Dart = { mut_shade = true, mut_crawler = true } :: { [string]: boolean },
	Straight = { mut_tusker = true, mut_behemoth = true, mut_bloater = true } :: { [string]: boolean },
}

-- Фоновая симуляция отрядов (Core/ALife, ALifeService).
Config.ALife = {
	Enabled = true,
	OfflineTick = 1, -- секунд между шагами
	OnlineRadius = 230, -- ближе отряд получает настоящих NPC
	OfflineRadius = 320, -- дальше снова становится записью; разница гасит дрожание
	MinSpawnDistance = 90, -- не появляться на глазах у игрока
	MaxOnlineNpcs = 24,
	-- Враждебный отряд не появляется, если с ним противников вокруг игрока станет больше этого:
	-- к группе на карте добавлялись ещё две, и у цели задания игрока ждали одиннадцать врагов
	FoesRadius = 220,
	MaxFoes = 5,
	FightGrace = 90, -- столько секунд после выстрела игрока новые враждебные отряды рядом не появляются
	SquadRadius = 14,
	TravelSpeed = 6, -- studs/с
	MeetRadius = 70,
	StayMin = 90,
	StayMax = 260,
	NightFrom = 21,
	NightTo = 6,
	SkirmishPerSecond = 0.004, -- отряды редко стоят насмерть: потерянных бойцов заменить некому
	Breather = 420, -- столько после стычки проигравший держится от чужих подальше
	EscapeChance = 0.6, -- так часто последний человек отряда уходит от погони
	NewsInterval = 100, -- не чаще одного радиоперехвата за это время
	SupplyTime = 2700, -- за столько секунд отряд проедает полный запас
	LowSupplies = 0.35, -- с таким запасом отряд сворачивает к торговцу или домой
	TradeSupplies = 0.7, -- ниже этого закупается, даже если продавать нечего
	ShareGap = 0.4, -- при такой разнице запасов дружественные отряды делятся при встрече
	HungryStrength = 0.6, -- сила отряда без припасов
	FindTime = 240, -- в среднем столько секунд обхода на одну находку
	CallingChance = 0.55, -- так часто отряд занят любимым делом (Squads.calling)
	SearchTier = 2, -- за артефактами ходят не ближе этого уровня опасности
	SearchPace = 2.5, -- и находят их во столько раз быстрее
	MaxFinds = 4,
	-- Возрождения нет. Убитых на точках карты заменяют те, кто дошёл туда ногами:
	SettleTime = 45, -- в среднем через столько боец отряда остаётся жить на пустом месте региона
	NewcomersAfter = 2700, -- через столько вместо погибшего отряда людей с окраины приходит другой
	NewcomersWanted = 90, -- но быстрее, если без них не выполнить задание. Мутантов приводит выброс
	NewcomersDistance = 280, -- замена появляется не ближе к игроку. Больше OnlineRadius, чтобы не возникнуть на глазах
	CampFireRange = 160, -- костёр дальше от середины региона для ночёвки не годится
	Strength = { -- вес одного бойца в фоновом бою
		rookie_drifter = 1,
		veteran_drifter = 1.8,
		bandit_scout = 0.9,
		bandit_raider = 1.2,
		military_patrol = 2.2,
		mut_gnawer = 0.4,
		mut_tusker = 1.7,
		mut_howler = 0.9,
		mut_crawler = 1.3,
	} :: { [string]: number },
}

-- Война группировок за точки (Core/War, Data/Points)
Config.War = {
	Radius = 45, -- маркеры NPC ближе этого к точке — её гарнизон
	SiegePerSecond = 0.025, -- как часто в осаде кто-то гибнет
	GuardBonus = 1.4, -- защищаться легче, чем нападать
	SquadHold = 120, -- столько секунд отряд занимает пустую точку
	PlayerHold = 45, -- а игрок — столько
	PlayerRadius = 40,
	PlayerReputation = 25,
	Bias = 0.6, -- с такой вероятностью отряд идёт отбивать точку по соседству
	-- Бродяги сами на точки не нападают, только занимают пустые: зачистить их — дело игрока
	Waits = { Drifters = true } :: { [string]: boolean },
	RecruitTime = 900, -- дома или на своей точке отряд пополняется на бойца
	Reinforce = 90, -- через столько приходит каждый следующий боец нового гарнизона
	-- Наступление: группировка посылает отряды на одну точку, игрок может помочь любой стороне
	OffensiveFirst = 12 * 60,
	OffensiveEvery = 18 * 60,
	OffensiveTime = 12 * 60, -- не взяли за столько — отходят
	OffensiveHalt = 10, -- столько стоят на каждом переходе
	OffensiveReach = 4, -- дальше стольких переходов не идут
	OffensiveNear = 130, -- игрок, стрелявший не дальше этого от точки, участник боя
	OffensiveReputation = 40,
}

Config.Throwing = {
	Speed = 70,
	Lift = 12,
	Cooldown = 0.8,
	BoltLifetime = 6,
	BlastPenetration = 0.2,
	BlastNoise = 200,
	DetectorRange = 60,
	BoltDisarmMin = 2.5, -- на сколько болт усмиряет постоянную аномалию
}

-- Гранаты врагов: выкуривают игрока, который засел в одном укрытии (Core/Grenades).
Config.EnemyGrenade = {
	Unseen = 6, -- столько секунд игрока никто не видит
	Hold = 1.2, -- через столько один из бойцов остаётся на месте ждать
	Forget = 2, -- столько секунд без боя, и отсчёт начинается заново
	Room = 8, -- отошёл дальше: это уже другое укрытие
	Near = 25, -- studs до игрока: ближе и дальше не бросают
	Far = 70,
	Windup = 0.9, -- от крика до броска
	Fuse = 3.5, -- от броска до взрыва
	Pause = 25, -- не чаще одной за столько секунд на всех врагов игрока
	Retry = 2, -- бросить нельзя: проверить снова через столько
	Damage = 90,
	Radius = 16,
	Clear = 20, -- ближе к месту взрыва не должно быть ни своих, ни мирных
	Miss = 5, -- дуга может упереться в стену не дальше этого от цели
	Notice = 45, -- с такого расстояния граната видна на экране
}

-- Ночь (Core/Night): часы начала и конца — в ALife.NightFrom и NightTo.
Config.Night = {
	MutantSight = 0.35, -- ночью мутант видит дальше на эту долю
	MutantHearing = 0.25,
	HumanBlindness = 0.4, -- а человек ближе
	FireLight = 20, -- у горящего костра игрока видно как днём
	-- Охота: ночью в поле на след игрока выходит стая
	HuntFirst = 70, -- столько секунд под открытым небом до первой стаи
	HuntEvery = 170,
	HuntNear = 95, -- откуда приходит стая
	HuntFar = 400,
	HuntPack = 4, -- столько зверей с окрестных логовищ идёт на след
	HuntLifetime = 240, -- потом возвращаются в логово
	HuntAfterQuest = "story_01_first_steps", -- новичка до этого задания не трогают
	-- Сон у костра
	WakeAt = 6.5,
	SecondsPerHour = 60, -- столько секунд идёт игровой час
	Appetite = 0.5, -- во сне голод и жажда вдвое медленнее
	MinFoodWater = 5,
	HealPerHour = 6,
	RadiationPerHour = 12,
	SleepBlackout = 5, -- столько секунд экран чёрный
	SleepQuiet = 60, -- ближе врагов быть не должно
	MinEmissionLeft = 90, -- проснувшись, игрок успевает собраться до выброса
}

Config.Emission = {
	Enabled = true,
	FirstDelay = 20 * 60,
	IntervalMin = 25 * 60,
	IntervalMax = 40 * 60,
	WarningDuration = 90,
	ActiveDuration = 45,
	AftermathDuration = 20,
	DamagePerSecond = 22,
	ArtifactRespawnMultiplier = 2.0,
	HatchWarning = 45, -- столько секунд после предупреждения люк выпускает под выброс
	-- Мёртвые не возвращаются, поэтому выброс убивает немногих, а остальных гонит с насиженных мест
	MutantLethalTime = 150, -- столько секунд выброса в среднем выдерживает мутант под открытым небом
}

Config.Arena = {
	Countdown = 5, -- от выхода на ринг до гонга
	VictoryPause = 5, -- сколько победитель стоит на ринге
	RingRadius = 18,
	GatePause = 3, -- после боя ворота закрыты
}

-- Переход через люк, лодку или ворота (PassageService). Клиент показывает сцену, сервер в это время переносит игрока.
Config.Passage = {
	Deep = 20, -- перепад высоты в studs, с которого переход считается лестницей
	Cover = 0.45, -- за сколько у игрока гаснет экран; раньше переносить нельзя
	Limit = { Door = 12, Ladder = 25, Boat = 32, Gate = 30 } :: { [string]: number }, -- дольше сервер ответа клиента не ждёт
}

-- Канонический финал: бой с О-Сознанием по всей ЧАЭС (FinaleService). Сколько бойцов и капсул, задаёт main_refusal.
Config.Finale = {
	Farewell = 3.2, -- сколько висит последняя реплика за пультом
	Calm = 5, -- первый боец выходит не сразу
	-- Бой идёт участками: сколько павших закрывает участок, сколько врагов сразу, каждый какой в экзоскелете,
	-- сколько бродяг приходит на помощь. Сумма count равна счёту finale_battle, места задаёт Zone_FinalePoint с Role=Rally.
	Phases = {
		{ count = 8, foes = 4, exo = 8, allies = 0 }, -- двор у ворот
		{ count = 10, foes = 5, exo = 8, allies = 2 }, -- крыша старого машзала
		{ count = 12, foes = 5, exo = 7, allies = 3 }, -- недостроенный пятый блок
		{ count = 12, foes = 6, exo = 7, allies = 2 }, -- крыша второй турбинной
		{ count = 12, foes = 6, exo = 6, allies = 3 }, -- западный двор
		{ count = 12, foes = 6, exo = 6, allies = 2 }, -- крыша хранилища
		{ count = 14, foes = 7, exo = 4, allies = 4 }, -- вся станция
	},
	FewestFoes = 2, -- каждая гибель игрока на участке убирает одного из врагов, что идут сразу, но не ниже этого
	SpawnEvery = 2.4,
	SpawnNear = 34, -- ближе к игроку из портала никто не выходит
	LevelReach = 170, -- на крыше бойцы выходят из порталов этой крыши и соседних, если они не дальше
	SectorReach = 130, -- дальше этого от места участка игрок в стороне от боя
	AsideFoes = 3, -- столько врагов идёт к тому, кто в стороне
	Breather = 9, -- передышка между участками
	-- До чего союзники доводят запас, когда игрок очнулся в бою и на каждом новом участке: торговцев на станции нет,
	-- и с нулевой бронёй и горстью патронов одна гибель тянула за собой следующую.
	Kit = { gun = 0.6, armor = 0.5, magazines = 4, items = { med_kit = 2, med_bandage = 3 } },
	MaxAllies = 7,
	AllyReach = 45, -- отставший бродяга подтягивается к игроку
	AllyLost = 75, -- дальше этого или на другой высоте дольше LoseTime: уходит в портал, а к игроку выходит другой
	YardReach = 95, -- дальше этого от порталов игрок ушёл со станции
	LoseRange = 125, -- дальше этого или потеряв игрока боец уходит в портал и выходит ближе
	LoseTime = 14,
	PortalPause = 1.4, -- между двумя переходами игрока
	StepOut = 6, -- в скольких studs от портала выходят
	CapsuleHealth = 110,
	FadeOut = 3, -- экран уже чёрный, можно менять игру под ним
	SceneLimit = 150, -- сцена не ответила: управление возвращается само
}

-- Командиры группировок (LeaderService)
Config.Leaders = {
	Betrayal = -250, -- отношение его группировки за первый выстрел, смерть считается отдельно
	Murder = -75, -- и общая репутация, сверх обычной за убийство
	Score = 2600, -- место в рейтинге: легенда
	Calm = 25, -- столько он никого не видит и возвращается к делам
}

-- Разговоры людей между собой (ChatterService)
Config.Chatter = {
	First = 15,
	EveryMin = 45,
	EveryMax = 95,
	Hear = 32, -- дальше игрок их не слышит
	Circle = 15, -- стоят не дальше друг от друга
	Pause = 0.35, -- между репликами
}

Config.Events = {
	Enabled = true,
	First = 4 * 60, -- от входа в игру до первого события
	IntervalMin = 4 * 60,
	IntervalMax = 8 * 60,
	Most = 2, -- столько событий идёт одновременно
	WakeRange = 165, -- ближе игрок находит всех на месте; дальше место пустое, и бойцы не тратят предел NPC
	LeaveRange = 380, -- ушёл дальше — событие кончается без него
	HelpRange = 210, -- награду получает тот, кто был не дальше
	WreckSink = 8.5, -- насколько корпус упавшего вертолёта вошёл в землю
	Linger = 75, -- столько уцелевшие ещё стоят на месте
}

Config.Economy = {
	SellRatioBase = 0.45,
	SellPriceScale = 0.25, -- во сколько торговцы режут скупку: главный доход дают задания (решение владельца)
	FriendlyDiscount = 0.15,
	HostilePenalty = 0.35,
	RepairCostRatio = 0.35,
	RestockInterval = 8 * 60, -- поход за заданием занимает 7–10 минут: к возвращению прилавок снова полон
	InteractDistance = 16,
}

Config.Reputation = {
	Min = -1000,
	Max = 1000,
	HostileBelow = -300,
	FriendlyAbove = 300,
	KillPenalty = 120,
	KillAllyPenalty = 40,
	KillEnemyBonus = 20,
}

Config.Death = {
	RespawnDelay = 6, -- раньше этого у костра не очнуться
	ChoiceTime = 120, -- столько экран смерти ждёт выбора, потом игрок сам приходит в себя у костра
	DropBackpack = true, -- рюкзак (не экипированное) остаётся в тайнике на месте смерти
	MoneyLossRatio = 0.2, -- часть денег уходит в тайник
	StashLifetime = 20 * 60,
	RespawnHealth = 70,
	RespawnMinFoodWater = 40,
	CampfireSpawnRange = 40, -- точка возрождения не дальше от костра: отдых сохраняет место здесь
	RespawnClearRadius = 70, -- враг ближе — точка возрождения занята, берётся соседняя
	RespawnGunRadius = 160, -- то же для стрелка, который видит эту точку
	EmergencyBandages = 1, -- если после смерти бинтов нет совсем
	EmergencyGun = 0.3, -- если всё оружие сломано, одно подлатают до этого состояния
}

Config.Chest = {
	Size = 60, -- ячеек в личном ящике лагеря, веса у него нет
}

Config.Stashes = {
	NoteChance = 0.12, -- у скольких убитых людей в КПК есть запись о тайнике (Data/Stashes)
}

-- Раненые (Core/Wounded, WoundedService): упал, просит помощи, дальше решает игрок.
Config.Wounded = {
	Chance = 0.15, -- столько добитых обычным попаданием падают, а не умирают
	Life = 60, -- столько секунд живут без помощи
	Grace = 1, -- пули той же очереди лежащего не добивают
	Medicine = { "med_kit", "med_kit_army" }, -- чем лечат, по порядку
	HoldTime = 1.5,
	Reach = 7,
	Health = 0.5, -- с такой долей здоровья встаёт
	Hear = 26, -- ближе этого раненый просит игрока о помощи
	FirstPlea = 1.5,
	PleaMin = 13,
	PleaMax = 21,
	-- Своего подстрелить и вылечить невыгодно: за выстрел снимают KillPenalty и больше.
	HelpFaction = 40,
	HelpKarma = 20,
	MercyKarma = 15, -- пощадил врага
	NoteChance = 0.35, -- спасённый расскажет о тайнике
	FinishFaction = 60,
	FinishKarma = 40,
	Unseen = 110, -- спасённый уходит и пропадает, когда рядом нет игрока
	Close = 45,
	LeaveTime = 150, -- после стольких секунд пропадает и ближе
}

Config.Data = {
	StoreName = "TheZone_Profiles_v1",
	StudioSuffix = "_Studio", -- отдельное хранилище для запусков в Studio
	-- 2: концовка, отряды Зоны, вторая глава сюжета; 3: ключи в рюкзаке; 4: улучшения и точки;
	-- 5: слепки сохранений, живые точки спавна, опустошённые ящики; 6: пять ячеек сохранения, личные настройки
	ProfileVersion = 9,
	AutosaveInterval = 120,
	SessionLockTimeout = 360, -- три автосейва: столько живёт аренда упавшего сервера
	MaxLoadAttempts = 5,
	ManualCooldown = 10, -- пауза между ручными сохранениями
	QuickCooldown = 2, -- между быстрыми: слепок сразу в памяти, в хранилище уходит не чаще ManualCooldown
	LoadCooldown = 4,
	AutoHealth = 25, -- с меньшим здоровьем автосохранение слепок не обновляет: загружать его было бы нечестно
}

Config.Rarity = {
	Common = { order = 1, color = Color3.fromRGB(200, 200, 200), priceMultiplier = 1.0 },
	Uncommon = { order = 2, color = Color3.fromRGB(110, 200, 110), priceMultiplier = 1.15 },
	Rare = { order = 3, color = Color3.fromRGB(90, 150, 230), priceMultiplier = 1.35 },
	Epic = { order = 4, color = Color3.fromRGB(180, 100, 220), priceMultiplier = 1.6 },
	Legendary = { order = 5, color = Color3.fromRGB(240, 180, 60), priceMultiplier = 2.0 },
}

return Config
