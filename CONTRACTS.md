# The Zone — Cross-Agent Integration Contracts (`CONTRACTS.md`)

> **Multi-Agent Ownership & Boundaries**
> С 24.12.2026 обе части ведёт Claude Code (`AGENTS.md`). Разделы ниже показывают, где мир, а где код.
>
> - **World / Environment / Tech Art** — §1–4:
>   - `Workspace/ZoneWorld`
>   - `ReplicatedStorage/Zone/WorldAssets`
>   - `ServerStorage/ZoneWorldAssets`
>   - `ServerScriptService/ZoneWorld`
> - **Claude Code (all code: server, Shared, client)** — §5–6: server combat, inventory, quests, AI, trading, survival stats, persistence, HUD, inventory UI, PDA/map, camera/weapon client feel, sound/visual HUD reactions.
>
> **Rule**: the world and the code interact only through the Tags, Attributes, and Contracts defined in this document.

---

## 1. World Hierarchy Contract

```text
Workspace/
  ZoneWorld/
    Regions/
      DriftersCamp/            -- Tier 0 starting safe haven (center: 0, 12, 0)
      RailwayStation/          -- Tier 1 embankment, bridge & depot (center: -30, 16, -250)
      Swamps/                  -- Tier 1-2 western misty wetlands (center: -380, 6, -80)
      VehicleGraveyard/        -- Tier 2 eastern irradiated scrapyard (center: 360, 14, -260)
      AbandonedFactory/        -- Tier 2-3 industrial complex (center: 440, 16, -640)
      MilitaryBase/            -- Tier 3 fortified barracks & helipad (center: -460, 22, -560)
      DeadForest/              -- Tier 3 scorched red-bark ravine forest (center: -140, 20, -760)
      ResidentialDistrict/     -- Tier 3-4 abandoned panel blocks (center: 220, 18, -1020)
      UndergroundLab/          -- Tier 4 subterranean Depth facility (center: 440, -75, -640)
      CentralZone/             -- Tier 5 Silent Reactor & blowout epicenter (center: 0, 26, -1380)
    RoadsAndSignage/           -- Seamless dirt/asphalt road network & Zone signs
    WorldMarkers/              -- Region volume triggers & navigation waypoints
    RuntimeVFX/                -- Dynamic rain/blowout/anomaly world VFX instances

ReplicatedStorage/
  Zone/
    WorldAssets/
      WorldState               -- Folder holding live replicated World Attributes (read-only for client/gameplay)
      Weapons/                 -- Original weapon 3D models (Tool-ready / visual prefabs)
      Artifacts/               -- Original glowing anomaly artifact 3D models
      Equipment/               -- Gas masks, medkits, bolts, detectors, backpacks, suits
      Anomalies/               -- Anomaly VFX prefab templates
      Audio/                   -- Spatial ambient / weather / blowout / anomaly audio definitions

ServerStorage/
  ZoneWorldAssets/
    NPCModels/                 -- Original drifter, trader, bandit, military NPC rig templates
    MutantModels/              -- Original mutant rig templates (Gnawer, Bloater, Tusker, Crawler, Shade, Howler, Puppeteer, Wisp, Behemoth)
    PropPrefabs/               -- Reusable modular building/wreck/cover prefabs

ServerScriptService/
  ZoneWorld/
    ZoneWorldAtmosphere.server.luau  -- Day/night cycle, dynamic weather (fog/rain/storm), Blowout (Emission) visual/audio cycle, spatial ambient & anomaly VFX controller
    ZoneWorldAPI.luau                -- ModuleScript allowing server gameplay scripts to query world state or trigger weather/blowout events safely
```

---

## 2. CollectionService Tags & Attributes Contract

All world-placed gameplay hooks use **CollectionService** tags with the `Zone_` prefix and standardized **Attributes** on the tagged `Instance` (`BasePart` or `Model`).

> **Convention for Volumes**: Trigger/zone volumes (`Zone_SafeZone`, `Zone_BlowoutShelter`, `Zone_RadiationZone`, `Zone_RegionVolume`) are anchored `Part`s with `Transparency = 1`, `CanCollide = false`, `CanTouch = false`, `CanQuery = true`, `CastShadow = false`. Server/client code can use `Workspace:GetPartBoundsInBox` or AABB/CFrame point-in-box checks reliably.

### 2.1 `Zone_PlayerSpawn`
Marks player spawn/respawn points.
- **Instance Type**: `SpawnLocation` or `Part` (anchored, `CanCollide = false`, `Transparency = 1`)
- **Attributes**:
  - `SpawnId: string` (unique ID, e.g. `"village_campfire_01"`)
  - `RegionId: string` (e.g. `"drifters_camp"`)
  - `IsDefault: boolean` (`true` for initial game spawn)
  - `FacingYaw: number` (degrees)

### 2.2 `Zone_SafeZone`
Safe havens where combat is disabled, radiation decays, and players can rest/trade.
- **Instance Type**: `Part` (volume)
- **Attributes**:
  - `ZoneId: string` (e.g. `"safe_drifters_camp"`)
  - `RegionId: string`
  - `DisplayName: string` (e.g. `"Лагерь бродяг"`)
  - `HealPerSec: number` (e.g. `1.5`)
  - `RadClearPerSec: number` (e.g. `3.0`)
  - `DisableCombat: boolean` (`true`)
  - `BlowoutShelter: boolean` (`true` for bunkers/interiors, `false` for open village square)

### 2.3 `Zone_BlowoutShelter`
Hardened interiors (bunkers, cellars, concrete buildings, underground lab) that protect players/NPCs from Blowout (Выброс) damage.
- **Instance Type**: `Part` (volume)
- **Attributes**:
  - `ShelterId: string` (e.g. `"shelter_trader_bunker"`)
  - `RegionId: string`
  - `DisplayName: string`

### 2.4 `Zone_RadiationZone`
Radioactive hotspots and border barriers.
- **Instance Type**: `Part` (volume, Box or Ball)
- **Attributes**:
  - `ZoneId: string`
  - `RegionId: string`
  - `RadPerSec: number` (Tier 1: `2-5`, Tier 2: `6-12`, Tier 3: `14-24`, Tier 4: `25-40`, Tier 5: `45-80`, Border lethal barrier: `120`)
  - `FalloffRadius: number` (studs outside core volume for smooth Geiger counter ramp-up)
  - `DangerTier: number` (`1..5`)
  - `GeigerClickIntensity: number` (`0.1..1.0`)

### 2.5 `Zone_Anomaly`
Environmental anomaly hazards with built-in VFX and audio emitters.
- **Instance Type**: `Model` (with `PrimaryPart` as center `Core` part) or `Part`
- **Attributes**:
  - `AnomalyId: string`
  - `AnomalyType: string` — one of:
    - `"Arc"` (electric arc discharge, blue-cyan sparks)
    - `"Thermal"` (thermal distortion & fire pillar, amber-orange)
    - `"Gravity"` (gravitational pull & swirling leaves/dust, dark violet-gray)
    - `"Shockwave"` (kinetic shockwave & rippling air, pale shock ring)
    - `"Acid"` (acidic glowing green chemical puddle, toxic bubbles)
    - `"Psi"` (psychic distortion zone, eerie pale-blue/magenta haze)
  - `RegionId: string`
  - `Radius: number` (trigger radius in studs, typically `7..16`)
  - `Damage: number` (burst or DPS depending on type)
  - `TriggerCooldown: number` (seconds before re-arming after trigger, e.g. `2.5..5.0`)
  - `ArtifactSpawnChance: number` (`0.0..1.0`)
  - `ArtifactTier: number` (`1..5`)
  - `QuietAfter: string?` (ObjectiveId: поле гаснет навсегда, когда игрок выполнил этот шаг `Interact`)
  - `Quiet: boolean?` (**сервер пишет** `true` у погасшего поля, клиент убирает вид и звук)
  - `IsActive: boolean` (toggled to `false` briefly by server when discharged by a bolt or player; World VFX reacts automatically to `IsActive` and `LastTriggeredAt`!)
  - `LastTriggeredAt: number` (`workspace:GetServerTimeNow()` timestamp written by server on trigger so client/world VFX plays discharge burst)

### 2.6 `Zone_LootContainer`
Searchable crates, wooden boxes, metal lockers, medboxes, and hidden drifter stashes.
- **Instance Type**: `Model` (with `PrimaryPart`) or `BasePart`
- **Attributes**:
  - `ContainerId: string` (unique persistent ID)
  - `RegionId: string`
  - `DisplayName: string` (e.g. `"Ящик бродяги"`, `"Скрытый тайник"`, `"Армейский контейнер"`)
  - `LootTable: string` (`"village_basic" | "village_stash" | "railway_cargo" | "swamp_cache" | "scrap_tech" | "factory_industrial" | "military_armory" | "forest_hunter" | "residential_apartment" | "lab_classified" | "central_legendary" | "medical_box" | "locked_armory" | "locked_store" | "locked_ship" | "locked_lab"`)
  - `Tier: number` (`1..5`)
  - `RespawnSeconds: number` (e.g. `600..1800`)
  - `IsHiddenStash: boolean` — если `ContainerId` описан в `Data/Stashes`, ящик пуст без записи в КПК, `LootTable` и `RespawnSeconds` на нём не действуют
  - `Locked: boolean`
  - `RequiredKeyId: string` (`""` if unlocked)

### 2.6a `Zone_Chest`
Личный ящик игрока, один на карте: `DriftersCamp/GameplayHooks/Chest_Drifters`. `BasePart` или `Model`, атрибут `DisplayName: string`.

### 2.7 `Zone_Trader`
Interactive trader NPCs (`trader_yakov` in `DriftersCamp`, `trader_lab` "Доктор Вельц" in `Swamps`, `trader_garrison` "Прапорщик Сомов" in `MilitaryBase`, `trader_skadovsk` "Борода" in `Zaton`).
- **Instance Type**: `Model` (with `PrimaryPart` = `HumanoidRootPart`, all parts `Anchored = true`)
- **Attributes**:
  - `TraderId: string` (`"trader_yakov" | "trader_lab" | "trader_garrison" | "trader_skadovsk"`)
  - `DisplayName: string` (e.g. `"Пидорович"`, `"Доктор Вельц"`, `"Прапорщик Сомов"`)
  - `Faction: string` (`"Drifters" | "Researchers" | "Bulwark" | "Scavengers" | "Garrison"`)
  - `RegionId: string`
  - `InventoryPool: string` (`"village_starter" | "research_lab" | "military_supply" | "skadovsk_supply"`)
  - `BuyMultiplier: number` (e.g. `1.0 .. 1.15`)
  - `SellMultiplier: number` (e.g. `0.40 .. 0.60`)
  - `CanRepair: boolean`

### 2.8 `Zone_NpcSpawn`
Spawn anchor for human NPCs (friendly drifters, guards, bandits, military, scientists).
- **Instance Type**: `Part` (anchored, invisible marker)
- **Attributes**:
  - `SpawnId: string`
  - `RegionId: string`
  - `Faction: string` (`"Drifters" | "Scavengers" | "Garrison" | "Researchers" | "Choir"`)
  - `NpcArchetype: string` (`"rookie_drifter" | "veteran_drifter" | "campfire_drifter" | "village_guard" | "bandit_scout" | "bandit_raider" | "military_patrol" | "scientist"`)
  - `Count: number`
  - `RespawnSeconds: number`
  - `PatrolRadius: number`
  - `PatrolRouteId: string` (`""` if stationary/camp)
  - `GuardPost: string?` (`"Post"`: пост, который зачищает только игрок; `"Gate"`: ещё и закрывает проход враждебным отрядам)
  - `DangerTier: number` (`0..5`)
  - `WakeDelay: number?`, `QuietAfter: string?` (журнал §5.12, «Трудные места»)

### 2.9 `Zone_MutantSpawn`
Spawn anchor for Zone mutants.
- **Instance Type**: `Part` (anchored, invisible marker)
- **Attributes**:
  - `SpawnId: string`
  - `RegionId: string`
  - `MutantType: string` (`"Gnawer" | "Bloater" | "Tusker" | "Howler" | "Crawler" | "Shade" | "Puppeteer" | "Behemoth"`)
  - `Count: number`
  - `RespawnSeconds: number`
  - `TerritoryRadius: number`
  - `DangerTier: number` (`1..5`)
  - `WakeDelay: number?`, `QuietAfter: string?` (как у `Zone_NpcSpawn`)

### 2.10 `Zone_QuestObject`
Quest-interactive world props (documents, dead drifter PDAs, radio beacons, power switches, stash coordinates).
- **Instance Type**: `Model` (with `PrimaryPart`) or `BasePart`
- **Attributes**:
  - `QuestId: string` (e.g. `"q01_first_foray"`)
  - `ObjectiveId: string` (e.g. `"find_scout_pda"`)
  - `RegionId: string`
  - `ObjectType: string` (`"Document" | "PDA" | "Beacon" | "Switch" | "ArtifactPickup" | "Stash" | "Body" | "Radio"`)
  - `DisplayName: string`
  - `InteractionText: string` (e.g. `"Осмотреть КПК разведчика"`)
  - `Takeaway: boolean?` — вещь забирают: после этого шага детали моделей внутри объекта становятся невидимыми

### 2.11 `Zone_RegionVolume`
Macro region trigger volume for HUD location banners, minimap region detection, and ambient audio/lighting blending.
- **Instance Type**: `Part` (volume)
- **Attributes**:
  - `RegionId: string` (`"drifters_camp" | "railway_station" | "swamps" | "vehicle_graveyard" | "abandoned_factory" | "military_base" | "dead_forest" | "radar" | "zaton" | "residential_district" | "underground_lab" | "central_zone"`)
  - `DisplayName: string`
  - `DangerTier: number` (`0..5`)
  - `AmbientProfile: string` (`"village" | "industrial" | "swamp" | "forest" | "urban" | "underground" | "wasteland"`)
  - `FogDensityBias: number`
- Необязательный `Extra: boolean`: добавочный объём региона (у ЧАЭС их два). Место называется так же, но цель `Reach` метку на него не ставит.

### 2.12 `Zone_Campfire`
Warm rest hubs in drifter camps.
- **Instance Type**: `Model`
- **Attributes**:
  - `CampfireId: string`
  - `RegionId: string`
  - `IsLit: boolean`
  - `WarmthRadius: number` (default `16`)

### 2.13 `Zone_ArtifactSpawn`
Potential artifact spawn point linked to an anomaly cluster.
- **Instance Type**: `Part` (invisible marker, ~2 studs above ground)
- **Attributes**:
  - `SpawnId: string`
  - `RegionId: string`
  - `AnomalyType: string`
  - `Tier: number` (`1..5`)
  - `RespawnSeconds: number`

### 2.14 `Zone_Portal`
Vertical hatch/stairway transitions . Two entries are locked (`scripts/studio/locks.luau`): `portal_factory_lab_entry` needs `key_lab_access`, `portal_reactor_control_entry` needs `key_decoder`. Exits are never locked.
- **Instance Type**: `Model` or `BasePart`
- **Attributes**:
  - `PortalId: string` (`"portal_factory_lab_entry"` <-> `"portal_lab_factory_exit"`)
  - `TargetPortalId: string`
  - `RegionId: string`
  - `DisplayName: string`
  - `InteractionText: string`
  - `RequiresKeyId: string` (`""` when unlocked)
  - `Arrival: CFrame?`: где и лицом куда встаёт тот, кто сюда пришёл. Нет атрибута: на 4 выше опорной точки
  - `RequiresObjective: string?` (`ObjectiveId` шага `Interact`: дверь закрыта, пока игрок его не сделал), `LockedText: string?` (что написать у закрытой двери)

### 2.15 `Zone_QuestGiver`
Non-trading quest-giver NPCs (`giver_medic` "Фельдшер Док", `giver_tower` "Смотритель Башни" in `DriftersCamp`).
- **Instance Type**: `Model` (with `PrimaryPart` = `HumanoidRootPart`, `Anchored = true`)
- **Attributes**:
  - `GiverId: string` (`"giver_medic" | "giver_tower"`)
  - `DisplayName: string`
  - `RegionId: string`
  - `Faction: string`

### 2.17 `Zone_Arena`, `Zone_ArenaPoint`
Ринг и его точки. Без них бои арены недоступны.
- `Zone_Arena`: `Part`-объём ринга, `ArenaId`, `RegionId`; внутри два `Sound`: `Gong` и `Cheer`.
- `Zone_ArenaPoint`: `Part`, `ArenaId`, `Role: "Gate" | "Leave" | "Player" | "Foe" | "Exit"`. У `Gate` и `Leave` сервер ставит подсказку, `Player` и `Exit` задают место игрока на высоте корпуса, `Foe` ищет пол под собой.

### 2.18 `Zone_Captive`
Пленный, которого освобождают по заданию. `Model` с риг-моделью из `NPCModels`, вместе с тегом `Zone_Actor`.
- `GuestId: string` — реплики в `Data/Guests`; `QuestId: string` — задание, при котором его можно трогать.
- `TakeId: string`, `FreeId: string` — цели `Interact` этого задания: забрать вещь, развязать.
- `Garrison: string` — пока живы враги с этим именем, развязать нельзя.
- `HomeAt: CFrame`, `HomeAct: string` — куда уходит и чем занят дома.

### 2.19 `Zone_FinalePoint`
Места финала (`scripts/studio/finale.luau`). `Role: string`, `Order: number`.
- `Portal`, `Start`, `Final`, `Hall` — `Part`, перёд смотрит туда, куда из портала выходят. `Portal` ведут по кругу в порядке `Order`.
- `Rally` — место участка боя, `Order` равен номеру участка в `Config.Finale.Phases` (их семь). Сюда ведёт метка, здесь же игрок приходит в себя.
- Порталы и участки ставит `npp_grounds.luau` (`_G.NppStage = 4`): 43 портала на земле и на крышах (37–43 добавляет `npp_roof.luau`). `Position.Y` портала — пол плюс 5.5.
- `Capsule` — `Model` с детьми `Whole` и `Broken`.
- Сервер ставит `Open: boolean` и `Pulse` (время сервера) порталам, `Broken: boolean` и `Struck` (время сервера) капсулам. Вид и звук делает клиент.

### 2.20 `Zone_Poltergeist`, `Zone_PolterProp`
Полтергейст (`PoltergeistService`, ставит `scripts/studio/x18_poltergeist.luau`).
- `Zone_Poltergeist`: `Part`-объём, в котором он плавает: `GhostId`, `RegionId`, `RespawnSeconds`. Нижний край держать выше пола.
- `Zone_PolterProp`: одна `BasePart` с `GhostId`. Бросаются только такие вещи: лут и предметы заданий этим тегом не метить.
- Сервер ставит сгусток с тегом `Zone_Ghost` в `Workspace.ZoneGhosts`: `From`, `To`, `Began`, `Seconds` (откуда и куда плывёт), `Lifting` (до какого времени держит вещь), `Hurt` (счётчик попаданий). Числа в `Config.Poltergeist`.

### 2.16 `Zone_EventPoint`
Dynamic world event anchors (supply drops, roaming mutant packs) placed across all outdoor regions.
- **Instance Type**: `Part` (anchored, invisible marker)
- **Attributes**:
  - `EventPointId: string` (e.g. `"ep_village_north"`, `"ep_residential_avenue"`, etc.)
  - `RegionId: string`

---

## 3. Replicated WorldState Contract (`ReplicatedStorage/Zone/WorldAssets/WorldState`)

`ZoneWorldAtmosphere` updates attributes on `ReplicatedStorage.Zone.WorldAssets.WorldState` so both Claude Code (server) and Codex (client HUD/SFX) can read live environmental state without tight coupling. **Blowout timing is driven exclusively by the server (`WorldEventService` calling `ZoneWorldAPI.TriggerBlowout(warningSec, peakSec)`); the world script has no autonomous blowout timer.**

| Attribute | Type | Values / Description |
|---|---|---|
| `ClockTime` | `number` | `0.0 .. 24.0` (synchronized with `Lighting.ClockTime`) |
| `DayPhase` | `string` | `"Dawn" | "Day" | "Dusk" | "Night"` |
| `WeatherState` | `string` | `"Overcast" | "Fog" | "LightRain" | "HeavyStorm" | "ClearDusk" | "Gloom" | "BlowoutWarning" | "BlowoutActive" | "BlowoutAftermath"` |
| `WeatherIntensity` | `number` | `0.0 .. 1.0` |
| `BlowoutPhase` | `string` | `"None" | "Warning" | "BuildUp" | "Peak" | "Subsiding"` |
| `BlowoutTimeRemaining` | `number` | Seconds left in current phase (`0` when `"None"`) |
| `IsBlowoutLethal` | `boolean` | `true` during `"Peak"` — visual/audio peak phase synchronized with server Blowout |
| `AmbientWindStrength` | `number` | `0.0 .. 1.0` |

### Server-to-World API (`ServerScriptService/ZoneWorld/ZoneWorldAPI`)
Server gameplay scripts can `require(ServerScriptService.ZoneWorld.ZoneWorldAPI)`:
- `ZoneWorldAPI.GetState() -> table`
- `ZoneWorldAPI.SetWeather(weatherState: string, durationSec: number?)`
- `ZoneWorldAPI.TriggerBlowout(warningSec: number?, peakSec: number?)`
- `ZoneWorldAPI.TriggerAnomalyDischarge(anomalyInstance: Instance)`

---

## 4. Asset Catalog Contract (`ReplicatedStorage/Zone/WorldAssets` & `ServerStorage/ZoneWorldAssets`)

- **Weapons** (`ReplicatedStorage/Zone/WorldAssets/Weapons`):
  - `PM_Makarov`, `DoubleBarrel_Shotgun`, `AK74U_Rifle`, `VSS_Vintorez`, `Bolt_Throw`
- **Artifacts** (`ReplicatedStorage/Zone/WorldAssets/Artifacts`):
  - 13 моделей `art_*`, имя модели = id предмета. Внутри `Core` (PrimaryPart, невидимая, несёт `PointLight` и `ParticleEmitter`), `Shell`, при необходимости `Glass` и `Glow`; атрибуты `Tier`, `AnomalyType`, `DisplayName` справочные. Кто где рождается, решает `Data/Anomalies.luau`. Ставит `scripts/studio/artifacts.luau`
- **Equipment** (`ReplicatedStorage/Zone/WorldAssets/Equipment`):
  - `Equip_Medkit`, `Equip_Bandage`, `Equip_AntiRad`, `Equip_GeigerDetector` («Дозиметр ДП-5»), `Equip_GasMask`, `Equip_Backpack`, `Equip_CannedFood` («Консервы»)
- **Anomalies** (`ReplicatedStorage/Zone/WorldAssets/Anomalies`):
  - `Anomaly_Arc`, `Anomaly_Thermal`, `Anomaly_Gravity`, `Anomaly_Shockwave`, `Anomaly_Acid`, `Anomaly_Psi`
- **Mutants** (`ServerStorage/ZoneWorldAssets/MutantModels`):
  - `Gnawer`, `Howler`, `Bloater`, `Tusker`, `Crawler`, `Shade`, `Puppeteer`, `Wisp`, `Behemoth`
- **NPCs** (`ServerStorage/ZoneWorldAssets/NPCModels`, ~6.4 studs realistic proportions):
  - `Trader_Yakov`, `Drifter_Rookie`, `Drifter_Veteran`, `Bandit_Scout`, `Military_Trooper`, `Researcher_Medic`

### 4.1 Журнал изменений мирового контракта (§1–4)

- **2026-12-28, лагерь «Свободы»** (`scripts/studio/freedom_region.luau`): `WorldMarkers/Region_FreedomCamp`, регион `freedom_camp`. Лежит внутри `abandoned_factory` и главнее его, потому что меньше. Без него отряды «Свободы» не появляются.
- **2026-12-28, глава 3 сюжета** (`hotel_room.luau` после `pripyat.luau`, `pripyat_signs.luau` и `npp_gate.luau`; впереди `world_kit.luau` и `lab_kit.luau`): в гостинице открыты лестница, коридор второго этажа и номер 26 (`Hotel.Floor2`). `find_hotel_room`, `take_strelok_decoder`, `Garrison` `hotel_raid` и `npp_gate`, ящик `prip_hotel_02`. `Shelter_Hotel` накрывает оба этажа. `reach_reactor_core` теперь «Щит связи» на левой площадке у ворот. Новый атрибут `Takeaway` (§2.10).
- **2026-12-28, люки и вход к Монолиту** (`hatches.luau`, затем `npp_gate.luau`; впереди `world_kit.luau` и `lab_kit.luau`): id порталов прежние. Новый атрибут `Arrival` (§2.14).
  - Портал выхода теперь невидимая деталь `Hatch` у лестницы или двери. Вид лежит в `Architecture`: `ExitShaft`, `ExitGate`, `DecoderDoor`, `Corridor`.
  - `hatches.luau` запускать после любого `under_*.luau` и `lake.luau`, `npp_gate.luau` — после `npp.luau`. Прежний `hatch_lamps.luau` удалён.
  - `Anomaly_cen_psi_01` отодвинута от ворот: (−36, 30.2, −1376). `CoreBreachGlow` в `Retired`.
- **2026-12-28, база, завод, дороги** (у всех впереди `world_kit.luau`, у `military_base`, `plant` и `skadovsk` ещё `lab_kit.luau`):
  - id контейнеров, спавнов, торговцев, порталов и заданий прежние, координаты новые. `Region_MilitaryBase` расширен.
  - `plant.luau` → `AbandonedFactory.Architecture.Plant`; `military_base.luau` → `MilitaryBase.Architecture.Base`; `roads.luau` → `ZoneWorld.RoadsAndSignage.Highways`.
  - Порядок: `crossroads`, `plant`, `military_base`, `roadside`, `pripyat_gate`, затем `roads`. Первые возвращают рельеф к своим снимкам (`PlantBefore`, `BaseBefore`, `ZatonBefore` в `ZoneWorldAssets`), поэтому после любого из них `roads.luau` запускается заново.
  - Прежние постройки лежат в `ZoneWorldAssets.Retired`.
- **2026-12-28, «Перекрёсток»** (`scripts/studio/crossroads.luau`, впереди `world_kit.luau` и `lab_kit.luau`, затем `seat.luau`): `CrossroadsHub.Architecture.Factory` и `GameplayHooks.Factory`. Новое укрытие `shelter_hub_hall`; `NpcSpawn_CrossroadsGuards` перенесён к южным воротам (131, −584). Таверна, арена, `SafeZone`, `PlayerSpawn` и костёр на своих местах. `Crossroads_Compound` лежит в `ServerStorage.ZoneWorldAssets.Retired`, исходный рельеф — в `ZoneWorldAssets.HubBefore`: не удалять.
- **2026-12-28, автопарк и посадка предметов**: планировка `motor_pool.luau` изменена, id спавнов, контейнеров и заданий прежние, координаты новые. `scripts/studio/seat.luau` сажает на опору деревья, кусты, костры, мелочи и предметы заданий; запускать после любой правки карты.
- **2026-12-27, дорога смерти** (`scripts/studio/death_road.luau`): `ReplicatedStorage/Zone/WorldAssets/Road` — `Truck` (детали с атрибутом `Hub` у колёс и дворников, люди `Driver`, `Body1..3`, `Marked`), `Segment` (160 stud), `Trees`, `Posts`. Тегов нет, на карте ничего не стоит: сцену собирает и убирает клиент (`Client/RoadScene`).
- **2026-12-27, автопарк** (`scripts/studio/motor_pool.luau`, впереди `world_kit.luau` и `lab_kit.luau`): регион `motor_pool` (папка `Regions.MotorPool`, в граф отрядов не входит), спавны `pool_gate_01`, `pool_yard_01`, `pool_garage_01`, `pool_office_01` и союзники `pool_friend_lead`, `pool_friend_01`, `QuestGiver_giver_wolf` в лагере, `Captive_shustry`. Прежние `East_AutoDepot`, `Campfire_BanditOutpost`, `Loot_vil_crate_bandit01`, `Shelter_EastAutoDepot`, `NpcSpawn_vil_east_bandits` лежат в `ServerStorage.ZoneWorldAssets.Retired`, рельеф до правок — в `PoolBefore`. У `RadZone_EasternBarrels` `FalloffRadius = 8`.
- **2026-12-27, завод «Агропром»** (`scripts/studio/works.luau`, впереди `world_kit.luau` и `lab_kit.luau`): регион `agroprom_works` (X −700…−542, Z −424…−268), `Zone_Campfire` `cf_works`, `PlayerSpawn_Works`, `QuestGiver_giver_mole`, объекты заданий `call_works_radio`, `light_works_boiler`, `find_works_ledger`, `Anomaly_works_vortex_01`, `EventPoint_ep_works`. Точки `works_raid_01`, `works_raid_02`, `works_crawlers_01`, `works_crawlers_02` с `WakeAfter` и новым атрибутом `Assault` (см. §5.12). `Anomaly_inst_arc_01` перенесена с дороги в (−510, −344). Исходный рельеф лежит в `ServerStorage.ZoneWorldAssets.WorksBefore`: не удалять.
- **2026-12-28, глава 2 сюжета** (`lake.luau`, `signal_fields.luau`, `witness.luau`, `doctor.luau`; у всех впереди `world_kit.luau` и `lab_kit.luau`):
  - регион `yantar_well`, порталы `portal_yantar_well_entry` (`RequiresObjective = start_yantar_pump`) и `portal_well_yantar_exit`, `start_yantar_pump`, `take_psi_helmet`, `find_ghost_record`, аномалии `well_psi_01/02`, зомби `well_lost_01..03`;
  - `test_decoder`, отряд `pripyat_echo` (`Garrison` с тем же именем), поля `npp_field_1` (радиус 252) и `npp_field_2` (радиус 212) с `QuietAfter = cut_radar_feeder`;
  - пленный `guest_witness` (`find_witness`, `free_witness`), гарнизоны `valley_shed` и `valley_chase`;
  - `find_doctor_boat`, `doctor_exam`, порталы `portal_boat_pier` и `portal_boat_doctor`, `QuestGiver_giver_doctor`, `zaton_doctor_01`, `cf_doctor`, `shelter_doctor`, гарнизон `doctor_house` (`doctor_raid_north`, `doctor_raid_south`);
  - `x10_shades_01`: `Count` 2 → 1.
- **2026-12-28, глава 1 сюжета** (`convoy.luau` после `scrap_hills.luau`; `under_works.luau` после `works.luau`; `leaders.luau` после `crossroads.luau`; у всех впереди `world_kit.luau` и `lab_kit.luau`): `find_staff_truck`, `take_convoy_recorder`, точки `convoy_raid_road` и `convoy_raid_hills` (`Garrison = convoy_raid`, `WakeAfter`, `Assault`); регион `works_archive`, порталы `portal_works_archive_entry` (`RequiresObjective = start_archive_power`) и `portal_archive_works_exit`, `start_archive_power`, `take_strelok_file`, контейнер `works_archive_01`, логова `archive_crawlers_01`, `archive_crawlers_02`; `QuestGiver_giver_voronin`, `QuestGiver_giver_lukash`, `SafeZone_Freedom`, `cf_freedom`, `freedom_guards_01`, `shelter_freedom`.
- **2026-12-27, «Янтарь»** (`scripts/studio/yantar.luau`, впереди `world_kit.luau` и `lab_kit.luau`): регион `yantar` (X −724…−548, Z 108…316), `SafeZone_YantarLab`, `Campfire_Yantar`, спавн `yantar_01`, контейнеры `yantar_lab_01`, `yantar_pump_01`, `RadZone_YantarLake`, объекты заданий `read_yantar_east`, `read_yantar_west`, `read_yantar_south`, `find_yantar_log`. Исходный рельеф лежит в `ServerStorage.ZoneWorldAssets.YantarBefore`, скрипт каждый раз начинает с него: не удалять.
- **2026-12-27, логово у «Гаммы»** (`scripts/studio/portal_ambush.luau`): `MutantSpawn_ShadeLair` в (−268, −738), `TerritoryRadius = 28`. У моделей `ArenaGuest_*` и `SkadovskGuest_*` атрибут `Look`: имя модели для портрета.
- **2026-12-27, стоянка у ЧАЭС** (`scripts/studio/npp_halt.luau`): `ZoneWorld.Waysides.NppHalt`, `Zone_Campfire` `cf_npp_halt` и `Zone_PlayerSpawn` `npp_halt_01`, регион `residential_district`.
- **2026-12-27, каморка Пидоровича** (`scripts/studio/trader_den.luau`, после `bunker_hill.luau`): модель `Den` внутри `TraderBunker_Yakov`. Новый тег `Zone_Fan` на лопастях: `BasePart` с `Attachment` `Axle`, ось вращения — его `LookVector`; крутит и озвучивает клиент. У сидящего торговца (`Gait = "Sit"`) атрибуты `SeatHeight`, `DeskHeight` (высоты от пола) и `DeskEdge` (от корня до кромки стола). Клиент локально ставит `DeskAct: string` — просьба показать жест (`shrug`, `rub`, `tap` и другие из `Client/DeskPose`). У источника света атрибут `Bounce: number` — доля отсвета под землёй (по умолчанию 0.28, 0 выключает). У `Zone_QuestObject` необязательный `PromptDistance: number` (по умолчанию 10), у `BunkerRadio_Quest` 7.5. `PlayerSpawn_BunkerInside` в (−51.4, −9.2, 65.6). Прежняя обстановка в `ServerStorage.ZoneWorldAssets.TraderDenBefore`. Id и теги прежние.
- **2026-12-27, болота и люки** (`swamp_quiet.luau`, `swamp_water.luau`, `hatch_lamps.luau`, `portal_ambush.luau`): `SafeZone_SwampLab` (`safe_swamp_lab`). `MutantSpawn_SwampBloater` перенесён в (−440, −10), `MutantSpawn_SwampTusker` в (−512, −45) с двумя секачами вместо трёх. `MutantSpawn_GammaShades` в (−133, −842), `NpcSpawn_ReactorChoir` в (−14, −1450), `NpcSpawn_ReactorExo` в (14, −1444): дальше от порталов, радиусы 10–14. У `SwampBoardwalk` есть модель `Ramps`. Вода — террейн; сухая копия лежит в `ServerStorage.ZoneWorldAssets.SwampBefore`, повторный запуск начинает с неё. Осока в папке `Reeds`. У порталов с `Beacon` модель `LampPost`.
- **2026-12-26, «Тёмная долина»** (`scripts/studio/dark_valley.luau`): регион `dark_valley`; контейнеры `valley_office_01` (таблица `valley_boss`), `valley_shed_01`, `valley_stash_silo`; `shelter_valley_office`, `find_valley_ledger`, спавны `valley_yard_01`, `valley_shed_01`, `valley_tuskers`, точка событий `ep_valley_yard`, воронка `valley_vortex_01`, костёр `cf_dark_valley`.
- **2026-12-27, ЧАЭС и мгла** (`scripts/studio/npp.luau`, впереди `world_kit.luau` и `npp_kit.luau`): новое значение `WeatherState = "Gloom"`. В `Region_CentralZone` клиент показывает его при любой погоде, кроме `Blowout*`; сам атрибут при этом не меняется. `Anomaly_cen_vortex_02` и `ArtifactSpawn_cen_vortex_02` перенесены к силосам (−222, −1374), `Loot_cen_stash_cooling` (`cen_stash_cooling`) на крышу бака (−164, 50, −1400), подпись «Тайник на баке». Id прежние. Рельеф площадки покрашен своими ячейками `Terrain:SetMaterialSlot` с 23-й: `ReadVoxels`/`WriteVoxels` по площадке их сотрёт.
- **2026-12-26, «Свалка»** (`scripts/studio/scrap_hills.luau`): `Region_VehicleGraveyard` расширен до холмов и подписан «Свалка»; зоны `rad_scrap_hill_1..5`, контейнеры `scrap_stash_hill_big`, `scrap_stash_hill_far` (таблица `scrap_hill`), `scrap_diggers_crate`; `find_hot_container`, спавны `scrap_diggers_01`, `scrap_hill_rats`, аномалии `scrap_hill_burner`, `scrap_hill_electro`, костёр `cf_scrap_diggers`. `MutantSpawn_ScrapDogs` перенесён за холмы, радиус 26.
- **2026-12-26, «Радар» и «Затон»** (`scripts/studio/far_quests.luau`, папки `QuestHooks`): `Trader_Skadovsk` (`trader_skadovsk`) и его места, `find_barge_manifest`, `find_watch_pda`, `find_group_recorder`, `stop_radar_console`, `cut_radar_feeder`, `find_radar_roster`; пси-поля `radar_field_1..4`. У них и у `Anomaly_radar_psi_01` стоит `QuietAfter = cut_radar_feeder`.
- **2026-12-26, арена** (`scripts/studio/arena.luau`): теги `Zone_Arena` и `Zone_ArenaPoint` (§2.17); `QuestGiver_giver_arena` (`GiverId = giver_arena`) и его места, `Shelter_Arena` (`shelter_arena`). Прежний `Crossroads_SparringYard` перенесён в `ServerStorage.ZoneWorldAssets.Retired`.
- **2026-12-26, деревня кровососов** (`scripts/studio/hamlet.luau`): регион `bloodsucker_village`, контейнеры `hamlet_house_01`, `hamlet_lair_01` (таблица `hamlet_lair`), `hamlet_stash_tower` (`hamlet_tower`), `Shelter_HamletCellar` (`shelter_hamlet_cellar`), точки мутантов `hamlet_shade_*`, `Anomaly_hamlet_vortex_01` с артефактом.
- **2026-12-26, стадион** (`scripts/studio/stadium.luau`): маркеры `Loot_prip_stadium_01` (`RequiredKeyId = key_prip_stadium`, таблица `locked_stadium`, `RespawnSeconds = 7200`), `Loot_prip_stash_stadium`, `Shelter_Stadium` (`shelter_res_stadium`), `NpcSpawn_StadiumGate`, `NpcSpawn_StadiumStand`, `Anomaly_prip_electro_02`, `ArtifactSpawn_prip_electro_02`. Ключ гарантированно лежит в `prip_school_01`. Объём региона `residential_district` теперь (570, 180, 400) с центром (335, 75, −1062).
- **2026-12-26, точки группировок** (`scripts/studio/point_posts.luau`): новый маркер `NpcSpawn_ForestPost`, логово `MutantSpawn_ForestDogs` сдвинуто на (−42, −712). Гарнизон точки — маркеры `Zone_NpcSpawn` не дальше 45 от координат в `Data/Points`. Во время игры сервер меняет у них `Faction` и `NpcArchetype`, когда точка переходит к другой группировке.
- **2026-12-26, замки** (`scripts/studio/locks.luau`): `RequiredKeyId` и свои таблицы `locked_*` у `mil_armory_02`, `lab_safe_01`, `prip_store_01`, `zaton_ship_01`; `RequiresKeyId` у `portal_factory_lab_entry` (`key_lab_access`) и `portal_reactor_control_entry` (`key_decoder`). Обратные проходы открыты. Где лежат ключи: `ServerStorage/ZoneServer/Data/Keys` (`ContainerId` → ключ), карту доступа даёт цель `find_lab_access`, декодер — награда `story_08_decoder`. Id ключа начинается с `key_` (`Items.isKey`): его нельзя выбросить, продать и потерять при смерти.
- **2026-12-25**: `MutantType = "Behemoth"`, маркер `MutantSpawn_IndBehemoth` (`scripts/studio/behemoth_den.luau`). В подземельях есть торцевые стены `<Комната>_Gap<n>`: их ставит и пересобирает `scripts/studio/underground_gaps.luau`, руками не править.
- **2026-12-25, карта 1600×2200**: рельеф от (−800, −1800) до (800, 400), граница — невидимые стены за гребнем гряды (`ZoneWorld.Wilds.Border`). Новые регионы `radar` и `zaton` с метками всех видов, новые точки в `residential_district` и `central_zone`. `DisplayName` этих регионов: «Припять» и «ЧАЭС», id прежние. Скрипты: `scripts/studio/world_kit.luau` (общая часть, ставится впереди остальных), `terrain_expand`, `pripyat`, `npp`, `radar`, `zaton`, `wild_forest`.
- **2026-12-25**: у `Zone_Anomaly` больше нет `IdleVFX`, `DischargeVFX`, `AnomalyLight`, `AmbientAudio`, `SpatialEmitter` и `Wire` (`scripts/studio/clean_anomalies.luau`). Вид и звук ведёт клиент (`Client/AnomalyController`) по `AnomalyType`, `Radius`, `IsActive` и `LastTriggeredAt`; скрипт мира аномалии не трогает.
- **2026-12-25**: `ZoneWorldAtmosphere` ведёт часы, погоду, выброс и звук, но больше не пишет в `Lighting` (кроме `ClockTime`), `Atmosphere`, `Clouds` и цвет кадра и не создаёт капли. Картинку по `WorldState.WeatherState` и `ClockTime` собирает клиент: `LightController` и `RainController`. Атрибуты `WorldState` и `ZoneWorldAPI` не изменились. Перенос: `scripts/studio/light_handover.luau`. Яркость ламп в `Workspace` остаётся исходной, клиент умножает её у себя.
- **2026-12-26**: бункер перенесён в холм (`scripts/studio/bunker_hill.luau`). Новые координаты: `PlayerSpawn_BunkerInside` (−51.4, −9.2, 60), `PlayerSpawn_BunkerEntrance` (−70, 15.4, 58), `Shelter_TraderBunker` (−51.4, −5, 59), `SafeZone_DriftersCamp` расширена до холма. Id и теги прежние. Снимок земли до холма: `ServerStorage.ZoneWorldAssets.BunkerHillBefore`, нужен скрипту для повторного запуска.
- **2026-12-24**: `Zone_PlayerSpawn` `yakov_bunker_01` в бункере Якова, `IsDefault = true`; у `village_campfire_01` теперь `false`.
- **2026-12-24 (v4)**: зачищены все оставшиеся заимствованные имена (0 совпадений по 4 зонам, переименованы 8 новых регионов в оригинальные `ResearchInstitute`, `InstituteCollector`, `CrossroadsHub`, `IndustrialCorridor`, `VaultBeta`, `VaultGamma`, `SilentReactorInterior`, `ChoirControl`, а также `Rifle_Pulse62`, `Wisp`, `Behemoth`); пересобраны все 6 моделей NPC с реалистичным взрослым ростом `6.40 studs` (добавлен `Researcher_Medic`); в Play подтверждены все 19/19 `Zone_QuestObject`, порталы Завод ↔ «Глубина», укрытия, точная синхронизация Выброса (`4.07 с` при `warningSec = 4`) и аномалии.
- **2026-12-23 (v3)**: мир расширен до **18 регионов** (добавлены новые наземные и подземные локации с 12 открытыми порталами `RequiresKeyId=""`, 13 моделями оружия, 9 моделями мутантов, dark ambient и реверберацией `SewerPipe`).
- **2026-12-23 (v2)**: карта `test1` полностью переведена на оригинальные имена (убраны заимствованные имена S.T.A.L.K.E.R., удалены 6 старых дубликатов `MutantModels`); добавлены `TowerRelay` (`ObjectiveId="tower_relay"`), `Trader_Lab` (`trader_lab`, `Swamps`) и `Trader_Garrison` (`trader_garrison`, `MilitaryBase`); задокументированы §2.15 `Zone_QuestGiver` и §2.16 `Zone_EventPoint`; подтверждено `RequiresKeyId=""` на люке завода и пройдена проверка `ReachabilityService` («все задания и торговцы доступны»).

---

## 5. Server Gameplay Contracts (Claude Code)

Версия серверного контракта: **7** (`Config.ContractVersion`). Изменения — §5.12. Источник правды по типам: `ReplicatedStorage/Zone/Shared/Types.luau`.

### 5.1 Общие модули `ReplicatedStorage.Zone.Shared`

| Модуль | Назначение |
|---|---|
| `Types` | Все экспортируемые типы (снимки, профиль, `ActionResult`) |
| `Config` | Баланс: пределы статов, скорости, вес, тайминги выброса, экономика |
| `Items` | База предметов: `Items.get(id)`, `Items.all()`, `Items.equipSlotKind(def)` |
| `Factions` | Фракции: `get`, `all`, `relation(a,b)`, `resolve(mapValue)` |
| `Remotes` | Имена каналов: `Remotes.event(name)`, `Remotes.func(name)` (клиент ждёт через WaitForChild) |
| `Tags` | Имена тегов CollectionService (мировые из §2 и серверные) |

```lua
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Zone"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local res = Remotes.func("RequestFullSync"):InvokeServer()   -- ActionResult{ data = FullSync }
Remotes.event("StateSync").OnClientEvent:Connect(function(state) ... end)
```

### 5.2 Модель данных игрока

- **Статы** (`StateSnapshot`): `health` 0..`maxHealth` (100); `food`/`water` 0..100, где **100 означает сыт и напоен**; `stamina` 0..`maxStamina`; `radiation` 0..`maxRadiation` (**1000**, урон начинается выше 150; для HUD показывайте `radiation / maxRadiation`); `bleeding` 0..10 (0 значит нет кровотечения).
- **Здоровье — сервер.** `Humanoid.Health` зеркалит `health`, но правду содержит `StateSync`. Регенерацию Roblox сервер отключает.
- **Инвентарь** ограничен весом. При `weight > maxWeight` действует перегруз: нельзя бежать. При `weight > hardWeight` игрок почти не двигается, новые предметы не подбираются. Сетка `gridSlots` (40) нужна для раскладки в UI. У каждого предмета есть уникальный `slot`.
- **Предмет** (`ItemInstance`): `uid` (уникален в инвентаре), `id` (ключ в `Items`), `count`, `slot`, `condition` 0..1 (у оружия и брони), `loaded`/`loadedAmmo` (у огнестрела).
- **Экипировка**: `equipment[EquipSlot] = uid`. Слоты: `Primary`, `Secondary`, `Melee`, `Armor`, `Helmet`, `Artifact1..3` (доступно `artifactSlots`, зависит от брони). Экипированный предмет остаётся в `items`.
- **Активное оружие**: `activeWeapon` ∈ `Primary|Secondary|Melee|nil` (nil значит кулаки).

### 5.3 Сервер → клиент (RemoteEvent)

| Событие | Аргументы | Когда |
|---|---|---|
| `StateSync` | `StateSnapshot` | каждые 0.5 с и сразу при важных изменениях |
| `InventorySync` | `InventorySnapshot` | при любом изменении инвентаря |
| `QuestSync` | `QuestSnapshot` | при изменении журнала |
| `WarSync` | `WarSnapshot`: точки группировок, хозяин и кто занимает; `sides` — точки, отряды и бойцы каждой стороны | при смене хозяина или начале захвата; ещё `FullSync.war` |
| `LadderSync` | `LadderSnapshot`: счёт и место игрока, 20 лучших, последние погибшие | при изменении счёта, не чаще раза в 2 с; ещё `FullSync.ladder` |
| `ZoneSync` | `ZoneSnapshot`: идущие события (`EventView`) и новости эфира | при начале и конце события, при новости; ещё `FullSync.zone` |
| `Overheard` | `who: Instance, text, seconds` | люди рядом говорят между собой; клиент не показывает её поверх `Phrase` |
| `ReputationSync` | `ReputationSnapshot` | при изменении репутации |
| `WorldEvent` | `WorldEventSnapshot` | фазы выброса (события Зоны ушли в `ZoneSync`) |
| `Notify` | `Notification {kind, text, duration?}` | сообщения игроку (RU) |
| `HitConfirm` | `shotId, {HitInfo}` | итог выстрела или удара игрока (хитмаркер) |
| `ShotFired` | `shooter: Instance, origin, endpoints: {Vector3}, weaponId` | выстрелы NPC и других игроков (трассеры, звук) |
| `NpcHit` | `model: Model, position: Vector3, direction: Vector3, headshot: boolean, killed: boolean` | попадание по NPC или мутанту: клиент дёргает тело, брызгает кровью, подаёт голос |
| `DamageTaken` | `amount, damageType, sourcePosition?` | игрок получил урон (индикатор направления) |
| `AnomalyImpulse` | `impulse: Vector3` | **клиент обязан** применить импульс к своему `HumanoidRootPart` (`ApplyImpulse`), потому что физикой персонажа владеет клиент |
| `TraderOpen` | `TraderView` | игрок открыл торговлю |
| `DialogOpen` | `DialogView` | игрок заговорил с квестодателем |
| `LootOpen` | `LootView` | игрок обыскал убитого человека: `{title, endsAt, items: {key, id, count, condition?, upgrades?, loaded?}}`; `loaded` — патронов в магазине; `key` 0 — оружие из рук |
| `InteractionClosed` | — | сервер закрыл торговлю, диалог или обыск (отошёл, умер, тело исчезло или опустело) |
| `Poltergeist` | `kind: "lift" \| "fly" \| "fall" \| "gone", part?, from: CFrame, way: Vector3, seconds, land: CFrame?` | вещь поднята, брошена, падает; полтергейст рассеялся. Полёт считает `Shared/Poltergeist` |
| `Death` | `DeathInfo` | смерть: причина, время возрождения, позиция тайника |
| `Respawned` | — | персонаж возродился |
| `ReloadState` | `reloading, duration` | перезарядка началась или закончилась |
| `FinaleStep` | `"Thrown" \| "Portal"` | игрока выбросило на станцию или он прошёл портал: вспышка и звук |
| `EndingScene` | `{id, title, text}` | последняя сцена; клиент показывает её и отвечает `EndingDone` |
| `Sleep` | `duration, hours` | игрок уснул у костра: экран гаснет на `duration` секунд |
| `ItemUsed` | `itemId, duration` | началось применение расходника (анимация, прогресс) |

### 5.4 Клиент → сервер (RemoteEvent, без ответа)

| Событие | Аргументы | Валидация на сервере |
|---|---|---|
| `FireWeapon` | `shotId: number, origin: Vector3, direction: Vector3, aimed: BasePart?, sights: boolean?` | активное огнестрельное оружие, патроны в магазине, темп `rpm`, `origin` не дальше 10 studs от головы, нет перезарядки. **Разброс и попадание считает сервер** ; `aimed` — деталь врага под прицелом: сервер сам проверяет дальность, стены и разброс, `sights` — стрельба с прицела |
| `MeleeAttack` | `direction: Vector3` | темп, выносливость; конус 70°, дальность 7 |
| `Reload` | — | совместимые патроны в инвентаре |
| `SwitchWeapon` | `slot: "Primary"\|"Secondary"\|"Melee"\|nil` | слот не пуст |
| `SetSprint` | `sprinting: boolean` | выносливость и перегруз. `WalkSpeed` выставляет **сервер**. `true` поднимает из приседа |
| `SetCrouch` | `crouching: boolean` | стойку, скорость и прыжок задаёт **сервер**, см. §5.11 |
| `SetLamp` | `on: boolean` | живой персонаж; ставит атрибут персонажа `ZoneLamp` |
| `CloseInteraction` | — | закрыто окно торговли, диалога или обыска |
| `SavePrefs` | `prefs: Prefs` (`Shared/Prefs`) | личные настройки: звук, мышь, угол обзора, клавиши. Сервер чистит через `Prefs.sanitize` |
| `Cheat` | `code: string` | только `"GOD"`: включает и выключает неуязвимость, ответ приходит уведомлением |
| `Respawn` | — | мёртвый персонаж, не раньше `DeathInfo.respawnAt`: очнуться у костра. Без ответа игрока сервер делает это сам через `Config.Death.ChoiceTime` |

Клиент рисует выстрел сразу (трассер, звук, отдача), а хитмаркер берёт только из `HitConfirm`. `shotId` — монотонный счётчик клиента.

### 5.5 Клиент → сервер (RemoteFunction → `ActionResult`)

`ActionResult = { ok, err?, message?, data? }`. `message` содержит готовый русский текст для показа игроку.

| Функция | Аргументы | `data` при успехе |
|---|---|---|
| `RequestFullSync` | — | `FullSync` |
| `UseItem` | `uid` | — (приходит `ItemUsed`; эффект через `useTime`, если не прервали) |
| `EquipItem` | `uid, slot?` | — (`slot` нужен для артефактов, иначе определяется сам) |
| `UnequipItem` | `slot` | — |
| `MoveItem` | `uid, slot: number` | — (если слот занят, предметы меняются местами) |
| `DropItem` | `uid, count?` | — (на земле появляется `Zone_Stash`) |
| `LootTake` | `key, itemId, count?` | новый `LootView`; без данных — тело опустело |
| `LootUnload` | `key, itemId` | то же: патроны из магазина переходят игроку, оружие остаётся |
| `LootTakeAll` | — | то же |
| `LootPut` | `uid, count?` | то же; надетое и ключевые вещи не кладутся |
| `SplitStack` | `uid, count` | `{ uid = newUid }` |
| `UnloadWeapon` | `weaponUid` | — (патроны из магазина возвращаются в рюкзак) |
| `LoadWeapon` | `weaponUid, ammoId` | — (зарядить ствол из рюкзака, занимает `reloadTime`) |
| `SaveGame` | `kind: "manual1" … "manual5"` | — (записать слепок в ячейку, не чаще раза в 10 с; мёртвому нельзя) |
| `LoadGame` | `kind: "manual1" … "manual5" \| "auto"` | — (вернуть игру к слепку; можно и после смерти) |
| `NewGame` | `difficulty: string?` | — (стирает прогресс, персонаж появляется в лагере; без аргумента сложность прежняя) |
| `SetDifficulty` | `difficulty: "rookie" \| "stalker" \| "veteran" \| "master"` | — (`BAD_REQUEST`) |
| `DialogChoose` | `npcId, index` | `{text, choices: {DialogChoice}}`; `index` из `choices`, 0 — к началу разговора |
| `Buy` | `traderId, itemId, count` | — |
| `Sell` | `traderId, uid, count` | `{ money = earned }` |
| `Repair` | `traderId, uid` | `{ cost }` |
| `Upgrade` | `traderId, uid, upgradeId` | `{ cost }`; что доступно и почём, приходит в `TraderView.upgrades` (uid → `{UpgradeOffer}`) |
| `AcceptQuest` | `questId` | `QuestOutcome { text? }`: ответ собеседника на согласие |
| `TurnInQuest` | `questId` | `QuestOutcome { text?, reward?, after? }`: благодарность, строка награды от лица игры, есть ли ещё работа |
| `AbandonQuest` | `questId` | — (сюжетные квесты бросить нельзя) |

Коды `err`: `INVALID_ARGS`, `NOT_FOUND`, `NOT_READY`, `DEAD`, `BUSY`, `RATE_LIMITED`, `OVERWEIGHT`, `NO_SPACE`, `NOT_ENOUGH_MONEY`, `OUT_OF_STOCK`, `NOT_EQUIPPABLE`, `EQUIPPED`, `NO_SLOT`, `TOO_FAR`, `HOSTILE`, `NOT_ACCEPTED`, `QUEST_UNAVAILABLE`, `QUEST_INCOMPLETE`, `LOCKED`, `INTERNAL`.
Rate limit: 12 вызовов RemoteFunction в секунду на игрока.

### 5.6 Как сервер использует мировые маркеры (§2)

Prompt'ы создаёт **сервер** (`ProximityPrompt`, атрибут `ZonePrompt`). Клиент может их стилизовать (`Style = Custom`), но не создаёт свои. Клавиши задаёт `Markers.prompt`: `F` и `DPadDown`, как у действия Use на клиенте. `E` остаётся только наклоном.

| Тег | Поведение сервера | `ZonePrompt` |
|---|---|---|
| `Zone_PlayerSpawn` | точки возрождения; первый вход — `IsDefault` | — |
| `Zone_Campfire` | отдых: лечение, сохранение ближайшего `Zone_PlayerSpawn` как точки возрождения | `Rest` |
| `Zone_SafeZone` | `HealPerSec`, `RadClearPerSec`; при `DisableCombat` NPC не нападают первыми (на того, кто их ранил, отвечают); `BlowoutShelter=true` укрывает от выброса | — |
| `Zone_BlowoutShelter` | укрытие от выброса | — |
| `Zone_RadiationZone` | `RadPerSec` внутри объёма + линейный спад в `FalloffRadius` (единицы дозы, шкала 0..1000) | — |
| `Zone_Anomaly` | урон по `AnomalyType`/`Radius`/`Damage`; **сервер пишет** `IsActive` и `LastTriggeredAt` при срабатывании, перевзвод через `TriggerCooldown` | — |
| `Zone_ArtifactSpawn` | появление артефактов (`Tier`, `AnomalyType` → пул); после выброса шанс ×2 | `PickUp` |
| `Zone_LootContainer` | обыск → предметы по `LootTable`, перезаполнение через `RespawnSeconds`; `Locked` + `RequiredKeyId` (предмет-ключ) | `Search` |
| `Zone_Trader` | торговля: `InventoryPool` → ассортимент, `BuyMultiplier`/`SellMultiplier`/`CanRepair`, `Faction` | `Trade` |
| `Zone_NpcSpawn` / `Zone_MutantSpawn` | AI: `Count`, `RespawnSeconds`, `PatrolRadius`/`TerritoryRadius` | — |
| `Zone_QuestObject` | цель квеста типа `Interact` (`ObjectiveId`) | `Interact` |
| `Zone_RegionVolume` | цель квеста `Reach` (`RegionId`); атрибут игрока `ZoneRegion` | — |
| `Zone_Portal` | телепорт к `TargetPortalId` (с `RequiresKeyId`) | `Portal` |

**Выброс.** Игровой таймер и урон ведёт сервер (`WorldEventService`). Визуал и звук делает мир через `ZoneWorldAPI.TriggerBlowout(warningSec, peakSec)`, сервер вызывает его сам. **Просьба к Неону:** не запускать выбросы по собственному таймеру (см. `docs/status/claude.md`).

**Значения атрибутов карты.** В §1–4 указаны новые имена, утверждённые 23.12.2026. Пока карта в Studio не переименована, сервер принимает и старые значения через временные алиасы:

| Атрибут | Старое значение на карте | Оригинальный id (сервер) |
|---|---|---|
| `Faction` | Loners / Military / Duty / Freedom / Ecologists / Bandits / Monolith | `Drifters` / `Garrison` / `Bulwark` / `Drifters` / `Researchers` / `Scavengers` / `Choir` |
| `MutantType` | BlindDog / Pseudodog / Flesh / Boar / Snork / Bloodsucker / Controller | `Gnawer` / `Howler` / `Bloater` / `Tusker` / `Crawler` / `Shade` / `Puppeteer` |
| `AnomalyType` | Electro / Burner / Vortex / Springboard / FruitPunch / PsiField | `Arc` / `Thermal` / `Gravity` / `Shockwave` / `Acid` / `Psi` |
| `NpcArchetype` | rookie_stalker / veteran_stalker / campfire_stalker | `rookie_drifter` / `veteran_drifter` / `campfire_drifter` |
| `InventoryPool` | cordon_starter | `village_starter` |
| `TraderId` | trader_sidor | `trader_yakov` |
| `LootTable` | pripyat_apartment | `residential_apartment` |
| `RegionId` | stalker_village | `drifters_camp` (в скриптах не используется, алиас не нужен) |

### 5.7 Дополнительные теги (запрос к Неону)

- `Zone_QuestGiver` — квестодатель без торговли: `GiverId` (`giver_medic`, `giver_tower`, `giver_tavern`), `DisplayName`. Prompt `Talk` → `DialogOpen`.
- `Zone_EventPoint` — точки динамических событий (сброс припасов, стаи): `EventPointId`.
- Модели: `ServerStorage/ZoneWorldAssets/MutantModels/<MutantType>` и `NPCModels/<любое>`. Сервер клонирует Model с `Humanoid` и `HumanoidRootPart` (PrimaryPart). Если модели нет, собирает блочную заглушку. Модели артефактов: `ReplicatedStorage/Zone/WorldAssets/Artifacts/<itemId>`.

### 5.8 Атрибуты, которые ставит сервер (только чтение)

- `Player`: `ZoneLoaded`, `ZoneDead`, `ZoneRegion` (RegionId).
- Персонаж: `ZoneActiveWeapon` (itemId или ""), `ZoneSprinting`, `ZoneStance` (`Stand|Crouch`), `ZoneInShelter`, `ZoneInSafeZone`, `ZoneReloading`, `ZoneJammed` (оружие в руках заклинило).
- NPC-модель (тег `Zone_Npc`): `NpcId`, `Archetype`, `Faction`, `DisplayName`, `ZoneState` (`Idle|Patrol|Alert|Chase|Attack|Cover|Flee|Dead`), `ZoneHealth`, `ZoneMaxHealth`.
- `ReplicatedStorage.Zone`: `EmissionPhase` (`Calm|Warning|Active|Aftermath`), `EmissionEndsAt` (ServerTimeNow).

### 5.9 Сохранение (DataStore)

`TheZone_Profiles_v1`, ключ `u_<UserId>`, значение `ProfileData` (`Types.luau`) + `lock = {token, jobId, time}` (аренда сессии, 360 с). Автосейв каждые 120 с, при выходе и в `BindToClose`. Если в Studio нет доступа к API, сервер работает с профилем в памяти и пишет предупреждение.

### 5.10 Объекты карты, без которых задания недоступны

- `Zone_Trader`: `trader_yakov`, `trader_lab`, `trader_garrison`, `trader_skadovsk`. `Zone_QuestGiver`: `giver_medic`, `giver_tower`. `Zone_QuestObject`: `ObjectiveId = "tower_relay"`. Что ещё добавить и где: `docs/map-objects-to-add.md`.
- В Studio `ReachabilityService` при старте пишет в Output каждое непроходимое задание и отсутствующего торговца.
- Имя известного торговца или квестодателя берётся из `Data/Traders`, а не из `DisplayName` маркера, чтобы совпадать с журналом заданий.

### 5.11 Стойка: `SetCrouch` (запрос Codex)

Клиент только просит сменить стойку, всё остальное решает сервер.

- `Remotes.event("SetCrouch"):FireServer(crouching: boolean)`. Не boolean сервер игнорирует. Лимит 10 событий/с.
- Присесть нельзя в воздухе (`Humanoid.FloorMaterial == Air`): запрос молча игнорируется, стойка не меняется. Встать можно всегда.
- В приседе сервер ставит `WalkSpeed = min(текущая, Config.Movement.CrouchSpeed)` (6), `JumpHeight = 0`, спринт выключен. Перегруз режет скорость ещё сильнее.
- `SetSprint(true)` поднимает игрока: присед снимается, начинается спринт (если хватает выносливости).
- Смерть и возрождение сбрасывают стойку в `Stand`.
- Результат приходит так: атрибут персонажа `ZoneStance` (`Stand`/`Crouch`, сразу) и поле `crouching` в `StateSnapshot` (до 0.5 с). Клиент меняет камеру, анимацию и хитбокс-визуал по этим значениям, а не по своему нажатию.
- Игровой эффект: NPC видят присевшего игрока с `detectRange × CrouchDetectMultiplier` (0.6); разброс стрельбы из приседа на месте × `CrouchSpreadMultiplier` (0.7).
- Высоту `HumanoidRootPart`/`HipHeight` сервер **не** меняет: визуальную позу делает клиент анимацией.

### 5.12 Журнал изменений серверного контракта

- **Сюжет, обвесы, аномалии, нож ПКМ и бар (2026-12-29)**: `ProfileVersion` и `ContractVersion` не менялись; все новые поля и аргументы необязательные и совместимы со старыми сохранениями.
  - Квесты: добавлен авто-квест `story_01b_talk_wolf` (`auto = true`, выдаётся сервером автоматически при сдаче `story_01_first_steps`, закрывается при разговоре с `giver_wolf`); убран `story_04_the_storm` (`story_05_signal` и `side_zaton_parcel` требуют `story_03_first_artifact`, награда противогаза и антирадов перенесена на `story_03_first_artifact`); все задания `trader_yakov`, кроме `story_01_first_steps`, переданы `giver_wolf`; денежные награды всех заданий уменьшены в 2 раза; планшеты и документы (`TAKEAWAY_OBJECTIVES` в `QuestService`) скрываются с карты (включая `ProximityPrompt`) после подбора/чтения.
  - Наводка по сюжету: в `QuestSnapshot` добавлено поле `leads: { QuestLead }?` (`id`, `title`, `giver`, `giverName`, `at`, `hint`); отображается на карте КПК, в журнале КПК и на HUD при отсутствии активного задания.
  - Обвесы: `ModSlot` дополнен `"Underbarrel"`; `ModStats` дополнен `recoil`, `scoped`, `zoom`, `reticle`, `underbarrel`; `ItemInstance` дополнен `glLoaded`, `glAmmo`. Новые id: `ammo_m209`, `mod_pso1`, `mod_susat`, `mod_gp25`, `mod_m203`, `mod_comp_soviet`, `mod_comp_nato`, `mod_mag_pistol`, `mod_mag_val`, `mod_mag_nato`, `mod_mag_762`.
  - Remotes: `FireWeapon(..., underbarrel: boolean?)`, `Reload(underbarrel: boolean?)`, `MeleeAttack(direction: Vector3, heavy: boolean?)` (усиленный удар ножом ПКМ: 2.5× урон, 2× перезарядка). Клавиша `Underbarrel` (`V`) добавлена в `Shared/Prefs`.
  - Аномалии и NPC: действующих фоновых аномалий 27, остальные спят (`Quiet = true`). Списки районов и вечно спящие — `Data/Anomalies` (`groups`, `never`), поля из заданий (`well_psi_01/02`, `for_psi_01`) туда не вносить. Каждый выброс сдвигает раскладку (`AnomalyService.shift`, `Core/AnomalyField.asleep(turn)`), число действующих в районе не меняется. Аномалия не загорается, пока игрок у её края, и не гаснет, пока в ней ждёт обещанный артефакт. Номер раскладки — необязательное поле профиля `anomalyTurn` (0..59), `ProfileVersion` не менялась; его применяет вход единственного игрока и загрузка, шанс и лимит активных артефактов снижены (`MAX_ACTIVE_ARTIFACTS = 14`); бродячие NPC любых человеческих фракций (`AIService`) видят артефакты (`AnomalyService.findVisibleArtifact`), подбирают их (`AnomalyService.npcTake`) и оставляют в луте при гибели.
  - Перекрёсток: страж у входа `BarGuard` (`SmallTalkService`) произносит только `"Проходи, не задерживайся"` и повторяет её при каждом входе игрока в бар.

- **Сложность (2026-12-29)**: `Shared/Difficulty`, необязательное поле профиля `difficulty` (нет поля — `stalker`), `ProfileVersion` не менялась. Функция `SetDifficulty`, аргумент у `NewGame`, атрибут игрока `ZoneDifficulty`. Меняется только урон по игроку: `hurt` (0.5 / 0.75 / 1 / 1.3) для оружия и когтей, `harm` (0.6 / 0.8 / 1 / 1.2) для аномалий, дозы радиации и кровотечения (`Survival.Context.harm`). Падения одинаковы. «Ветеран» — прежний баланс. Сложность хранится в слепках.
- **Трудные места (2026-12-29)**: `ProfileVersion` и remotes не менялись, карта — `scripts/studio/hard_places.luau`.
  - `Zone_NpcSpawn` и `Zone_MutantSpawn`: необязательный `WakeDelay: number` — через сколько секунд после условия точка просыпается (вторая волна); после гибели игрока её облава задерживается на столько же. Необязательный `QuietAfter: string` (`ObjectiveId` шага `Interact`) — когда шаг выполнен, точка больше не заселяется, а её жители не в бою и дальше `Config.AI.QuietRange` (24) от игрока исчезают.
  - `QuestObjectiveDef.camp: boolean?`: выполнив такой шаг, игрок запоминает место возрождения рядом (`QuestService.camped`, ставит `RespawnService`).
  - Цель `Collect` с `source = "anomaly"`: пока она не закрыта и артефакта у игрока нет, `AnomalyService` держит его в ближайшей простой аномалии (атрибут `Promised`, NPC такой не берут, повтор не раньше 600 с). Метки цели — `AnomalyService.easySpots()`, только действующие аномалии.
  - `LootDrop` и `Inventory.AddOptions` дополнены необязательным `glLoaded` (граната в подствольнике). `Loot.whole(item)` — вещь целиком с зарядом (рюкзак погибшего), `Loot.takeOut(inv, item, n)` — вынуть вещь, вернув патроны и гранату в рюкзак.
  - Костёр запоминает место возрождения всегда, даже когда отдыхать ещё рано или сон запрещён. Перерыв 90 с касается только лечения.
- **Очередь реплик, уход помощников, голоса бандитов (2026-12-29)**: `ProfileVersion` и remotes не менялись.
  - `Core/Speech`: у каждого человека один «рот» на все разговоры. Начатую фразу он договаривает; обычная новая пропадает, важная (`SmallTalkService.speak(..., patient)`) ждёт. `ChatterService` занимает рот через `occupy`, пленный замолкает через `hush`.
  - Необязательные атрибуты `Zone_NpcSpawn`: `LeaveAfter: string` (`ObjectiveId` шага с действием `Interact`) и `LeaveAt: Vector3`. Когда шаг выполнен, люди этой точки уходят к `LeaveAt` и живут там. Стоят на `NpcSpawn_pool_friend_*` (`free_captive`).
  - `Client/BanditLines` (создаёт `scripts/audio/bandits.py`): крики фракции `Scavengers` тремя голосами и фраза `BarGuard`. Пока файла нет в `Clips.FILES`, бандит кричит прежним общим голосом, страж говорит текстом.

- **Концовки (2026-12-29)**: `ProfileVersion` не менялась, в профиле необязательное поле `fallen: {[GiverId]: true}?` (погибшие командиры, `Data/Leaders`). Новые `EndingScene.id` и значения `ZoneEnding`: `joined`, `power`, `wealth`, `clean`, `mankind`, `immortality`. Какое желание исполнится, решает `Core/Wish.grant(alive, money, karma)`, сверху вниз: оба командира мертвы → `power`; денег от 25 000 (`Wish.Rich`) → `wealth`; репутация «отлично» → `clean`; «очень плохо» и хуже (≤ `Karma.VeryBad`, −350) → `mankind`; иначе `immortality`. Разговор: собеседник `stone_voice` у `interact_reactor_core`, действия реплик `wish` и `join`. Пока идёт бой финала, камень молчит.
  - `CombatService.struck` теперь список функций, а не одна: `table.insert(CombatService.struck, fn)`.
  - Атрибут модели `Absent: boolean?` у заказчика: человека сейчас нет на месте (вместо него дерётся боец или он погиб), `RoutineService` его не ведёт.
  - `Session.staged`: идёт последняя сцена, NPC игрока не видят и не бьют.
  - `ReplicatedStorage/Zone/WorldAssets/Endings`: `Choir`, `Doctor`, `Dog`, `Crowd/Man*` — фигуры сцен, собирает `scripts/studio/endings_set.luau`. Без них сцены не построятся.
  - Команды разработчика: `/ending id` показать сцену, `/ending` какое желание исполнится сейчас, `/karma n`.

- **v9, личный ящик (2026-12-30)**: `ProfileVersion = 9`, необязательное поле `chest: {LootDrop}` (до `Config.Chest.Size` = 60 ячеек), чистит `Core/Chest.sanitize`. Номер вырос, чтобы старая сборка не стёрла сложенное. Ящик открывает событие `LootOpen`, работают `LootTake`, `LootUnload`, `LootPut`; `LootTakeAll` отвечает `INVALID_ARGS`. `LootView.cells: number?` есть только у ящика, `endsAt` у него `math.huge`. Ящик всегда читается из текущего профиля; смена профиля закрывает окно (`InteractionClosed`). `Items.isStory(id)` — категория `Quest`, вместе с ключами: в ящик не кладётся. `Core/Inventory.clean` — проверка одной вещи из сохранения.
- **Тайники по записям (2026-12-30)**: функция `LootRead()` → `ActionResult`, прочитать запись в КПК убитого; событие `StashSync(StashSnapshot)`; `LootView.note: boolean?`; `FullSync.stashes: {StashView}` (`id`, `title`, `hint`, `x`, `z`), только прочитанные и ещё не вскрытые. Профиль: `stashes: {[ContainerId]: "known" | "taken"}`, `ProfileVersion` прежний, без поля тайники считаются неизвестными. `LootTakeAll` читает и запись. Шанс записи `Config.Stashes.NoteChance`. Новый тег не понадобился: тайник — это `Zone_LootContainer` с `IsHiddenStash`. `mil_stash_heli` и `zaton_stash_barge` хранят сюжетные ключи и остались обычными ящиками.
- **Помощь после гибели (2026-12-30)**: remotes и формат сохранений не менялись. `AIService.besieged(s, position)` — точка возрождения под угрозой: враг ближе `RespawnClearRadius`, стрелок с прямой видимостью ближе `RespawnGunRadius` или недобитый налёт рядом, даже если он спит. `Inventory.patchGun(inv, condition)`, `Inventory.emergencyAmmo(inv)` пропускает сломанное оружие; `Inventory.fieldKit(inv, kit)` доводит запас до `Config.Finale.Kit`, его выдаёт `RespawnService.supply(s)` при возрождении в финале и на новом участке. `Finale.foes(plan, falls, fewest)`: сколько врагов идёт сразу после `falls` гибелей на участке, не меньше `Config.Finale.FewestFoes`; после гибели бродяги приходят снова до `allies` участка. `Finale.beside(ally, player, reach)`: союзник рядом и на той же высоте; кто дальше `Config.Finale.AllyLost` дольше `LoseTime`, уходит, и к игроку выходит другой. Охрана станции, напавшая на игрока, входит в число врагов сразу. `SpawnOptions.sworn` (`AIService.spawn`): урон от игрока не проходит, врагом игроку такой NPC не становится. `AnomalyService.outside(position)` выносит рюкзак и из малых аномалий. До первого шага после входа `VitalsService` не считает голод и кровотечение. `zaton_vortex_01` в списке `never`.
- **v8, большой бой за ЧАЭС (2026-12-28)**: `ProfileVersion = 8`. Remotes не менялись. `finale_battle` теперь 80 (сумма `Config.Finale.Phases`), прогресс прежних сохранений умножается на 4: законченный бой остаётся законченным. Роль `Rally` у `Zone_FinalePoint`, атрибут `Extra` у `Zone_RegionVolume`. `Finale.phase(phases, fallen)`; у `Finale.gate` необязательный `reach`. Подменяемая функция `EnvironmentService.hushed(s)`: в бою финала зоны радиации молчат, аномалии фонят как всегда. Пока `RespawnService.staged(s)` не `nil`, погибший не теряет рюкзак и деньги. Команда разработчика `/finale n`.

- **Голоса разговоров (2026-12-28)**: `Overheard` прежний, `seconds` не короче записи из `Client/PasserLines.luau` (разделы `talk_a`, `talk_b`). Разговор записан либо целиком, либо никак: это проверяет `tests/life.spec.luau`.

- **Живая Зона (2026-12-28)**: события `LadderSync`, `ZoneSync`, `Overheard`; поля `FullSync.ladder`, `FullSync.zone`, `WarSnapshot.sides`. В профиле необязательные `rating` (у старых сохранений считается по убитым и сданным заданиям), `people` (люди отрядов и погибшие), `alife[id].goal`; версия профиля прежняя. Модели NPC и трупов несут атрибут `Rank`. Тег `Zone_EventWreck` с атрибутом `Fire: Vector3` ставит сервер на обломки вертолёта. `Zone_EventPoint` — место любого события из `Data/Events`; в `drifters_camp` и `military_base` там бывают только груз и всплеск аномалий, точки без региона не используются. `WorldEvent` больше не присылает `MutantPack` и `SupplyDrop`. Команды отладки: `/event id`, `/war`, `/rating n` вместо `/pack` и `/drop`.

- **v7, финал (2026-12-28)**: события `FinaleStep`, `EndingScene` (сервер → клиент) и `EndingDone` (клиент → сервер). Тег `Zone_FinalePoint` (§2.19), регион `choir_capsules`. Ячейка сохранения `finale` (атрибуты `ZoneSave_finaleAt/Place`): пишет только сервер, загрузить может игрок. `QuestDef.auto` — задание начинает сервис, а не собеседник. В `QuestSnapshot` добавлено `endingText`. `ProfileVersion` не менялась. Подменяемые функции: `RespawnService.staged`, `CombatService.struck`, `QuestService.talks/spots`, `TraderService.acts`, `WorldEventService.quiet`.

- **v8, пять ячеек, настройки, GOD (2026-12-28)**: `ProfileVersion = 6`. `saves` — ячейки `manual1`…`manual5` и `auto`; прежняя `manual` становится `manual1`. Атрибуты игрока `ZoneSave_<ячейка>At` и `ZoneSave_<ячейка>Place` вместо `ZoneManual*` и `ZoneAuto*`. Новая игра стирает только `auto`. Поле профиля и `FullSync.prefs`: личные настройки (`Shared/Prefs`), от слепков и новой игры не зависят. Новые события `SavePrefs`, `Cheat`. Убраны событие `GuideDone`, поле `guideSeen`, атрибут `ZoneGuide`: обучение открывается только из паузы.
- **v8, фразы в субтитрах (2026-12-28)**: событие `Phrase(who, text)` прежнее, но клиент пишет текст внизу экрана, над головой ничего не рисуется. `SmallTalk.phrases()` без аргументов: десять общих фраз для всех мирных людей, место и время больше не учитываются. У пленного (`Data/Guests`) свои фразы и свой голос.
- **v8, фразы прохожих и передача сюжета (2026-12-28)**: новое событие `Phrase(who: Instance, text: string)` сервер → клиент. `DialogOpen` для людей без товара и заданий больше не приходит, поле `look` в `DialogView` убрано. В `Data/Briefs` поле `next` (к кому идти дальше), узел диалога `lead_<quest>` и условие `fresh`. Повторяемые `side_hides`, `side_scav_bounty`, `side_medkits`, `side_lab_samples` удалены, из профиля вычищаются при загрузке.
- **v8, автопарк и пленный (2026-12-27)**: тег `Zone_Captive` (§2.18), сервис `CaptiveService`. Место пленного выводится из задания: сдано или цель `FreeId` закрыта — он дома, поэтому в профиле новых полей нет. Необязательные атрибуты `Zone_NpcSpawn`: `Garrison: string` (чей гарнизон), `ForQuest: string` (союзники нужны только на время задания), `RallyRange: number`, `RallyAt: Vector3`, `RallyLine: string` (игрок подошёл ближе `RallyRange` — отряд говорит реплику и идёт к `RallyAt`), `NpcName: string`. Новая цель `Event` с `target = "Clear:<Garrison>"`: закрывается, когда из гарнизона никого не осталось. `ReachabilityService` требует гарнизон и пленного. У задания `story_02_depot` теперь `requires = wolf_motor_pool`; уже взятое или сданное не меняется.
- **v8, облава (2026-12-27)**: необязательный атрибут `Assault: boolean` у `Zone_NpcSpawn` и `Zone_MutantSpawn`. Проснувшись, такие враги `AI.AssaultTime` (90 с) идут к игроку ближе `AI.AssaultRange` (220), даже не видя его. Их место не занимают пришлые. Загрузка слепка начинает срок заново. Архетип `deserter` (фракция `Scavengers`), квестодатель `giver_mole`, задания `side_works_aid`, `side_works_boiler`. Remotes и `ProfileVersion` не менялись.
- **v8, зомбированные (2026-12-27)**: архетип `zombie` (фракция `Mutants`, вид `Human`), поле архетипа `mindless`: такой NPC не ищет укрытий, не отдыхает, не разговаривает и не прячется от выброса. На модели атрибут `Gait = "Shamble"`: клиент берёт шаткую походку и голос. В `DisplayName` фракция не пишется. Задания `side_yantar_probes`, `side_yantar_zombies`.
- **v8, портреты и замена зверей (2026-12-27)**: в `DialogView` необязательное поле `look: string?` (имя модели прохожего). Атрибут `Look` на модели NPC есть всегда. `Config.ALife.NewcomersDistance`: замена погибшего отряда появляется не ближе к игроку; нужные заданию звери при занятом доме приходят в соседний регион. Отладка: `/cull id`.
- **v8, слепки, A-Life без возрождения, разговоры (2026-12-27)**: `ProfileVersion = 5`, новые поля профиля необязательные. Новые remotes: `LoadGame`, `UnloadWeapon`, `LoadWeapon`, `Respawn`.
  - `saves: { manual?, auto? }` — слепки `SaveSlot { at, place, pos, hour, data }`. Атрибуты игрока `ZoneManualAt/ZoneManualPlace`, `ZoneAutoAt/ZoneAutoPlace` (время `os.time()`, 0 — слепка нет). `auto` обновляется с автосохранением, если рядом нет боя, и у костра.
  - `nests: { [SpawnId]: число живых }` — только поредевшие точки; `boxes: { [ContainerId]: секунд до наполнения }`. Поэтому `SpawnId` и `ContainerId` на карте должны быть уникальны и не меняться.
  - У `Zone_NpcSpawn` и `Zone_MutantSpawn` атрибут `RespawnSeconds` больше не читается (у `Zone_LootContainer` работает). Убитые не возвращаются; пустое место занимают бойцы дошедшего отряда (`AIService.vacancies/settle`), кроме точек с `GuardPost`.
  - Погибший отряд мутантов сменяется после выброса, людей — через `Config.ALife.NewcomersAfter`, и никогда рядом с игроком. Цель `Kill`, для которой в Зоне не осталось живых, засчитывается (`QuestService.credit`). `QuestLogic.wants` заменён на `QuestLogic.quarry`.
  - `DialogOpen` приходит и для обычных людей: `giverId` — `NpcId` или `guest_<имя модели>`, заданий в нём нет. Подсказку ставит `SmallTalkService`, реплики — `Data/SmallTalk`. Людям без товара и заданий на карте хватает тега `Zone_Actor`.
- **v7, глава 3 сюжета (2026-12-28)**: `ProfileVersion` не менялась. `QuestDef.requiresAny: {string}?` — достаточно одного из списка. `QuestDef.ending` заменён на `signal` (`Endings.signal`), в `QuestSnapshot` добавлено `signal: { id, title, text }?`. Сданная «Настройка», «Тишина» или «Открытый эфир» игру больше не заканчивает; прежние значения `ending` из сохранений отбрасываются, судьба сигнала берётся из сданных заданий. `ending` и `ZoneEnding` оставлены для главы 5.
  - `side_reactor_heart` и `side_control_room` стали основными, их даёт `giver_doctor`. Ключ `key_decoder` выдаёт `main_polissya` (цель `take_strelok_decoder`), «Чужая азбука» его больше не даёт.
  - Точка с `WakeAfter`, `Assault` и `Garrison` после выполненной цели `Clear:<Garrison>` больше никого не выпускает.
- **v7, пояс и быстрое сохранение (2026-12-28)**: `EquipSlot` дополнен `Artifact4` и `Artifact5`, `InventorySnapshot.artifactSlots` всегда 5. `EquipItem(uid, "Artifact<n>")` кладёт артефакт в указанную ячейку. `ArmorStats.artifactSlots` заменён на `beltShield` (доля погашенного излучения). `SaveGame` и `LoadGame` принимают `kind = "quick"`, атрибуты игрока `ZoneSave_quickAt` и `ZoneSave_quickPlace`. Команды клавиш `QuickSave` и `QuickLoad`; раскладка без них дополняется, если обычная клавиша занята — берётся свободная. `giver_wolf` теперь Крейн, `giver_tavern` — Матвей Бодяг, id прежние.
- **v7, глава 2 сюжета (2026-12-28)**: remotes и формат сохранений не менялись. Цель задания: `finds: string?` — вещь, которая выдаётся на этом шаге один раз. Событие `Escort:<GuestId>` — человек доведён до места. `Zone_Captive`: необязательные атрибуты `Escort: boolean` (идёт за игроком до `HomeAt`) и `TakeText: string` (подпись вместо «Забрать флешку»). Проверка карты знает `escorts`. Предмет `helmet_psi`, заказчик `giver_doctor`. Аномалия `Psi` с радиусом больше 60 рисуется одним куполом. Аномалию с `QuietAfter` болт не разряжает; если её радиус от 60, рюкзак погибшего внутри переносится за её край (`AnomalyService.outside`). `AI.AssaultPause` (25 с): после гибели игрока облава ждёт и может прийти снова. `side_reactor_heart` теперь требует и `side_radar_burner`.
- **v7, глава 1 сюжета (2026-12-28)**: профиль версии 7, новое поле `karma: number` (−1000…1000; `Core/Karma`, дела в `Data/Deeds`). Старым сохранениям она считается по сделанным заданиям. В `ReputationSnapshot` добавлена строка с ключом `Karma` и готовым названием `name`. Цели задания: `inOrder` (засчитывается только после предыдущих), `note` (что сказать, когда шаг сделан). Задание: `since: {string}` — id более поздних заданий; если одно из них взято или сдано, пропущенное новое засчитывается без награды (`QuestLogic.catchUp`). `Quests.step(id)` — место в основной линии. Группировка `Freedom` («Свобода») теперь своя, а не псевдоним `Drifters`. `Clear:<Garrison>`: тяжело раненный дальше `AI.DesertRange` от своей точки места не держит.
- **v7, рассказы о заданиях (2026-12-27)**: новых remotes нет, `ProfileVersion` не менялась. `AcceptQuest` и `TurnInQuest` возвращают `QuestOutcome`. В `TraderView` и `DialogView` добавлено `questActive: {QuestView}` (взятое здесь и не сделанное); у `questOffers` и `questActive` есть `brief: QuestBrief { about, where, why, danger }`. Тексты — `Data/Briefs.luau`, каждая реплика озвучена (`tests/briefs.spec.luau`). Уведомления «Награда: …» больше нет: её показывает разговор. Отслеживаемое задание хранит только клиент. Новое задание `side_x18_journal`, регионы `lab_x18`, `lab_x10`.
  - `Zone_NpcSpawn` и `Zone_MutantSpawn`: необязательный атрибут `WakeAfter: string` (ObjectiveId). Точка пуста, пока игрок не выполнил этот шаг `Interact`.
- **v7, добыча и свои враги (2026-12-27)**: remotes и `ProfileVersion` не менялись. `QuestLogic.wants(log, getDef, kind, keys, countOf?)`: для `Kill` считается и цель `Collect` с `source`, пока предметов не хватает. Необязательное поле `Archetype.npcDamage`: доля урона от других NPC (у `mut_behemoth` 0.1). `Combat.remaining`: остаток здоровья NPC меньше 1 — смерть.
- **v7, сдача другому человеку (2026-12-26)**: remotes и `ProfileVersion` не менялись. Необязательное поле `QuestDef.receiver`: id того, кто принимает задание, если это не `giver`. У готового задания `QuestView.giver`, `giverName` и `back` указывают на него. Название места меняется, только когда игрок отошёл от прежнего на 8 studs. Ночная стая не выходит, пока за игроком гонятся (`AIService.hunted`).
- **v7, «Радар», «Затон», «Свалка», «Тёмная долина» (2026-12-26)**: remotes и `ProfileVersion` не менялись. Торговец `trader_skadovsk`, задания `side_zaton_*`, `side_radar_*`, `side_scrap_hot`, `side_valley_ledger`, регион `dark_valley`, таблицы `scrap_hill` и `valley_boss`. `QuestLogic.did(log, defs, kind, target)` отвечает, выполнен ли шаг; по нему `AnomalyService` раз в секунду гасит поля с `QuietAfter`, поэтому после загрузки сохранения они тоже погашены.
- **v7, новое оружие (2026-12-26)**: remotes и `ProfileVersion` не менялись. Необязательное поле `WeaponStats.launch: LaunchStats` (`kind: "Shell" | "Rocket"`, `speed`, `gravity`): ствол пускает снаряд, `damage` тогда урон взрыва. Сервер создаёт деталь `Shell_Shell` или `Shell_Rocket` с атрибутами `Speed` и `Gravity`, по ним клиент ведёт видимый снаряд. `AttackDef.rare` стал списком `{ { id, chance } }`, выбирает `Npcs.pickWeapon`. Новые id: `pistol_hawk`, `rifle_aks74u`, `rifle_tr301`, `rifle_vintar`, `mg_pkm`, `rifle_gauss`, `launcher_rg6`, `launcher_rpg7` и патроны к ним. Предмет `key_prip_stadium`, таблица `locked_stadium`.

- **v7, статистика (2026-12-26)**: remotes и атрибуты не менялись. События AnalyticsService: валюта `Rubles` (sku: id предмета, `repair_<id>`, `upgrade_<id>`, id задания, `loot`, `death`), воронка новичка из 6 шагов, воронка `Story` по главам, счётчики `Death`, `Kill`, `QuestDone`, `RegionVisited`. Имена событий не менять: по ним копится история. `ZoneDevHook:Invoke("metrics")` показывает последние записи
- **v7, костюмы (2026-12-26)**: remotes не менялись. Предметы `armor_raincoat`, `armor_assault`, `armor_exo`; `ArmorStats.noSprint: boolean?` запрещает бег на сервере. Архетип `choir_exo`, модель `NPCModels.Military_Exo` (папка `Exo`: детали `Exo_<часть тела>` приварены к телу), таблица `corpse_exo`. Маркеры `NpcSpawn_CentralExo` (`cen_exo_01`) и `NpcSpawn_ReactorExo` (`reactor_exo_01`)
- **v7, артефакты (2026-12-26)**: remotes не менялись. Новые id: `art_battery`, `art_droplet`, `art_twist`, `art_nightstar`, `art_bubble`, `art_goldfish`, `art_soul`. Пока сумма `radiationPerSecond` надетых больше нуля, `RadiationDecayPerSecond` не действует. Защита артефакта может быть отрицательной (до −50 %). `Zone_ArtifactSpawn` ставит находку на пол под меткой, высота метки больше не важна
- **v7, «Вал» и «Чейзер» (2026-12-26)**: remotes не менялись, `ProfileVersion = 4`. Предметы `rifle_val`, `shotgun_chaser`, `ammo_939` (калибр `9x39`). `WeaponStats.noise: number?` — множитель слышимости выстрела для NPC, перемножается с глушителем. `AttackDef.rare: { id, chance }?` — другой ствол у части NPC. Атрибут модели NPC `ZoneWeapon` теперь решает и то, какое оружие лежит на теле и какой id приходит в `ShotFired`. Сетки: `WorldAssets.ViewWeapons.rifle_val` и `.shotgun_chaser`, части `body`, `bolt`, `mag`; у «Чейзера» `bolt` — цевьё, `mag` — патрон в руке.
- **v7, война, улучшения, проверка запросов (2026-12-26)**: функция `Upgrade`, поле `TraderView.upgrades`, событие `WarSync`, поле `FullSync.war`. В сохранении новые необязательные поля `inventory.items[uid].upgrades` и `points` (id точки → группировка). Сервер проверяет расстояние до каждой подсказки (`Markers.triggered`) и не принимает точку выстрела за стеной. Смена снаряжения во время перезарядки шлёт `ReloadState(false)`. «Новая игра» сбрасывает отряды, точки, прилавки и ящики (`PlayerService.Reset`).

- **v7, вид бродяг (2026-12-26)**: remotes и сохранения не менялись. Новый атрибут модели NPC `Look: string`: имя модели из `NPCModels`, которую выбрал сервер. У архетипа NPC есть необязательное поле `looks: { string }`, выбор делает `Npcs.pickLook`. Новые модели: `Drifter_Leather`, `Drifter_Green`, `Drifter_Balaclava`, `Drifter_Grey`, `Drifter_Raincoat` (новички), `Drifter_Gasmask`, `Drifter_Armor`, `Drifter_Glasses`, `Drifter_Vest` (ветераны). Снаряжение лежит в папке `Headgear` внутри модели и приварено к `Head`. Если модели нет, берётся `Drifter_Leather` или `Drifter_Vest`, затем прежняя (`Drifter_Rookie`, `Drifter_Veteran`).
- **Арена (2026-12-26)**: remotes и формат сохранения не менялись. События заданий `arena_1`…`arena_6` (`kind = "Event"`). На время боя `InventorySync` и `StateSync` показывают выданное снаряжение, в сохранение идут свои вещи игрока. `DropItem` на ринге отвечает `LOCKED`. `mut_shade` показывается как «Кровосос», id прежний.
- **v7, деревня и тревога (2026-12-26)**: remotes и сохранения не менялись. Новый тег `Zone_ActorPost` на невидимой детали: место персонажа карты. Атрибуты `Actor: string` (имя модели), `Order: number`, `Act: string` (`Work`, `Think`, `Write`, `Radio` или пусто), `Stay: number` (секунды); сервер ставит модели `ZoneAct`. Новые `Zone_NpcSpawn` и `Zone_Campfire` в `ZoneWorld.Waysides`: `way_scrap`, `way_swamp`, `way_hub`, `way_stop` (костры с приставкой `cf_`). `Config.AI.Alarm*`: через сколько секунд товарищи вступают в бой вслед за первым.

- **v7, ночь и подсказки (2026-12-25)**: `Config.ContractVersion` приведён к 7. Событие `Sleep(duration, hours)`, запрос `SetLamp(on)`, атрибут персонажа `ZoneLamp: boolean`. Сервер ставит `Lighting.ClockTime` при сне (часы дальше ведёт `ZoneWorldAtmosphere`). `QuestView.back: Vector3?` — место заказчика у выполненного задания; в `objectives[].spots` бывают точки с Y ниже −30 (подземелья), рядом с ними всегда есть спуск на поверхности. У цели `Collect` значение `source = "anomaly"` — места артефактов уровня 1–2. Подсказка костра висит на `Attachment` `ZoneFlame`. Аномалия с `IsActive` может разрядиться и об NPC.
- **v7, падение тел и подсказки (2026-12-25)**: новый тег `Zone_Corpse` вешается на модель убитого NPC. Перед ним сервер ставит атрибуты `ZoneFall: Vector3` (направление удара), `ZoneFallAt: Vector3` (место попадания), `ZoneFallHead: boolean`. Настоящая модель замирает и скрыта, клиент роняет её копию в `Workspace.ZoneBodies` и переносит подсказки к телу. В `QuestView.objectives` добавлены `hint: string?` и `spots: {Vector3}?` (где искать), в `QuestObjectiveDef` — `hint` и `source` (с кого добывают предмет). Маркер `Zone_NpcSpawn` понимает `GuardPost`. Убийство бандита, который гнался за игроком, засчитывается игроку, даже если добили бродяги. Группы столкновений: `ZoneNpc`, `ZoneBody`. Сохранения не менялись.
- **v7, насыпь (2026-12-25)**: remotes и сохранения не менялись. Центр `railway_station` в `Data/Regions` теперь `(-30, 16, -250)`, южнее насыпи. Убраны связи `swamps`–`military_base`, `swamps`–`research_institute`, `vehicle_graveyard`–`abandoned_factory`, добавлена `drifters_camp`–`vehicle_graveyard`. Новое поле `RegionDef.via` и `Regions.path(a, b)`: путь отряда к соседу ломаной через проход под мостом. Новая точка `NpcSpawn_RailNorth`, новые `ContainerId`: `rail_blockpost_01`, `road_farm_01`, `road_convoy_01`, `road_camp_01`.
- **v7, оружие с тел (2026-12-25)**: у тела с тегом `Zone_Stash` (`StashKind = "Corpse"`) может быть второй `ProximityPrompt` «Подобрать» на `Weapon.Handle`. Когда оружие забрали, модель `Weapon` исчезает из тела.
- **v7, оружие NPC (2026-12-25)**: новый атрибут модели NPC `ZoneWeapon: string` (id оружия в руках). Клиент ждёт, пока придут руки и оружие, и только потом ставит хват. У `Weapon.Handle` атрибут `Single: boolean`: в покое оружие держит одна рука.
- **v7, сон точек спавна (2026-12-25)**: `Zone_NpcSpawn` и `Zone_MutantSpawn` заселяются, когда игрок ближе `Config.AI.WakeRange` (430), и пустеют дальше `SleepRange` (540). Число выживших помнится, убитые возвращаются по `RespawnSeconds` и во сне. Карта может держать больше 100 NPC в сумме: лимит действует только на тех, кто рядом. В графе регионов новые `radar` и `zaton`.
- **v7, бегемот и отряды (2026-12-25)**: новое событие `Slam(position, radius)` — удар по земле, клиент рисует пыль и толчок; урон считает сервер. У архетипа NPC есть `attack.slam` (радиус) и `regen` (доля здоровья в секунду вне боя). `ProfileData.alife[*]` получил необязательные `supplies` и `finds`: без них отряд считается сытым и без находок. Архетип `mut_behemoth`, задание `side_behemoth_hunt`. `loot_hide` называется «Шкура мутанта», id прежний.
- **v7, пустой магазин (2026-12-25)**: новый атрибут персонажа `ZoneJammed`. Клиент не показывает выстрел и не шлёт `FireWeapon`, если магазин пуст, оружие заклинило или сломано; сервер по-прежнему проверяет всё сам.
- **v7, лагерь (2026-12-25)**: `DisableCombat` больше не запрещает игроку стрелять, бить и бросать гранаты. Он значит, что NPC в зоне не нападают первыми и не дерутся между собой. Раненый игроком NPC и его товарищи отвечают `Config.AI.GrudgeTime` секунд, смерть игрока это прекращает.
- **v7, звук боя (2026-12-25)**: `Notification.kind` получил значение `Radio` (радиоперехват, клиент играет эфир). `ShotFired` о бое NPC между собой приходит до 600 studs от игрока, было 300; `weaponId` выбирает звук выстрела.
- **v7, урон по NPC (2026-12-26)**: `Hits` у архетипа убран (решение владельца). Удар игрока снимает урон оружия за вычетом `Protection`.
- **v7 (2026-12-25)**: новое событие `NpcHit`; `FireWeapon` принимает `aimed` и `sights`; у архетипа NPC есть `Hits` (сколько попаданий в тело и в голову хватает для смерти). Удар игрока снимает не меньше `Health / Hits`.
- **v6, имя торговца (2026-12-25)**: `DisplayName` у `trader_yakov` теперь `Пидорович` (`scripts/studio/rename_trader.luau`). `TraderId`, имена объектов карты и сохранения прежние. В дереве разговора может быть узел `intro` с условием `when`: он открывает разговор, пока условие верно.
- **v6, анимации (2026-12-25)**: `ZoneState` получил значение `Rest` (сидит у костра, `HipHeight` на это время ниже). Новые атрибуты модели NPC: `ZoneStrike: number` растёт на каждом ударе или выстреле, `ZoneWindup: number` — замах в секундах. Костёр с `IsLit = false` для отдыха не годится.
- **v6, интерфейс (2026-12-25)**: тег `Zone_MusicArea` на невидимой детали карты и её атрибут `Mood: string` — внутри играет своя музыка (сейчас только `bunker`). У `Gait` новое значение `Sit` — персонаж сидит. Клиент ставит всем `ProximityPrompt` `Style = Custom` и рисует подсказку сам; действия и клавиши прежние. Серверные remotes не менялись.
- **v6, баланс (2026-12-25)**: remotes и формат сохранений не менялись. `Zone_PlayerSpawn`: новые точки `crossroads_campfire_01`, `swamp_campfire_01`; сервер берёт сохранённую точку или ближайшую к ней без врагов в радиусе `Config.Death.RespawnClearRadius`. `Zone_Anomaly` типов `Psi` и `Acid`: `Damage` — урон в секунду, у остальных — за срабатывание. `giver_tavern` стал торговцем: тег `Zone_Trader`, `TraderId = giver_tavern`, `InventoryPool = tavern_supply`, прежний `GiverId` снят, задания и id те же. `Count` у точек врагов на пути сюжета уменьшен (`scripts/studio/story_groups.luau`). Враждебный отряд симуляции не появляется рядом с игроком, если врагов станет больше `Config.ALife.MaxFoes` или игрок стрелял меньше `FightGrace` секунд назад. Погибшего во время выброса этот выброс больше не ранит.
- **v6, графика (2026-12-25)**: тег `Zone_Actor` — неподвижный персонаж карты, которого анимирует клиент (`Client/ActorAnimator`); у живых NPC прежний `Zone_Npc`. Атрибуты моделей: `Gait` (`Armed`, `Calm`, `Shamble`, `Hunter`, `Beast`) — набор движений, `FloorY` — высота пола под неподвижным персонажем. `Weapon/Handle` в модели NPC несёт атрибуты `Ready` и `Aim`. Папки `WorldAssets.ViewWeapons` (сетки оружия для рук игрока и NPC) и `WorldAssets.Grass` (трава вокруг камеры). Модели `ZoneDetails` и `ZoneSkin` на карте — только вид: без столкновений и лучей, пересоздаются скриптами `scripts/studio/`; прежние детали под `ZoneSkin` невидимы, но держат столкновения, теги и свет. То же правило у моделей `ZoneFacade` (окна, швы, балконы, трубы и колбы) и `ZoneTavern` (бар «Привал»). Стены `BioChamber_End1..6` в подземной лаборатории, наоборот, твёрдые. Материалы рук: `ZoneGlove`, `ZoneSleeve`. Клиент держит в камере папку `ZoneWarmWeapons`: почти прозрачные копии стволов, чтобы их текстуры загрузились заранее.
- **v6, дополнение (2026-12-24)**: событие клиента `IntroDone()` — вступление показано или пропущено. Атрибут игрока `ZoneNewGame: boolean` — игра ещё не начата, меню предлагает «Новая игра». В профиле поле `introSeen`; если его нет в сохранении, игра считается начатой. `DisplayName` людей содержит личное имя, вид NPC определяется по `Archetype`.
- **v6 (2026-12-24)**: диалоговые деревья. `DialogChoose(npcId, index)` → `ActionResult` (`TOO_FAR`, `NOT_FOUND`); в `TraderView` и `DialogView` добавлено `choices: {DialogChoice}`, в `TraderView` — `greeting`. Шесть заданий для объектов `steal_institute_docs`, `find_pioneer_flashdrive`, `shutdown_beta_emitter`, `disable_gamma_array`, `interact_reactor_core`, `confront_control_core`. Меню сохранений: `SaveGame()`, `NewGame()`, атрибуты игрока `ZoneSavedAt` (серверное время) и `ZonePlayTime` (секунды).
- **v5 (2026-12-23)**: модификации оружия. `AttachMod(weaponUid, modUid)`, `DetachMod(weaponUid, slot)` → `ActionResult` (`NOT_COMPATIBLE`, `MOD_SLOT_BUSY`, `NO_SPACE`, `BUSY`, `NOT_FOUND`). `ItemInstance.mods: {[ModSlot]: itemId}?`, `ItemDef.mod` (`slot`, `fits`, множители). Слоты `Muzzle`, `Sight`, `Magazine`. `Sell` оружия с модификациями отвечает `HAS_MODS`. Размер магазина на клиенте считать с прибавкой `mod.magazine`.
- **v4 (2026-12-23)**: `ThrowItem(itemId, direction)` — бросок болта или гранаты из рюкзака (предмет с `ItemDef.throwable`), направление — единичный вектор взгляда, пауза 0.8 с; полёт и урон считает сервер. `Explosion(position, radius)` — вспышка и звук. Атрибут игрока `ZoneArtifactSignal` 0..1 (шаг 0.05) — сигнал детектора `tool_detector`, 0 без прибора. Предметы `tool_bolt`, `grenade_burr`, `tool_detector`. Разряженная болтом аномалия любого типа не наносит урон до перевзвода.
- **v3 (2026-12-23)**: `QuestDef.excludes` и `QuestDef.ending`; `QuestSnapshot.ending: string?` и атрибут игрока `ZoneEnding` (`tuned`/`silence`/`open_air` или `""`); `ZoneState` NPC получил значение `Cover`; `ShotFired` приходит и от боя NPC между собой (до 300 studs от игрока); предмет `art_lodestar`; `DisableCombat` действует и на бой NPC с NPC. `ProfileData.ending`, `ProfileData.alife`, `ProfileVersion = 2`. Новых remotes нет.
- **v2 (2026-12-23)**: добавлены `SetCrouch` (§5.11), поле `StateSnapshot.crouching`, атрибут `ZoneStance`, константы `Config.Movement.CrouchDetectMultiplier`/`CrouchSpreadMultiplier`. `SetSprint(true)` снимает присед.
- **v1 (2026-12-23)**: первая публикация §5.

---
- **Именные вещи и главари (2026-12-30)**: `ProfileVersion` и remotes не менялись, новые поля необязательные.
  - `ItemDef.base: string?` — обычная вещь, от которой взяты модель, хват, звуки и перезарядка; `Items.base(id)`, `Items.fits(weaponId, modId)` (обвес проверять только ею). `WeaponStats`: `tough` (не клинит, стреляет разбитым), `recoil`, `pierce` (0..1), `refund` (патрон цел за голову), `sealed: { string }` (занятые слоты обвесов). `ArmorStats.hearing` — множитель слышимости бега.
  - `Data/Stashes`: `named: string?` — именная вещь тайника, кладётся первой. `Data/Ringleaders`: `spawn` (`SpawnId`, `Count = 1`), `name`, `weapon`. Маркеры `scrap_chief`, `valley_chief` ставит `scripts/studio/ringleaders.luau`.
  - Профиль: `trophies: { [itemId]: true }?` — стволы главарей, которые игрок взял с земли или тела. Пока хоть у одного загруженного игрока трофея нет, главарь возвращается через `Config.AI.ChiefReturn` (420 с).
  - `ViewWeapons.<id>` — отличия именного ствола поверх обычной модели (`scripts/studio/named_weapons.luau`). Нет папки — показывается обычный.
  - `DevService`: `/give id n состояние`, `/done id`, `/stash id`.
- **Раненые (2026-12-30)**: `ProfileVersion` и remotes не менялись, в сохранение раненые не попадают.
  - `ZoneState` получил значение `Down`: лежит раненый, `HipHeight` ниже, как у `Rest`. Тег `Zone_Npc` на нём остаётся, после смерти сменяется на `Zone_Corpse`. Новый `ZonePrompt`: `Help` («Отдать аптечку»).
  - Для ИИ раненого нет: его нет в `AIService.all()`. Кого достанет пуля или взрыв, спрашивать у `AIService.mortal(npc)` и `AIService.within(center, radius)`.
  - `AIService.NpcKilled` приходит в момент падения и второй раз не приходит. Сигналы `AIService.Fell(npc)` и `AIService.Perished(npc, killer?)`. `onRemoved(npc, true)` тоже срабатывает при падении, у раненого `npc.down ~= nil`.
  - Раненым не становится: `SpawnOptions.must`, `bout`, `sworn`, главари `Data/Ringleaders`, звери и зомбированные, место, где `AIService.merciless(position)` (финал).
  - Числа: `Config.Wounded`. `DevService`: `/wound 1` (падает каждый), `/wound` (как в игре).
- **Скрытность (2026-12-30)**: `ProfileVersion` и remotes не менялись.
  - Правила в `Core/Stealth`: их читают и `AIService` (`canSee`, `heard`, `stab`), и полоски. Менять дальность зрения или слуха только там, иначе полоски начнут врать.
  - Атрибуты игрока ставит `StealthService` раз в 0,2 с и только при изменении: `ZoneNoise` и `ZoneSight` (0..1, шаг 0,05), `ZoneSpotted` (кто-то его преследует).
  - Человек замечает крадущегося за спиной с 3 studs (`Config.Stealth.NearCrouched`), стоящего с 8, как раньше. Звери без изменений.
  - `AIService.stab(npc, session, wound)`: удар ножом в спину. `Archetype.guarded` и главари защищены. На теле остаётся `ZoneSilent`: клиент не играет крик.
  - `Prefs.stealth` (по умолчанию `true`): показывать полоски. Числа: `Config.Stealth`.
- **Гранаты врагов (2026-12-30)**: `ProfileVersion` не менялась. Новое событие `GrenadeOut` (сервер → все клиенты, модель бросающего): крик и звук чеки.
  - `Archetype.grenades`: умеет бросать. Когда бросать, решает `Core/Grenades`, числа в `Config.EnemyGrenade`; один отсчёт и одна пауза на игрока, а не на бойца.
  - `AIService.lob(npc, session, goal, visible, now)`: крючок, его ставит `GrenadeService`. `true` значит, что боец занят гранатой и стоит на месте.
  - `ThrowService.toss(origin, velocity, time, stats)`: граната без хозяина. Взрыв задевает всех игроков и людей рядом, но никому не засчитывается. На теле в `Workspace.ZoneThrown` атрибут `Hostile = true`: по нему `Client/GrenadeAlert` рисует значок.
- **Второй вид патронов (2026-12-30)**: `ProfileVersion` не менялась, `ItemInstance.loadedAmmo` уже был.
  - `Reload` (клиент → сервер): второй аргумент `ammoId: string?`, другой вид из `ammoTypes`. Без него магазин набивается тем же видом. С ним можно сменить и полный магазин, вынутые патроны возвращаются в рюкзак своим видом. Сам сервер вид не меняет, пока магазин не пуст.
  - `AmmoStats`: `tag` (слово на HUD), `hide` (пробитие по зверю вместо `penetration`), `slug: { spread, range }` (одна пуля вместо картечи).
  - Урон считать только через `Combat.loadout(weapon, ammo)` и `Combat.bite(ammo, pierce, human, protection)`. Штраф `damageMultiplier` у бронебойных действует полностью по телу без брони и по зверю и сходит на нет к защите `Config.Combat.PierceArmor`.
  - Виды добавляет `second(...)` в `Shared/Items`: цена ×3, id дописывается в `ammoTypes` всем стволам этого калибра. Клиент: `State.feed` и `State.other` (`Round`).
- **Тела (2026-12-30)**: `BodyService`, логика `Core/Bodies`, числа `Config.Bodies`, реплики `Data/BodyLines`.
  - `AIService.Died` (сигнал, один раз на смерть), `AIService.wary(npc, now) → (куда идти?, куда смотреть?)`, поле `Npc.waryUntil`: пока не истекло, человек не садится отдыхать и осматривается.
  - `DragBody(on: boolean)` (функция): `true` берёт тело, которое игрок сейчас обыскивает, `false` отпускает. За обобранное тело берутся подсказкой `ZonePrompt_Drag`. `LootView.drag`: показать кнопку.
  - Атрибуты: `ZoneDragger` на модели тела (UserId), `ZoneDragging` на игроке. Сервер двигает настоящую модель, копия в `Client/Ragdoll` тянется за ней.
  - `Session.burden`: скорость × `Config.Bodies.Drag`, без бега и прыжка. Оружие убирает `CombatService.holster`. Любое оружие в руках, гибель, загрузка, сцена или отрыв дальше `Lost` роняют тело.
- **Лечение и еда в руках (2026-12-30)**: движения `Client/ItemClips`, показ `Client/ItemHands`, вещи `WorldAssets.ViewWeapons.Held` (ставит `scripts/studio/held_items.luau`).
  - `ItemUsed(itemId, duration)`: `duration = 0` значит «прервано», вещь осталась в рюкзаке. Списание и эффект сервер делает в конце `useTime`.
  - `StopUse()` (событие клиента): нажат огонь во время лечения. То же делают смена оружия, тело в руках, гибель и урон `Claw` или `Melee`. Пули не прерывают.
  - `Session.using: { id }?`: чем заняты руки. `InventoryService.stopUse(s)` прерывает. `UseItem` отвечает `BUSY` «Руки заняты» при перезарядке и с телом в руках.
  - `useTime` армейской аптечки 3,0 → 2,5 с.
- **Стены и конец истории (2026-12-31)**: `ProfileVersion` не менялась.
  - `Shared/Sight.clear(eyes, holder)`: свободен ли путь от человека к вещи. Одна проверка на обе стороны. Клиент (`InteractionController`) гасит подсказку, ставя ей у себя `MaxActivationDistance = 0`; сервер (`Markers.triggered`) проверяет сам. Все подсказки должны идти через `Markers.prompt` и `Markers.triggered`.
  - Атрибут модели `OpenSight = true` отключает проверку. Нужен вещам внутри сплошного корпуса машины (`scripts/studio/open_sight.luau`).
  - Тот же атрибут `OpenSight = true` на отдельной детали (2027-01-02) делает её прозрачной для проверки, хотя ходить и стрелять сквозь неё нельзя. Так помечен `WindowBlock` в окошке Пидоровича. Остальные невидимые стены (`Solid`) взгляд по-прежнему закрывают.
  - `SaveService.conclude(s, ending)`: история закончена, к слепку не возвращаемся. Им кончается только `refusal`, остальные концовки по-прежнему идут через `rewind`.
  - `Finale.over(log)`: О-Сознания нет, то есть `main_refusal` выполнено. Профиль с `ending = "refusal"` получает это при загрузке. В слепке `finale` поле `ending` всегда пустое.
- **Тактика врагов (2026-12-31)**: `ProfileVersion` не менялась.
  - `Core/Tactics` решает, что делать стрелку: `Cover`, `Strafe`, `Flank`, `Push`, `Suppress`, `Hold`, `Fallback`. `TacticsService` ищет на карте место. Двигает и стреляет только `AIService`.
  - Крючки `AIService`: `tactics(npc, contact, now) -> Order?` (nil: действует прежняя логика), `lost`, `comb` (поиск пропавшего), `prowl` и `darting` (звери). Ставит их `TacticsService.init`.
  - Противника за укрытием враг «знает» только по последнему месту, где его видел он сам или товарищ ближе `Tactics.Share`. Настоящее положение игрока в `Contact.at` попадает, только пока его видно.
  - Числа в `Config.Tactics`. `Skill` ускоряет ещё и прицеливание (`AIService.takeAim`).
  - `ZoneDevHook`: `plans` (чем занят каждый), `tactics` (выключить для сравнения), команда `/mend`.
- **Дома и крыши (2026-12-31)**: `ProfileVersion` не менялась.
  - Атрибут `MarkerAt: Vector3?` у цели задания (`QuestService.spotsOf`): метка на карте и в КПК стоит в этой точке, а не на самой вещи. Нужен, когда вещь надо искать. Детали декодера метят вход в дом № 7.
  - `scripts/studio/npp_roof.luau` запускать после `npp_grounds.luau` (`_G.NppStage = 4`): тот пересобирает крыши и порталы. Порядок для домов: `pripyat` → `palace_inside`, `decoder_house`; `homes_and_posts` → `velts_house`.
  - Невидимые стенки перил на крышах ЧАЭС стоят с `CanQuery = false`: человека держат, пулю пропускают.

- **Сцены переходов (2026-12-31)**: `ProfileVersion` не менялась.
  - Сервер → клиент `Passage(PassageView)`: игрок лезет в люк, плывёт на лодке, входит в ворота или в дверь. Клиент отвечает `PassageDone()`. Переносит игрока только сервер (`PassageService.go`), не раньше чем через `Config.Passage.Cover`, и ждёт ответа не дольше `Config.Passage.Limit` для этого вида.
  - Вид перехода решает `Core/Passage.kind`: лодки и вход в реактор записаны поимённо, остальное по перепаду высоты (`Config.Passage.Deep`). Новый `Zone_Portal` настройки не требует.
  - Пока идёт сцена, на `workspace` у игрока стоит локальный атрибут `ZoneScene`: искажения аномалий и пси в это время не рисуются.
  - Тег `Zone_MonolithShard` (атрибуты `Orbit: Vector3` = угол, радиус, высота; `Pace` = градусов в секунду): осколки у Исполнителя желаний, водит `MonolithController`.
  - `Monolith.Scene: boolean` (локально у игрока): камнем управляет сцена желания, `MonolithController` ждёт. `Rest: Color3` на светящихся частях — их цвет в покое.
  - Карта: `boat_floor.luau` (настил в обеих лодках), `monolith_hall.luau` после `under_sarcophagus.luau`. Светящиеся части лежат внутри `Monolith`: сцены желаний красят её целиком.
- **2027-01-02, завод «Янтарь» и Х-16** (`yantar_factory.luau`, `under_x16.luau`):
  - `Portal_YantarToX16` (`portal_swamp_beta_entry`, регион `yantar`) ↔ `Portal_X16ToYantar` (`portal_beta_swamp_exit`): `PortalId` прежние, место новое. Аварийная лестница `portal_x16_lift_low` ↔ `portal_x16_lift_top` (`RequiresObjective = shutdown_beta_emitter`).
  - Новые `ObjectiveId`: `cut_x16_power`, `open_x16_lock`; `shutdown_beta_emitter` на новом месте, выполняется последним.
  - Поля `yantar_field` и `x16_brain`, отряды `yantar_factory_01…03`: `QuietAfter = shutdown_beta_emitter`.
  - Ящики `beta_store_01`, `beta_barracks_01`, `beta_director_01`, `beta_specimens_01`, `yantar_office_01`, `yantar_hall_01`, `yantar_depot_01`; `beta_chief_01` прежний.
  - `QuestLogic.tooEarly`: цель с `inOrder`, нажатая раньше времени, отвечает текстом предыдущей цели.
- **2027-01-02, старый «Янтарь»** (`yantar_camp.luau`, `yantar_rooms.luau`): id прежние, места новые у `Quest_yantar_pump`, `Quest_yantar_log`, `Portal_YantarToWell`, трёх проб `Quest_*` на берегу, `EventPoint_ep_yantar`, ящиков `yantar_pump` и `yantar_lab`, `NpcSpawn_YantarLab`.
- **2027-01-02, пульт О-Сознания в три яруса** (`under_control_deep.luau`, после `under_control.luau` и `hatches.luau`):
  - шаги `side_control_room` перед `confront_control_core`: `find_eighth_capsule`, `wake_console_line`; последние два шага по порядку (`inOrder`), `confront_control_core` остался последним;
  - порталы `portal_control_gate_outer` ↔ `portal_control_gate_inner` (`RequiresObjective = find_eighth_capsule`), `portal_control_lift_low` ↔ `portal_control_lift_top` (`wake_console_line`);
  - спавны `control_choir_01…04`, `control_shade_01`; аномалии `control_psi_01`, `control_arc_01…02`; ящики `control_prep_01`, `control_records_01`, `control_guard_01`, `control_operators_01`.
- **2027-01-02, под реактором в три яруса** (`under_sarcophagus_deep.luau`, после `under_sarcophagus.luau`, `monolith_hall.luau` и `hatches.luau`):
  - шаги `side_reactor_heart` после `interact_reactor_core`: `read_liquidator_log`, `see_monolith_source`, оба по порядку (`inOrder`);
  - порталы `portal_reactor_gate_outer` ↔ `portal_reactor_gate_inner` (`RequiresObjective = read_liquidator_log`), `portal_reactor_lift_low` ↔ `portal_reactor_lift_top` (`see_monolith_source`);
  - спавны `reactor_gnawers_01`, `reactor_crawlers_01`, `reactor_shade_01`, `reactor_lost_01…02`, `reactor_choir_02…05`; аномалии `reactor_burner_01…02`, `reactor_acid_01`, `reactor_psi_01`; ящики `reactor_shift_01`, `reactor_samples_01`, `reactor_pumps_01`, `reactor_arsenal_01`, `reactor_cargo_01`, `reactor_conversion_01`.
- **2027-01-02, «Гамма» в три яруса** (`under_gamma_deep.luau`, после `under_gamma.luau` и `hatches.luau`):
  - шаги `side_node_gamma` перед `disable_gamma_array`: `cut_gamma_cables`, `stop_gamma_field`; последние два по порядку (`inOrder`);
  - порталы `portal_gamma_gate_outer` ↔ `portal_gamma_gate_inner` (`RequiresObjective = cut_gamma_cables`), `portal_gamma_lift_low` ↔ `portal_gamma_lift_top` (`stop_gamma_field`);
  - спавны `gamma_gnawers_01`, `gamma_shade_02`, `gamma_crawlers_01`, `gamma_lost_01…04`; аномалии `gamma_arc_01`, `gamma_arc_02`, `gamma_acid_01`, `gamma_psi_01`; ящики `gamma_switch_01`, `gamma_codes_01`, `gamma_lock_01`, `gamma_field_01`, `gamma_entry_01`.
- **2027-01-02, «Глубина» в три яруса** (`under_depth_deep.luau`, после `under_depth.luau` и `hatches.luau`):
  - шаги `story_09_depth` перед `recover_depth_docs`: `take_depth_badge`, `take_depth_cipher`, `start_depth_lift`; последние три по порядку (`inOrder`);
  - порталы `portal_depth_gate_outer` ↔ `portal_depth_gate_inner` (`RequiresObjective = take_depth_badge`), `portal_depth_lift_low` ↔ `portal_depth_lift_top` (`start_depth_lift`);
  - спавны `depth_gnawers_01`, `depth_crawlers_01`, `depth_shade_01`, `depth_lost_01…03`; аномалии `depth_acid_01`, `depth_arc_01`, `depth_burner_01`; ящики `depth_guard_01`, `depth_surgery_01`, `depth_quarters_01`, `depth_isotope_01`, `depth_talk_01`.
- **2027-01-02, колодец «Янтаря» в три яруса** (`under_well_deep.luau`, после `lake.luau`, `hatches.luau` и `yantar_camp.luau`):
  - шаги `main_lake` перед `find_ghost_record`: `open_well_drain`, `read_well_log`; `find_ghost_record` теперь по порядку (`inOrder`), Призрак перенесён в камеру тишины;
  - порталы `portal_well_gate_outer` ↔ `portal_well_gate_inner` (`RequiresObjective = open_well_drain`), `portal_well_ladder_low` ↔ `portal_well_ladder_top` (`find_ghost_record`);
  - спавны `well_crawlers_01`, `well_lost_04…07`; аномалии `well_psi_03`, `well_acid_01`, `well_arc_01`; ящики `yantar_well_02…05`.
- **2027-01-02, дела отрядов**: событие эфира с id `errand` (`ZoneSync.events`), не больше одного. Тексты и виды: `Data/Jobs` (`Clear`, `Fetch`, `Escort`), числа: `Config.Jobs`. В сохранение дело не пишется: после загрузки отряд свободен. Новых remotes и тегов нет. Отладка: `/job вид`. `Regions.via` теперь бывает и без моста, проход под мостом узнаёт `Regions.throughGate`.
- **2027-01-02, проводники** (`scripts/studio/guides.luau`): шесть `Zone_QuestGiver` с `GiverId` `guide_village`, `guide_swamps`, `guide_crossroads`, `guide_works`, `guide_yantar`, `guide_zaton`. Лагеря и цены: `Data/Guides`, `Config.Guide`. Профиль: `camps: { [SpawnId]: true }?`. `PassageView`: `kind = "Walk"`, `hours: number?`. Разговоры, которые собираются на ходу: `TraderService.scripts`.
- **2027-01-02, бинокль и ПНВ**: предметы `tool_binoculars`, `tool_nvg`; запрос `SetNvg(on)`; атрибут персонажа `ZoneNvg`, атрибут игрока `ZoneNvgCharge` (0..1, в сохранение не пишется); действия раскладки `Nvg` (J) и `Glass` (X).
- **2027-01-02, полтергейсты в Х-18** (`x18_poltergeist.luau`, после `under_x18_deep.luau`): теги `Zone_Poltergeist`, `Zone_PolterProp`, `Zone_Ghost`, событие `Poltergeist`. У `x18_bloaters_01` `Count` 2 → 1.
- **2027-01-02, Х-10 в три яруса** (`under_x10_deep.luau`, после `under_x10.luau`, `hatches.luau` и `hard_places.luau`):
  - Новые `ObjectiveId`: `take_x10_pass`, `cut_x10_diesel`; `stop_radar_console` на ярусе В, третий по порядку. `cut_radar_feeder` прежний.
  - Переходы `portal_x10_gate_outer` ↔ `portal_x10_gate_inner` (`RequiresObjective = take_x10_pass`), `portal_x10_antenna_outer` ↔ `portal_x10_antenna_inner` (`cut_x10_diesel`), `portal_x10_lift_low` ↔ `portal_x10_lift_top` (`stop_radar_console`).
  - Отряды `x10_gnawers_01`, `x10_crawlers_01`, `x10_shade_03`, `x10_lost_01`, `x10_lost_02`; аномалии `x10_psi_01`, `x10_arc_01`, `x10_burner_01`; ящики `x10_barracks_01`, `x10_warehouse_01`, `x10_shrine_01`, `x10_diesel_01`, `x10_antenna_01`. Прежние id не менялись.
- **2027-01-02, архив завода в три яруса** (`under_works_deep.luau`, после `under_works.luau` и `hatches.luau`):
  - Новые `ObjectiveId`: `read_archive_card`, `open_archive_vault`; `take_strelok_file` на ярусе В, выполняется последним.
  - Переходы `portal_archive_vault_outer` ↔ `portal_archive_vault_inner` (`RequiresObjective = open_archive_vault`), `portal_archive_lift_low` ↔ `portal_archive_lift_top` (`RequiresObjective = take_strelok_file`).
  - Отряды `archive_gnawers_01`, `archive_crawlers_03`, `archive_shade_01`; аномалия `archive_burner_01`; ящики `works_archive_02…05`. Прежние id не менялись.
  - У области `works_archive` два объёма: `Region_WorksArchive` и `Region_WorksArchiveDeep`, и два укрытия.
- **2027-01-02, коллектор НИИ в три яруса** (`under_agroprom_deep.luau`, после `under_agroprom.luau` и `hatches.luau`):
  - Новые `ObjectiveId`: `read_strelok_map`, `open_col_sluice`; `find_pioneer_flashdrive` на ярусе В, выполняется последним.
  - Переходы `portal_col_sluice_outer` ↔ `portal_col_sluice_inner` (`RequiresObjective = open_col_sluice`), `portal_col_ladder_low` ↔ `portal_col_ladder_top` (`RequiresObjective = find_pioneer_flashdrive`).
  - Отряды `col_guards_01`, `col_gnawers_01`, `col_crawlers_01`, `col_shade_01`; аномалии `col_arc_01…05`, `col_acid_02…03`; ящики `col_depot_01`, `col_island_01`, `col_filters_01`, `col_shelter_01`. Прежние id не менялись.
- **2027-01-02, Х-18 в три этажа** (`under_x18_deep.luau`, после `under_x18.luau` и `hatches.luau`):
  - Новые `ObjectiveId`: `read_x18_note`, `take_x18_code`; `recover_x18_journal` на этаже В, выполняется последним.
  - Переходы `portal_x18_code_outer` ↔ `portal_x18_code_inner` (`RequiresObjective = take_x18_code`), `portal_x18_ladder_low` ↔ `portal_x18_ladder_top` (`RequiresObjective = recover_x18_journal`).
  - Отряды `x18_gnawers_01`, `x18_lost_operators`, `x18_shade_02`, `x18_bloaters_01`, `x18_crawlers_02`, `x18_behemoth_01`, `x18_lost_cells`; аномалии `x18_burner_01…03`; ящики `x18_post_01`, `x18_ward_01`, `x18_incubators_01`, `x18_chief_01`. Прежние id не менялись.

## 6. Client UI & Input Contracts (Claude Code)

| Действие | Клавиатура | Геймпад |
|---|---|---|
| Рюкзак / КПК / Пауза | B / M / P | Y / D-Pad ↑ / Select |
| Действие / присед / бег | F / C / Shift | D-Pad ↓ / B / L3 |
| Наклоны | Q, E | L1, R1 |
| Огонь / прицел / перезарядка | ЛКМ / ПКМ / R | R2 / L2 / X |
| Сменить вид патронов | удержать R | удержать X |
| Тяжёлый удар ножом / подствольник | ПКМ (с ножом) / V | L2 (с ножом) / нет |
| Оружие | 1, 2, 3 | D-Pad ←, →, R3 |
| Болт / граната | T / G | нет свободных кнопок |
| Бинт / аптечка / энергетик | F1 / F2 / F3 | нет |
| Убрать оружие | 3 дважды | нет |
| Раскрыть мини-карту | N | нет (на телефоне касание) |

- Клавиши в таблице — по умолчанию: игрок меняет их в паузе (`Shared/Prefs`, `Client/Keys`).
- `ThrowItem` получает `Camera.CFrame.LookVector`; подъём дуги добавляет сервер.
- Полоса «Сверчок» показывает `ZoneArtifactSignal`, писк учащается с 1.4 до 0.15 с.
- Демо включается только атрибутом `Preview` у `ClientController` в Studio.
- **Обыск и обучение (2026-12-27)**: событие `LootOpen`, функции `LootTake`, `LootTakeAll`, `LootPut` — окно обыска только для людей (`createStash{menu=true}`); мутанты, ящики и выброшенные вещи работают как раньше. Событие клиента `GuideDone`, поле профиля `guideSeen`, атрибут игрока `ZoneGuide: boolean` — обучение ещё не показано. В старых сохранениях поля нет, поэтому обучение покажется один раз.
