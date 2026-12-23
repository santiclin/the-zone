# Hand-off — Claude Code (Lead Backend), The Zone

Дата: 2026-12-23. Репозиторий: `E:\rbx`. Рабочий плейс: **Studio `test1` (placeId 80109675824262)** — единственное место для работы и тестов.

## 1. Что сделано

### Координация
- `AGENTS.md` — зоны агентов (Claude: сервер и общие контракты; Codex: клиент/UI; Antigravity: мир). Структура папок повторяет дерево DataModel.
- `CONTRACTS.md` §5 — серверный контракт: модель данных, все RemoteEvent/RemoteFunction, коды ошибок, использование мировых тегов `Zone_*` (§2 от Antigravity), атрибуты от сервера, DataStore. §1–4 принадлежат Antigravity, §6 — Codex.
- `default.project.json` — Rojo; папки других агентов подключены как `optional` и с `$ignoreUnknownInstances`.
- Codex уже подключил клиент к контракту (`ReplicatedStorage/Zone/Client/NetworkController.luau`).

### Общие модули `ReplicatedStorage/Zone/Shared`
`Types` (все типы), `Config` (баланс), `Items` (36 оригинальных предметов: оружие, патроны, броня, расходники, артефакты, квестовое), `Factions` (Drifters, Garrison, Ward, Researchers, Scavengers, Choir, Mutants + временные алиасы значений с карты), `Remotes` (36 каналов, сервер создаёт в `ReplicatedStorage.Zone.Remotes`), `Tags` (теги `Zone_*` из контракта Antigravity + серверные).

### Чистая логика `ServerStorage/ZoneServer/Core` (покрыта тестами)
`Inventory` (вес, стопки, сетка 40 слотов, экипировка, артефакты, защита, износ, санитизация сейвов), `Survival` (голод, жажда, выносливость, радиация 0..1000, кровотечение, регенерация, падение), `Combat` (урон, спад, броня/пробитие, разброс, клин), `Economy` (цены без арбитража), `Loot`, `Reputation`, `QuestLogic`, `Profile` (стартовый набор, миграции).

### Данные `ServerStorage/ZoneServer/Data`
`Npcs` (7 мутантов + 8 человеческих архетипов), `LootTables` (все таблицы из CONTRACTS §2.6 + трупы/сбросы), `Anomalies` (Thermal, Arc, Gravity, Shockwave, Acid, Psi, Radiation + алиасы), `Traders` (3 торговца, 2 квестодателя, пулы товаров), `Quests` (сюжет из 5 заданий + 5 побочных).

### Сервисы `ServerScriptService/ZoneServer` (Main.server.luau грузит по порядку)
| Сервис | Что делает |
|---|---|
| DevService | только Studio: если нет `Zone_PlayerSpawn`, строит полигон `Workspace.ZoneDev`; чат-команды `/give /money /heal /rad /emission /pack /drop /kill /rep /save /help` |
| DataService | DataStore с сессионной блокировкой и повторами; без доступа — профили в памяти |
| PlayerService | сессии, загрузка/сохранение, автосейв, BindToClose, спавн персонажа, рассылка снимков (`StateSync`, `InventorySync`…), `RequestFullSync` |
| InventoryService | UseItem (с useTime), Equip/Unequip/Move/Split |
| VitalsService | тик выживания, урон с бронёй, кровотечение, смерть, скорость/спринт/прыжок от веса и выносливости, урон от падения |
| EnvironmentService | `Zone_SafeZone`, `Zone_BlowoutShelter`, `Zone_RadiationZone` (с falloff), `Zone_RegionVolume` |
| FactionService | репутация, отношение, последствия убийств |
| LootService | `Zone_LootContainer` (замки, респавн), тайники: трупы, выброшенное, рюкзак после смерти, сбросы; DropItem |
| AIService | спавн по `Zone_MutantSpawn`/`Zone_NpcSpawn`, патруль, зрение (FOV + луч), слух (выстрелы, спринт), погоня, ближний/дальний бой, бегство, групповая агрессия, трупы с лутом; модели из `ServerStorage/ZoneWorldAssets` или блочные заглушки |
| CombatService | FireWeapon (серверный разброс и raycast, темп, патроны, клин, износ), MeleeAttack, Reload, SwitchWeapon |
| AnomalyService | урон/импульсы/радиация аномалий, пишет `IsActive`/`LastTriggeredAt`, артефакты у аномалий и на `Zone_ArtifactSpawn` |
| QuestService | принятие/сдача/отказ, прогресс по убийствам, регионам, `Zone_QuestObject`, событиям; награды |
| TraderService | `Zone_Trader`/`Zone_QuestGiver`: окна, Buy/Sell/Repair, рестоки, закрытие при отходе |
| WorldEventService | выброс (Calm→Warning→Active→Aftermath), урон вне укрытия, вызов `ZoneWorldAPI.TriggerBlowout`; события «стая» и «сброс припасов» |
| RespawnService | смерть → тайник с рюкзаком и частью денег, возрождение, отдых у `Zone_Campfire`, `Zone_Portal` |

### Проверки
- `scripts/check.ps1`: rojo sourcemap → `luau-lsp analyze` (strict, 0 ошибок) → Lune-тесты (`tests/*.spec.luau`, **40/40**) → `rojo build` (успешно).
- Плейтест в отдельной копии (`build/TheZone_test.rbxl`): сервер стартует (15 сервисов), полигон строится, мутанты и NPC патрулируют, 36 remotes, prompt'ы и артефакты на месте.

## 2. Известные проблемы и незавершённое
1. **Провал персонажа при спавне** (StreamingEnabled): исправлено в коде (`PlayerService.streamAround` + `freezeBriefly`), **в Studio ещё не проверено**.
2. `DataService.start` отсутствовал — добавлен, не проверен в Studio.
3. Серверный код **залит в `test1`** (39 скриптов) через MCP `execute_luau` в Edit и **проверен плейтестом в test1**: спавн, NPC, бой, смерть/возрождение, торговля, квест от начала до сдачи, выброс (итоги — `docs/status/claude.md`). Найдено и исправлено: провал под карту, неподвижные Anchored-модели NPC, лимит NPC. Место **не сохранено** (save_place не вызывался). Для автотестов в Studio есть хук `ServerStorage.ZoneDevHook` (только Studio): `Invoke("chat", "/heal")`, `Invoke("open", traderId)`, `Invoke("session")`. В test1 уже есть карта Antigravity с маркерами (2 `Zone_PlayerSpawn`, 34 аномалии, 15 точек мутантов, 11 NPC, 32 контейнера), поэтому отладочный полигон там не строится.
4. Не сделаны: `ARCHITECTURE.md`, `ROADMAP.md`, `docs/status/claude.md`, первый git-коммит.
5. **Защищённые имена S.T.A.L.K.E.R.** в контракте Antigravity (Duty/Freedom/Monolith/Loners/Ecologists, Snork/Bloodsucker/Controller/Pseudodog/Flesh/BlindDog, Art_Medusa/Soul/Compass…, FruitPunch/Electro/Burner/Springboard, trader_sidor/«Харон», «Деревня сталкеров», Sarcophagus, X-Lab). Сервер принимает их через временные алиасы; предложенные оригинальные id — CONTRACTS §5.6. Нужно попросить Antigravity переименовать.
6. Просьба к Antigravity: не запускать выбросы по своему таймеру — таймингом управляет сервер и вызывает `ZoneWorldAPI.TriggerBlowout`.
7. AI без PathfindingService (прямой `MoveTo`), мутанты не дерутся с NPC, PvP выключен.
8. Отдельное тестовое окно Studio с `TheZone_test.rbxl` ещё открыто в режиме Play — его можно закрыть, дальше работаем только в test1.

## 3. Как продолжить
```powershell
cd E:\rbx
powershell -File scripts/check.ps1        # типы + тесты + сборка
```
- Инструменты: `E:\rbx\.tools` (rojo 7.7.1, luau-lsp 1.70.1, lune 0.11.2, globalTypes.d.luau).
- MCP Studio: `claude mcp add` уже выполнен (сервер `Roblox_Studio`), в новой сессии инструменты доступны напрямую; id студии `test1` берётся через `list_roblox_studios`.
- В Studio после запуска сервера в Output: `[Zone] сервер запущен …`. Команда `/help` в чате — отладочные команды.
