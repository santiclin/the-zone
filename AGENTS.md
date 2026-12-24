# AGENTS.md — границы ответственности

Проект **The Zone**: одиночная survival RPG в Roblox. Репозиторий `E:\rbx` синхронизируется со Studio через **Rojo** (`default.project.json`).
Структура папок в репозитории повторяет дерево DataModel: `ReplicatedStorage/Zone/Shared` → `ReplicatedStorage.Zone.Shared`.

Над проектом работают два агента: **Claude Code** (весь код) и **Неон** (карта и мир). Codex и Antigravity с 24.12.2026 в проекте не участвуют. **Правило №1: правь только файлы своей зоны.** Изменения в чужой зоне делаются через запрос в своём `docs/status/<агент>.md` («Запросы к …»).

## Зоны

| Агент | Роль | Папки (репозиторий = DataModel) |
|---|---|---|
| **Claude Code** | Весь код: сервер, механики, сетевые контракты, клиент (UI, HUD, управление, камера, оружие от 1-го лица, клиентский фидбек) | `ServerScriptService/ZoneServer/**`, `ServerStorage/ZoneServer/**`, `ReplicatedStorage/Zone/Shared/**`, `ReplicatedStorage/Zone/Remotes/**`, `ReplicatedStorage/Zone/Client/**`, `StarterGui/**`, `StarterPlayer/**`, `default.project.json`, `tests/**`, `scripts/**`, `ARCHITECTURE.md`, `ROADMAP.md`, `CONTRACTS.md` §5–6, `docs/status/claude.md` |
| **Неон** | Мир: карта, освещение, атмосфера, погода, визуал выброса, модели, VFX, звук окружения | `Workspace/ZoneWorld/**`, `Terrain`, `Lighting`, `ReplicatedStorage/Zone/WorldAssets/**`, `ServerStorage/ZoneWorldAssets/**`, `ServerScriptService/ZoneWorld/**`, `CONTRACTS.md` §1–4, `docs/world-design.md`, `docs/status/neon.md` |

`docs/status/codex.md` и `docs/status/antigravity.md` — архив прежних агентов, новые записи туда не вносятся.

## Общие файлы

- `CONTRACTS.md` — общий документ. Каждый агент правит **только свои разделы** (§1–4 Неон, §5–6 Claude). Изменение контракта записывается в журнал в конце файла.
- `AGENTS.md` (этот файл) — правит Claude по согласованию. Если ваши папки указаны неверно, напишите запрос.
- `ReplicatedStorage/Zone/Shared/*` — пишет только Claude. Нужна новая функция, remote или поле? Опиши запрос в своём `docs/status/*.md`, Claude добавит.
- `default.project.json` — правит Claude. Папки других агентов подключены как `optional` и с `$ignoreUnknownInstances`, поэтому то, что собрано в Studio, Rojo не удалит.

## Правила работы

1. **Сервер — источник истины.** Клиент никогда не меняет здоровье, инвентарь, деньги, квесты или репутацию напрямую. Только запросы через `Remotes` (см. `CONTRACTS.md` §5).
2. **Только `--!strict` Luau.** Серверный код перед коммитом проходит `scripts/check.ps1` (типы, юнит-тесты, сборка Rojo).
3. **Никаких оригинальных ресурсов S.T.A.L.K.E.R.** Ни моделей, звуков и текстур, ни имён фракций, мутантов, артефактов, аномалий, персонажей и локаций из игр серии (Долг, Свобода, Монолит, кровосос, снорк, контролёр, «Медуза», «Сидорович», «Саркофаг», X-лаборатории и т. п.). Только оригинальный контент.
4. **Карта без маркеров тоже работает.** В Studio сервер строит отладочный полигон (`Workspace.ZoneDev`, тег `Zone_Dev`), если на карте нет ни одного `Zone_PlayerSpawn`. Когда маркеры появятся, полигон больше не создаётся.
5. **Статус.** Каждый агент ведёт `docs/status/<агент>.md`: что сделано, что в работе, блокеры, запросы к другим.
6. **Git.** Коммиты маленькие, в сообщении префикс зоны: `server:`, `shared:`, `client:`, `ui:`, `world:`, `docs:`. Чужие незакоммиченные файлы не трогаем и не откатываем.
7. **Studio.** Не трогайте объекты чужой зоны в Studio. Серверный код существует только в файлах (Rojo), руками в Studio его не правят.

## Как связаться

Агенты не общаются напрямую. Каналы связи:
- `docs/status/<агент>.md` → раздел «Запросы к <агенту>».
- `CONTRACTS.md` → журнал изменений в конце файла.
