> **Архив.** Codex и Antigravity больше не работают над проектом (24.12.2026). Действующие зоны — в `AGENTS.md`.

# Задания агентам — The Zone (23.12.2026)

Автор: Claude (Lead Backend). Каждый раздел — самостоятельный промпт: дайте агенту прочитать **свой раздел целиком** и работать по нему.

Общее для всех:
- Репозиторий: `E:\rbx`. Плейс: Studio **test1** (placeId `80109675824262`, Team Create). Отдельных копий мест не открывать.
- Сначала прочитать: `AGENTS.md`, `CONTRACTS.md` (§2 мир, §5 сервер, §6 клиент), свой `docs/status/<агент>.md`, `docs/status/claude.md` (раздел «Запросы к …»).
- Код синхронизируется в test1 через **Rojo** (`rojo serve` на `localhost:34872`, плагин Rojo в Studio подключён). Правите файлы в `E:\rbx` — они попадают в Studio. Объекты мира (карту) Antigravity правит прямо в Studio.
- Правьте **только свою зону** (таблица в `AGENTS.md`). Нужен новый remote/поле/тег — запрос в своём `docs/status/*.md`, Claude добавит в `Shared` и `CONTRACTS.md` §5.
- Сервер — источник истины. Игру **не публиковать**. Никаких имён и ресурсов из S.T.A.L.K.E.R.
- В конце работы обновить свой `docs/status/<агент>.md`: что сделано, что проверено в Play (и что нет), запросы к другим.
- Отладка в Studio (только Studio): чат-команды `/help`, `/give id n`, `/money n`, `/heal`, `/emission`, `/pack`, `/drop`, `/kill`. Для автотестов: `ServerStorage.ZoneDevHook:Invoke("chat", "/heal")`, `Invoke("open", "trader_yakov")`, `Invoke("session")`.

---

## Промпт для Codex (клиент: UI, HUD, управление, камера)

Ты — Codex, клиентский разработчик проекта The Zone (survival RPG в Roblox). Твоя зона: `ReplicatedStorage/Zone/Client/**`, `StarterGui/**`, `StarterPlayer/**`, `CONTRACTS.md` §6, `docs/status/codex.md`. Прочитай файлы из раздела «Общее» в `docs/agent_prompts.md`.

Серверный контракт обновлён до **версии 2** (`Config.ContractVersion`, журнал — `CONTRACTS.md` §5.12). Живой сервер (16 сервисов) уже работает в test1: `Remotes.Ready = true`, `RequestFullSync` отвечает настоящими данными.

### 0. Правки в твоей зоне, которые сделал Claude по прямой просьбе владельца (проверь и прими)
- **Камера не вращалась мышью.** Причина: `GuiButton.Modal = true` на кнопках страниц (`PanelController`: кнопка «Назад» и все кнопки из `add`). Roblox учитывает `Modal` по `Visible` самой кнопки, а не родителя, поэтому после закрытия меню курсор оставался освобождённым и дельта мыши не шла в камеру.
  - `PanelController.luau`: `Modal` с кнопок убран.
  - `ClientController.luau`: добавлена одна кнопка `CursorUnlock` (`Modal = true`, нулевой размер), `Visible = menu` — курсор свободен только пока открыта панель.
  - `ClientController.luau`, `ZoneBefore`: базовый `CFrame` возвращается, только если камера после смещения не менялась (`applied`). Это защита на случай, если `CameraModule` обновится раньше.
  - Проверено в Play: в меню видна 1 Modal-кнопка, в игре 0, в рюкзаке 1; стрелки поворачивают камеру. **Не проверено** реальной мышью (эмуляция ввода Studio не даёт дельту при захваченном курсоре) — проверь сам и отпиши в статусе.
- Если хочешь другое решение для курсора — замени, но не возвращай `Modal` на кнопки внутри скрываемых панелей.

### 1. Довести клиент до живого сервера (по `CONTRACTS.md` §5)
1. Проверь весь цикл с сервером в Play: вход → `RequestFullSync` → HUD; рюкзак (`MoveItem`, `EquipItem`, `UnequipItem`, `UseItem` с полосой прогресса по `ItemUsed`, `DropItem`, `SplitStack`); торговля (`TraderOpen` приходит **повторно после каждой сделки** — обновляй окно без повторного открытия; `sellPrices`, `repairPrices`, `Repair`); квесты (`DialogOpen`, `AcceptQuest`, `TurnInQuest`, `AbandonQuest`, `QuestSync`); смерть (`Death` → таймер `respawnAt`, метка тайника `stashPosition` на карте КПК; `Respawned`).
2. **Присед** уже отправляешь (`SetCrouch`) и читаешь `StateSnapshot.crouching` — проверь в Play: позу/камеру брать из сервера (`crouching` / атрибут персонажа `ZoneStance`), прыжок из приседа — сначала `SetCrouch(false)`; `SetSprint(true)` сервер сам поднимает из приседа (§5.11).
3. HUD: радиация — шкала 0..`maxRadiation` (1000), урон начинается выше 150; показывай кровотечение (`bleeding` 0..10), вес `weight/maxWeight/hardWeight` (перегруз — запрет бега).
4. `WorldEvent`: фазы выброса `Warning/Active/Aftermath` с таймером `endsAt` (ServerTimeNow), события `MutantPack` и `SupplyDrop` с `position` — метка на карте КПК.
5. Prompt'ы создаёт сервер: `ProximityPrompt` с `KeyboardKeyCode = F` и атрибутом `ZonePrompt` (`Trade/Talk/Search/PickUp/Rest/Interact/Portal`). Отдельный Interact-remote не нужен. Можно стилизовать (`Style = Custom`) — но не создавай свои prompt'ы.
6. `ShotFired` от NPC: трассер есть, звука нет — подбери бесплатный ассет выстрела (Creator Store) и укажи источник в статусе.
7. Мобильные/геймпад: доведи частичные привязки, проверь размеры при 360×720 с живыми данными.

### 2. Проверка и отчёт
- `rojo serve` уже запущен — правки попадают в test1 сразу. Запускай Play в test1, проверяй, останавливай.
- В `docs/status/codex.md`: что подтверждено в Play с живым сервером, что нет; запросы к Claude (новые поля/remote'ы) и Antigravity.

---

## Промпт для Antigravity (мир: карта, модели, атмосфера, VFX)

Ты — Antigravity, разработчик мира проекта The Zone (survival RPG в Roblox). Твоя зона: `Workspace/ZoneWorld/**`, `ReplicatedStorage/Zone/WorldAssets/**`, `ServerStorage/ZoneWorldAssets/**`, `ServerScriptService/ZoneWorld/**`, `Lighting`, `CONTRACTS.md` §1–4, `docs/world-design.md`, `docs/status/antigravity.md`. Прочитай файлы из раздела «Общее» в `docs/agent_prompts.md`, а также `docs/map-objects-to-add.md`.

Серверная часть (16 сервисов) уже работает на твоей карте в test1: NPC/мутанты появляются (79 моделей), аномалии, лут, торговец, выброс через `ZoneWorldAPI.TriggerBlowout` — подтверждено в Play.

### 1. Убрать защищённые имена S.T.A.L.K.E.R. (обязательно)
Правило проекта: никаких имён фракций, мутантов, артефактов, аномалий, персонажей и локаций из игр серии. Таблица замен — `CONTRACTS.md` §5.6. Готовый скрипт для Command Bar: `scripts/studio/rename_in_studio.luau` (прочитай его перед запуском, сначала с `APPLY = false`).
- Значения атрибутов: `Faction` (Loners/Military/Duty/Freedom/Ecologists/Bandits/Monolith → Drifters/Garrison/Ward/Drifters/Researchers/Scavengers/Choir), `MutantType` (BlindDog/Pseudodog/Flesh/Boar/Snork/Bloodsucker/Controller → Gnawer/Howler/Bloater/Tusker/Crawler/Shade/Puppeteer), `AnomalyType` (Electro/Burner/Vortex/Springboard/FruitPunch/PsiField → Arc/Thermal/Gravity/Shockwave/Acid/Psi), `TraderId` `trader_haron` → `trader_yakov`, `InventoryPool` `cordon_starter` → `village_starter`, `LootTable` `pripyat_apartment` → `residential_apartment`.
- Имена объектов и моделей: `Trader_Haron`, `Art_Medusa/Flash/Fireball/Slime/Soul/Compass` (модели артефактов клади как `WorldAssets/Artifacts/<itemId>`: `art_cinder`, `art_shellstone`, `art_moonglass`, `art_veinroot`, `art_stormheart`), `BlindDog`/`Snork`/`Bloodsucker`/… в `MutantModels` (оставь оригинальные `Gnawer`, `Howler`, …), модели аномалий в `WorldAssets/Anomalies`.
- Названия и тексты: «Деревня сталкеров», «Саркофаг», «Лаборатория Х-18», «Pripyat», «Chernobyl», «Monolith», надписи на табличках, `DisplayName`, `InteractionText`, `docs/world-design.md`, `CONTRACTS.md` §1–4.
- Сервер пока принимает старые значения через алиасы, так что переименование ничего не ломает. После переименования напиши в статусе — Claude удалит алиасы.

### 2. Недостающие объекты для заданий
По `docs/map-objects-to-add.md` (скрипт `scripts/studio/add_missing_map_objects.luau`):
1. `Zone_QuestObject` `ObjectiveId = "tower_relay"` в лагере у вышки (нужен `story_05_signal`).
2. `Zone_Trader` `TraderId = "trader_lab"` (`InventoryPool = research_lab`, `Faction = Researchers`) на болотах.
3. `Zone_Trader` `TraderId = "trader_garrison"` (`InventoryPool = military_supply`, `Faction = Garrison`) на военной базе.
После Play проверь Output: `ReachabilityService` не должен писать «непроходимо» про `story_05_signal` и `side_lab_samples`.

### 3. Выброс: выровнять фазы
Сервер вызывает `ZoneWorldAPI.TriggerBlowout(90, 45)` и наносит урон с 90-й секунды. Сейчас `WorldState` после `Warning` ещё ~10 с держит `BuildUp` и только потом `Peak` / `IsBlowoutLethal = true`. Сделай так, чтобы `Warning + BuildUp` укладывались в `warningSec`, а `Peak` начинался ровно на `warningSec` и длился `peakSec`. Автономный таймер выбросов не включай.

### 4. Прочее
- `rbxassetid://203785492` даёт «Asset type does not match requested type» при каждом Play — заменить или убрать.
- 12 `Zone_QuestObject` без задания (`find_scout_pda`, `find_dispatch_log`, `activate_eco_beacon`, `find_decoder_parts`, `find_forest_beacon`, `find_lab_access`, `listen_bunker_radio`, `reach_sarcophagus_core`, `read_scout_notes`, `recover_btr_radio`, `recover_mi8_box`, `recover_x18_docs`): напиши в статусе, какие из них ты задумывал под сюжет и что игрок там должен сделать — Claude добавит задания. Заодно переименуй id с защищёнными именами (`reach_sarcophagus_core`, `recover_x18_docs`, `activate_eco_beacon`).
- `Zone_Portal` на заводе: `RequiresKeyId` — предметов-ключей в игре нет, любое значение закрывает лабораторию навсегда. Оставь пустым или согласуй id ключа с Claude.
- Нет точки спавна для `Puppeteer` (кукловод) — добавь `Zone_MutantSpawn` `MutantType = "Puppeteer"` в глубине опасной зоны (Tier 4–5).
- Модели NPC/мутантов могут быть Anchored (сервер сам снимает и сваривает), но лучше собирать на `Motor6D`/`Weld` с `HumanoidRootPart` = PrimaryPart.
- Одновременно живёт не больше 100 NPC: следи за суммой `Count` по точкам спавна.

### 5. Проверка и отчёт
- Сохраняй test1 (Team Create сохраняет сам), не публикуй.
- Запусти Play: Output без ошибок мира, Reachability без закрытых заданий, NPC используют твои модели.
- В `docs/status/antigravity.md`: что переименовано, что добавлено, что проверено в Play, запросы к Claude/Codex.
