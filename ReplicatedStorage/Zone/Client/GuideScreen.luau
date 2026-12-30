--!strict
-- Обучение: лежит в меню паузы, само не открывается.
-- Числа в тексте и на схемах берутся из Shared/Config, чтобы обучение не расходилось с игрой.
local W=require(script.Parent.Widgets)
local Art=require(script.Parent.Art)
local Types=require(script.Parent.ScreenTypes)
local Keys=require(script.Parent.Keys)
local Config=require(script.Parent.Parent.Shared.Config)
local Factions=require(script.Parent.Parent.Shared.Factions)
local U=UDim2.new
local O=UDim2.fromOffset
local V=Vector2.new
local rgb=Color3.fromRGB
local UIS=game:GetService("UserInputService")
local night=rgb(20,25,19)
local index=1
-- Клавиша для клавиатуры и для геймпада.
local pads:{[string]:string}={F="▼",N="карта",M="▲",B="Y",C="B",R="X",T="болт",G="граната",L="фонарь",P="Select",Shift="L3",["Q E"]="L1 R1",["1 2 3"]="◀ ▶",["ЛКМ"]="R2",["ПКМ"]="L2"}
-- Обычная клавиша -> действия: игрок мог назначить другие.
local actions:{[string]:{string}}={F={"Use"},N={"Point"},M={"PDA"},B={"Bag"},C={"Crouch"},R={"Reload"},T={"Bolt"},G={"Grenade"},L={"Lamp"},P={"Pause"},Shift={"Run"},
	["Q E"]={"Left","Right"},["1 2 3"]={"Primary","Secondary","Melee"},["ЛКМ"]={"Fire"},["ПКМ"]={"Aim"},F1={"Bandage"},F2={"Medkit"},F3={"Energy"},F5={"QuickSave"},F8={"QuickLoad"}}
local function key(name:string):string
	if UIS.PreferredInput==Enum.PreferredInput.Gamepad then return pads[name] or name end
	local ids=actions[name]
	if not ids then return name end
	local out:{string}={}
	for _,id in ids do table.insert(out,Keys.text(id)) end
	return table.concat(out," ")
end
local function K(name:string):string return "["..key(name).."]" end
local function centre(parent:Instance,str:string,pos:UDim2,size:UDim2,px:number,color:Color3,font:Enum.Font?):TextLabel
	local l=W.label(parent,str,pos,size,px,color,font)
	l.TextXAlignment=Enum.TextXAlignment.Center
	return l
end
local function cap(parent:Instance,str:string,x:number,y:number):number
	local w=math.max(30,(utf8.len(str) or 1)*10+16)
	local f=W.frame(parent,"Key",O(x,y),O(w,28),rgb(224,216,188))
	Instance.new("UICorner",f).CornerRadius=UDim.new(0,4)
	centre(f,str,U(),U(1,0,1,0),16,W.ink,W.head)
	return w
end
local function disc(parent:Instance,x:number,y:number,r:number,color:Color3,clear:number):Frame
	local f=W.frame(parent,"Disc",O(x-r,y-r),O(r*2,r*2),color)
	f.BackgroundTransparency=clear
	Instance.new("UICorner",f).CornerRadius=UDim.new(1,0)
	return f
end
-- Цепочка шагов со стрелками.
local function chain(area:Frame,w:number,h:number,list:{{string}})
	local each=w/#list
	for i,step in list do
		local mid=(i-.5)*each
		local top=h*.5-62
		local back=W.image(area,"Step",Art.slot,O(mid-36,top),O(72,72))
		W.glyph(back,step[1],O(16,16),40,W.brass)
		centre(area,step[2],O(mid-each/2+6,top+78),O(each-12,44),15,W.paper).TextYAlignment=Enum.TextYAlignment.Top
		if i<#list then W.glyph(area,"arrow",O(mid+each/2-12,top+24),24,W.dim).Rotation=90 end
	end
end
-- Ряды «значок: что значит».
local function rows(area:Frame,w:number,h:number,list:{{any}})
	local cols=2
	local cw,ch=w/cols,h/math.ceil(#list/cols)
	for i,row in list do
		local x,y=((i-1)%cols)*cw+14,math.floor((i-1)/cols)*ch+(ch-44)/2
		local back=W.image(area,"Sign",Art.slot,O(x,y),O(44,44))
		W.glyph(back,row[1] :: string,O(8,8),28,row[3] :: Color3)
		W.label(area,row[2] :: string,O(x+54,y-6),O(cw-76,56),14,W.paper)
	end
end
type Page={title:string,glyph:string,art:(Frame,number,number)->(),lines:()->{string}}
local C,N,E,R=Config.Combat,Config.Night,Config.Economy,Config.Reputation
local function percent(x:number):string return math.round(x*100).."%" end
local pages:{Page}={
	{title="Задания",glyph="quest",
		art=function(area,w,h) chain(area,w,h,{{"chat","Поговорите с заказчиком"},{"quest","Возьмите дело"},{"map","Идите к значку на карте"},{"money","Вернитесь за наградой"}}) end,
		lines=function() return {
			"Работу дают люди с именем: Пидорович в бункере, Крейн у костра, Гена на вышке, мама македонка в лазарете. Подойдите и удерживайте "..K("F")..".",
			"Заказчик расскажет, куда идти, зачем и чего бояться. Забыли — подойдите и спросите ещё раз.",
			"Текущая цель видна справа вверху. Награду отдают, только когда вы вернётесь и сдадите дело.",
			"Задания — главный заработок. За хлам торговцы платят мало.",
		} end},
	{title="Карта и КПК",glyph="map",
		art=function(area,w,h)
			local x,y=w*.27,h/2
			disc(area,x,y,92,rgb(58,64,48),0)
			disc(area,x,y,86,rgb(104,108,78),0)
			W.glyph(area,"arrow",O(x-11,y-11),22,rgb(255,214,120))
			local dots:{{any}}={{"quest",46,-48,W.brass},{"money",-44,22,W.brass},{"quest",-64,-52,W.sage}}
			for _,p in dots do
				local d=disc(area,x+(p[2] :: number),y+(p[3] :: number),14,rgb(14,16,12),.1)
				W.stroke(d,p[4] :: Color3,1.5)
				W.glyph(d,p[1] :: string,O(5,5),18,p[4] :: Color3)
			end
			local tx=w*.52
			for i,row in {{"arrow","это вы"},{"quest","сюжетное дело"},{"quest","работа за деньги"},{"money","торговец рядом"}} do
				W.glyph(area,row[1],O(tx,h/2-92+(i-1)*30),22,if i==3 then W.sage else W.brass)
				W.label(area,row[2],O(tx+34,h/2-96+(i-1)*30),O(w-tx-40,30),15,W.paper)
			end
			local a=cap(area,key("N"),tx,h/2+32)
			W.label(area,"раскрыть мини-карту",O(tx+a+10,h/2+30),O(180,32),15,W.paper)
			local b=cap(area,key("M"),tx,h/2+66)
			W.label(area,"открыть КПК",O(tx+b+10,h/2+64),O(180,32),15,W.paper)
		end,
		lines=function() return {
			"Значок у края мини-карты показывает, в какую сторону идти. Расстояние написано под целью.",
			"Раскройте карту "..K("N").." и щёлкните по значку: увидите, что это за дело, сколько сделано и что заплатят.",
			"Дел несколько? Нажмите «Отследить» на том, которым занимаетесь сейчас.",
			"В КПК "..K("M").." лежат большая карта, журнал, справочник по Зоне и отношения с группировками.",
		} end},
	{title="Репутация",glyph="people",
		art=function(area,w,h)
			local x0,full=40,w-80
			local function at(v:number):number return x0+(v-R.Min)/(R.Max-R.Min)*full end
			local y=h*.5
			local low,high=at(R.HostileBelow),at(R.FriendlyAbove)
			local zones:{{any}}={{x0,low,W.red,"ВРАГИ","стреляют, не торгуют"},{low,high,rgb(150,146,120),"НЕЙТРАЛЬНО","торгуют, не трогают"},{high,x0+full,W.sage,"ДРУЗЬЯ","цены ниже на "..percent(E.FriendlyDiscount)}}
			for _,z in zones do
				local from,to=z[1] :: number,z[2] :: number
				W.frame(area,"Zone",O(from+1,y-7),O(to-from-2,14),z[3] :: Color3)
				centre(area,z[4] :: string,O(from,y+34),O(to-from,22),16,z[3] :: Color3,W.head)
				centre(area,z[5] :: string,O(from,y+55),O(to-from,20),13,W.dim)
			end
			for _,v in {R.HostileBelow,R.FriendlyAbove} do centre(area,(if v>0 then "+" else "")..v,O(at(v)-30,y+12),O(60,18),13,W.paper,W.mono) end
			-- откуда начинает новичок
			-- подписи расходятся по высоте и в стороны, чтобы соседи не налезали друг на друга
			local pins:{{any}}={{"Scavengers",30,0},{"Garrison",30,-1},{"Bulwark",54,0},{"Freedom",78,0},{"Researchers",54,1},{"Drifters",30,1}}
			for _,pin in pins do
				local def=Factions.get(pin[1] :: string)
				if def then
					local x=at(def.startingReputation)
					local up,to=pin[2] :: number,pin[3] :: number
					W.frame(area,"Pin",O(x-1,y-up+16),O(2,up-10),def.color)
					local name=centre(area,def.name,O(x-60+to*65,y-up-4),O(120,20),14,def.color:Lerp(Color3.new(1,1,1),.35))
					if to~=0 then name.TextXAlignment=if to>0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right end
				end
			end
		end,
		lines=function() return {
			"На шкале — как к вам относятся в начале игры. Значение растёт за выполненные задания и отбитые точки.",
			"Убили чужого бойца: минус "..R.KillPenalty.." у его группировки, минус "..R.KillAllyPenalty.." у её друзей и плюс "..R.KillEnemyBonus.." у врагов.",
			"Мутанты и Хор враждебны всегда, договориться с ними нельзя. Падальщики тоже начинают врагами.",
			"Кто кому друг и сколько у вас очков, видно в КПК "..K("M")..", раздел «Люди».",
		} end},
	{title="Скрытность",glyph="crouch",
		art=function(area,w,h)
			-- вид сверху: конус зрения часового и круги шума
			local x,y=74,h*.5
			local far=w*.40
			local function cone(reach:number,color:Color3,clear:number)
				for i=0,22 do
					local a=math.rad(-19+38*i/22)
					local ray=W.frame(area,"Ray",O(x+math.cos(a)*reach/2,y+math.sin(a)*reach/2),O(reach,reach*.031),color)
					ray.AnchorPoint=V(.5,.5)
					ray.Rotation=math.deg(a)
					ray.BackgroundTransparency=clear
				end
			end
			cone(far,W.brass,.86)
			cone(far*Config.Movement.CrouchDetectMultiplier,W.red,.8)
			disc(area,x,y,13,W.red,0)
			W.glyph(area,"people",O(x-10,y-10),20,W.ink)
			local crouch=x+far*Config.Movement.CrouchDetectMultiplier
			W.glyph(area,"crouch",O(crouch+6,y-13),26,W.paper)
			W.glyph(area,"stand",O(x+far+4,y-13),26,W.paper)
			centre(area,"видит спереди",O(x-10,10),O(far,20),14,W.paper)
			W.label(area,"стоя заметит\nотсюда",O(x+far+32,y-20),O(100,40),13,W.brass)
			centre(area,"присев — ближе на "..percent(1-Config.Movement.CrouchDetectMultiplier),O(x-20,h-28),O(far+40,20),14,W.paper)
			-- шум
			local cx=w*.83
			local top=h*.5-14
			local most=math.min(80,h*.38)
			local rings:{{any}}={{1,W.red},{.35,W.brass},{C.NoiseRadiusMelee/C.NoiseRadiusShot,W.sage}}
			for _,n in rings do
				local ring=disc(area,cx,top,most*(n[1] :: number),n[2] :: Color3,.86)
				W.stroke(ring,n[2] :: Color3,1.2)
			end
			centre(area,"выстрел",O(cx-50,top-most+8),O(100,18),13,W.red)
			centre(area,"глушитель",O(cx-50,top+most*.35+2),O(100,18),13,W.brass)
			centre(area,"нож",O(cx-30,top-9),O(60,18),13,W.sage)
			centre(area,"как далеко слышно",O(cx-80,h-28),O(160,20),14,W.paper)
		end,
		lines=function() return {
			"Присядьте "..K("C")..": заметят с меньшего расстояния. Люди смотрят вперёд, поэтому заходите сзади: стоящего рядом почуют и спиной, а крадущегося нет. Нож в спину тому, кто вас не заметил, убивает сразу и тихо.",
			"Полоски под картой показывают ваш шум и заметность, красная — вас ищут. Бег "..K("Shift").." слышно, шаг — нет. Выстрел созывает всех вокруг, а глушитель и нож почти не слышны.",
			"Ночью люди видят хуже на "..percent(N.HumanBlindness)..", но фонарь "..K("L").." и костёр вас выдают. Мутанты, наоборот, чуют лучше.",
			"Заметил один — подтянутся остальные. Спрячьтесь за стену и переждите: погоня отстанет.",
		} end},
	{title="Бой и добыча",glyph="bullet",
		art=function(area,w,h)
			local list={{"ЛКМ","огонь"},{"ПКМ","прицел"},{"R","перезарядка"},{"Q E","выглянуть из-за угла"},{"1 2 3","сменить оружие"},{"G","граната"}}
			for i,row in list do
				local x,y=((i-1)%2)*(w/2)+30,math.floor((i-1)/2)*52+(h-150)/2
				local wide=cap(area,key(row[1]),x,y)
				W.label(area,row[2],O(x+wide+12,y-2),O(w/2-wide-50,32),16,W.paper)
			end
		end,
		lines=function() return {
			"Цельтесь в голову и стреляйте короткими очередями. Прицел и присед делают огонь точнее, бег — наоборот.",
			"Изношенное оружие клинит. Заклинило — перезарядите "..K("R")..", а в лагере отдайте в ремонт.",
			"Удержите "..K("R")..", чтобы сменить вид патронов. Бронебойные хороши против солдат и экзоскелетов, обычные против мутантов.",
			"Обыщите убитого человека, нажав "..K("F")..": слева ваш рюкзак, справа его вещи. Берите только нужное. Тело исчезнет через "..math.round(Config.AI.CorpseLifetime/60).." мин.",
			"С мутанта шкура или клык сразу попадают в рюкзак. Следите за весом: от "..Config.Inventory.BaseCarryWeight.." кг вы не сможете бежать.",
		} end},
	{title="Раны и голод",glyph="health",
		art=function(area,w,h) rows(area,w,h,{
			{"blood","Кровотечение: здоровье уходит. Нужен бинт.",W.red},
			{"radiation","Облучение: уйдите с пятна, примите антирад.",rgb(178,196,74)},
			{"food","Голод: съешьте хлеб или консервы.",W.brass},
			{"water","Жажда: выпейте воды.",rgb(110,172,176)},
			{"weight","Перегруз: выбросьте или продайте лишнее.",W.paper},
			{"emission","Выброс: немедленно в укрытие.",rgb(255,150,120)},
		}) end,
		lines=function() return {
			"Эти значки появляются справа над табличкой оружия. Жёлтый — пора заняться, красный — опасно.",
			"Лечение, еда и патроны лежат в рюкзаке "..K("B")..". Двойное нажатие на вещь применяет её или надевает.",
			"Быстро: бинт "..K("F1")..", аптечка "..K("F2")..", энергетик "..K("F3")..".",
			"Применение занимает секунды. Сначала спрячьтесь, потом бинтуйтесь.",
			"Сытый и напоенный человек сам понемногу восстанавливает здоровье.",
		} end},
	{title="Аномалии",glyph="electric",
		art=function(area,w,h) chain(area,w,h,{{"electric","Дрожит воздух, пар или искры — стойте"},{"bolt","Бросьте болт "..K("T")},{"run","Проходите, пока ловушка разряжена"},{"chemical","Рядом ищите артефакт"}}) end,
		lines=function() return {
			"Аномалии бьют током, жгут и травят, а многие стоят прямо на дороге. Сколько осталось болтов, видно над табличкой оружия.",
			"После броска есть около "..math.floor(Config.Throwing.BoltDisarmMin).." секунд, чтобы проскочить.",
			"Артефакты находит детектор «Сверчок»: он продаётся у Пидоровича. Чем чаще писк, тем ближе находка.",
			"Артефакт работает, только в ячейке пояса: их пять. В рюкзаке он не даёт ничего. Многие излучают: следите за дозой.",
		} end},
	{title="Выброс и сон",glyph="emission",
		art=function(area,w,h) chain(area,w,h,{{"emission","Завыла сирена"},{"shelter","Бегите в укрытие с мини-карты"},{"fire","У костра отдохните или поспите"},{"journal","Сохраняйтесь в меню "..K("P")}}) end,
		lines=function() return {
			"После сигнала до выброса "..Config.Emission.WarningDuration.." секунд. Подвал, бункер и тоннель спасают, открытое небо убивает.",
			"У горящего костра ночью можно проспать до утра: раны затянутся, но захочется есть и пить.",
			"Игра сохраняется сама, когда рядом нет боя. Быстро: "..K("F5").." — сохранить, "..K("F8").." — загрузить. Пять ячеек — в меню паузы "..K("P")..".",
			"Если погибнете, рюкзак останется на месте смерти "..math.round(Config.Death.StashLifetime/60).." минут, а надетое будет при вас. Ценное храните в личном ящике: он в доме с печкой, рядом с костром лагеря.",
		} end},
}
local function draw(body:Frame,c:Types.Ctx)
	local w,h=c.size.X,c.size.Y
	index=math.clamp(index,1,#pages)
	local page=pages[index]
	local function go(to:number) index=to; c.draw() end
	local side=if c.compact then 0 else 196
	if side>0 then
		local list=W.recess(body,O(0,0),O(side,h))
		for i,p in pages do
			local on=i==index
			local b=W.button(list,p.title,O(9,10+(i-1)*44),O(side-18,38),function() c.click(); go(i) end,on,p.glyph)
			b.Name="Chapter"..i
		end
	end
	local x=if side>0 then side+12 else 0
	local room=w-x
	local foot=46
	W.glyph(body,page.glyph,O(x+2,4),28,W.brass)
	W.label(body,page.title,O(x+42,0),O(room-140,36),24,W.brass,W.head)
	W.label(body,index.." / "..#pages,O(x+room-90,0),O(86,36),16,W.dim,W.mono).TextXAlignment=Enum.TextXAlignment.Right
	local artHigh=if c.compact then 0 else 214
	if artHigh>0 then
		local area=W.frame(body,"Scheme",O(x,42),O(room,artHigh),night)
		area.ClipsDescendants=true
		W.stroke(area,W.key,1)
		page.art(area,room,artHigh)
	end
	local top=42+artHigh+(if artHigh>0 then 12 else 0)
	local text=c.scroll(body,"GuideText",O(x,top),O(room,h-top-foot-8))
	local y=0
	for _,line in page.lines() do
		local high=W.tall(line,16,(room-44)*1.09)
		W.frame(text,"Dot",O(6,y+8),O(6,6),W.brass)
		W.label(text,line,O(24,y),O(room-40,high),16,W.paper).TextYAlignment=Enum.TextYAlignment.Top
		y+=high+8
	end
	c.fit(text,y)
	local last=index==#pages
	if index>1 then W.button(body,"Назад",O(x,h-foot+6),O(120,38),function() c.click(); go(index-1) end) end
	if not last then W.button(body,"Закрыть",O(x+room-300,h-foot+6),O(120,38),function() c.click(); c.show("") end) end
	W.button(body,if last then "В Зону" else "Дальше",O(x+room-170,h-foot+6),O(170,38),function()
		c.click()
		if last then c.show("") else go(index+1) end
	end,true,if last then "run" else nil).Name="Next"
end
return {draw=draw,first=function() index=1 end}
