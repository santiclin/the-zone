# ASSETS.md — Реестр ассетов и лицензий (`The Zone` / SoC Remake)

**Владелец**: Antigravity / Gemini Neon (Art Director & Environment Artist)  
**Политика лицензий (`technical_task.txt` §1)**: Никаких защищённых оригинальных мешей, текстур или аудиофайлов S.T.A.L.K.E.R. без лицензии. Все 3D-модели созданы процедурно/оригинально в Roblox Studio; все внешние аудио-ассеты взяты исключительно из бесплатной библиотеки Roblox Creator Store (ProSoundEffects / APM Music / Free Creator Store).

---

## 1. Аудио-ассеты (`ReplicatedStorage/Zone/WorldAssets/Audio`)

| Ключ | Asset ID | Источник / Автор | Лицензия | Назначение в игре |
|---|---|---|---|---|
| `WindAmbience` | `rbxassetid://9119462099` | ProSoundEffects (*Spiraling Wind 1*, 18.0s) | Free Roblox Creator Store | Базовый ветер и вихрь гравитационных аномалий |
| `BlowoutWind` | `rbxassetid://9125742262` | ProSoundEffects (*Plasma Trails Whooshing*, 33.2s) | Free Roblox Creator Store | Гул приближающегося Выброса и пси-зон |
| `GeigerLoop` | `rbxassetid://9114373209` | ProSoundEffects (*Geiger Counter*, 35.7s) | Free Roblox Creator Store | Радиационный фон / треск дуговых аномалий |
| `CampfireCrackle` | `rbxassetid://9118030832` | ProSoundEffects (*Rain Of Fire 4*, 70.7s) | Free Roblox Creator Store | Пространственный треск костров и термических аномалий |
| `RainLoop` | `rbxassetid://123572623500841` | DistrokidOfficial (*Rain outside the cabin*) | Free Roblox Creator Store | Петля лёгкого дождя (`LightRain`) |
| `StormRainThunder` | `rbxassetid://82247046952844` | TooLostOfficial (*Light Thunder & Rain*) | Free Roblox Creator Store | Штормовая погода (`HeavyStorm`) |
| `AlarmBeep` | `rbxassetid://9113865831` | ProSoundEffects (*Computer Alarm*, 39.4s) | Free Roblox Creator Store | Аварийные сигналы и маяки |
| `BlowoutSiren` | `rbxassetid://6334345938` | septaRegional (*SGU-60 Soviet Emergency Siren*) | Free Roblox Creator Store | Сирена предупреждения о Выбросе |
| `DarkAmbientOutdoor` | `rbxassetid://9114244977` | ProSoundEffects (*Electric Forest Low End Ambience*, 148.7s) | Free Roblox Creator Store | Мрачный outdoor dark ambient Зоны (`ZoneWorldAtmosphere`) |
| `UndergroundDrone` | `rbxassetid://9119409849` | ProSoundEffects (*Humming Rumbles & Metallic Creaking*, 46.9s) | Free Roblox Creator Store | Пространственный эмбиент подземной лаборатории (`DepthFacility_Complex`) |
| `CampfireGuitar` | `rbxassetid://1837112506` | APMOfficial (*Nature and Nurture*, 30s, stripped-back folk guitar) | Free Roblox Creator Store (APM) | Пространственная гитара у костра в Лагере бродяг (`DrifterGuitar`) |

### Музыка (`Zone/Client/MusicController`)

Все треки из Roblox Creator Store, бесплатные, использование внутри Roblox.

| Asset ID | Автор и название | Где звучит |
|---|---|---|
| `rbxassetid://1839442125` | APMOfficial, *Dark Truth* | главное меню |
| `rbxassetid://80867441655554` | APMOfficial, *This Is It - Drone* | вступление |
| `rbxassetid://9042042428` | APMOfficial, *Oceanic (b)* | день |
| `rbxassetid://1838828659` | APMOfficial, *Delano* | день |
| `rbxassetid://1843820494` | APMOfficial, *Moving Drone 80* | день |
| `rbxassetid://9114228148` | ProSoundEffects, *Eerie Tone Metallic Swirling Tone Tubular 2* | ночь |
| `rbxassetid://1843732610` | APMOfficial, *Heavy Drone 45* | ночь |
| `rbxassetid://1843958781` | APMOfficial, *Low Drone 39* | ночь |
| `rbxassetid://9112795583` | ProSoundEffects, *Hollow Rumble 3* | подземелье |
| `rbxassetid://1836968810` | APMOfficial, *Gone Underground* | подземелье |
| `rbxassetid://1843867314` | APMOfficial, *Tension Repeat Drones 29* | бой |
| `rbxassetid://1843866957` | APMOfficial, *Tension Repeat Drones 23* | бой |
| `rbxassetid://102730546164558` | APMOfficial, *Cinematic Tension 16 J* | выброс |

*(Клиентские UI/оружейные звуки Codex зафиксированы отдельно в `docs/status/codex.md`: `9119717523`, `140069224599018`, `17541330396`.)*

---

## 2. Оригинальные 3D-префабы (`ReplicatedStorage/Zone/WorldAssets`)

- **Weapons** (13 оригинальных сборок из примитивов + `WeldConstraint`):
  - `PM_Makarov`, `DoubleBarrel_Shotgun`, `Shotgun_TOZ34`, `SMG_Viper5`, `AK74U_Rifle`, `Rifle_AK74`, `VSS_Vintorez`, `DMR_SVD`, `Rifle_Pulse62`, `Knife_Field`, `Grenade_RGD5`, `Grenade_F1`, `Bolt_Throw`
- **Artifacts** (6 оригинальных светящихся моделей + `PointLight` + `ParticleEmitter`):
  - `art_shellstone` («Скорлупник»), `art_veinroot` («Жилокорень»), `art_stormheart` («Сердце грозы»), `art_cinder` («Огарок»), `art_moonglass` («Лунное стекло»), `art_lodestar` («Путеводный камень»)
- **Equipment** (7 оригинальных моделей):
  - `Equip_Medkit`, `Equip_Bandage`, `Equip_AntiRad`, `Equip_GeigerDetector` («Дозиметр ДП-5»), `Equip_GasMask`, `Equip_Backpack`, `Equip_CannedFood` («Консервы»)
- **Anomalies** (6 VFX + пространственных Audio-шаблонов):
  - `Anomaly_Arc`, `Anomaly_Thermal`, `Anomaly_Gravity`, `Anomaly_Shockwave`, `Anomaly_Acid`, `Anomaly_Psi`

---

## 3. Оригинальные модели персонажей, мутантов и окружения (`ServerStorage/ZoneWorldAssets`)

- **NPCModels** (6 пересобранных реалистичных ригов ростом ~6.4 studs, `HipHeight = 2.25`, с `Humanoid` и `HumanoidRootPart`):
  - `Trader_Yakov`, `Drifter_Rookie`, `Drifter_Veteran`, `Bandit_Scout`, `Military_Trooper`, `Researcher_Medic`
- **MutantModels** (9 оригинальных ригов с `Humanoid` и `HumanoidRootPart`):
  - `Gnawer` («Грызун»), `Howler` («Вой»), `Bloater` («Раздутый»), `Tusker` («Секач»), `Crawler` («Ползун»), `Shade` («Тень»), `Puppeteer` («Кукловод»), `Wisp` («Блуждающий огонёк»), `Behemoth` («Гигант»)
- **PropPrefabs** (11 оригинальных модульных префабов с Y=0 пивотом и `SLIM` LOD):
  - `Prop_PineTree`, `Prop_AutumnTree`, `Prop_DeadTree`, `Prop_CarWreck`, `Prop_UralTruck`, `Prop_WoodCrate`, `Prop_MilitaryCrate`, `Prop_DrifterStash`, `Prop_RustBarrel`, `Prop_RadSign`, `Prop_Campfire`

---

## 4. Известные диагностические заметки по ассетам
- `rbxassetid://203785492` (сообщение `Asset type does not match requested type` в Output Play) **не принадлежит** `ZoneWorld`, `WorldAssets`, `ZoneWorldAssets` или скриптам проекта (подтверждено полным сканированием DataModel) — возникает при загрузке стандартного элемента аватара тестового аккаунта Studio.
