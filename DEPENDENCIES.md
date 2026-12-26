# DEPENDENCIES.md — зависимости систем

Правило: `Services → Core/Data → Shared`, циклов нет. Сервисы перечислены в порядке запуска (`Main.server.luau`). Обновлено 26.12.2026.

| Сервис | Требует сервисы | Требует логику (`Core`) |
|---|---|---|
| DevService | — | QuestLogic |
| DataService | — | Lease |
| PlayerService | DataService | Inventory, Profile |
| InventoryService | PlayerService | Inventory, Survival |
| VitalsService | InventoryService, PlayerService | Combat, Inventory, Survival |
| EnvironmentService | PlayerService | Shelter |
| FactionService | PlayerService | Reputation |
| LootService | InventoryService, PlayerService | Inventory, Loot |
| AIService | AnomalyService, EnvironmentService, FactionService, LootService, PlayerService, VitalsService | Alarm, Combat, Night, Route |
| CombatService | AIService, InventoryService, PlayerService, VitalsService | Combat, Inventory, Survival, WeaponMods |
| AnomalyService | EnvironmentService, InventoryService, PlayerService, VitalsService | Inventory, Throwing |
| ThrowService | AIService, AnomalyService, InventoryService, PlayerService, VitalsService | Inventory, Throwing |
| QuestService | AIService, EnvironmentService, FactionService, InventoryService, PlayerService | Inventory, QuestLogic |
| TraderService | FactionService, InventoryService, PlayerService, QuestService, VitalsService | Barter, Dialog, Economy, Inventory |
| RoutineService | PlayerService | — |
| WorldEventService | AIService, AnomalyService, EnvironmentService, LootService, PlayerService, QuestService, VitalsService | Night |
| ALifeService | AIService, FactionService, PlayerService, TraderService, WorldEventService | ALife, War |
| RespawnService | AIService, EnvironmentService, InventoryService, LootService, PlayerService, QuestService, VitalsService, WorldEventService | Inventory, Loot, Night |
| MetricsService | AIService, EnvironmentService, PlayerService, VitalsService | — |
| ReachabilityService | — | Reachability |

`PlayerService.onBeforeSave` даёт сервисам дописать своё состояние перед записью.

Инструменты (`.tools/`, не в git): Rojo, luau-lsp, Lune, selene 0.33.0, StyLua 2.7.0. Модели и запекание: Blender 5.3. Обработка картинок: Python с numpy и Pillow.
