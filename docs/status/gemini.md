# Статус Gemini — The Zone

## 28.12.2026 — Персонаж Волк (`giver_wolf`): вариант из Roblox Studio (`generate_avatar`) и вариант из Blender

### Что сделано
1. **Roblox Studio (`TheZone_test.rbxl`, основное место `The Zone | Stalker` не трогалось):**
   - Модель **`Wolf Camp Leader`** сгенерирована через `generate_avatar` (`pipelineName = "npc"`, `r15Plus = true`, `dynamicHead = false`) по локальному 2D-референсу `art/gemini/wolf/concept_ref_for_studio.jpg` (Nano Banana).
   - Поставлена на пол в `(0, 0, 0)` в `TheZone_test.rbxl`, сняты 6 скриншотов со всех сторон: `art/gemini/wolf/studio_wolf_{front,3q,right,left,back,face}.jpg`.
   - Проверен риг: 15 частей `MeshPart`, `Humanoid`, `HumanoidRootPart`, 15 `AnimationConstraint` (`Root`, `Waist`, `Neck`, `Left/Right` + `Shoulder/Elbow/Wrist/Hip/Knee/Ankle`), 37 костей (включая пальцы `LeftHandIndex1` и т.д.), 35 `*RigAttachment`/`*GripAttachment`, 15 `SurfaceAppearance`.
   - Также в `TheZone_test.rbxl` на `X = 25` стоит вспомогательный тест `Wolf_GenerateMesh` (статичный меш `generate_mesh`, Asset `85393335253728`, заметно хуже `Wolf Camp Leader`).
2. **Blender 5.3.1 (локально):**
   - `scripts/blender/gemini/wolf.py` → `art/gemini/wolf/wolf.glb` (13,87 МБ), `wolf.blend`, PBR 2048×2048 в `art/gemini/wolf/tex/`, общий лист 6 ракурсов `art/gemini/wolf/turnaround_all_views.jpg`.
   - 53 500 треугольников, каждая часть ≤ 17 432, `boundary = 0`, `non_manifold = 0`, рост 5,44 studs. Кисти рук — MIT `art/hands_src/right.glb`.

### Что НЕ проверено
- Работа `Wolf Camp Leader` с `Client/ActorAnimator` в Play и масштаб (сейчас рост `6,01 studs`, нужно уменьшить до `5,4–5,45 studs` при переносе в основное место).
- Основное место `The Zone | Stalker`, код игры и `ASSETS.md` не изменялись.

---

## 29.12.2026 — Прогон сюжета без GOD + реализация 9 правок владельца

### Часть 1. Прогон без GOD до остановки бота (19 заданий, `_Probe51`)
- Пройдены первые 19 заданий (`story_01_first_steps` → `story_10_garrison`, до ворот ЧАЭС в `story_11_silence`, включая `wolf_flash_drive`) без `GOD`, без `/give` и телепортов. В Play впервые проверена ветка Гарнизона (`story_10_garrison`) и событие патруля «Свободы».
- Зафиксировано 16 смертей и главные точки фрустрации:
  1. Воронка `Anomaly_works_vortex_01` (`-552, 20, -404`) стояла в 15 studs от щита архива `start_archive_power` и ваншотила игрока (теперь отключена при прореживании).
  2. Связка кровососов и Хора в коридорах Х-10, оборона дома Доктора и ворота ЧАЭС (`rad 376` + 2 кровососа + воронка; кулдаун костра не давал обновить точку возрождения у ЧАЭС).
  3. Мелкие зацепы навигации: `DriftersCamp` BoardFence, `MotorPool`/`RailwayStation` Sandbags, `CrossroadsHub` BarDoor/BarTables, `SwampHut_MainCamp.Walkway.Ramp`, `Skadovsk` `Ship.Solid`.

### Часть 2. Реализованы все 9 пунктов владельца
1. **Авто-квест к Крейну после крыс:** при сдаче `story_01_first_steps` Пидорович сразу говорит пойти к Крейну и без подтверждения выдаёт `story_01b_talk_wolf`; при обращении к `giver_wolf` задание закрывается автоматически.
2. **Исчезающие планшеты/документы + перенос квестов к Крейну:** все задания `trader_yakov`, кроме `story_01_first_steps`, перенесены на `giver_wolf` (`story_02_depot`, `story_03_first_artifact`, `story_10_drifters`, `story_11_open_air`, `side_scout_pda`, `side_scrap_hot`). В `QuestService.clearTaken` добавлено скрытие 23 подбираемых квестовых объектов (включая `find_scout_pda`) с отключением `ProximityPrompt` и сохранением состояния при перезагрузке.
3. **Убран квест «Пережить бурю» (`story_04_the_storm`):** сюжет идёт напрямую `story_03_first_artifact` → `story_05_signal` (противогаз и антирады перенесены в награду за `story_03_first_artifact`). Старые сохранения с `story_04_the_storm` чистятся безопасно.
4. **Наводка на следующий сюжетный квест:** `QuestSnapshot.leads` выводит следующее доступное сюжетное задание на карте КПК, в журнале КПК (с кнопкой «Показать на карте») и на HUD/миникарте.
5. **Меньше аномалий и артефактов + поиск артефактов всеми фракциями NPC:** ~40 % фоновых аномалий (`QuietAfter == nil`) погашены при старте (`Quiet = true`), шанс спавна артефактов уменьшен до 0.45× с общим лимитом 14. В `AnomalyService` + `AIService` бродячие NPC любых человеческих фракций замечают артефакты в зоне видимости, подбирают их и кладут в свой лут.
6. **Денежные награды за все квесты уменьшены в 2 раза.**
7. **Новые обвесы:** `mod_pso1` (ПСО-1, сетка с угольниками), `mod_susat` (SUSAT, сетка с красным пеньком), `mod_gp25` (ГП-25 под `ammo_vog`), `mod_m203` (M203 под `ammo_m209`), `mod_comp_soviet`, `mod_comp_nato`, `mod_mag_pistol`, `mod_mag_val`, `mod_mag_nato`, `mod_mag_762` + `mod_drum` на `rifle_aks74u`. Новый слот `Underbarrel`, переключение на `V`, продаются у торговцев, с геометрией от первого лица.
8. **Усиленный удар ножом ПКМ:** 2.5× урон, 2× перезарядка (блокирует и ЛКМ, и ПКМ до конца кулдауна), отдельная анимация `ViewClips.heavySlash`.
9. **Бар «Перекрёсток» и озвучка Матвея Бодяга:** `BarGuard` за решёткой говорит только `"Проходи, не задерживайся"` и повторяет её при каждом входе игрока в бар. Для `giver_tavern` локально сгенерированы 43 реплики через ElevenLabs (голос `Dmitrii`, `c7WqOA9MMYkDnQ69Cw6W`, потрачено 4929 знаков из 8801) в `art/audio/voice_giver_tavern_{1,quest_1..4}.ogg`.

### Проверка
- `scripts/check.ps1`: **ALL CHECKS PASSED** (243/243 тестов, типы server/client, Rojo build, selene, StyLua).
- **Play в Studio (проверено вживую):**
  - Авто-квест `story_01b_talk_wolf` при сдаче `story_01_first_steps` (+200 руб., реплика про Крейна) и его автозакрытие при разговоре с Крейном.
  - Перенос `side_scout_pda` к Крейну и мгновенное исчезновение `find_scout_pda` (`visParts 4 → 0`, `prompt.Enabled = false`).
  - Наводки `leads` на свежем старте (`story_01_first_steps@Пидорович`) и после Крейна (`wolf_motor_pool@Крейн`).
  - Аномалии: `31` активная из `66` (`35` погашены), артефактов `13` (≤ 14), за время сессии 3 артефакта на карте были собраны.
  - Обвесы АК-74 (`mod_pso1` + `mod_gp25` + `mod_comp_soviet` + `mod_drum`), зарядка ВОГ-25 и выстрел с взрывом.
  - Усиленный удар ножом ПКМ по секачу: `55.0` урона (`22 × 2.5`), блокировка повторного удара на `0.8 с`, разблокировка после `1.55 с`.
  - Повтор фразы `BarGuard` «Проходи, не задерживайся» на двух отдельных входах в бар.

### Что НЕ сделано / ждёт «да» владельца
- 5 новых аудиофайлов Матвея (`art/audio/voice_giver_tavern_*.ogg`) сгенерированы локально, но **НЕ загружены в Roblox** (соблюдено правило не загружать ассеты без «да»). Новые тайминги сохранены и готовы к применению сразу после загрузки.
- Перенесённые от Пидоровича к Крейну квесты и авто-квест `story_01b_talk_wolf` временно добавлены в `tests/harness.luau` (`Harness.silent`), идут текстом до отдельного «да» на доозвучку Крейна.
- Место `The Zone | Stalker` не публиковалось и не изменялось.
