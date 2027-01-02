--!strict
-- The Zone: общие типы данных (контракт между сервером и клиентом).
-- Владелец: Claude (backend). Любые изменения отражаются в CONTRACTS.md.

-- ============================================================ Предметы

export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"
export type ItemCategory = "Weapon" | "Ammo" | "Armor" | "Helmet" | "Consumable" | "Artifact" | "Misc" | "Quest"
export type WeaponSlot = "Primary" | "Secondary" | "Melee"
export type EquipSlot =
	"Primary"
	| "Secondary"
	| "Melee"
	| "Armor"
	| "Helmet"
	| "Artifact1"
	| "Artifact2"
	| "Artifact3"
	| "Artifact4"
	| "Artifact5"

export type DamageType =
	"Bullet"
	| "Melee"
	| "Claw"
	| "Fire"
	| "Electric"
	| "Chemical"
	| "Radiation"
	| "Gravity"
	| "Psi"
	| "Fall"
	| "Starvation"
	| "Dehydration"
	| "Bleeding"
	| "Emission"

-- Доля поглощаемого урона 0..1 по типам.
export type Protection = { [string]: number }

export type LaunchStats = {
	kind: "Shell" | "Rocket", -- граната по дуге или ракета с двигателем
	speed: number, -- studs в секунду
	gravity: number, -- доля обычного падения
	radius: number, -- радиус взрыва, studs
	penetration: number, -- сколько пулевой защиты не спасает от осколков
}
export type WeaponStats = {
	kind: "Firearm" | "Melee",
	slot: WeaponSlot,
	damage: number, -- урон за попадание (за дробину для дробовика)
	rpm: number, -- выстрелов/ударов в минуту
	range: number, -- studs
	magazine: number?,
	ammoTypes: { string }?,
	reloadTime: number?,
	pellets: number?,
	spread: number, -- градусы
	headshotMultiplier: number,
	conditionLossPerShot: number,
	automatic: boolean,
	staminaCost: number?, -- для ближнего боя
	noise: number?, -- множитель слышимости: встроенный глушитель
	launch: LaunchStats?, -- стреляет снарядом, который летит и взрывается; damage тогда урон взрыва
	-- особенности именных стволов
	tough: boolean?, -- не клинит и стреляет даже разбитым
	recoil: number?, -- множитель отдачи
	pierce: number?, -- 0..1, какую часть пулевой защиты не замечает с любым патроном
	refund: boolean?, -- попадание в голову возвращает патрон в магазин
	sealed: { string }?, -- занятые слоты обвесов
}

export type AmmoStats = {
	caliber: string,
	damageMultiplier: number,
	penetration: number, -- 0..1, игнорирует часть пулевой защиты
	tag: string?, -- слово на HUD перед запасом, когда у ствола два вида патронов
	hide: number?, -- пробитие по зверю у патрона против брони, как у обычного. См. Combat.bite
	slug: { spread: number, range: number }?, -- вместо дроби одна пуля. См. Combat.loadout
}

export type ArmorStats = {
	protection: Protection,
	conditionLossPerHit: number,
	beltShield: number?, -- какую долю излучения артефактов на поясе гасит свинцовая подкладка
	speedMultiplier: number?,
	carryBonus: number?,
	noSprint: boolean?, -- в этом костюме не бегают
	hearing: number?, -- множитель дальности, с которой слышен бег
}

export type ConsumableStats = {
	health: number?,
	food: number?,
	water: number?,
	stamina: number?,
	radiation: number?, -- отрицательное значение выводит радиацию
	bleeding: number?, -- отрицательное значение уменьшает кровотечение
	useTime: number?,
}

export type ArtifactStats = {
	radiationPerSecond: number?,
	healthPerSecond: number?,
	staminaRegen: number?, -- множитель-добавка к регенерации, 0.2 = +20%
	carryWeight: number?,
	bleedingResist: number?, -- 0..1
	protection: Protection?,
}

export type ThrowableStats = {
	kind: "Bolt" | "Grenade",
	damage: number?,
	radius: number?, -- studs
	fuse: number?, -- секунд до взрыва
}

export type ModSlot = "Muzzle" | "Sight" | "Magazine" | "Underbarrel"

-- Подствольный гранатомёт, установленный на оружие.
export type UnderbarrelStats = {
	ammo: string, -- id гранаты (ammo_vog / ammo_m209)
	damage: number,
	reloadTime: number,
	launch: LaunchStats,
}

-- Модификация оружия. Множители по умолчанию 1, magazine — прибавка.
export type ModStats = {
	slot: ModSlot,
	fits: { string }, -- id оружия
	spread: number?,
	range: number?,
	noise: number?,
	reload: number?,
	recoil: number?, -- множитель отдачи (компенсатор)
	magazine: number?,
	scoped: boolean?, -- оптический прицел (ПСО-1, SUSAT)
	zoom: number?, -- сужение поля зрения в оптике, градусы
	reticle: string?, -- "pso1" | "susat"
	underbarrel: UnderbarrelStats?,
}

export type ItemDef = {
	id: string,
	base: string?, -- именная вещь: id обычной, от которой взяты модель, звуки, хват и обвесы
	name: string,
	description: string,
	category: ItemCategory,
	rarity: Rarity,
	weight: number, -- кг за единицу
	basePrice: number,
	maxStack: number,
	hasCondition: boolean,
	icon: string?, -- rbxassetid
	model: string?, -- имя модели в ReplicatedStorage.Zone.Assets.Items
	weapon: WeaponStats?,
	ammo: AmmoStats?,
	armor: ArmorStats?,
	consumable: ConsumableStats?,
	artifact: ArtifactStats?,
	mod: ModStats?, -- ставится через AttachMod
	throwable: ThrowableStats?, -- бросается через ThrowItem
}

-- Экземпляр предмета в инвентаре.
export type ItemInstance = {
	uid: string,
	id: string,
	count: number,
	slot: number, -- позиция в сетке рюкзака (1..Config.Inventory.GridSlots)
	condition: number?, -- 0..1, только для hasCondition
	loaded: number?, -- патронов в магазине
	loadedAmmo: string?, -- id патронов в магазине
	glLoaded: number?, -- 0 или 1: заряжен ли подствольный гранатомёт
	glAmmo: string?, -- id гранаты в подствольнике
	mods: { [string]: string }?, -- ModSlot -> id модификации
	upgrades: { [string]: number }?, -- id улучшения (Shared/Upgrades) -> ступень
}

export type Inventory = {
	items: { [string]: ItemInstance },
	equipment: { [string]: string }, -- EquipSlot -> uid
	activeWeapon: WeaponSlot?,
	money: number,
	nextUid: number,
}

-- ============================================================ Персонаж

export type SurvivalStats = {
	health: number,
	maxHealth: number,
	food: number, -- 100 = сыт, 0 = голод
	water: number, -- 100 = напоен, 0 = жажда
	stamina: number,
	radiation: number, -- доза 0..Config.Survival.MaxRadiation
	bleeding: number, -- интенсивность 0..Config.Survival.MaxBleeding
}

-- ============================================================ Квесты

export type QuestObjectiveKind = "Kill" | "Collect" | "Reach" | "Talk" | "Event" | "Interact"

export type QuestObjectiveDef = {
	kind: QuestObjectiveKind,
	-- Kill: archetypeId или "faction:<FactionId>"; Collect: itemId; Reach: RegionId; Talk: giverId/traderId;
	-- Event: id события ("EmissionSurvived") или "Clear:<Garrison>" — место зачищено, "Escort:<GuestId>" — человек доведён; Interact: ObjectiveId маркера Zone_QuestObject
	target: string,
	count: number,
	text: string,
	hint: string?, -- где искать и что делать, простыми словами
	gives: string?, -- Interact: предмет, который остаётся у игрока (ключ)
	finds: string?, -- Interact: вещь, которую игрок нашёл на этом шаге. Выдаётся один раз
	camp: boolean?, -- Interact: место рядом с костром запоминается, после гибели игрок очнётся здесь
	source: string?, -- Collect: с кого это добывают (archetypeId), чтобы показать место на карте
	inOrder: boolean?, -- засчитывается только после всех предыдущих целей
	note: string?, -- Interact: что игрок при этом увидел или услышал
}

export type QuestReward = {
	money: number?,
	items: { { id: string, count: number } }?,
	reputation: { [string]: number }?,
}

export type QuestDef = {
	id: string,
	title: string,
	description: string,
	giver: string, -- traderId / giverId
	receiver: string?, -- кому сдавать, если не тому, кто дал
	story: boolean,
	requires: { string }?,
	requiresAny: { string }?, -- достаточно одного из списка: здесь сходятся ветки развилки
	since: { string }?, -- задание вставлено в сюжет позже: у кого уже взято или сдано любое из этих, тому оно засчитано
	excludes: { string }?, -- взятое или выполненное задание из списка закрывает это (развилка)
	auto: boolean?, -- начинается само, у заказчика не берётся и ему не сдаётся
	signal: string?, -- судьба сигнала (Endings.signal): чем кончился выбор стороны
	minReputation: { faction: string, value: number }?,
	objectives: { QuestObjectiveDef },
	rewards: QuestReward,
	consumeCollected: boolean?,
}

export type QuestState = "Active" | "ReadyToTurnIn"

export type QuestProgress = {
	id: string,
	progress: { number },
	acceptedAt: number,
}

export type QuestLog = {
	active: { [string]: QuestProgress },
	completed: { [string]: number }, -- questId -> сколько раз выполнен
}

-- ============================================================ Профиль (DataStore)

export type SavedSquad = {
	size: number,
	region: string,
	to: string?,
	progress: number,
	timer: number,
	supplies: number?, -- нет в сохранениях до 25.12.2026
	finds: number?,
	goal: string?, -- зачем идёт (Core/ALife)
}

export type ProfileData = {
	version: number,
	stats: SurvivalStats,
	inventory: Inventory,
	quests: QuestLog,
	reputation: { [string]: number },
	karma: number, -- общая репутация по поступкам (Core/Karma)
	respawnPoint: string?,
	introSeen: boolean, -- вступление показано, игра начата
	playTime: number,
	deaths: number,
	kills: { [string]: number },
	createdAt: number,
	ending: string?, -- достигнутая концовка
	fallen: { [string]: boolean }?, -- GiverId убитых командиров (Data/Leaders)
	alife: { [string]: SavedSquad }?, -- состояние отрядов Зоны
	points: { [string]: string }?, -- id точки -> группировка, которая её держит
	rating: number, -- счёт игрока среди сталкеров (Core/Rating)
	people: any, -- люди отрядов поимённо и последние погибшие (Core/People)
	nests: { [string]: number }?, -- SpawnId -> сколько там осталось живых (полные точки не пишутся)
	trophies: { [string]: boolean }?, -- стволы главарей, которые уже побывали в рюкзаке (Data/Ringleaders)
	boxes: { [string]: number }?, -- ContainerId -> через сколько секунд ящик снова наполнится
	chest: { any }?, -- личный ящик: вещи в виде LootDrop (Core/Chest)
	stashes: { [string]: string }?, -- ContainerId -> "known" | "taken" (Core/Stashes)
	camps: { [string]: boolean }?, -- SpawnId лагерей, где игрок был: туда водят проводники (Core/Trek)
	anomalyTurn: number?, -- сколько раз выбросы сдвигали аномалии (Core/AnomalyField)
	saves: { [string]: SaveSlot }?, -- "manual1".."manual5", "quick" (F5) и "auto": слепки, к которым игрок может вернуться
	prefs: any, -- личные настройки (Shared/Prefs); от хода игры не зависят
	difficulty: string, -- Shared/Difficulty; выбирается в новой игре, меняется в настройках
}

export type SaveSlot = {
	at: number, -- os.time()
	place: string?, -- название места
	pos: { number }?, -- где стоял игрок; nil — у костра
	hour: number?, -- время суток
	data: any, -- профиль без saves
}

-- ============================================================ Снимки для клиента (S->C)

export type StateSnapshot = {
	health: number,
	maxHealth: number,
	food: number,
	water: number,
	stamina: number,
	maxStamina: number,
	radiation: number,
	maxRadiation: number,
	bleeding: number,
	weight: number,
	maxWeight: number,
	hardWeight: number,
	sprinting: boolean,
	crouching: boolean, -- стойка задаётся сервером (SetCrouch)
	dead: boolean,
	inShelter: boolean,
	reloading: boolean,
}

export type InventorySnapshot = {
	items: { ItemInstance }, -- отсортировано по slot
	equipment: { [string]: string },
	activeWeapon: WeaponSlot?,
	money: number,
	weight: number,
	maxWeight: number,
	hardWeight: number,
	gridSlots: number,
	artifactSlots: number, -- ячеек на поясе
}

export type QuestView = {
	id: string,
	title: string,
	description: string,
	story: boolean,
	giver: string,
	giverName: string,
	ready: boolean,
	objectives: {
		{
			text: string,
			current: number,
			required: number,
			done: boolean,
			hint: string?,
			spots: { Vector3 }?,
		}
	}, -- spots: где это найти; Y ниже -30 — под землёй
	back: Vector3?, -- где ждёт тот, кто дал задание (когда оно выполнено)
	rewards: QuestReward,
	brief: QuestBrief?, -- только в разговоре: что о задании говорит заказчик
}

-- Подробности задания словами заказчика (Data/Briefs).
export type QuestBrief = { about: string, where: string, why: string, danger: string }

-- Ответ AcceptQuest и TurnInQuest: что сказал собеседник и что объявляет игра.
export type QuestOutcome = {
	text: string?, -- реплика собеседника: согласие или благодарность
	reward: string?, -- «300 рублей, 20 патронов 9x18»: строка от лица игры, только при сдаче
	after: string?, -- есть ли ещё работа (при сдаче)
}

-- Наводка на следующее доступное сюжетное задание (КПК и карта).
export type QuestLead = {
	id: string,
	title: string,
	giver: string,
	giverName: string,
	at: Vector3?,
	hint: string,
}

export type QuestSnapshot = {
	active: { QuestView },
	completed: { string },
	leads: { QuestLead }?,
	ending: string?, -- id концовки, если сюжет завершён
	endingText: string?,
	signal: { id: string, title: string, text: string }?, -- что стало с сигналом после выбора стороны
}

export type ReputationSnapshot = {
	-- ключ: id группировки или "Karma" (общая репутация, у неё есть и название)
	[string]: { value: number, attitude: "Hostile" | "Neutral" | "Friendly", name: string? },
}

-- Точки, за которые воюют группировки. taker — кто занимает точку прямо сейчас.
export type PointView = { id: string, name: string, x: number, z: number, owner: string, taker: string? }
export type WarSnapshot = {
	points: { PointView },
	sides: { { id: string, points: number, squads: number, people: number } }, -- силы группировок
}

-- Рейтинг сталкеров: первые места, место игрока и последние погибшие.
export type LadderSnapshot = {
	score: number,
	place: number,
	total: number,
	rows: { { place: number, name: string, faction: string, score: number, you: boolean } },
	graves: { { name: string, faction: string, score: number, place: number, killer: string? } },
}

-- Событие Зоны на карте КПК.
export type EventView = {
	id: string,
	title: string,
	text: string,
	glyph: string,
	x: number?, -- nil: место неизвестно
	z: number?,
	endsAt: number, -- workspace:GetServerTimeNow()
	danger: boolean, -- там стреляют
}
-- Эфир: новости Зоны, свежие в начале. hour — игровое время.
export type ZoneSnapshot = { events: { EventView }, news: { { text: string, hour: number } } }

export type TraderStockEntry = {
	id: string,
	count: number,
	price: number,
	condition: number?,
}

-- Реплика игрока в разговоре. index 0 — вернуться к началу.
export type DialogChoice = { index: number, text: string }

export type UpgradeOffer = {
	id: string,
	name: string,
	note: string, -- что даёт ступень
	level: number, -- сделано ступеней
	max: number,
	price: number?, -- цена следующей ступени; nil — всё сделано или мастер не умеет
	locked: string?, -- почему мастер не берётся
}

export type TraderView = {
	traderId: string,
	name: string,
	faction: string,
	attitude: "Hostile" | "Neutral" | "Friendly",
	stock: { TraderStockEntry },
	buysCategories: { ItemCategory },
	sellPrices: { [string]: number }, -- uid -> цена, за которую торговец купит предмет игрока
	repairPrices: { [string]: number }, -- uid -> цена ремонта (только если торговец чинит)
	upgrades: { [string]: { UpgradeOffer } }, -- uid -> что мастер может улучшить
	greeting: string, -- текущая реплика собеседника
	choices: { DialogChoice },
	questOffers: { QuestView },
	questTurnIns: { string },
	questActive: { QuestView }, -- взятые здесь и ещё не сделанные: о них можно переспросить
}

export type DialogView = {
	giverId: string,
	name: string,
	faction: string,
	greeting: string,
	choices: { DialogChoice },
	questOffers: { QuestView },
	questTurnIns: { string },
	questActive: { QuestView }, -- взятые здесь и ещё не сделанные: о них можно переспросить
}

-- Вещи убитого. key 0 — оружие из рук, дальше номер в списке; с id он уходит обратно в LootTake.
export type LootItem = {
	key: number,
	id: string,
	count: number,
	condition: number?,
	upgrades: { [string]: number }?,
	loaded: number?, -- патронов в магазине, их можно забрать отдельно (LootUnload)
}

export type LootView = {
	title: string,
	endsAt: number, -- workspace:GetServerTimeNow(), когда тело исчезнет
	items: { LootItem },
	note: boolean?, -- в КПК убитого есть непрочитанная запись (LootRead)
	cells: number?, -- это личный ящик: сколько в нём ячеек
	drag: boolean?, -- это тело человека, его можно оттащить (DragBody)
}

-- Тайник, о котором игрок узнал и который ещё не забрал.
export type StashView = { id: string, title: string, hint: string, x: number, z: number }
export type StashSnapshot = { StashView }

export type WorldEventPhase = "Calm" | "Warning" | "Active" | "Aftermath"

export type WorldEventSnapshot = {
	kind: string, -- "Emission" | "MutantPack" | "SupplyDrop"
	phase: WorldEventPhase,
	startedAt: number, -- workspace:GetServerTimeNow()
	endsAt: number,
	position: Vector3?,
	message: string?,
}

-- Переход: как игрок попадает из одного места в другое. По виду клиент выбирает сцену.
export type PassageKind = "Walk" | "Door" | "Ladder" | "Boat" | "Gate"
export type PassageView = {
	kind: PassageKind,
	down: boolean, -- спускается
	depth: number, -- перепад высоты, studs
	name: string, -- куда идёт
	from: Vector3,
	to: CFrame, -- где окажется и куда будет смотреть
	hours: number?, -- сколько игровых часов заняла дорога с проводником
}

export type NotifyKind = "Info" | "Success" | "Warning" | "Danger" | "Quest" | "Trade" | "Radio"

export type Notification = {
	kind: NotifyKind,
	text: string,
	duration: number?,
}

export type HitInfo = {
	position: Vector3,
	targetId: string?, -- id NPC, если попали в NPC
	damage: number,
	headshot: boolean,
	killed: boolean,
}

export type DeathInfo = {
	cause: DamageType,
	killer: string?, -- имя/архетип убийцы
	respawnAt: number, -- GetServerTimeNow()
	stashPosition: Vector3?,
}

-- Унифицированный ответ на RemoteFunction.
export type ActionResult = {
	ok: boolean,
	err: string?, -- код ошибки, см. CONTRACTS.md
	message: string?, -- человекочитаемый текст (RU)
	data: any?,
}

export type FullSync = {
	state: StateSnapshot,
	inventory: InventorySnapshot,
	quests: QuestSnapshot,
	reputation: ReputationSnapshot,
	worldEvent: WorldEventSnapshot,
	war: WarSnapshot,
	ladder: LadderSnapshot,
	zone: ZoneSnapshot,
	stashes: StashSnapshot,
	prefs: any, -- Shared/Prefs
	serverTime: number,
	contractVersion: number,
}

return nil
