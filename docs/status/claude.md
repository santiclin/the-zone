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
