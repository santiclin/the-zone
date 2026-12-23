# Antigravity Status Log — The Zone (`docs/status/antigravity.md`)

**Role**: Lead World Designer, Environment Artist, Technical Artist  
**Owned DataModel Zones**: `Workspace/ZoneWorld`, `ReplicatedStorage/Zone/WorldAssets`, `ServerStorage/ZoneWorldAssets`, `ServerScriptService/ZoneWorld`  
**Place**: `test1` (`placeId: 80109675824262`) — Saved cleanly to Roblox Studio Cloud.

---

## Completed Milestones (All 10 Seamless Regions + Full Prefab Libraries + Atmospheric Runtime)

### 1. Cross-Agent Contracts & Documentation
- [x] Established `CONTRACTS.md` (§1–§4) and synced 100% with Claude Code's §5.6–§5.7 requests:
  - Disabled autonomous Blowout timer in `ZoneWorldAtmosphere` so `WorldEventService` exclusively drives Blowout timing via `ZoneWorldAPI.TriggerBlowout(warningSec, peakSec)`.
  - Placed `Zone_QuestGiver` NPCs (`giver_medic`, `giver_tower`) in `StalkerVillage`.
  - Placed 10 `Zone_EventPoint` dynamic event markers across all outdoor regions.
  - Added original MutantType alias models (`Gnawer`, `Howler`, `Bloater`, `Tusker`, `Crawler`, `Shade`, `Pseudodog`) alongside base models in `ServerStorage/ZoneWorldAssets/MutantModels`.
- [x] Authored `docs/world-design.md` with spatial grid, danger tiers, radiation & anomaly balance proposals, and optimization strategy.

### 2. Seamless 10-Location Open World (`Workspace/ZoneWorld`)
Built on one continuous deterministic voxel terrain heightfield (`ServerScriptService/ZoneWorld/ZoneTerrainMath`, ~530 sculpted chunks, zero seams):
1. **Деревня сталкеров (`stalker_village`, Tier 0 Safe)** — Gold-standard starting hub: sunken Trader Bunker (`Trader_Haron`, stocked shelves, quest radio, dry concrete interior, Blowout shelter), campfire square with log benches & guitar, 5 enterable village cottages with brick stoves & furniture (3 shelters + ruined cottage), watchtower, northern checkpoint gate & Russian directional signpost, southern PO-2 concrete perimeter fence & lethal radiation barrier, wrecked Moskvitch/UAZ/Ural ambush, 245+ pines/birches/deadwood, 3 hidden stashes, outskirts anomalies & bandit camp.
2. **Железнодорожная станция (`railway_station`, Tier 1)** — Elevated rail embankment, concrete overpass bridge (`Persistent`), twin rails & ties, 3 rusted freight boxcars + radioactive leaking tanker, enterable brick Station Depot (`Zone_BlowoutShelter`), Electro/Vortex pockets, dispatch log quest.
3. **Болота (`swamps`, Tier 1–2)** — Flooded marsh water basin, stilted fishing huts & connecting wooden boardwalks, sunken rowboat, swamp campfire outpost, glowing `FruitPunch` acid clusters, marsh radiation mire, Ecologist beacon quest.
4. **Свалка техники (`vehicle_graveyard`, Tier 2)** — Liquidated Soviet BTR convoy hulls, Ural trucks & car wrecks, towering rusted gantry crane (`Persistent`), enterable corrugated hangar shelter, Burner/Vortex fields, BTR radiation hotspot.
5. **Заброшенный завод (`abandoned_factory`, Tier 2–3)** — Twin brick smokestacks (`Persistent`), huge enterable Turbine Hall with catwalks, overhead yellow crane & turbines, Transformer Yard Electro cluster, and `Zone_Portal` heavy blast hatch leading into Lab X-18.
6. **Заброшенная военная база (`military_base`, Tier 3)** — Concrete perimeter wall & 4 guard towers, enterable Barracks HQ (`Zone_BlowoutShelter`), helipad with crashed green Mi-8 helicopter, rotating-dish radar tower (`Persistent`), locked Tier 4 armory crate.
7. **Мёртвый лес (`dead_forest`, Tier 3)** — Red-Forest-inspired scorched crimson dead pines over rugged ravines, isolated Hunter's Cabin (`Zone_BlowoutShelter` + campfire), Bloodsucker & Pseudodog lairs, Vortex/Springboard/Psi anomalies.
8. **Заброшенный жилой район (`residential_district`, Tier 3–4)** — 3 Pripyat-style 4-story concrete panel blocks with enterable ground lobbies & balconies, iconic rusted yellow Pripyat Ferris Wheel (`Persistent`), PsiField/Burner/Electro courtyard hazards, Snork & Monolith spawns.
9. **Подземная лаборатория Х-18 (`underground_lab`, Tier 4)** — Subterranean bunker complex (`Y = -75`) linked via `Zone_Portal` to the Factory: decontamination airlock, tiled corridor, glowing green bio-containment specimen vats, red-lit server control room with classified X-18 documents & safe.
10. **Высокорадиоактивная центральная зона (`central_zone`, Tier 5)** — Monolithic Chernobyl Sarcophagus with angled concrete buttresses, glowing core breach, towering red-and-white striped Ventilation Chimney (`Persistent` — visible on the horizon from Stalker Village!), ruined cooling tower, concrete courtyard bunker shelter, intense radiation (`55 rad/s`), chained multi-type anomaly gauntlet & endgame Monolith quest.

### 3. Original 3D Asset Prefab Libraries
- **`ReplicatedStorage/Zone/WorldAssets`**:
  - `Weapons` (5): `PM_Makarov`, `DoubleBarrel_Shotgun`, `AK74U_Rifle`, `VSS_Vintorez`, `Bolt_Throw`
  - `Artifacts` (6): `Art_Medusa`, `Art_Slime`, `Art_Flash`, `Art_Fireball`, `Art_Soul`, `Art_Compass`
  - `Equipment` (7): `Equip_Medkit`, `Equip_Bandage`, `Equip_AntiRad`, `Equip_GeigerDetector`, `Equip_GasMask`, `Equip_Backpack`, `Equip_CannedFood`
  - `Anomalies` (6 VFX+Audio templates): `Electro`, `Burner`, `Vortex`, `Springboard`, `FruitPunch`, `PsiField`
  - `Audio` (8 verified free/ProSoundEffects IDs, incl. Geiger loop, Soviet SGU-60 siren, rain/thunder, wind, fire)
- **`ServerStorage/ZoneWorldAssets`**:
  - `NPCModels` (5): `Trader_Haron`, `Stalker_Rookie`, `Stalker_Veteran`, `Bandit_Scout`, `Military_Trooper`
  - `MutantModels` (12 incl. original aliases): `BlindDog`/`Gnawer`, `Pseudodog`/`Howler`, `Flesh`/`Bloater`, `Boar`/`Tusker`, `Snork`/`Crawler`, `Bloodsucker`/`Shade`
  - `PropPrefabs` (11 Y=0 ground-pivoted modular prefabs)

### 4. Technical Art, Atmosphere & Optimization Metrics
- **Streaming & LOD**: `StreamingEnabled = true` (`MinRadius = 192`, `TargetRadius = 512`, `MinimumRadiusPause`, `Opportunistic`), `448` static `SLIM` LOD models, `Persistent` horizon landmarks (Sarcophagus, Factory Smokestacks, Ferris Wheel, Radar Tower, Crane, Railway Bridge), lean `~5,300` total BaseParts across the entire 10-region open world!
- **Atmosphere Runtime (`ServerScriptService/ZoneWorld/ZoneWorldAtmosphere`)**: Smooth 24-minute Day/Night cycle, dynamic weather (`Overcast`, `Fog`, `LightRain`, `HeavyStorm`, `ClearDusk`), player-tracked rain canopy particles, lightning flashes, flickering campfires, reactive anomaly discharge VFX on `LastTriggeredAt`/`IsActive`, modern `AudioPlayer`/`AudioEmitter`/`Wire` spatial audio, and server-triggered Blowout visuals/sirens via `ZoneWorldAPI`.
- **Deployed `CollectionService` Tags**:
  - `Zone_RegionVolume`: 10 | `Zone_SafeZone`: 1 | `Zone_BlowoutShelter`: 16 | `Zone_PlayerSpawn`: 2
  - `Zone_Trader`: 1 | `Zone_QuestGiver`: 2 | `Zone_Campfire`: 5 | `Zone_Portal`: 2
  - `Zone_Anomaly`: 34 | `Zone_ArtifactSpawn`: 26 | `Zone_RadiationZone`: 13
  - `Zone_LootContainer`: 32 (incl. hidden stashes) | `Zone_QuestObject`: 12
  - `Zone_NpcSpawn`: 11 | `Zone_MutantSpawn`: 15 | `Zone_EventPoint`: 10

### 5. Visual Verification
- Visually inspected & polished via Studio `screen_capture` across Stalker Village (Overview, Player POV, Campfire, Trader Bunker), Northern Outskirts Ural Ambush, Railway Station, Swamps, Pripyat Ferris Wheel Plaza, Underground Lab X-18, and Chernobyl Sarcophagus.
