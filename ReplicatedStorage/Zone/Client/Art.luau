--!strict
-- Картинки интерфейса. Исходники: scripts/ui (панели, значки, атласы), scripts/blender/icons.py, scripts/studio/icon_stage.luau.
local V=Vector2.new
local function id(n:string):string return "rbxassetid://"..n end
local Art={
	plate=id("140155626014760"),recess=id("76073166183583"),strip=id("88506468078395"),slot=id("76149278283570"),
	button=id("79087742940736"),tab=id("111553863852157"),weapon=id("114801239021191"),ring=id("121522729169488"),
	glass=id("120119336235658"),grunge=id("99448988985436"),glyphs=id("117625580053646"),pda=id("103631109334280"),
	icons=id("118834171309948"),fittings=id("81524659466669"),guns=id("86234837242216"),dolls=id("92395183443677"),faces=id("91951093996039"),crowd=id("106232917039389"),camp=id("82651516552477"),voices=id("76195966150144"),
	extra=id("115358206588240"),named=id("126746541945537"), -- именные вещи одним листом: стволы, фигуры, значки
	logo=id("75532940234588"),road=id("88102196232557"), -- название (scripts/ui/logo.py) и кадр дороги для экрана загрузки
	-- Снимок местности: общий вид и шесть чётких листов 2×3 (Roblox ужимает картинки крупнее 1024 px).
	map=id("72580284686275"),
	sheets={id("137143486226267"),id("77450042654431"),id("106071281413938"),id("93526084927922"),id("93955210206053"),id("79009712577878")},
}
local function index(list:string):{[string]:number}
	local out:{[string]:number}={}
	local i=0
	for name in list:gmatch("%S+") do out[name]=i; i+=1 end
	return out
end
-- Порядок совпадает с печатью scripts/ui/atlas.py и scripts/ui/glyphs.py.
local icons=index("ammo_12g ammo_45 ammo_545 ammo_556 ammo_762 ammo_939 ammo_9x18 ammo_gauss ammo_og7 ammo_vog armor_assault armor_drifter armor_exo armor_garrison armor_hazmat armor_jacket armor_raincoat art_battery art_bubble art_cinder art_droplet art_goldfish art_lodestar art_moonglass art_nightstar art_shellstone art_soul art_stormheart art_twist art_veinroot backpack dmr_lance drink_energy drink_spirit drink_water food_bread food_canned grenade_burr helmet_combat helmet_gasmask key_decoder key_lab_access key_lab_safe key_mil_armory key_prip_stadium key_prip_store key_zaton_chest knife_field launcher_rg6 launcher_rpg7 loot_hide loot_scrap loot_tusk med_antirad med_bandage med_kit med_kit_army mg_pkm mod_choke mod_damper mod_drum mod_sight pistol_hawk pistol_vektor quest_datapad quest_radio_part rifle_aks74u rifle_gauss rifle_kvr rifle_tr301 rifle_val rifle_vintar shotgun_chaser shotgun_hound smg_kestrel tool_bolt tool_detector")
local extra=index("helmet_psi") -- atlas.py extra: вещи, добавленные после общего листа, 4 в ряд
icons.ammo_m209=icons.ammo_vog
-- Второй вид патронов: рисунок тот же, в углу ячейки буквы из Art.mark.
for _,kind in {"9x18","45","545","556","939"} do icons["ammo_"..kind.."_ap"]=icons["ammo_"..kind] end
icons.ammo_12g_slug=icons.ammo_12g
icons.mod_mag_pistol=icons.mod_drum
icons.mod_mag_val=icons.mod_drum
icons.mod_mag_nato=icons.mod_drum
icons.mod_mag_762=icons.mod_drum
-- Своего рисунка пока нет: чужой с буквами в углу (Art.mark).
icons.tool_nvg=icons.helmet_gasmask
local fittings=index("mod_pso1 mod_susat mod_gp25 mod_m203 mod_comp_soviet mod_comp_nato") -- лист fittings, 3 в ряд
local named=index("pistol_hush smg_steady shotgun_slug shotgun_rush rifle_elder pistol_return dmr_awl armor_hush armor_lead armor_marathon") -- atlas.py named: семь стволов, потом костюмы
local SUIT=7
local glyphs=index("health blood radiation food water weight stamina crouch stand run arrow quest skull money stash shelter emission lock shield claw fire chemical electric bullet chat map journal info people grenade bolt wrench")
local guns=index("knife_field pistol_vektor smg_kestrel shotgun_hound rifle_kvr dmr_lance rifle_val shotgun_chaser pistol_hawk rifle_aks74u rifle_tr301 rifle_vintar mg_pkm rifle_gauss launcher_rg6 launcher_rpg7")
local dolls=index("armor_jacket armor_drifter armor_garrison armor_hazmat armor_raincoat armor_assault armor_exo")
local faces:{[string]:number}={trader_yakov=0,giver_tavern=1,giver_medic=2,trader_lab=3,trader_garrison=4,giver_tower=5,trader_skadovsk=7}
local voices:{[string]:number}={stone_voice=0,choir_voice=1} -- у этих лица нет (scripts/ui/voices.py)
-- Прохожие: портрет по имени модели (scripts/ui/crowd_faces.py).
local crowd=index("Drifter_Leather Drifter_Green Drifter_Balaclava Drifter_Grey Drifter_Raincoat Drifter_Gasmask Drifter_Armor Drifter_Glasses Drifter_Vest Drifter_Rookie Bandit_Scout Military_Trooper Military_Exo Researcher_Scientist")
local camp=index("Drifter_Wolf Drifter_Runner") -- второй лист, 2 ячейки
local looks:{[string]:string}={giver_arena="Drifter_Balaclava",giver_mole="Drifter_Leather",giver_voronin="Drifter_Armor",giver_lukash="Drifter_Vest",giver_doctor="Drifter_Raincoat",guest_witness="Researcher_Scientist",giver_wolf="Drifter_Wolf",guest_shustry="Drifter_Runner",
	guide_village="Drifter_Green",guide_swamps="Drifter_Raincoat",guide_crossroads="Drifter_Vest",guide_works="Drifter_Gasmask",guide_yantar="Drifter_Grey",guide_zaton="Drifter_Glasses"} -- заказчики без ячейки в общем листе
fittings.tool_binoculars=fittings.mod_pso1
local function cell(i:number,cols:number,size:Vector2):Vector2
	return V(i%cols*size.X,math.floor(i/cols)*size.Y)
end
local function set(target:ImageLabel|ImageButton,sheet:string,i:number,cols:number,size:Vector2)
	local image=target :: any -- тип-объединение не даёт присваивать поля
	image.Image=sheet
	image.ImageRectOffset=cell(i,cols,size)
	image.ImageRectSize=size
end
local function own(target:ImageLabel|ImageButton,i:number,cols:number,size:Vector2,from:Vector2)
	set(target,Art.named,i,cols,size)
	local image=target :: any
	image.ImageRectOffset+=from
end
function Art.has(item:string):boolean return icons[item]~=nil or extra[item]~=nil or fittings[item]~=nil or named[item]~=nil end
function Art.mark(item:string?):string?
	local id=item or ""
	return if id:match("^ammo_.*_ap$") then "БП" elseif id=="ammo_12g_slug" then "П" elseif id=="tool_nvg" then "НВ" elseif id=="tool_binoculars" then "Б" else nil
end
function Art.icon(image:ImageLabel|ImageButton,item:string?)
	local special=named[item or ""]
	if special then own(image,special,3,V(112,112),V(624,480)) return end
	local part=fittings[item or ""]
	if part then set(image,Art.fittings,part,3,V(112,112)) return end
	local late=extra[item or ""]
	if late then set(image,Art.extra,late,4,V(112,112)) return end
	local i=icons[item or ""]
	if i then set(image,Art.icons,i,9,V(112,112)) else Art.glyph(image,"stash") end
end
function Art.glyph(image:ImageLabel|ImageButton,name:string)
	set(image,Art.glyphs,glyphs[name] or glyphs.info,8,V(128,128))
end
function Art.gun(image:ImageLabel,item:string):boolean
	local special=named[item]
	if special and special<SUIT then own(image,special,3,V(320,160),V(0,0)) return true end
	local i=guns[item]
	if i then set(image,Art.guns,i,3,V(320,160)) end
	return i~=nil
end
function Art.doll(image:ImageLabel,armor:string?)
	local special=named[armor or ""]
	if special and special>=SUIT then own(image,special-SUIT,3,V(200,400),V(0,480)) return end
	set(image,Art.dolls,dolls[armor or ""] or 0,4,V(200,400))
end
-- Седьмой портрет (капюшон): собеседник без своего лица.
function Art.face(image:ImageLabel,speaker:string)
	if voices[speaker] then set(image,Art.voices,voices[speaker],2,V(416,520)) return end
	local name=looks[speaker] or ""
	local own=camp[name]
	if own then set(image,Art.camp,own,2,V(200,250)) return end
	local i=crowd[name]
	if i and faces[speaker]==nil then set(image,Art.crowd,i,5,V(200,250)) return end
	set(image,Art.faces,faces[speaker] or 6,4,V(208,260))
end
-- Снимок местности: левый верхний угол в координатах мира, размер в stud.
Art.ground={x=-800,z=-1800,width=1600,depth=2200}
function Art.project(x:number,z:number):Vector2
	local g=Art.ground
	return V((x-g.x)/g.width,(z-g.z)/g.depth)
end
export type Region={name:string,x:number?,z:number?}
Art.regions={
	drifters_camp={name="Лагерь бродяг",x=0,z=-25},railway_station={name="Станция",x=0,z=-340},swamps={name="Болота",x=-395,z=-85},yantar={name="Янтарь",x=-640,z=200},
	motor_pool={name="Автопарк",x=268,z=-52},vehicle_graveyard={name="Свалка",x=450,z=-250},abandoned_factory={name="Завод",x=440,z=-640},military_base={name="Военная база",x=-460,z=-560},
	dead_forest={name="Мёртвый лес",x=-140,z=-760},residential_district={name="Припять",x=250,z=-1060},central_zone={name="ЧАЭС",x=0,z=-1380},
	dark_valley={name="Тёмная долина",x=645,z=-630},bloodsucker_village={name="Деревня кровососов",x=-560,z=-795},radar={name="Радар",x=-490,z=-1235},zaton={name="Затон",x=440,z=-1410},
	research_institute={name="НИИ «Колос»",x=-440,z=-320},agroprom_works={name="Завод «Агропром»",x=-615,z=-345},industrial_corridor={name="Промзона",x=-140,z=-540},crossroads_hub={name="Привал «Перекрёсток»",x=140,z=-640},
	underground_lab={name="Объект «Глубина»"},institute_collector={name="Подземелье «Агропрома»"},works_archive={name="Архив завода"},yantar_well={name="Колодец «Янтаря»"},vault_beta={name="Лаборатория Х-16"},vault_gamma={name="Узел «Гамма»"},
	silent_reactor_interior={name="Саркофаг"},choir_control={name="Управление Монолитом"},choir_capsules={name="О-Сознание"},lab_x18={name="Лаборатория Х-18"},lab_x10={name="Лаборатория Х-10"},
} :: {[string]:Region}
return Art
