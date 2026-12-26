# FEATURE_MAP.md — где что реализовано

Обновлено 26.12.2026. `Core/*` и `Data/*` лежат в `ServerStorage/ZoneServer`, сервисы в `ServerScriptService/ZoneServer/Services`, клиент в `ReplicatedStorage/Zone/Client`.

| Функция | Логика | Сервис | Данные | Клиент |
|---|---|---|---|---|
| Выживание, радиация, кровь | `Core/Survival` | `VitalsService` | `Shared/Config` | `HudController`, `Pain` |
| Инвентарь, вес, экипировка | `Core/Inventory` | `InventoryService` | `Shared/Items` | `BagScreen`, `ItemCard`, `ItemFacts` |
| Стрельба, износ, клин | `Core/Combat` | `CombatService` | `Shared/Items` | `WeaponController`, `Recoil`, `Gunfire` |
| Обвесы | `Core/WeaponMods` | `InventoryService` | `Shared/Items` | `ViewModels` |
| Улучшения у торговцев | `Shared/Upgrades` | `TraderService` | `Data/Traders` (`workshop`) | `TradeScreen` |
| Болты и гранаты | `Core/Throwing` | `ThrowService` | `Shared/Config` | `Rounds`, `Blast` |
| Гранатомёты | `Core/Throwing` | `ThrowService` | `Shared/Items` (`launch`) | `ShellController`, `Blast` |
| Оптика | — | — | `Shared/Items` | `ScopeController` |
| NPC и мутанты рядом | `Core/Alarm`, `Core/Route`, `Core/Shelter` | `AIService` | `Data/Npcs`, `Data/NpcNames` | `ActorAnimator`, `BeastController`, `Ragdoll` |
| Жители лагерей | — | `RoutineService` | маркеры `Zone_ActorPost` | `ActorAnimator` |
| Фоновая жизнь Зоны | `Core/ALife` | `ALifeService` | `Data/Regions`, `Data/Squads` | — |
| Война за точки | `Core/War` | `ALifeService` | `Data/Points` | `PdaScreen` |
| Задания, развилка, концовки | `Core/QuestLogic` | `QuestService` | `Data/Quests`, `Data/Endings` | `PdaScreen`, `CinemaController` |
| Диалоги | `Core/Dialog` | `TraderService` | `Data/Dialogs` | `TalkScreen`, `VoiceController` |
| Репутация | `Core/Reputation` | `FactionService` | `Shared/Factions` | `PdaScreen` |
| Торговля, ремонт | `Core/Economy`, `Core/Barter` | `TraderService` | `Data/Traders` | `TradeScreen` |
| Добыча, тайники, ключи | `Core/Loot` | `LootService` | `Data/LootTables`, `Data/Keys` | `InteractionController` |
| Аномалии, артефакты | — | `AnomalyService` | `Data/Anomalies` | `AnomalyController`, `AnomalySounds` |
| Выброс, события | — | `WorldEventService` | `Shared/Config` | `FeedbackController` |
| Ночь, сон, лампа | `Core/Night` | `RespawnService`, `VitalsService` | `Shared/Config` | `LampController` |
| Смерть, костры, порталы | — | `RespawnService` | — | `CinemaController` |
| Сохранение | `Core/Profile`, `Core/Lease` | `DataService`, `PlayerService` | — | `TitleScreen` |
| Статистика | `Lib/Metrics` | `MetricsService` | — | — |
| Экран загрузки | `ReplicatedFirst/ZoneLoading/Curtain` | — | — | `PanelController` (страница `Loading`), убирает `Boot.client` |
| Проходимость карты | `Core/Reachability` | `ReachabilityService` | — | — |
| Погода, свет, выброс в небе | `ServerScriptService.ZoneWorld` (в месте) | `Lib/WorldBridge` | — | `LightController`, `RainController`, `Fx` |
| Звук и музыка | — | — | — | `MusicController`, `StepSounds`, `ArsenalSounds`, `BattleSounds` |
