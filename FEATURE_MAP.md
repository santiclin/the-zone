# FEATURE_MAP.md — где что реализовано

| Функция | Логика | Сервис | Данные |
|---|---|---|---|
| Выживание | `Core/Survival` | `VitalsService` | `Shared/Config` |
| Инвентарь, вес, экипировка | `Core/Inventory` | `InventoryService` | `Shared/Items` |
| Стрельба, износ, клин | `Core/Combat` | `CombatService` | `Shared/Items` |
| NPC и мутанты рядом с игроком | — | `AIService` | `Data/Npcs` |
| Фоновая жизнь Зоны | `Core/ALife` | `ALifeService` | `Data/Regions`, `Data/Squads` |
| Задания, развилка | `Core/QuestLogic` | `QuestService` | `Data/Quests`, `Data/Endings` |
| Репутация | `Core/Reputation` | `FactionService` | `Shared/Factions` |
| Торговля, ремонт | `Core/Economy` | `TraderService` | `Data/Traders` |
| Добыча, тайники | `Core/Loot` | `LootService` | `Data/LootTables` |
| Аномалии, артефакты | — | `AnomalyService` | `Data/Anomalies` |
| Выброс, события | — | `WorldEventService` | `Shared/Config` |
| Сохранение | `Core/Profile`, `Core/Lease` | `DataService`, `PlayerService` | — |
| Проходимость карты | `Core/Reachability` | `ReachabilityService` | — |
| Интерфейс, камера, оружие в руках | `Zone/Client/*` (Codex) | — | — |
| Карта, погода, свет | `Workspace.ZoneWorld`, `ZoneWorldAPI` (Antigravity) | `Lib/WorldBridge` | — |
