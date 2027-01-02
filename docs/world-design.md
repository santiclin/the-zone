# The Zone — World Design & Balance Bible (`docs/world-design.md`)

**Role**: Lead World Designer, Environment Artist & Technical Artist (Antigravity)  
**Target Experience**: Single-player atmospheric survival RPG in Roblox inspired by *S.T.A.L.K.E.R.: Shadow of Chernobyl / Anomaly*.

---

## 1. Creative Vision & Pillars

1. **Oppressive Melancholy & Beauty**: Late-autumn Eastern European palette — muted olive-ochre grass, damp Soviet concrete, oxidized iron rust, peeling turquoise/yellow plaster, heavy overcast skies pierced occasionally by pale golden dusk sunrays.
2. **Dense, Handcrafted Scale (No Empty Wastelands)**: Total seamless macro footprint ~`1600 x 1900` studs (expanding incrementally from the core), with points of interest spaced `120–260` studs apart and natural terrain framing (ravines, rail embankments, marsh basins, perimeter fences, hills) so sightlines always show a landmark ahead.
3. **Readable Danger & Environmental Storytelling**: Every threat telegraphs itself diegetically — rusted radiation signs, dead foliage, anomaly shimmer/crackle/bubbles, charred ground, abandoned checkpoints, skeletal vehicles, and distant warning sirens before a Blowout.
4. **Rewarding Verticality & Hidden Stashes**: Enterable Soviet village houses (хаты) with attics/cellars, watchtowers, sunken bunkers, rail wagons, factory catwalks, apartment stairwells, and concealed stashes tucked inside pipes, wrecked trunks, and roof rafters.

---

## 2. Seamless World Map & Spatial Layout

Coordinate Convention: **North = `-Z`**, **South = `+Z`**, **East = `+X`**, **West = `-X`**.  
Progression generally flows **South → North**, escalating from Tier 0 safe haven to Tier 5 Central Zone.

| # | Region | `RegionId` | Center `(X, Y, Z)` | Footprint (studs) | Danger Tier | Key Landmarks & Purpose |
|---|---|---|---|---|---|---|
| 1 | **Лагерь бродяг** | `drifters_camp` | `(0, 12, 0)` | `260 x 260` | **0 (Safe)** | Sunken Trader Bunker, campfire square, 5 enterable village cottages (2 intact/habitable, 3 ruined/searchable), wooden watchtower, rusted UAZ & Moskvitch wrecks, checkpoint gate, southern Zone perimeter fence, 4 hidden stashes, starter quest hooks. |
| 2 | **Железнодорожная станция** | `railway_station` | `(-30, 16, -250)` | `360 x 220` | **1 (Low)** | Elevated rail embankment bisecting the map East–West (crest y = 31, concrete fence); the only way north is the bandit checkpoint under the bridge at `(0, -340)`, collapsed road overpass, brick Soviet station house with enterable ticket hall & dispatch room, 4 rusted boxcars/tankers, signal gantry, early Arc & Gravity pockets, Bandit/Gnawer skirmishes. |
| 3 | **Болота** | `swamps` | `(-380, 6, -80)` | `340 x 340` | **1–2** | Flooded wetland basin with misty reeds, stilted fishing huts connected by creaking wooden walkways, half-sunken tractor & rowboats, Acid anomaly clusters, Bloater/Tusker packs, hidden swamp drifter lookout. |
| 4 | **Свалка техники** | `vehicle_graveyard` | `(360, 14, -260)` | `320 x 300` | **2** | Bowl-shaped burial ground of liquidated Soviet vehicles (BTR hulls, Ural trucks, fire truck, crane boom), scrap hills with high radiation pockets, Thermal & Gravity fields, bandit scrap outpost, mid-tier tech/weapon parts. |
| 5 | **Заброшенный завод** | `abandoned_factory` | `(440, 16, -640)` | `320 x 320` | **2–3** | Brick & corrugated-iron industrial complex: twin smokestacks, main turbine hall with catwalks & broken skylight, transformer yard (dense Arc), loading bay, sealed heavy blast hatch leading down to `underground_lab`. |
| 6 | **Заброшенная военная база** | `military_base` | `(-460, 22, -560)` | `320 x 300` | **3** | Reinforced concrete perimeter wall & guard towers, enterable barracks & command HQ, concrete helipad with crashed transport helicopter, radar tower, locked armory with high-tier gear, military patrols & border rad traps. |
| 7 | **Мёртвый лес** | `dead_forest` | `(-140, 20, -760)` | `340 x 320` | **3** | Dense scorched red-bark pines & twisted deadwood over rocky ravines, thick creeping fog, hunter's shack, caves/boulders, Howler & Shade territories, tight Gravity/Shockwave gauntlets, high-tier artifacts. |
| 8 | **Припять** | `residential_district` | `(220, 18, -1020)` | `340 x 320` | **3–4** | Abandoned 4-story Soviet panel blocks (enterable stairwells, open apartments, rooftop sniper vantage), overgrown cracked boulevard, rusted playground/swings & mini Ferris silhouette, Crawler nests, Psi/Thermal pockets. |
| 9 | **Подземная лаборатория** | `underground_lab` | `(440, -75, -640)` | `220 x 220` | **4** | Subterranean Depth facility beneath the Factory (accessed via `Zone_Portal` blast hatch & vertical descent shaft): decontam airlock, tiled corridors, flickering crimson emergency lights, bio-containment vats, control room with classified documents, Crawlers & Psi zones. |
| 10 | **ЧАЭС** | `central_zone` | `(0, 26, -1380)` | `380 x 380` | **5 (Extreme)** | Iconic concrete Silent Reactor facade & long turbine hall, striped stack, rusty tanks and pipe racks, shattered concrete yard, radiation at the reactor breach only (`40 rad/s`, 40 studs falloff), chained multi-type anomaly gauntlets, Blowout epicenter, legendary Tier 5 artifacts & endgame quest site. |
| 11 | **Радар** | `radar` | `(-480, 24, -1160)` | `430 x 450` | **4** | Антенна «Дуга» (4 секции), узел связи за забором, казарма, Рыжий лес с радиацией, пси-аномалия под антенной |
| 12 | **Затон** | `zaton` | `(476, 8, -1418)` | `464 x 312` | **3** | Пруд-охладитель, «Скадовск» с трапом и кубриком-укрытием, стоянка бродяг, баржа, портальный кран |

---

## 3. Balance & Progression Proposals (For Claude Code & Codex)

### 3.1 Radiation Curve
- **Tier 0 (`drifters_camp`)**: `0 rad/s` inside village (`RadClearPerSec = 3.0`), warning border fence at south/flanks (`12–25 rad/s` near rusted drums, `120 rad/s` at hard map boundary).
- **Tier 1 (`railway_station`, village outskirts)**: `2–5 rad/s` localized pockets (e.g. rusted flatbed wagon, leaking barrels) — survivable with bandages/vodka/anti-rad, teaches Geiger audio awareness.
- **Tier 2 (`swamps`, `vehicle_graveyard`)**: `6–14 rad/s` around wrecks & marsh mire — encourages buying a gas mask / rookie drifter suit from Old Yakov.
- **Tier 3 (`abandoned_factory`, `military_base`, `dead_forest`)**: `15–25 rad/s` hotspots — requires mid-tier suit + anti-rad management.
- **Tier 4–5 (`residential_district`, `underground_lab`, `central_zone`)**: `25–80 rad/s` — demands sealed-suit or powered-armour-grade protection & anti-rad artifacts.

### 3.2 Anomaly Behavior & Bolt Counterplay
- Every anomaly has a **subtle idle cue** (heat shimmer, faint sparks, acid bubbles, swirling dust, low hum) and a **violent discharge** when triggered (`LastTriggeredAt` updated, `IsActive = false` for `TriggerCooldown` seconds).
- **Recommended Gameplay Loop**: Throwing a `Bolt_Throw` into an anomaly triggers `LastTriggeredAt` and disables the anomaly for `2.5–4.0s`, giving the player a clear window to sprint through or grab a nearby artifact.
- **Artifact Yield**: Higher-tier anomaly clusters have `Zone_ArtifactSpawn` nodes with `Tier = 1..5`. Suggested spawn refresh after every Blowout (Выброс) to incentivize re-exploring regions!

### 3.3 Day/Night, Weather & Blowout (Выброс) Pacing
- **Full Day/Night Cycle**: `24 real-world minutes = 24 in-game hours` (`1 min = 1 hr`), with nights deliberately atmospheric and tense (deep moonlit fog + flashlight/campfire dependency, not pitch-black unplayable void).
- **Weather State Machine**: Cycles organically between `Overcast` (45%), `Fog` (25%), `LightRain` (18%), `HeavyStorm` (12%), plus rare `ClearDusk` golden hour windows.
- **Blowout (Выброс)**: Occurs every `18–25` real minutes (or manually triggered via `ZoneWorldAPI.TriggerBlowout()`):
  1. `Warning` (35s): Distant low rumble, ominous amber-crimson sky shift, wildlife audio cuts out, sirens wail in safe zones (`IsBlowoutLethal = false`).
  2. `BuildUp` (15s): Violent red lightning flashes, heavy wind gusts, ground tremor intensity rises (`IsBlowoutLethal = false`).
  3. `Peak` (25s): Blinding crimson/violet sky pulse, roaring shockwave audio, `IsBlowoutLethal = true` — players outside `Zone_BlowoutShelter` take lethal psychic/radiation waves!
  4. `Subsiding` (15s): Sky fades to bruised twilight haze, ash particles settle, anomalies recharge & fresh artifacts can spawn.

---

## 4. Technical Art & Optimization Strategy

1. **StreamingEnabled**:
   - `Workspace.StreamingEnabled = true`
   - `Workspace.StreamingIntegrityMode = Enum.StreamingIntegrityMode.MinimumRadiusPause`
   - `Workspace.StreamingMinRadius = 192`
   - `Workspace.StreamingTargetRadius = 512`
   - `Workspace.StreamOutBehavior = Enum.StreamOutBehavior.Opportunistic`
2. **LOD & Distant Landmarks**:
   - Static architectural & prop `Model`s set `Model.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM` (with fallback gracefully handled if SLIM beta is disabled) and `ModelStreamingMode = Enum.ModelStreamingMode.Default`. Single trees are not SLIM: `scripts/studio/single_trees_lod.luau`.
   - Iconic horizon silhouettes (Factory smokestacks, Silent Reactor tower, Railway bridge arches) use `ModelStreamingMode = Enum.ModelStreamingMode.Persistent` on low-part-count silhouette hulls so the Zone horizon always feels vast and cohesive!
3. **Reusable Prefabs & Part Budgets**:
   - All shared assets (trees, wrecks, crates, anomaly FX, weapons, artifacts, equipment, NPC/mutant rigs) live in `ReplicatedStorage/Zone/WorldAssets` and `ServerStorage/ZoneWorldAssets` and are cloned cleanly.
   - Non-essential small props set `CastShadow = false` and `CanQuery = false` where appropriate to keep physics & shadow-map cost lean.
   - Smooth voxel `Workspace.Terrain` forms hills, marshes, ravines, embankments, and water basins with custom Zone terrain color/material tuning (muted olive grass, muddy earth, dark marsh water, cracked slate/rock) rather than millions of wedges.
4. **Modern Roblox Audio API**:
   - Spatial ambient emitters (`AudioPlayer` -> `Wire` -> `AudioEmitter`) with `SoundService.DefaultListenerLocation = Enum.ListenerLocation.Camera` for campfires, Geiger hum, anomalies, distant wind, and Blowout sirens, plus graceful fallback where verified asset IDs are assigned.

---

## 5. Phased Rollout Plan

- **Phase 1 (Current — Vertical Slice & Gold-Standard Starter Region)**:
  - Establish `CONTRACTS.md`, `docs/world-design.md`, `docs/status/antigravity.md`.
  - Configure Workspace (`StreamingEnabled`, Terrain tuning, Lighting/Atmosphere/PostFX) and build `ZoneWorldAtmosphere.server.luau` + `ZoneWorldAPI.luau` (Day/Night, Weather, Rain/Storm, Blowout visual cycle, Anomaly VFX reactions).
  - Build **Лагерь бродяг (`drifters_camp`)** to showcase-grade detail: rolling sculpted terrain, dirt roads, Old Yakov's sunken bunker with full interior, campfire hub with logs/guitar/pots, 5 unique enterable village cottages (intact + ruined + attic/cellar stashes), watchtower, rusted vehicles, Zone perimeter fence & warning signs, surrounding outskirts with initial Arc/Gravity/Thermal/Acid anomalies, radiation hotspots, loot crates, hidden stashes, quest objects, NPC & mutant spawn markers.
  - Build original 3D Asset Prefab Libraries in `ReplicatedStorage/Zone/WorldAssets` (weapons, artifacts, equipment, anomaly VFX) and `ServerStorage/ZoneWorldAssets` (NPC & mutant models).
  - Visual verification via `screen_capture` across multiple angles & lighting states (Day, Dusk, Rain/Night, Blowout).
- **Phase 2 (Northern & Flanking Tier 1–2 Regions)**:
  - **Железнодорожная станция (`railway_station`)**, **Болота (`swamps`)**, **Свалка техники (`vehicle_graveyard`)** with seamless terrain transitions, connecting roads, and distinct identities.
- **Phase 3 (Mid-to-High Tier 3 Regions)**:
  - **Заброшенный завод (`abandoned_factory`)**, **Заброшенная военная база (`military_base`)**, **Мёртвый лес (`dead_forest`)**.
- **Phase 4 (Endgame Tier 4–5 Regions & Final Polish)**:
  - **Заброшенный жилой район (`residential_district`)**, **Подземная лаборатория (`underground_lab`)**, **Высокорадиоактивная центральная зона (`central_zone`)**, full streaming & SceneAnalysis performance pass.
