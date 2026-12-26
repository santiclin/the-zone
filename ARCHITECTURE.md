# ARCHITECTURE.md — The Zone

Одиночная survival RPG в Roblox. Сервер авторитарен: клиент только просит, сервер проверяет, считает и рассылает результат.

## Слои

```
ReplicatedStorage.Zone.Shared   контракты: Types, Config, Items, Factions, Remotes, Tags   (сервер + клиент)
ServerStorage.ZoneServer.Core   чистая логика без Roblox API (тестируется в Lune)
ServerStorage.ZoneServer.Data   данные: Npcs, Squads, Points, Regions, LootTables, Keys, Anomalies, Traders, Quests, Dialogs, Endings
ServerScriptService.ZoneServer  Main.server.luau → Lib/* → Services/* (Roblox API, сеть, мир)
ReplicatedStorage.Zone.Client   клиент (HUD, панели, камера, оружие)
Workspace.ZoneWorld + ZoneWorld* мир (живёт в месте, не в git): карта, маркеры Zone_*, атмосфера, ZoneWorldAPI
```

Правило зависимостей: `Services → Core/Data → Shared`. `Core` не знает про `Services` и Roblox-сервисы; `Data` описывает контент; `Shared` не зависит ни от чего, кроме `Types`.

## Запуск сервера

`Main.server.luau` создаёт remotes (`Remotes.createAll`, атрибут `Remotes.Ready`), затем по порядку вызывает `init()` у всех сервисов, потом `start()`:

| # | Сервис | Ответственность |
|---|---|---|
| 1 | DevService | Только Studio: отладочный полигон без маркеров, чат-команды, `ZoneDevHook` для автотестов |
| 2 | DataService | DataStore с арендой по токену сессии (`Core/Lease`), очередью записи, повторами, режимом «в памяти» для Studio |
| 3 | PlayerService | Сессии, профиль, спавн персонажа (стриминг + кратковременный Anchored), снимки и их рассылка, автосейв |
| 4 | InventoryService | UseItem/Equip/Unequip/Move/Split, выдача предметов другим сервисам |
| 5 | VitalsService | Тик выживания, урон с бронёй, смерть, скорость (вес, спринт, присед), прыжок, падение |
| 6 | EnvironmentService | Объёмы карты: безопасные зоны, укрытия, радиация, регионы |
| 7 | FactionService | Репутация и отношение фракций |
| 8 | LootService | Контейнеры, тайники (трупы, выброшенное, рюкзак после смерти, сбросы) |
| 9 | AIService | NPC и мутанты: спавн по кругу, восприятие, состояния, атаки, трупы |
| 10 | CombatService | Стрельба (серверный разброс и raycast), ближний бой, перезарядка |
| 11 | AnomalyService | Урон/импульсы аномалий, артефакты |
| 12 | ThrowService | Болты и гранаты: полёт, взрыв, разрядка аномалий |
| 13 | QuestService | Журнал заданий, прогресс по событиям, награды |
| 14 | TraderService | Торговля, квестодатели, диалоги, ремонт, улучшения |
| 15 | RoutineService | Жители лагерей: дела по часам, костёр, сон, путь между постами |
| 16 | WorldEventService | Выброс (+ `ZoneWorldAPI.TriggerBlowout`), стаи, сбросы припасов |
| 17 | ALifeService | Фоновые отряды (`Core/ALife`), война за точки (`Core/War`): offline-запись ↔ настоящие NPC рядом с игроком, радиоперехваты |
| 18 | RespawnService | Смерть и возрождение, костры, порталы |
| 19 | MetricsService | Статистика для Creator Hub (`Lib/Metrics`): только слушает остальных |
| 20 | ReachabilityService | Отчёт в Output: какие задания и торговцы недоступны на текущей карте |

Связь между сервисами: прямые `require` по направленному графу (порядок выше) и `Lib/Signal` для событий снизу вверх (`VitalsService.Died`, `AIService.NpcKilled`, `EnvironmentService.RegionEntered`). Циклов нет.

## Данные игрока

`Session` (в памяти, `PlayerService`) содержит `ProfileData` (сохраняемое: статы, инвентарь, квесты, репутация, точка возрождения, счётчики) и рантайм-поля (персонаж, спринт, присед, окружение, перезарядка, открытое окно торговли).

Синхронизация: сервисы помечают `PlayerService.markDirty(session, key)`, а `Heartbeat` рассылает снимки с ограничением частоты (`State` 0.1 с + каждые 0.5 с, `Inventory` 0.15 с, `Quests` 0.3 с, `Reputation` 0.5 с). Изменение инвентаря автоматически обновляет и квесты (цели Collect).

Сохранение: копия профиля через `Profile.sanitize` → `DataService.save` (UpdateAsync + `lock`). Загрузка всегда проходит `Profile.migrate` и `sanitize`, поэтому битые и старые сейвы не роняют сервер.

## Сеть и защита

- Все каналы перечислены в `Shared/Remotes.luau`; сервер создаёт их при старте.
- `Lib/Net`: rate limit (token bucket) на каждое клиентское событие и 12 RemoteFunction/с на игрока, `pcall` вокруг обработчиков, ответы `ActionResult {ok, err, message, data}`.
- Валидация аргументов (`Net.isString/isCount/isVector`) в каждом обработчике; состояние (жив, занят, перезарядка, дистанция до торговца) проверяется на сервере.
- Стрельба: клиент присылает направление, сервер сам применяет темп, патроны, клин, разброс и raycast; хитмаркер — только из `HitConfirm`.
- Движение: `WalkSpeed`/`JumpHeight` выставляет сервер по весу, выносливости, спринту и приседу.

## Мир

Сервер находит всё на карте через `CollectionService` (`Zone_*`, схема — `CONTRACTS.md` §2). Значения атрибутов приводятся к оригинальным id через временные алиасы (`Factions.resolve`, `Npcs.resolveMutant`, `Anomalies.resolve`, `Traders.canonicalId`, `LootTables.get`). Визуал и звук выброса и аномалий — у мира (`ZoneWorldAPI`, атрибуты `IsActive`/`LastTriggeredAt`), игровая логика — у сервера.

## Проверки

`scripts/check.ps1`: Rojo sourcemap → `luau-lsp analyze` (strict) → Lune-тесты `tests/*.spec.luau` (харнесс эмулирует `script`/`game`/`require` по sourcemap) → `rojo build`. Интеграционные проверки — Play в Studio (MCP `execute_luau` + `ZoneDevHook`).
