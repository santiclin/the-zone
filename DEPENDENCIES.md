# DEPENDENCIES.md — зависимости систем

Общее правило: `Services → Core/Data → Shared`, циклов нет. Порядок запуска — `ARCHITECTURE.md`.

| Сервис | Требует |
|---|---|
| PlayerService | DataService |
| EnvironmentService | PlayerService |
| AIService | PlayerService, VitalsService, FactionService, LootService, EnvironmentService |
| QuestService | PlayerService, InventoryService, FactionService, AIService, EnvironmentService |
| WorldEventService | PlayerService, VitalsService, AnomalyService, AIService, LootService, QuestService |
| ALifeService | PlayerService, AIService, WorldEventService |

`Core/Profile` использует `Core/ALife` и `Data/Endings` для очистки сохранения. `PlayerService.onBeforeSave` даёт сервисам дописать своё состояние перед записью.

Инструменты (`.tools/`, не в git): Rojo, luau-lsp, Lune. Рецензенты: `codex exec -s read-only`, `agy -p`.
