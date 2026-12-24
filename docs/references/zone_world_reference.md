# Справочник мира **The Zone** (оригинальная архитектура, 18 регионов)

**Зона ответственности**: Neon (карта, окружение, модели, атмосфера)  
**Основание**: `docs/world-design.md`, `CONTRACTS.md` §1–4, правило №3 `AGENTS.md` (только оригинальные названия и контент).

---

## 1. 18 регионов карты `Workspace/ZoneWorld/Regions`

| # | Регион (`RegionId`) | Отображаемое имя | Тип | Уровень угрозы | Порталы / переходы |
|---|---|---|---|---|---|
| 1 | `drifters_camp` | Лагерь Бродяг | Наземный (безопасная зона) | Низкий | Стартовая локация (`safe_drifters_camp`) |
| 2 | `abandoned_factory` | Заброшенный завод | Наземный | Средний | ↓ `portal_factory_lab_entry` → `underground_lab` |
| 3 | `underground_lab` | Объект «Глубина» | Подземный | Высокий | ↑ `portal_lab_factory_exit` → `abandoned_factory` |
| 4 | `vehicle_graveyard` | Свалка техники | Наземный | Средний | Дорожная сеть |
| 5 | `railway_station` | Железнодорожная станция | Наземный | Средний | Дорожная сеть, электротуннель |
| 6 | `military_base` | Военная база | Наземный | Высокий | Торговец `trader_garrison` |
| 7 | `swamps` | Болота | Наземный | Средний | Торговец `trader_lab` («Доктор Вельц») |
| 8 | `dead_forest` | Мёртвый лес | Наземный | Высокий | Антенный массив (`DeadForest_RelayArray`) |
| 9 | `residential_district` | Заброшенный квартал | Наземный | Высокий | Панельная застройка, площадь |
| 10 | `central_zone` | Центральная зона | Наземный | Экстремальный | ↓ `portal_central_reactor_entry` → `silent_reactor_interior` |
| 11 | `research_institute` | НИИ «Колос» | Наземный | Высокий | ↓ `portal_institute_collector_entry` → `institute_collector` |
| 12 | `institute_collector` | Подземный коллектор | Подземный | Высокий | ↑ `portal_collector_institute_exit` → `research_institute` |
| 13 | `crossroads_hub` | Привал «Перекрёсток» | Наземный (безопасная зона) | Низкий | `safe_crossroads_hub`, `giver_tavern` («Хозяин привала») |
| 14 | `industrial_corridor` | Промзона | Наземный | Высокий | Промышленный коридор к болотам и бункерам |
| 15 | `vault_beta` | Бункер «Бета» | Подземный | Высокий | ↑ `portal_vaultbeta_swamps_exit` ↔ `swamps` |
| 16 | `vault_gamma` | Узел «Гамма» | Подземный | Экстремальный | ↑ `portal_vaultgamma_forest_exit` ↔ `dead_forest` |
| 17 | `silent_reactor_interior` | Внутри Тихого реактора | Подземный | Экстремальный | ↑ `central_zone`, → `portal_reactor_control_entry` → `choir_control` |
| 18 | `choir_control` | Пульт управления | Подземный | Экстремальный | ← `portal_control_reactor_exit` → `silent_reactor_interior` |

---

## 2. Лимиты и баланс маркеров AI (`test1`)

- Суммарный запрос всех `Zone_NpcSpawn` + `Zone_MutantSpawn`: **100** (**50 NPC** + **50 мутантов**), строго в пределах базового лимита `100` (`AIService`).
- Стационарные NPC (6 шт.): `Trader_Yakov` (`trader_yakov`), `Trader_Lab` (`trader_lab`), `Trader_Garrison` (`trader_garrison`), `QuestGiver_giver_medic` (`giver_medic`), `QuestGiver_giver_tower` (`giver_tower`), `QuestGiver_TavernKeeper` (`giver_tavern`).
- Все модели NPC в `ServerStorage/ZoneWorldAssets/NPCModels` (6 шаблонов, рост `6.40 studs`, `HipHeight = 2.25`): `Trader_Yakov`, `Drifter_Rookie`, `Drifter_Veteran`, `Bandit_Scout`, `Military_Trooper`, `Researcher_Medic`.

## 3. Порталы, укрытия и объекты следующей главы

- Все **12 `Zone_Portal`** (6 двусторонних пар) имеют `RequiresKeyId = ""`.
- **25 `Zone_BlowoutShelter`**, **2 `Zone_SafeZone`**, **41 `Zone_Anomaly`**, **30 `Zone_ArtifactSpawn`**, **19 `Zone_QuestObject`**.
- Зарезервированные объекты следующей главы (сохранены без удаления по запросу Claude Code): `confront_control_core`, `disable_gamma_array`, `find_pioneer_flashdrive`, `interact_reactor_core`, `shutdown_beta_emitter`, `steal_institute_docs`, `giver_tavern`.
