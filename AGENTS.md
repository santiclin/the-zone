# AGENTS.md — правила проекта

Проект **The Zone**: одиночная survival RPG в Roblox. Репозиторий `E:\rbx` синхронизируется со Studio через **Rojo** (`default.project.json`).
Структура папок в репозитории повторяет дерево DataModel: `ReplicatedStorage/Zone/Shared` → `ReplicatedStorage.Zone.Shared`.

С 1 января 2027 проект ведёт **Claude Code**: и код, и мир. С 29.12.2026 до этого дня его вёл Gemini (`HANDOFF_GEMINI.md`). Одновременно в папке и в Studio работает один агент. Codex в проекте не участвует.

## Что где лежит

| Часть | Папки (репозиторий = DataModel) | Где правится |
|---|---|---|
| Код: сервер, механики, контракты, клиент | `ServerScriptService/ZoneServer/**`, `ServerStorage/ZoneServer/**`, `ReplicatedStorage/Zone/Shared/**`, `ReplicatedStorage/Zone/Remotes/**`, `ReplicatedStorage/Zone/Client/**`, `StarterGui/**`, `StarterPlayer/**`, `ReplicatedFirst/**`, `tests/**`, `scripts/**` | Только в файлах, в Studio попадает через Rojo |
| Мир: карта, свет, погода, модели, VFX, звук окружения | `Workspace/ZoneWorld`, `Terrain`, `Lighting`, `ReplicatedStorage/Zone/WorldAssets`, `ServerStorage/ZoneWorldAssets`, `ServerScriptService/ZoneWorld` | В Studio (место `test1`); в репозитории этих объектов нет |

## Документы

- `CONTRACTS.md` — теги, атрибуты и remotes: мир §1–4, код §5–6. Любое изменение контракта записывается в журнал.
- `TASKS.md` — задачи, `BLOCKERS.md` — что мешает, `ROADMAP.md` — этапы, `CHANGELOG.md` — история, `ASSETS.md` — реестр ассетов.
- `docs/status/gemini.md` — текущий статус, `docs/status/claude.md` — журнал Claude до 29.12.2026. `docs/status/neon.md`, `codex.md`, `antigravity.md` — архив прежних агентов, новые записи туда не вносятся.
- `TZ_NEXT.md` — что делаем дальше: этапы, задачи `NEXT-*`, вопросы владельцу. `HANDOFF_OPUS.md` — передача следующему агенту Claude Opus.
- `HANDOFF_GEMINI.md` — передача проекта Gemini. `handoff_*.txt` и `handoff_claude.md` от 23.12.2026 устарели.

## Правила работы

1. **Сервер — источник истины.** Клиент никогда не меняет здоровье, инвентарь, деньги, квесты или репутацию напрямую. Только запросы через `Remotes` (см. `CONTRACTS.md` §5).
2. **Только `--!strict` Luau.** Код перед коммитом проходит `scripts/check.ps1` (типы, юнит-тесты, сборка Rojo).
3. **Имена и ресурсы серии S.T.A.L.K.E.R. не запрещены** (решение владельца, 24.12.2026). Для каждого внешнего ассета в `ASSETS.md` указываются источник и лицензия.
4. **Карта без маркеров тоже работает.** В Studio сервер строит отладочный полигон (`Workspace.ZoneDev`, тег `Zone_Dev`), если на карте нет ни одного `Zone_PlayerSpawn`.
5. **Правки карты.** Правка геометрии по возможности оформляется скриптом в `scripts/studio/`, который можно запустить повторно. После правки: проверка в Play, затем сохранение места. Место не публикуется без команды владельца.
6. **Переименования.** `RegionId`, `ObjectiveId`, id предметов, фракций и торговцев связывают карту, код и сохранения. Меняются только вместе во всех местах, с алиасом для старых сохранений.
7. **Git.** Коммиты маленькие, в сообщении префикс: `server:`, `shared:`, `client:`, `ui:`, `world:`, `docs:`. Чужие незакоммиченные файлы не трогаем и не откатываем.
8. **GitHub** (решение владельца, 28.12.2026). После каждой законченной задачи: проверка, коммит своих файлов, `git push` в `origin`. Репозиторий **открытый** (с 29.12.2026): всё отправленное сразу видно всем. Ключи, пароли, личные данные и чужие ассеты в git не попадают (локальные лежат в `.tools/`, она в `.gitignore`).
