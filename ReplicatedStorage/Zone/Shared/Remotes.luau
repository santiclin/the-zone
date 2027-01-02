--!strict
-- The Zone: реестр сетевых каналов. Единственный источник правды по именам RemoteEvent/RemoteFunction.
-- Сервер создаёт экземпляры в ReplicatedStorage.Zone.Remotes при старте (Remotes.createAll).
-- Клиент получает их через Remotes.event(name) / Remotes.func(name) (с WaitForChild).
-- Полное описание аргументов и ответов: CONTRACTS.md.
-- Владелец: Claude (backend).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

-- Сервер -> клиент (RemoteEvent, OnClientEvent)
Remotes.ServerEvents = {
	StateSync = "StateSync", -- (StateSnapshot)
	InventorySync = "InventorySync", -- (InventorySnapshot)
	QuestSync = "QuestSync", -- (QuestSnapshot)
	ReputationSync = "ReputationSync", -- (ReputationSnapshot)
	WarSync = "WarSync", -- (WarSnapshot)
	LadderSync = "LadderSync", -- (LadderSnapshot) рейтинг сталкеров
	ZoneSync = "ZoneSync", -- (ZoneSnapshot) события на карте и новости эфира
	StashSync = "StashSync", -- (StashSnapshot) тайники, отмеченные на карте
	WorldEvent = "WorldEvent", -- (WorldEventSnapshot)
	Notify = "Notify", -- (Notification)
	HitConfirm = "HitConfirm", -- (shotId: number, hits: {HitInfo})
	ShotFired = "ShotFired", -- (shooter: Instance, origin: Vector3, endpoints: {Vector3}, weaponId: string)
	DamageTaken = "DamageTaken", -- (amount: number, damageType: DamageType, sourcePosition: Vector3?)
	AnomalyImpulse = "AnomalyImpulse", -- (impulse: Vector3) клиент применяет к своему HumanoidRootPart
	TraderOpen = "TraderOpen", -- (TraderView)
	DialogOpen = "DialogOpen", -- (DialogView)
	Phrase = "Phrase", -- (who: Instance, text: string) человек говорит одну фразу: субтитр внизу экрана, голос
	Overheard = "Overheard", -- (who: Instance, text: string, seconds: number) люди говорят между собой, игрок рядом
	LootOpen = "LootOpen", -- (LootView) игрок обыскивает убитого человека
	InteractionClosed = "InteractionClosed", -- () торговля/диалог/обыск закрыты сервером (отошёл, умер, тело исчезло)
	NpcHit = "NpcHit", -- (model: Model, position: Vector3, direction: Vector3, headshot: boolean, killed: boolean) в NPC попали: кровь, рывок, вскрик
	Explosion = "Explosion", -- (position: Vector3, radius: number) вспышка и звук взрыва
	GrenadeOut = "GrenadeOut", -- (thrower: Model) враг сейчас бросит гранату: крик и звук чеки
	Slam = "Slam", -- (position: Vector3, radius: number) бегемот ударил ногой по земле: пыль, толчок, гул
	Poltergeist = "Poltergeist", -- (kind: "lift" | "fly" | "fall" | "gone", part: BasePart?, from: CFrame, way: Vector3, seconds: number, land: CFrame?) вещь поднята, брошена, падает; полтергейст рассеялся
	Death = "Death", -- (DeathInfo)
	Respawned = "Respawned", -- ()
	FinaleStep = "FinaleStep", -- (kind: "Thrown" | "Portal") игрока выбросило на станцию или он прошёл портал: вспышка, звук
	EndingScene = "EndingScene", -- ({id, title, text}) капсулы разбиты: последняя сцена. Клиент ответит EndingDone
	Passage = "Passage", -- (PassageView) игрок лезет в люк, плывёт на лодке или входит в ворота: сцена перехода. Клиент ответит PassageDone
	ReloadState = "ReloadState", -- (reloading: boolean, duration: number)
	Sleep = "Sleep", -- (duration: number, hours: number) игрок уснул у костра: затемнение на duration секунд
	ItemUsed = "ItemUsed", -- (itemId: string, duration: number) началось использование предмета (движение рук), 0: прервано
}

-- Клиент -> сервер (RemoteEvent, FireServer). Без ответа.
Remotes.ClientEvents = {
	FireWeapon = "FireWeapon", -- (shotId: number, origin: Vector3, direction: Vector3, aimed: BasePart?, sights: boolean?, underbarrel: boolean?)
	MeleeAttack = "MeleeAttack", -- (direction: Vector3, heavy: boolean?)
	Reload = "Reload", -- (underbarrel: boolean?, ammoId: string?) ammoId: другой вид патронов, старые вернутся в рюкзак
	SwitchWeapon = "SwitchWeapon", -- (slot: WeaponSlot | nil)
	SetSprint = "SetSprint", -- (sprinting: boolean)
	SetCrouch = "SetCrouch", -- (crouching: boolean) стойку и скорость задаёт сервер
	SetLamp = "SetLamp", -- (on: boolean) фонарь игрока
	SetNvg = "SetNvg", -- (on: boolean) прибор ночного видения
	ThrowItem = "ThrowItem", -- (itemId: string, direction: Vector3) болт или граната из рюкзака
	Respawn = "Respawn", -- () очнуться у костра после смерти, не раньше DeathInfo.respawnAt
	IntroDone = "IntroDone", -- () вступление показано или пропущено
	EndingDone = "EndingDone", -- () последняя сцена показана или пропущена
	PassageDone = "PassageDone", -- () сцена перехода показана или пропущена, игрок видит новое место
	SavePrefs = "SavePrefs", -- (prefs: Prefs) личные настройки: звук, мышь, клавиши (Shared/Prefs)
	Cheat = "Cheat", -- (code: string) "GOD" включает и выключает неуязвимость
	StopUse = "StopUse", -- () игрок нажал огонь, пока лечится или ест: бросить, вещь цела
	CloseInteraction = "CloseInteraction", -- () игрок закрыл окно торговли/диалога/обыска
}

-- Клиент -> сервер (RemoteFunction, InvokeServer). Ответ: ActionResult.
Remotes.Functions = {
	RequestFullSync = "RequestFullSync", -- () -> ActionResult{data = FullSync}
	UseItem = "UseItem", -- (uid: string)
	EquipItem = "EquipItem", -- (uid: string, slot: EquipSlot?)
	UnequipItem = "UnequipItem", -- (slot: EquipSlot)
	MoveItem = "MoveItem", -- (uid: string, slot: number) перемещение/обмен в сетке рюкзака
	DropItem = "DropItem", -- (uid: string, count: number?)
	DragBody = "DragBody", -- (on: boolean) взять тело, которое сейчас обыскивает, или отпустить
	LootTake = "LootTake", -- (key: number, itemId: string, count: number?) взять вещь убитого -> LootView
	LootUnload = "LootUnload", -- (key: number, itemId: string) вынуть патроны из оружия убитого, само оружие остаётся -> LootView
	LootTakeAll = "LootTakeAll", -- () -> LootView
	LootRead = "LootRead", -- () прочитать запись в КПК убитого: тайник появится на карте -> LootView
	LootPut = "LootPut", -- (uid: string, count: number?) положить свою вещь к убитому или в личный ящик -> LootView
	SplitStack = "SplitStack", -- (uid: string, count: number)
	AttachMod = "AttachMod", -- (weaponUid: string, modUid: string)
	DetachMod = "DetachMod", -- (weaponUid: string, slot: ModSlot)
	UnloadWeapon = "UnloadWeapon", -- (weaponUid: string) патроны из магазина в рюкзак
	LoadWeapon = "LoadWeapon", -- (weaponUid: string, ammoId: string) набить магазин патронами из рюкзака
	SaveGame = "SaveGame", -- (kind: "manual1".."manual5" | "quick") сохранить сейчас в эту ячейку
	LoadGame = "LoadGame", -- (kind: "manual1".."manual5" | "quick" | "auto") вернуться к сохранению, в том числе после смерти
	NewGame = "NewGame", -- (difficulty: string?) стереть прогресс и начать заново
	SetDifficulty = "SetDifficulty", -- (difficulty: string) сменить сложность текущей игры
	DialogChoose = "DialogChoose", -- (npcId: string, index: number) -> {text, choices: {DialogChoice}}
	Buy = "Buy", -- (traderId: string, itemId: string, count: number)
	Sell = "Sell", -- (traderId: string, uid: string, count: number)
	Repair = "Repair", -- (traderId: string, uid: string)
	Upgrade = "Upgrade", -- (traderId: string, uid: string, upgradeId: string)
	AcceptQuest = "AcceptQuest", -- (questId: string)
	TurnInQuest = "TurnInQuest", -- (questId: string)
	AbandonQuest = "AbandonQuest", -- (questId: string)
}

local FOLDER_WAIT = 30

local function getFolder(): Instance
	local zone = ReplicatedStorage:WaitForChild("Zone", FOLDER_WAIT)
	assert(zone, "ReplicatedStorage.Zone not found")
	local folder = zone:WaitForChild("Remotes", FOLDER_WAIT)
	assert(folder, "ReplicatedStorage.Zone.Remotes not found")
	return folder
end

-- Только сервер: создать все каналы. Идемпотентно.
function Remotes.createAll()
	assert(RunService:IsServer(), "Remotes.createAll is server-only")
	local zone = ReplicatedStorage:FindFirstChild("Zone")
	if zone == nil then
		local f = Instance.new("Folder")
		f.Name = "Zone"
		f.Parent = ReplicatedStorage
		zone = f
	end
	assert(zone)
	local folder = zone:FindFirstChild("Remotes")
	if folder == nil then
		local f = Instance.new("Folder")
		f.Name = "Remotes"
		f.Parent = zone
		folder = f
	end
	assert(folder)

	local function ensure(name: string, className: string)
		local existing = folder:FindFirstChild(name)
		if existing and existing.ClassName ~= className then
			existing:Destroy()
			existing = nil
		end
		if existing == nil then
			local r = Instance.new(className)
			r.Name = name
			r.Parent = folder
		end
	end

	for _, name in Remotes.ServerEvents do
		ensure(tostring(name), "RemoteEvent")
	end
	for _, name in Remotes.ClientEvents do
		ensure(tostring(name), "RemoteEvent")
	end
	for _, name in Remotes.Functions do
		ensure(tostring(name), "RemoteFunction")
	end
	folder:SetAttribute("Ready", true)
end

function Remotes.event(name: string): RemoteEvent
	local r = getFolder():WaitForChild(name, FOLDER_WAIT)
	assert(r and r:IsA("RemoteEvent"), "RemoteEvent not found: " .. name)
	return r
end

function Remotes.func(name: string): RemoteFunction
	local r = getFolder():WaitForChild(name, FOLDER_WAIT)
	assert(r and r:IsA("RemoteFunction"), "RemoteFunction not found: " .. name)
	return r
end

return Remotes
