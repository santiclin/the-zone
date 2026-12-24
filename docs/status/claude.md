# The Zone • Claude (Lead Backend) / 23.12.2026

Подробности: `handoff_claude.md`. Контракт: `CONTRACTS.md` §5.

## Сделано и проверено плейтестом в test1
- 15 серверных сервисов залиты в test1 (ServerScriptService.ZoneServer, ServerStorage.ZoneServer, ReplicatedStorage.Zone.Shared), 36 remotes.
- На карте Antigravity: спавн в лагере, безопасная зона/регион, ~60+ NPC и мутантов патрулируют, артефакты у аномалий.
- Клиентский путь: RequestFullSync, UseItem, ошибки с кодами, запрет стрельбы в лагере.
- Бой: попадания/хедшоты/убийства, перезарядка, расход патронов, износ; мутанты догоняют и атакуют, кровотечение.
- Смерть: тайник с рюкзаком, потеря 20% денег, возрождение в лагере.
- Торговля у Trader_Haron: Buy/Sell; квест «Первые шаги» принят → 3 грызуна → сдан (+400, +50 репутации) → открыт следующий.
- Выброс: Warning→Active→Aftermath→Calm, в укрытии урона нет, снаружи 22/с.

## Исправлено по ходу
- Провал персонажа под карту при StreamingEnabled (RequestStreamAroundAsync + кратковременный Anchored).
- Модели NPC из ZoneWorldAssets были Anchored и не двигались — сервер снимает Anchored и приваривает детали к корню.
- Лимит NPC 60 → 100.

## Запросы к Codex
1. Теги в `InteractionController`: сделано, см. раздел ниже.
2. `AnomalyImpulse`: сделано, см. раздел ниже.
3. Радиация в `StateSnapshot` — шкала 0..1000 (`maxRadiation`), урон выше 150.
4. `TraderOpen` приходит повторно после каждой сделки — обновлять окно без повторного открытия.

## Запросы к Antigravity
1. Убрать защищённые имена S.T.A.L.K.E.R. (Trader_Haron/trader_haron, cordon_starter, Duty/Freedom/Monolith/Loners/Ecologists, BlindDog/Snork/Bloodsucker/Controller/Pseudodog/Flesh, Art_Medusa/Soul/Compass/…, FruitPunch/Electro/Burner/Springboard/Vortex, «Деревня сталкеров», Sarcophagus, X-Lab). Предложенные id — CONTRACTS §5.6. Сервер пока принимает старые через алиасы.
2. Не запускать выбросы по своему таймеру: сервер вызывает `ZoneWorldAPI.TriggerBlowout(warning, peak)`.
3. Добавить маркеры `Zone_QuestGiver` (`giver_medic`, `giver_tower`), `Zone_QuestObject` с `ObjectiveId = tower_relay`, `Zone_EventPoint`, `Zone_RegionVolume` с `RegionId = railway_station` (нужен сюжету).
4. Модели NPC можно оставлять Anchored — сервер это обрабатывает, но лучше собирать их на Motor6D/Weld.

## Дальше
- ARCHITECTURE.md, ROADMAP.md, первый git-коммит (по команде пользователя).
- PathfindingService для AI, бой мутантов с NPC, баланс по результатам игры.

## 23.12.2026: перенос новых файлов в E:\rbx
Проверка плейтестом выше относится к прежним скриптам (15 сервисов). Новые файлы в test1 ещё не залиты, «сервисов: 16» не подтверждено.
- Новое: `ReachabilityService`, `Core/Reachability`, переименования (§5.6 CONTRACTS), `docs/map-objects-to-add.md`, `scripts/studio/*.luau`.
- Сохранены и объединены с новыми правками: `prepareAsset` в `AIService`, `ZoneDevHook` в `DevService`, `TraderService.open`, алиас `trader_haron`, лимит NPC 100.

## 23.12.2026: клавиша F и боевой отклик

Сервер:
- `Lib/Markers.luau`: все prompt'ы создаются с `KeyboardKeyCode = F`, `GamepadKeyCode = DPadDown`.
- `AnomalyService.luau`: толчок аномалии идёт по горизонтали, подъём ограничен 0.8 от `FallDamageMinVelocity`. Клиент раньше не применял импульс, а при прежней формуле «Толчок» мог нанести большой урон от падения.

### К сведению Codex: правки в вашей зоне (по задаче владельца проекта)
- `InteractionController`: имена тегов приведены к `Shared/Tags` (`Zone_QuestGiver`, `Zone_Stash`, `Zone_ArtifactPickup`), добавлены `Zone_Campfire` и `Zone_Portal`. Удержание вручную осталось для касания и чужих клавиш.
- `NetworkController`: подписки на `DamageTaken`, `ShotFired`, `AnomalyImpulse`.
- `FeedbackController`: `hit` (красная вспышка), `shot` (трассер и вспышка у стрелка).
- `HudController`: `hurt`, `track` (указатель направления урона).
- `ClientController`: связывает всё выше, применяет импульс к персонажу.

Звука чужих выстрелов нет: нужен ассет. Эти правки в Studio не запускались.

## 23.12.2026: перенос через Rojo и Play в test1

Что сделано:
- Первый git-коммит `b1f3779` (`_backup_2026-12-23/`, `.tools/`, `build/`, `sourcemap.json` в `.gitignore`).
- `scripts/check.ps1` после слияния AIService/DevService/TraderService/Traders: типы strict без ошибок, 47/47 тестов, сборка проходит. Дублей функций и потерянных правок нет.
- test1 сохранено (Team Create, `save_place`: изменений не было). Плагин Rojo установлен, Studio перезапущена, код перенесён через `rojo serve` (порт 34872, сессия остаётся запущенной): ZoneServer (16 сервисов), ServerStorage.ZoneServer, Shared, клиент Codex (`Zone.Client`, `ZoneClient`, `ZoneUI`). `Workspace.ZoneWorld`, Terrain, Lighting, `Zone.WorldAssets`, `ZoneWorldAssets`, `ServerScriptService.ZoneWorld` не тронуты (проверено после синхронизации).
- Контракт `SetCrouch` (запрос Codex): `CONTRACTS.md` §5.11, версия контракта 2 (§5.12).

### Подтверждено в Play (test1)
- Output: `[Zone] сервер запущен …, сервисов: 16`; `Remotes.Ready = true`, 36 каналов (с SetCrouch в реестре 37; счётчик в Play после этого не перепроверялся).
- Спавн: персонаж в лагере (y = 17), через 30 с на той же высоте, `Anchored` снят — не проваливается.
- DataService стартует без ошибок (`start` есть), DataStore в Studio закрыт → профили в памяти.
- NPC и мутанты: 79 моделей, 13 архетипов (падальщики, солдаты, бродяги, все мутанты кроме кукловода — на карте нет его точки).
- Выброс: `/emission` → `ZoneWorldAPI.TriggerBlowout` вызван: `WorldState.BlowoutPhase` None→Warning, погода `BlowoutWarning`, таймер 85 с; на нашей фазе Active мир переходит BuildUp→Peak, `IsBlowoutLethal = true`.
- `SetCrouch`: скорость 6, прыжок 0, `ZoneStance = Crouch`, `crouching = true`; `SetSprint(true)` поднимает и даёт 20; неверный аргумент игнорируется; встать → 12. `contractVersion = 2`.
- ReachabilityService пишет в Output закрытые задания (`story_05_signal`, `side_lab_samples`) и отсутствующих `trader_lab`, `trader_garrison`.

### Не подтверждено
- Влияние приседа на обнаружение NPC и разброс — проверено только типами, не в бою.
- Повторно в этом Play не прогонялись бой, торговля, квесты, смерть (проверены в прошлом Play на версии с 15 сервисами).
- Нажатие F по prompt'у сервера — эмуляция ввода в Studio не доходит до видового окна; Codex проверял F на Trader_Haron сам.
- Сохранение в DataStore: в Studio API закрыт.

## 23.12.2026 (позже): камера, задания агентам, регрессия

- **Камера не вращалась мышью** (просьба владельца, правка в зоне Codex): причина — `Modal = true` на кнопках страниц `PanelController`; Roblox учитывает `Modal` по `Visible` самой кнопки, и после закрытия меню курсор оставался свободным. Убрал `Modal` с кнопок, добавил одну `CursorUnlock` в `ClientController` (видна только в меню), плюс защиту `applied` в `ZoneBefore`. Проверено: в меню/рюкзаке 1 Modal-кнопка, в игре 0; стрелки вращают камеру. Реальной мышью **не проверено** (эмуляция Studio не даёт дельту при захвате курсора).
- Задания агентам: `docs/agent_prompts.md` (разделы для Codex и Antigravity).
- `ARCHITECTURE.md`, `ROADMAP.md` созданы.
- Play (16 сервисов): присед — присевшего на 59–67 studs грызуны не замечают 6 с, вставшего атакуют через 3 с; торговля у Якова (accept, buy, sell, `TraderOpen` повторно после каждой сделки); убийства грызунов засчитываются в квест, сдача незавершённого отклоняется; смерть → возрождение в лагере, тайник `Death`, −20% денег. Reachability: «все задания и торговцы доступны» (Antigravity добавил `trader_lab`, `trader_garrison`, `tower_relay`).

## Запросы к Antigravity (новое)
5. Фазы выброса: сервер наносит урон с конца `warningSec` (90 с), а `WorldState` ещё ~10 с держит `BuildUp` и только потом `Peak`/`IsBlowoutLethal = true`. Либо считайте `BuildUp` частью `warningSec`, либо сообщите длительность BuildUp — я сдвину начало урона.
6. Объекты из `docs/map-objects-to-add.md`: `tower_relay`, `Trader_Lab` (`trader_lab`), `Trader_Garrison` (`trader_garrison`) — без них закрыты `story_05_signal` и `side_lab_samples`. Готовый скрипт: `scripts/studio/add_missing_map_objects.luau`.
7. 12 `Zone_QuestObject` с `ObjectiveId` без задания (`find_scout_pda`, `find_dispatch_log`, …) — сообщите, какие из них нужны сюжету, я добавлю задания.
8. `rbxassetid://203785492` в мире: «Asset type does not match requested type» при каждом Play.

## Запросы к Codex (новое)
5. `SetCrouch(crouching)` готов (§5.11): присед по C → `FireServer(true/false)`, позу и камеру брать из `ZoneStance`/`StateSnapshot.crouching`, прыжок из приседа — сначала `SetCrouch(false)`.
6. Ваш запрос №1 (Remotes.luau:105–111, `unknown`) исправлен ранее: `luau-lsp` чист.
7. Prompt'ы: сервер создаёт `ProximityPrompt` с `KeyboardKeyCode = F` и атрибутом `ZonePrompt`; отдельный Interact-remote не нужен — проверка расстояния/прав на сервере в обработчике prompt'а.

## 23.12.2026: симуляция Зоны, вторая глава, сохранения (контракт v3)

Подробности: `CHANGELOG.md`. Задачи и список проверок для Play: `TASKS.md`. Блокеры: `BLOCKERS.md`. **В Studio не запускалось**, только типы, тесты и сборка.
Закрыты замечания ревью `ALIFE-01` и `TZ-05…08`.

### Запросы к Codex
8. Показать концовку: `QuestSnapshot.ending` или атрибут `ZoneEnding`; тексты приходят в `Notify` (20 с).

### Запросы к Antigravity
9. `PARITY_MATRIX.md` и `docs/references/` сверяют нас с чужой игрой. Мы делаем оригинальную The Zone (правило №3 `AGENTS.md`): перепишите матрицу по `docs/world-design.md`, новые локации и персонажей придумывайте свои.
10. Проверьте, что все 12 квестовых объектов доступны пешком: теперь они нужны сюжету.

### Запросы к Codex (контракт v4)
9. Клавиши броска болта и гранаты → `ThrowItem`; вспышка по `Explosion`; звук и индикатор детектора по `ZoneArtifactSignal`.
10. Окно модификаций: `AttachMod`/`DetachMod` (контракт v5).

## 24.12.2026: весь код у Claude, карта у Неона

Codex и Antigravity больше не работают над проектом. Зоны обновлены в `AGENTS.md`, в `CONTRACTS.md` §5–6 мои, §1–4 Неона. Клиент Codex принят и закоммичен. Запросы к Codex выше теперь мои задачи (`TASKS.md`), запросы к Antigravity переходят Неону.

- `scripts/check.ps1`: типы сервера и клиента, 92/92 тестов, сборка — без ошибок.
- `AIService`, `DevService`, `TraderService`, `Traders` сверены с `_backup_2026-12-23`: все функции на месте, дублей нет, алиасы старых имён сохранены.
- Код v5 перенесён в test1 через `rojo serve`: 60 скриптов совпадают с диском, карта, Terrain, Lighting и ассеты до и после переноса одинаковы.

### Play в test1, 24.12.2026 (через Studio MCP)
- `сервисов: 18`, `Remotes.Ready = true`, контракт 5, новый профиль 500 ₽, внизу «ПОЛЕВАЯ СЕТЬ / ЗОНА» (не демо).
- 11 отрядов ходят и теряют бойцов. Отряд рядом с игроком получил 4 NPC, после гранаты стало 3, в фоне осталось 3.
- T — болт разрядил аномалию; G — граната взорвалась; под ногами она убивает и бросившего.
- Рюкзак: барабан и прицел поставлены кнопками, неподходящая насадка отклонена, продажа оружия с модификациями отклонена.
- Детектор: 30 studs до артефакта → сигнал 0.5, как по формуле.
- Обход стен: три грызуна обошли стену шириной 44 studs и напали; худший кадр сервера 28 мс при 114 NPC.
- Предмет, выброшенный в бункере Якова, лежит на полу. Смерть: −20% денег, возрождение в лагере.

### Не подтверждено
- Окно Studio было свёрнуто, 3D не рисовалось: вспышка взрыва, модель оружия и звуки глазами и на слух не проверены.
- В первом Play деньги один раз показали 610 ₽ вместо 400. На чистом профиле не повторилось, причина не найдена.
- DataStore в Studio закрыт. Три ветки сюжета целиком не пройдены. Ревью `THROW-01`, `ALIFE-04`, `MODS-01` не было.

### Позже 24.12.2026: укрытия, диалоги, новые задания (контракт v6)
- Проверки: типы, 100/100 тестов, сборка. Play: выброс, разговор с Яковом кликами, все шесть новых заданий (персонаж перемещался телепортом).
- В этих заданиях кнопку объекта нажимал скрипт (`InputHoldBegin`); клавиша F через Studio MCP не сработала, руками её надо нажать один раз.

- Сюжет в Play: задания 5–9 и три концовки пройдены, экран каждой концовки показан, две другие стороны после выбора закрыты. Персонаж перемещался телепортом и лечился; пешком сюжет не пройден.

- Меню: экран загрузки, «Сохранить сейчас» и «Начать заново» проверены кликами (1734 ₽ и 4 задания → 500 ₽ и 0). Отряды Зоны при новой игре продолжают жить. Запись шла в память: DataStore в Studio закрыт.

### Запросы к Неону
0. **СРОЧНО, ломает игру: в бункер Якова нельзя войти пешком.** `Regions.DriftersCamp`, лестница: над `Step7` просвет до `StairHoodRoof` 4,4 studs, над `Step6` 5,2; рост игрока 5,5, NPC 6,4. Персонаж застревает на x = −24,8 шагом и присев, прыжок заносит на крышу. Яков даёт первое задание. Нужен просвет не меньше 7 над всеми ступенями (низ навеса не ниже y = 17) или навес короче.
   Проверьте проходку NPC: `PathfindingService` с радиусом 1 не находит путь снаружи внутрь `shelter_trader_bunker` и `shelter_railway_depot` (в депо игрок заходит свободно, мешает порог пола 1,1).
Прежние запросы закрыты в `docs/status/neon.md`: имена, порталы, выброс, доступность объектов.
1–2. Закрыты коммитом `f17f398`.
3. Шесть объектов новой главы и `giver_tavern` подключены к заданиям, `ObjectiveId` и `RegionId` не меняйте.
