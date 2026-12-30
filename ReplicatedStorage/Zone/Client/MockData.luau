--!strict
-- Private preview. No replicated mutations or outgoing requests.
export type ModAction = {label:string, from:number?, slot:string?}
export type Upgrade={id:string,name:string,note:string,level:number,max:number,price:number?,locked:string?}
export type Feed = {label:string,ammo:string}
export type Round={id:string,name:string,tag:string,count:number} -- вид патронов и сколько его в рюкзаке
export type Item = {key:number?,loaded:number?,feeds:{Feed}?,upgrades:{Upgrade}?,usable:boolean?,mods:{ModAction}?,name:string, count:number?,repair:number?,id:string?,uid:string?,slot:string?,worn:string?,sell:number?, price:number, kind:string, note:string,
	title:string?,condition:number?,weight:number?,rarity:string?,facts:{Fact}?}
local Shared=require(script.Parent.Parent.Shared.Types)
export type Fact={label:string,value:string,good:boolean?}
export type Quest={id:string,title:string,text:string,story:boolean,ready:boolean,giver:string,reward:string,steps:{{text:string,current:number,required:number,done:boolean,hint:string?,spots:{Vector3}?}},back:Vector3?}
export type Brief={about:string,where:string,why:string,danger:string}
export type Outcome={turn:boolean,title:string,step:string,text:string?,reward:string?,after:string?}
export type Faction={id:string,mood:string?,name:string,note:string,value:number,attitude:string,color:Color3}
export type State = {
	speaker:string, choices:{{index:number,text:string}},
	weapon:string, recoil:number, -- множитель отдачи от улучшений
	fitted:{[string]:string}, -- оружие в руках: id предмета и модификации по слотам
	bolt:string?, bolts:number, grenade:string?, grenades:number,
	ending:string?, endingText:string?, signal:{id:string,title:string,text:string}?, bleeding:number, weight:number, maxWeight:number, hardWeight:number, dose:number, maxDose:number,
	respawnAt:number, stash:Vector3?, useEnds:number, useTime:number, using:{id:string,time:number}?,
	emissionEnds:number, eventPhase:string,
	events:{Shared.EventView}, news:{{text:string,hour:number}}, ladder:Shared.LadderSnapshot?, sides:{{id:string,points:number,squads:number,people:number}}, -- события, эфир, рейтинг, силы группировок
	send:(string,...any)->(), invoke:((string,number,number?)->string)?, online:boolean,
	offers:{{id:string,title:string,turn:boolean,reward:string,brief:Brief?}}, -- что можно взять или сдать этому собеседнику
	tasks:{{title:string,where:string,step:string}}, -- взятое у него и ещё не сделанное
	outcome:Outcome?, -- что ответили на взятое или сданное задание: страница разговора его прочтёт
	track:string, -- за каким заданием следит мини-карта
	trader:string,ammo:string,rpm:number,melee:boolean,automatic:boolean,liveSprint:boolean,crouched:boolean,sideQuests:{{id:string,title:string}},
	capacity:number,options:{[string]:boolean},fov:number,sens:number,musicVolume:number,soundVolume:number,store:()->(), -- store отдаёт настройки серверу
	message:string,hold:number,npc:string,greeting:string,
	points:{{name:string,at:Vector3,owner:string,color:Color3,taker:string?}}, -- за что воюют группировки
	quests:{Quest},leads:{Shared.QuestLead},finished:number,factions:{Faction},attitude:string,artifactSlots:number,
	loaded:number?,magazine:number?,reserve:number,gunCondition:number?,
	feed:Round?,other:Round?, -- чем заряжен ствол и на что его можно перезарядить; feed есть только у стволов с двумя видами
	glMode:boolean,glLoaded:number,glReserve:number,glName:string,glAmmo:string?, -- подствольный гранатомёт
	preview:boolean, bag:{[number]:Item}, shop:{Item}, loot:{Item}, lootNote:boolean, lootDrag:boolean, lootCells:number, stashes:{Shared.StashView}, lootName:string, lootEnds:number, -- вещи убитого, которого обыскивают
	 equipped:number?,
	cash:number, stats:{[string]:number}, accepted:boolean, known:boolean,
}
local function item(name:string, price:number, kind:string, note:string):Item
	return {sell=math.floor(price/2),title=name,name=name,price=price,kind=kind,note=note}
end
local function new(preview:boolean):State
	local s:State={speaker="",choices={},weapon="",recoil=1,fitted={},bolts=0,grenades=0,bleeding=0,weight=0,maxWeight=0,hardWeight=0,dose=0,maxDose=1000,
		respawnAt=0,useEnds=0,useTime=0,emissionEnds=0,eventPhase="",events={},news={},ladder=nil,sides={},send=function() end,online=false,offers={},tasks={},track="",trader="",ammo="",rpm=400,melee=false,automatic=false,liveSprint=false,crouched=false,sideQuests={},capacity=12,options={bob=true,sound=true,music=true,fx=true,stealth=true},fov=75,sens=1,musicVolume=1,soundVolume=1,store=function() end,message="",hold=0,npc="Проводник  /  Седой",
		greeting="У насыпи сегодня тихо. Слишком тихо. Что ищешь?",points={},quests={},leads={},finished=0,factions={},attitude="",artifactSlots=1,reserve=0,glMode=false,glLoaded=0,glReserve=0,glName="",glAmmo=nil,preview=game:GetService("RunService"):IsStudio() and preview, bag={},shop={},loot={},lootNote=false,lootDrag=false,lootCells=0,stashes={},lootName="",lootEnds=0,equipped=nil,
		cash=0, stats={},accepted=false,known=false}
	if not s.preview then s.npc=""; s.greeting="" end
	if s.preview then
		local water=item("Фляга",65,"Вода","Питьевая вода. Утоляет жажду.")
		local bread=item("Сухари",40,"Еда","Армейский паёк. Утоляет голод.")
		local med=item("Радиопротектор",180,"Радиация","Снижает облучение.")
		s.bag={item("Карабин",950,"Оружие","Старый карабин с открытым прицелом."),water,bread,med}
		s.shop={water,bread,med}
		s.cash=320
		s.stats={["Силы"]=100,["Еда"]=63,["Вода"]=49,["Радиация"]=14}
		s.equipped=1
		s.weapon="rifle_kvr"
	end
	return s
end
local function request(s:State, action:string, i:number, target:number?):string
	if s.invoke then return s.invoke(action,i,target) end
	if not s.preview then return "Нет связи с сервером" end
	if action=="buy" then
		local offer=s.shop[i]
		if not offer or offer.price>s.cash then return "Недостаточно средств" end
		for k=1,12 do
			if not s.bag[k] then
				s.cash-=offer.price
				s.bag[k]=offer
				return "Куплено • "..offer.name
			end
		end
		return "Рюкзак полон"
	end
	local it=s.bag[i]
	if not it then return "Пустая ячейка" end
	if action=="move" and target and target>=1 and target<=12 then
		s.bag[i],s.bag[target]=s.bag[target],it
		if s.equipped==i then s.equipped=target elseif s.equipped==target then s.equipped=i end
		return "Перемещено"
	elseif action=="sell" then
		if s.equipped==i then return "Сначала снимите оружие" end
		s.cash+=math.floor(it.price/2)
		s.bag[i]=nil
		return "Продано • "..it.name
	elseif action=="use" then
		if it.kind=="Оружие" then
			s.equipped=if s.equipped==i then nil else i
			return if s.equipped then "В руках" else "Убрано"
		end
		local dv=if it.kind=="Радиация" then -30 else 30
		s.stats[it.kind]=math.clamp(s.stats[it.kind]+dv,0,100)
		s.bag[i]=nil
		return "Использовано • "..it.name
	end
	return "Действие недоступно"
end
return {new=new,request=request}
