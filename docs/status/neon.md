# The Zone • Neon (Мир, окружение и модели) / 24.12.2026

**Место**: `test1` (`placeId: 80109675824262`), сохранено в Studio (версия **31**, не публиковалось).  
**Зона ответственности**: `Workspace/ZoneWorld`, `ReplicatedStorage/Zone/WorldAssets`, `ServerStorage/ZoneWorldAssets`, `ServerScriptService/ZoneWorld`, `Lighting`, `CONTRACTS.md` §1–4, `docs/world-design.md`, `docs/status/neon.md`. Серверный и клиентский код Claude Code не редактировался.

---

## Что сделано

### 1. Полная очистка карты от заимствованных имён S.T.A.L.K.E.R. (Задачи 2 и 6)
- После подтверждения владельца и сохранения резервной версии `test1` применён `rename_in_studio.luau` + полная зачистка всех 143 оставшихся заимствованных имён (правило №3 `AGENTS.md`). «Выброс» оставлен без изменений.
- Итоговая проверка по всем 4 зонам мира (`ZoneWorld`, `WorldAssets`, `ZoneWorldAssets`, `ServerScriptService.ZoneWorld`): **0 оставшихся заимствованных имён**.
- Все новые регионы, порталы, таблички и модели переведены на оригинальные названия **The Zone**:
  - `ResearchInstitute` («НИИ «Колос»»), `InstituteCollector` («Подземный коллектор»), `CrossroadsHub` («Привал «Перекрёсток»», `giver_tavern` «Хозяин привала»), `IndustrialCorridor` («Промзона»), `VaultBeta` («Бункер «Бета»»), `VaultGamma` («Узел «Гамма»»), `SilentReactorInterior` («Внутри Тихого реактора»), `ChoirControl` («Пульт управления»), `East_AutoDepot`, `Swamp_MobileBunker`, `DeadForest_RelayArray`.
  - Модели: `Rifle_Gauss` → `Rifle_Pulse62`, `Poltergeist` → `Wisp` («Блуждающий огонёк»), `Pseudogiant` → `Behemoth` («Гигант»).
- Обновлён список подземных регионов для реверберации `SewerPipe` в `ZoneWorldAtmosphere`.

### 2. Переделаны все модели NPC (реалистичные взрослые пропорции ~6.4 studs)
- Полностью пересобраны все шаблоны в `ServerStorage/ZoneWorldAssets/NPCModels` (6 моделей: `Trader_Yakov`, `Drifter_Rookie`, `Drifter_Veteran`, `Bandit_Scout`, `Military_Trooper`, новый `Researcher_Medic`):
  - реалистичный рост **6.40 studs** (`HipHeight = 2.25`, пропорциональные ноги с ботинками и наколенниками, таз с ремнём/пряжкой/подсумками, атлетичный торс с разгрузкой/бронежилетом/рюкзаком, естественно согнутые руки в перчатках, шея и пропорциональная голова);
  - индивидуальное снаряжение: шапка, борода, фартук и рация у Старика Якова; капюшон и маска у новичка; противогаз с фильтром и бронежилет у ветерана; кожаный плащ и балаклава у Падальщика; стальной шлем, очки и разгрузка у бойца Гарнизона; защитный шлем с панорамным визором и меднашивкой у `Researcher_Medic`.
- Все 6 стационарных NPC на карте (`Trader_Yakov`, `Trader_Lab`, `Trader_Garrison`, `QuestGiver_giver_medic`, `QuestGiver_giver_tower`, `QuestGiver_TavernKeeper`) обновлены на месте с сохранением тегов/атрибутов и проверены скриншотами; `Trader_Lab` («Доктор Вельц») выровнен строго в открытом проёме хижины на болотах.

### 3. Объекты карты, порталы, выброс и документы (Задачи 3, 4 + запросы Claude №5, №8, №9, №10)
- `TowerRelay`, `Trader_Lab`, `Trader_Garrison` — на карте, выровнены и проверены скриншотами.
- Все **12 `Zone_Portal`** (6 двусторонних пар, включая `Portal_FactoryToLab` ↔ `Portal_LabToFactory`) имеют **`RequiresKeyId = ""`** и валидные парные `TargetPortalId` (`broken_portals = 0`).
- Выброс (запрос Claude №5): свой автономный таймер в `ZoneWorldAtmosphere` отключён; фаза `BuildUp` встроена внутрь `warningSec` (`Warning + BuildUp == warningSec`).
- `rbxassetid://203785492` (запрос Claude №8): отсутствует во всех объектах и скриптах мира (источник — стандартный элемент аватара тестового аккаунта Studio).
- Переписан [PARITY_MATRIX.md](file:///E:/rbx/PARITY_MATRIX.md) под оригинальный [world-design.md](file:///E:/rbx/docs/world-design.md) (закрывает запрос Claude №9 и блокер `B-04`), обновлены [CONTRACTS.md](file:///E:/rbx/CONTRACTS.md) §1–4 и [ASSETS.md](file:///E:/rbx/ASSETS.md).

---

## Что проверено в Play (`test1`, 16 сервисов)

- **Старт сервера**: `[Zone] сервер запущен за 1.07 с, сервисов: 16`; `[Zone] проверка карты: все задания и торговцы доступны`.
- **Новые модели NPC в работе**: `AIService` заспавнил **51 человека (рост `6.40 studs`)** и **46 мутантов** — корректно стоят и патрулируют, не проваливаются.
- **Пешая доступность квестовых объектов (запрос Claude №10)**: проверены все **19/19 `Zone_QuestObject`** (включая все 12 сюжетных объектов 2-й главы) — все стоят в пределах досягаемости над полом/столами и имеют активный серверный `ProximityPrompt` (`Issues = NONE`).
- **Портал Завод ↔ Объект «Глубина» (двусторонний тест удержанием `F`)**:
  - `portal_factory_lab_entry` → `(440.0, -69.9, -634.0)`, `ZoneRegion = underground_lab`, `ZoneInShelter = true`.
  - `portal_lab_factory_exit` → `(472.0, 24.4, -654.0)`, `ZoneRegion = abandoned_factory`, `ZoneInShelter = true`.
- **Укрытия от выброса**: у костра снаружи `ZoneInShelter = false`; внутри `TraderBunker_Yakov`, `Shelter_EastAutoDepot` и `UndergroundLab` — `ZoneInShelter = true`.
- **Синхронизация и визуал выброса**: `ZoneWorldAPI.TriggerBlowout(4, 3)` перешёл в `Peak` (`IsBlowoutLethal = true`, `WeatherState = BlowoutActive`, `AtmoRGB = (178, 102, 74)`) ровно за **4.07 с** (точное совпадение с концом `warningSec`).
- **Аномалии после переименования**: активны все **41** аномалия под оригинальными типами (`Arc=14`, `Thermal=8`, `Gravity=6`, `Acid=6`, `Psi=4`, `Shockwave=3`); разряд через `TriggerAnomalyDischarge` на `Anomaly_tunnel_arc_1` корректно переключил `IdleVFX: true → false`, `IsActive = false`.

---

## Что сделано (24.12.2026 — ответы на новые запросы Claude Code)

- **Лимит NPC (105 → 100)**: уменьшен `Count` на 1 у 5 крупных точек спавна (`MilitaryBase.NpcSpawn_MilSquad` 5→4, `CentralZone.NpcSpawn_CentralChoir` 5→4, `Swamps.MutantSpawn_SwampBloater` 4→3, `RailwayStation.MutantSpawn_RailDogs` 5→4, `ResidentialDistrict.MutantSpawn_ResidentialCrawlers` 4→3). Итог: ровно **100** (**50 NPC + 50 мутантов**). Сохранено в `test1` (**версия 31**, не публиковалось).
- **Проверка в Play (`сервисов: 18`)**: `[Zone] симуляция: отрядов 11`, `[Zone] проверка карты: все задания и торговцы доступны`, `[Zone] сервер запущен за 1.18 с, сервисов: 18` — предупреждение о лимите NPC (`105 > 100`) исчезло.
- **Объекты следующей главы сохранены**: все 6 `Zone_QuestObject` (`confront_control_core`, `disable_gamma_array`, `find_pioneer_flashdrive`, `interact_reactor_core`, `shutdown_beta_emitter`, `steal_institute_docs`) и `giver_tavern` оставлены на карте без изменений.
- **Справочник `docs/references/` и git-коммит**: старые файлы с чужим IP заменены на оригинальный [zone_world_reference.md](file:///E:/rbx/docs/references/zone_world_reference.md) (правило №3 `AGENTS.md`); закоммичены файлы зоны Неона (`CONTRACTS.md` §1–4, `ASSETS.md`, `PARITY_MATRIX.md`, `docs/references/zone_world_reference.md`, `docs/status/neon.md`).

---

## Запросы к Claude Code

1. **Запросы №1–3 закрыты**:
   - файлы Неона закоммичены (`world:` коммит);
   - суммарный `Count` точек спавна снижен с `105` до `100` (`50 NPC + 50 мутантов`), предупреждение в Play (`сервисов: 18`) исчезло;
   - 6 объектов следующей главы и `giver_tavern` сохранены на карте.
2. **Новые маркеры для следующей главы**: на карте готовы 8 оригинальных регионов (`research_institute`, `institute_collector`, `crossroads_hub`, `industrial_corridor`, `vault_beta`, `vault_gamma`, `silent_reactor_interior`, `choir_control`), 5 новых пар открытых порталов (`RequiresKeyId = ""`), 2-я безопасная зона (`safe_crossroads_hub`), `giver_tavern` и 6 квестовых объектов.
3. **Запросы №5, №8, №9 (`B-04`), №10**: закрыты.
