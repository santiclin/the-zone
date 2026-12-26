# ASSETS.md — Реестр ассетов и лицензий (`The Zone` / SoC Remake)

**Владелец**: Antigravity / Gemini Neon (Art Director & Environment Artist)  
**Политика лицензий (`technical_task.txt` §1)**: Никаких защищённых оригинальных мешей, текстур или аудиофайлов S.T.A.L.K.E.R. без лицензии. Все 3D-модели созданы процедурно/оригинально в Roblox Studio; все внешние аудио-ассеты взяты исключительно из бесплатной библиотеки Roblox Creator Store (ProSoundEffects / APM Music / Free Creator Store).

---

## 0. Графика 2026-12-25: свои модели и материалы

Все сетки, текстуры и анимации этого раздела сделаны для проекта. Модели, костюмы и текстуры игр серии не копировались.
Геометрия: Blender 5.3.1, скрипты в `scripts/blender/` (запуск: `blender -b --factory-startup --python <файл>`).
Персонажи, звери, часть реквизита и текстур: встроенные генераторы Roblox Studio (`generate_avatar`, `generate_mesh`, `generate_texture`), использование внутри Roblox.
Файлы загружены в аккаунт владельца как Model; удалить их из него может только он.

| Asset ID | Что внутри | Скрипт сборки | Скрипт установки |
|---|---|---|---|
| `126926711101149`, `71616913301419`, `112866632415480`, `109488322089675`, `127504068358459`, `134879075385714`, `138943147642884` | деревья, кусты, трава, камыш | `vegetation.py` | `vegetation_prefabs*.luau`, `plant_vegetation.luau` |
| `83303669479559`, `97701251942358`, `79385247058388`, `121880252613035`, `73349752759802`, `112406336535279` | материалы: ржавчина, доски, кирпич, грунт, штукатурка, бетон | `materials.py` | `materials.luau` |
| `140035519271058`, `130774245384015` | перчатки, обрез | `props.py`, `shotgun.py` | `view_weapons.luau` |
| `75450112938397` | костёр | `props.py` | `campfires.luau` |
| `138734924943858` | кровельный лист, трансформатор, ящики | `details.py` | `building_details.luau` |
| `127252945728166`, `139017989934094`, `75965824537373` | набор предметов: мебель, лампы, мешки, лодка, стеллаж, приёмник, турбина, гермодверь, гранаты, болт, лужа, грунт аномалий | `kit.py` (части a, b, c) | `kit.luau`, `items.luau` |
| `121576476109351`, `118658060725157` | прежние версии набора a и b, в месте не используются | — | — |
| `116297751354631`, `96172412114988` | Припять: дома, ДК, гостиница, универмаг, школа / фонари, киоск, автобус, качели, автодром (прежние `90523674870947`, `83461930242369` не используются) | `town.py` (city, park) | `pripyat.luau`, замена сеток `town_meshes.luau` |
| `93816119494864` | деревня кровососов: избы, пожарище, сарай, водонапорная башня, погреб, колодец, телега, вывеска | `town.py` (hamlet) | `hamlet.luau` |
| `111909924159087` | арена: ангар с рингом и галереями, вывеска, подвесная лампа | `town.py` (arena) | `arena.luau` |
| `111178469846114` | стадион: трибуна, скамьи, ворота, мачта света, табло, вход, навес запасных | `town.py` (stadium) | `stadium.luau` |
| `86913863361852` | ЧАЭС: саркофаг, труба, третий блок, машзал, градирня, опора ЛЭП, забор (прежняя `118753636587281` не используется) | `town.py` (npp) | `npp.luau` |
| `101511392417836` | «Дуга», «Скадовск», баржа, портальный кран (прежняя `128141011674205` не используется) | `town.py` (wild) | `radar.luau`, `zaton.luau` |
| `112784234012963` | первая версия станции, в месте не используется | — | — |
| `118112333608412`, `88038604799200`, `114530401147918` | анимации людей с оружием | генератор Studio | `Client/ActorAnimator` |
| `128215925837274`, `93980813728756`, `133010557577226`, `100365105299355`, `106089463881685`, `107687426005568` | ходьба, бег, стойки людей; кадры перенесены в код | генератор Studio (`generate_animation`) | `bake_motion.luau`, `collect_motion.py` → `Client/MotionData` |
| `77750824171280` | походка, в игре не используется | генератор Studio | — |
| `93614818801151` | удар бегемота по земле | генератор Studio | `Client/ActorAnimator` |
| `94904757804811`, `118203758907665`, `91430592950317`, `100924597298211` | удар пузыря, удар ползуна и тени, жест кукловода, посадка у костра | генератор Studio | `Client/ActorAnimator` |

Кресло Якова: `120259824099076`, ставит `scripts/studio/yakov_armchair.luau`.

### Интерфейс и музыка бункера

Картинки собраны скриптами `scripts/ui/*.py`, снимки предметов и людей: `scripts/blender/icons.py`, `scripts/studio/icon_stage.luau` (модели проекта). Карта — съёмка своей местности сверху. Музыка синтезирована скриптом `scripts/audio/bunker_theme.py`, записи и мелодии игр серии не использовались.

| Asset ID | Что это |
|---|---|
| `140155626014760`, `76073166183583`, `88506468078395`, `76149278283570`, `79087742940736`, `111553863852157`, `114801239021191` | панель, углубление, полоса, ячейка, кнопка, вкладка, рамка оружия |
| `121522729169488`, `119120336235658`, `99448988985436`, `103631109334280` | кольцо и стекло мини-карты, грязь, корпус КПК |
| `117625580053646`, `135833840846111`, `77721303283153` | значки, предметы, оружие (прежние `121363434856158`, `110976986502857`, `96898645661390`, `138048247743995`, `71558036057215` не используются) |
| `92395183443677`, `116951384906273` | фигуры в костюмах, портреты |
| `82014622341625` | карта целиком (прежние `76318375902370`, `130736995539826`, `88505100632275` не используются) |
| `106727124145617`, `71788203875012`, `86163173489432`, `101847219350277`, `118177214124691`, `134666774140484` | карта, шесть частей 2×3, пересняты 26.12; лист 3 с деревней, лист 4 с ареной, прежние `130851042067267`, `139292996823513`, `132790694684739` не используются |
| `134062884011451` | тема бункера, звук |

### Шаги, небо, частицы, лагерь (26.12.2026)

Всё сделано для проекта, внешних источников нет.

| Asset ID | Что это | Скрипт |
|---|---|---|
| `114628000913433` | шаги по десяти поверхностям | `scripts/audio/steps.py`, границы в `Client/StepSounds` |
| `91020856530711`, `95185583421280`, `92007036909249`, `130758610459516`, `118933708480968` | искра, свечение, дым, вспышка, комья земли | `scripts/fx/sky.py particles`, id в `Client/Fx` |
| `111112552001580`, `137487964618505`, `98382946450744` | джойстик, его ручка, кнопка прыжка | там же |
| `80416145078411`, `95054816177787`, `129015636123376`, `95026511168701`, `110229854467217`, `95835169496576` | небо: ft, bk, lf, rt, up, dn | `scripts/fx/sky.py sky` |
| `137407721055599`, `81702299340536` | солнце, луна | там же |
| `137659860313627`, `74054704847964` | остальные базовые материалы | `scripts/blender/materials.py`, ставит `own_textures.luau` |
| `76546735606203` | деревенский набор: крыльцо, наличники, ставни, мебель, двор, мостки, будка | `scripts/blender/village.py`, ставит `village_kit.luau` |
| `99939587767681` | голые тополя, сухой бурьян | `scripts/blender/vegetation.py -- rust`, ставит `autumn_look.luau` |
| `116104250203036` | сплошной дощатый забор, целый и старый | `scripts/blender/village.py`, ставит `autumn_look.luau` |
| `105041566360724`, `121509057029463`, `87428581372292`, `95879881388122`, `78678768091306`, `121872846772519`, `86881935156157` | капюшоны, повязки, балаклава, противогаз, очки бродяг | `scripts/blender/headgear.py`, ставит `headgear.luau` |
| `119006695341409`, `90884000361753` | первые версии капюшонов, не используются | — |
| `85510513731238` | волосы Ники | сгенерированы в Studio для проекта, ставит `medic_hair.luau` |
| `99143077293218`, `73851095462042` | брёвна и пни, колодец | `scripts/blender/camp.py`, ставит `camp_props.luau` |
| `72923712880263`, `82872731600020` | первая версия брёвен и колодца, не используется | — |

### Руки от первого лица и звуки оружия

| Asset ID | Что это | Источник |
|---|---|---|
| `118756128884959`, `86131209721326` | правая и левая рука с костями пальцев | сетка кисти generic-hand из npm `@webxr-input-profiles/assets` 1.0.19, **MIT, Copyright (c) 2019 Amazon**; перчатка, рукав и веса: `scripts/blender/hands.py`, установка `scripts/studio/view_arms.luau` |
| `88706373687053`, `80725590235790`, `109237901906699` | текстуры рук | сделаны для проекта, `scripts/blender/hands.py` |
| `90829055373104` | обвесы: два глушителя, дульные сужения, коллиматор со стеклом, барабан | сделаны для проекта, `scripts/blender/attachments.py`, установка `scripts/studio/view_fittings.luau` |
| `116544283826256` | марка коллиматора | `scripts/fx/reticle.py` |
| `96755607376832` (прежний `110310117598198` не используется) | выстрелы, глушитель, перезарядка, урон, свист пуль, взрыв | **записи из игр серии S.T.A.L.K.E.R., © GSC Game World**, файлы дал владелец проекта (папка `weapons/`, в репозиторий не входит); лицензии на распространение нет; сборка `scripts/audio/arsenal.py`, границы в `Client/ArsenalSounds` |
| `135282537656210` | каркас экзоскелета | сделан для проекта, `scripts/blender/exo.py`, установка `scripts/studio/exo.luau` |
| `101559969355567` | 13 артефактов | сделаны для проекта, `scripts/blender/artifacts.py`, установка `scripts/studio/artifacts.luau` |
| `100627637100638` | «Вал» | сделан для проекта, `scripts/blender/arsenal2.py`, установка `scripts/studio/arsenal2.luau` |
| `130637543078150` | «Чейзер-13» | сделан для проекта, `scripts/blender/arsenal2.py`, установка `scripts/studio/arsenal2.luau` |
| `128191285513802`, `134391170496312`, `81064980535301`, `130172846223169`, `119222115616846`, `110359086891018`, `71990535347905`, `86151841062124` | «Винтарь-ВС», ТРс 301, АКС-74У, ПКМ, РГ-6, РПГ-7, гаусс-пушка, «Чёрный ястреб» | сделаны для проекта, `scripts/blender/arsenal2.py`, установка `scripts/studio/arsenal2.luau` |
| `111874503355258` | нож | сделан для проекта, `scripts/blender/knife.py`, установка `scripts/studio/knife.luau` |
| `128297792973478` | прежние выстрелы через глушитель, больше не используются | синтез, внешних источников нет |
| `108816909429588`, `107664729317777` | гонг и публика арены | синтез `scripts/audio/arena.py`; кричат голоса проекта, внешних источников нет |
| `107451732332481` | дальние выстрелы, свист пуль, дальний взрыв, радиоперехват | синтез `scripts/audio/battle.py`; голоса в эфире — обрывки реплик проекта |
| `119963829958109` | прежние звуки магазина и затвора, больше не используются | синтез `scripts/audio/handling.py`, внешних источников нет |

Углы пальцев подбирает `scripts/studio/solve_grips.luau`. Болт и граната для броска: `scripts/studio/thrown_models.luau` из набора предметов проекта. Перчатки `140035519271058` больше не используются.

### Голоса мутантов

Все записи: Creator Store, автор ProSoundEffects, бесплатные. Играет `Client/BeastController`, высота голоса меняется в игре.

| Asset ID | Запись | Кто |
|---|---|---|
| `9117361668`, `9117361076`, `9117361361`, `9117344368`, `9117344600` | Pigs Beast-Like Screams, Pig Grunts | кабан, пузырь |
| `9114628818`, `9114630281`, `9114628321`, `9114628620`, `9114628598`, `9114628113`, `9114628357`, `9114627550`, `9114627415`, `9114629311` | Goliath Vocal | кукловод, бегемот |
| `9125474519`, `9125474235`, `9125475148`, `9125474878`, `9125474505`, `9125474229`, `9125474511`, `9125474866`, `9125474863`, `9125474518`, `9125474560`, `9125475139` | Creature Screech Pterodactyl | ползун, тень |
| `9118058248`, `9118058682`, `9118058012`, `9118057295`, `9118056709`, `9118059660`, `9118055004`, `9117003596` | Rat Squeaks, Mouse Vocal | грызун |
| `9120790529`, `9120790555` | Wolf Howl, Wolf Snarl | ревун |
| `9114663862`, `9113980319` | Gross Snoring, Giant Crab Monster Roar | дыхание пузыря, ползуна и тени; рёв бегемота |

### Аномалии и голоса

Картинки рисует `scripts/fx/anomaly_textures.py`, звуки аномалий синтезирует `scripts/audio/anomalies.py`: свои, внешних источников нет.

| Asset ID | Что это |
|---|---|
| `108791908556756`, `81492549134544`, `74556895553637`, `117518265757771` | пламя 8×8 кадров, две молнии, кольцо |
| `84787193856670`, `115488910126077`, `125864055746086`, `96208688261977` | воронка, пузырь, клубы 4×4, пси-кольца |
| `105324719231065` | звуки аномалий: шесть фонов и шесть срабатываний |
| `81566409238808`, `130132444332960` | реплики в разговорах |
| `105243146281280` | реплики Арни, `scripts/audio/voices.py --only giver_arena` |
| `130754540660108` | крики и разговоры бойцов |

Речь синтезирована Piper (`scripts/audio/voices.py`), модели голосов:

| Голос | Кто говорит | Источник и лицензия |
|---|---|---|
| `ru_RU-dmitri-medium` | Пидорович, доктор Вельц, часть бойцов | rhasspy/piper-voices, CC0 |
| `ru_RU-denis-medium` | прапорщик Сомов, Матвей Котелок, Гена, часть бойцов | rhasspy/piper-voices, CC0 |
| `natasha` | фельдшер Ника | датасет SOVA TTS Natasha (http://dataset.sova.ai/SOVA-TTS/natasha), CC BY 4.0: **указать авторов в описании игры при публикации** |

Стандартные анимации Roblox (`2506281703`, `507766388`, `507777826`, `507767714`, `616158929`, `616168032`, `616163682`, `1083195517`, `1083178339`, `1083216690`) использует `Client/ActorAnimator`.

Персонажи (`NPCModels`, рост 5,35–5,5 studs, риг R15) и мутанты (`MutantModels`) заменены полностью; прежние записи в разделах 2 и 3 описывают имена и состав, а не вид. Тела девяти бродяг `Drifter_*` созданы генератором персонажей Roblox Studio по нашим описаниям.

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
- **Artifacts** (13 моделей): сделаны для проекта, см. `101559969355567`
- **Equipment** (7 оригинальных моделей):
  - `Equip_Medkit`, `Equip_Bandage`, `Equip_AntiRad`, `Equip_GeigerDetector` («Дозиметр ДП-5»), `Equip_GasMask`, `Equip_Backpack`, `Equip_CannedFood` («Консервы»)
- **Anomalies** (6 VFX + пространственных Audio-шаблонов):
  - `Anomaly_Arc`, `Anomaly_Thermal`, `Anomaly_Gravity`, `Anomaly_Shockwave`, `Anomaly_Acid`, `Anomaly_Psi`

---

## 3. Оригинальные модели персонажей, мутантов и окружения (`ServerStorage/ZoneWorldAssets`)

- **NPCModels** (8 сгенерированных реалистичных ригов ростом 5,35–5,5 studs, с `Humanoid` и `HumanoidRootPart`):
  - `Trader_Yakov`, `Drifter_Rookie`, `Drifter_Veteran`, `Bandit_Scout`, `Military_Trooper`, `Researcher_Medic`, `Researcher_Scientist`, `Tavern_Keeper`
- **MutantModels** (9 оригинальных ригов с `Humanoid` и `HumanoidRootPart`):
  - `Gnawer` («Грызун»), `Howler` («Вой»), `Bloater` («Раздутый»), `Tusker` («Секач»), `Crawler` («Ползун»), `Shade` («Тень»), `Puppeteer` («Кукловод»), `Wisp` («Блуждающий огонёк»), `Behemoth` («Гигант»)
- **PropPrefabs** (11 оригинальных модульных префабов с Y=0 пивотом и `SLIM` LOD):
  - `Prop_PineTree`, `Prop_AutumnTree`, `Prop_DeadTree`, `Prop_CarWreck`, `Prop_UralTruck`, `Prop_WoodCrate`, `Prop_MilitaryCrate`, `Prop_DrifterStash`, `Prop_RustBarrel`, `Prop_RadSign`, `Prop_Campfire`

---

## 4. Известные диагностические заметки по ассетам
- `rbxassetid://203785492` (сообщение `Asset type does not match requested type` в Output Play) **не принадлежит** `ZoneWorld`, `WorldAssets`, `ZoneWorldAssets` или скриптам проекта (подтверждено полным сканированием DataModel) — возникает при загрузке стандартного элемента аватара тестового аккаунта Studio.
