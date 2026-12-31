--!strict
-- Окна интерфейса: каркас, переходы, запросы и перетаскивание. Содержимое крупных страниц лежит в *Screen.
local W=require(script.Parent.Widgets)
local Art=require(script.Parent.Art)
local Title=require(script.Parent.TitleScreen)
local Data=require(script.Parent.MockData)
local Types=require(script.Parent.ScreenTypes)
local Bag=require(script.Parent.BagScreen)
local Trade=require(script.Parent.TradeScreen)
local Loot=require(script.Parent.LootScreen)
local Guide=require(script.Parent.GuideScreen)
local Talk=require(script.Parent.TalkScreen)
local Pda=require(script.Parent.PdaScreen)
local Keys=require(script.Parent.Keys)
local Prefs=require(script.Parent.Parent.Shared.Prefs)
local Difficulty=require(script.Parent.Parent.Shared.Difficulty)
local UIS=game:GetService("UserInputService")
local U=UDim2.new
local O=UDim2.fromOffset
local V=Vector2.new
type State=Data.State
type Drag={index:number,side:string,start:Vector2,input:InputObject,ghost:ImageLabel?}
type Target={gui:GuiObject,fn:(number)->(),side:string}
local player=game:GetService("Players").LocalPlayer
local titles:{[string]:string}={Loading="THE ZONE",Save="Сохранение",Pause="Пауза",Controls="Управление",NewGame="Новая игра",Bag="Снаряжение",Trade="Обмен",Loot="Обыск",Guide="Как выжить в Зоне",PDA="КПК",Talk="Разговор",Settings="Настройки",Ending="Конец истории",Death="Сигнал потерян"}
local signs:{[string]:string}={Save="journal",Pause="lock",Controls="info",NewGame="skull",Bag="stash",Trade="money",Loot="stash",Guide="info",PDA="map",Talk="chat",Settings="wrench",Ending="emission",Death="skull"}
local endingNames:{[string]:string}={refusal="Отказ",joined="Восьмой",power="Власть",wealth="Богатство",clean="Исчезновение Зоны",mankind="Уничтожение человечества",immortality="Бессмертие"}
-- Размер окна на большом экране; остальные страницы занимают LARGE.
local LARGE=V(980,640)
local sizes:{[string]:Vector2?}={Pause=V(420,478),Guide=V(940,600),Settings=V(620,520),Save=V(700,610),NewGame=V(620,520),Controls=V(860,680),Ending=V(640,460),PDA=V(960,560)}
-- voice произносит реплики собеседника
type Voice={say:(string,string,string?)->(),hush:()->()}
local function new(root:Frame,s:State,click:()->(),voice:Voice,onChange:(string)->())
	local cover=W.box(root,"Overlay",U(),U(1,0,1,0))
	local veil=W.frame(cover,"Veil",O(-100,-100),U(1,200,1,200),W.ink) -- covers the top bar too
	cover.Active=true
	local menu=Title.new(cover,click)
	local panel=W.box(cover,"FieldKit",U(.5,0,.5,0),U())
	panel.AnchorPoint=V(.5,.5)
	panel.SelectionGroup=true
	local scale=Instance.new("UIScale")
	scale.Parent=cover -- переносится в panel при первой отрисовке
	local footer:TextLabel?=nil
	local page=""
	local previous=""
	local back="Main"
	local selectedUid:string?=nil
	local selectedItem:Data.Item?=nil
	local confirm=""
	local tier=0 -- выбранная в новой игре сложность, 0 — ещё не трогали
	local blockedUntil=0
	local pending=false
	local drag:Drag?=nil
	local scrolls:{[string]:ScrollingFrame}={}
	local kept:{[string]:Vector2?}={}
	local drops:{Target}={}
	local popup:{k:number,at:Vector2}?=nil -- открытое правой кнопкой меню предмета
	local opener=""
	local ctx:Types.Ctx
	local show:(string)->()
	local draw:()->()
	local function scrolling(on:boolean) for _,f in scrolls do f.ScrollingEnabled=on end end
	local function cancel()
		if drag and drag.ghost then drag.ghost:Destroy() end
		drag=nil
		scrolling(true)
	end
	-- Назначение клавиши: какое действие ждёт нажатия и до какого времени нажатия не доходят до игры.
	local waiting:string?=nil
	local deafUntil=0
	local sliding:((Vector2)->())?=nil -- полоса настройки, которую сейчас тянут
	local function forget() popup=nil; ctx.pick=nil; selectedUid=nil; selectedItem=nil; kept.CardText=nil; kept.CardActions=nil end
	local function close()
		if page=="Death" or page=="Main" or page=="Loading" then return end
		if popup then popup=nil; confirm=""; draw(); return end
		if confirm~="" then confirm=""; draw(); return end
		if ctx.pick and ctx.compact then forget(); draw(); return end
		show(if page=="Settings" or page=="Save" or page=="Controls" or page=="NewGame" or page=="Guide" then back else "")
	end
	-- Modal не ставим: курсор освобождает одна кнопка CursorUnlock в ClientController, пока открыто меню.
	local function request(action:string,i:number,j:number?)
		if pending or os.clock()<blockedUntil then return end
		pending=true
		confirm=""
		popup=nil
		local origin=page
		if footer then footer.Text="Запрос…" end
		local message=Data.request(s,action,i,j)
		pending=false
		blockedUntil=os.clock()+(if origin=="Loot" then .08 else .4) -- перекладывают быстро, одно за другим
		if origin~=page then return end
		if action=="loadgame" and message=="Загружено" then show(""); return end
		if action=="newgame" and message=="Новая игра начата" then tier=0; show("Intro"); return end
		if action=="difficulty" and message=="Сложность выбрана" then
			tier=0
			if page=="NewGame" then show("Intro") else s.message=""; draw() end
			return
		end
		s.message=if message=="Готово" then "" else message
		draw()
	end
	local function point(input:InputObject):Vector2 return V(input.Position.X,input.Position.Y) end
	local function contains(gui:GuiObject,p:Vector2):boolean
		local d=p-gui.AbsolutePosition
		return d.X>=0 and d.Y>=0 and d.X<gui.AbsoluteSize.X and d.Y<gui.AbsoluteSize.Y
	end
	UIS.InputChanged:Connect(function(input:InputObject)
		local d=drag
		if not d or (input~=d.input and (d.input.UserInputType==Enum.UserInputType.Touch or input.UserInputType~=Enum.UserInputType.MouseMovement)) then return end
		local p=point(input)
		if not d.ghost and (p-d.start).Magnitude>9 then
			if d.input.UserInputType==Enum.UserInputType.Touch and math.abs(p.Y-d.start.Y)>math.abs(p.X-d.start.X) then cancel(); return end
			local item=if d.side=="loot" then s.loot[d.index] else s.bag[d.index]
			if not item then cancel(); return end
			scrolling(false)
			local px=58*scale.Scale
			local ghost=W.icon(cover,item.id,U(),O(px,px))
			ghost.AnchorPoint=V(.5,.5)
			ghost.ZIndex=50
			ghost.ImageTransparency=.1
			d.ghost=ghost
		end
		if d.ghost then d.ghost.Position=O(p.X-cover.AbsolutePosition.X,p.Y-cover.AbsolutePosition.Y) end
	end)
	UIS.InputBegan:Connect(function(input:InputObject)
		local id=waiting
		local key=if id then Keys.pressed(input) else nil
		if not id or not key then return end
		waiting=nil
		deafUntil=os.clock()+.25
		if key~="Escape" then
			local map=table.clone(Keys.map)
			if Prefs.bind(map,id,key) then
				Keys.apply(map)
				s.store()
				s.message=""
			else
				s.message="Эту клавишу занимает Roblox"
			end
		end
		draw()
	end)
	UIS.InputChanged:Connect(function(input:InputObject)
		if sliding and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then sliding(point(input)) end
	end)
	UIS.InputEnded:Connect(function(input:InputObject)
		if sliding and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then
			sliding=nil
			s.store()
		end
		local d=drag
		if not d or input~=d.input then return end
		local p=point(input)
		local moved=d.ghost~=nil
		cancel()
		if not moved then return end
		for _,t in drops do
			-- Ячейка, прокрученная за край окна, бросок не принимает.
			local area=t.gui:FindFirstAncestorWhichIsA("ScrollingFrame")
			if t.side==d.side and contains(t.gui,p) and (not area or contains(area,p)) then t.fn(d.index); return end
		end
	end)
	UIS.WindowFocusReleased:Connect(cancel)
	ctx={
		s=s,size=V(0,0),compact=false,tall=false,pick=nil,side="bag",tab=1,log={},brief="",heard={},say=function(line:string) voice.say(s.speaker,line) end,
		request=request,click=click,
		draw=function() draw() end,
		show=function(name:string) show(name) end,
		choose=function(side:string,k:number)
			forget()
			confirm=""
			local item=if side=="shop" then s.shop[k] elseif side=="loot" then s.loot[k] else s.bag[k]
			ctx.side,ctx.pick=side,k
			selectedItem=item
			selectedUid=if item then item.uid else nil
			draw()
		end,
		menu=function(k:number,input:InputObject)
			ctx.choose("bag",k)
			popup={k=k,at=V(input.Position.X,input.Position.Y)}
			draw()
		end,
		asked=function(token:string) return confirm==token end,
		ask=function(token:string) confirm=token; if token~="" then draw() end end,
		scroll=function(parent:Instance,name:string,pos:UDim2,size:UDim2)
			local f=W.scroll(parent,name,pos,size)
			scrolls[name]=f
			return f
		end,
		fit=function(f:ScrollingFrame,height:number)
			f.CanvasSize=O(0,height)
			local saved=kept[f.Name]
			if saved then f.CanvasPosition=saved end
		end,
		grab=function(b:GuiButton,k:number,side:string?)
			b.InputBegan:Connect(function(input:InputObject)
				if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
					cancel()
					drag={input=input,index=k,side=side or "bag",start=point(input)}
				end
			end)
		end,
		drop=function(gui:GuiObject,fn:(number)->(),side:string?) table.insert(drops,{gui=gui,fn=fn,side=side or "bag"}) end,
	}
	-- После запроса предмет мог переехать в другую ячейку или исчезнуть.
	local function relocate()
		local k=ctx.pick
		if not k then return end
		if ctx.side=="loot" then
			local was,it=selectedItem,s.loot[k]
			if was and it and it.id==was.id then return end
		elseif ctx.side=="shop" then
			local was=selectedItem
			for i,it in s.shop do if was and it.id==was.id and it.name==was.name then ctx.pick=i; return end end
		else
			local it=s.bag[k]
			if it and it.uid==selectedUid then return end
			if selectedUid then
				for i,other in s.bag do if other.uid==selectedUid then ctx.pick=i; return end end
			end
		end
		forget()
	end
	local waking=false
	local function title():string return if page=="Loot" and s.lootCells>0 then "Личный ящик" else titles[page] end
	local opened=os.clock()
	local shown=""
	-- Этапы входа: показываем то, что действительно ещё не готово.
	local function steps():{{text:string,done:boolean}}
		return {
			{text="Местность",done=game:IsLoaded()},
			{text="Связь с сервером и сохранение",done=s.online},
			{text="Снаряжение",done=player.Character~=nil and player.Character:FindFirstChild("Humanoid")~=nil},
		}
	end
	local function open(name:string) back=page; show(name) end
	-- Слепки, к которым можно вернуться: 1..5 — ячейки игрока, 0 — автоматический.
	type Slot={index:number,name:string,at:number,place:string} -- at=0: ячейка пуста
	local SLOTS,QUICK,FINALE=5,6,7 -- 6 — быстрое сохранение, 7 — слепок перед финалом, его пишет сервер
	local function slotKey(i:number):string return "ZoneSave_"..(if i==0 then "auto" elseif i==QUICK then "quick" elseif i==FINALE then "finale" else "manual"..i) end
	local function slot(i:number):Slot
		local key=slotKey(i)
		local at,place=player:GetAttribute(key.."At"),player:GetAttribute(key.."Place")
		return {index=i,name=if i==0 then "Автосохранение" elseif i==QUICK then "Быстрое сохранение" elseif i==FINALE then "Перед финалом" else "Ячейка "..i,at=if type(at)=="number" then at else 0,place=if type(place)=="string" then place else ""}
	end
	-- Занятые, свежие впереди.
	local function slots():{Slot}
		local out:{Slot}={}
		for i=0,FINALE do
			local one=slot(i)
			if one.at>0 then table.insert(out,one) end
		end
		table.sort(out,function(a,b) return a.at>b.at end)
		return out
	end
	local function age(at:number):string
		local spent=math.max(0,workspace:GetServerTimeNow()-at)
		if spent<60 then return "только что" end
		if spent<3600 then return math.floor(spent/60).." мин назад" end
		if spent<86400 then return math.floor(spent/3600).." ч назад" end
		return math.floor(spent/86400).." дн назад"
	end
	local function describe(slot:Slot):string
		if slot.at==0 then return "пусто" end
		return (if slot.place~="" then slot.place..", " else "")..age(slot.at)
	end
	local function drawTitle()
		local ready=s.preview or s.online
		local fresh=player:GetAttribute("ZoneNewGame")==true
		local entries:{Title.Entry}={}
		if not ready then table.insert(entries,{text="Подключение…",fn=function() end,off=true})
		elseif fresh then table.insert(entries,{text="Новая игра",fn=function() if s.online then open("NewGame") else show("Intro") end end})
		else
			table.insert(entries,{text="Продолжить",fn=function() show("") end})
			if s.online then
				table.insert(entries,{text="Новая игра",fn=function() open("NewGame") end})
				table.insert(entries,{text="Сохранить и загрузить",fn=function() open("Save") end})
			end
		end
		table.insert(entries,{text="Настройки",fn=function() open("Settings") end})
		table.insert(entries,{text="Управление",fn=function() open("Controls") end})
		menu.draw(entries,if s.message~="" then s.message elseif s.preview then "Тестовый режим" else "Наушники помогут услышать Зону")
	end
	-- Малые страницы: столбик строк и кнопок внутри утопленного окна.
	local function simple(body:Frame)
		local w,h=ctx.size.X,ctx.size.Y
		local well=W.recess(body,U(),U(1,0,1,0))
		local area=ctx.scroll(well,"Page",O(14,12),O(w-22,h-24))
		local room=w-36
		local y=0
		local high=if ctx.compact then 42 else 40
		local function text(str:string,px:number?,color:Color3?,font:Enum.Font?)
			local size=px or 16
			local tall=W.tall(str,size,room)
			W.label(area,str,O(0,y),O(room,tall),size,color or W.paper,font).TextYAlignment=Enum.TextYAlignment.Top
			y+=tall+8
		end
		local function fact(name:string,value:string)
			W.label(area,name,O(0,y),O(room*.5,24),15,W.dim)
			W.label(area,value,O(room*.5,y),O(room*.5,24),16,W.paper).TextXAlignment=Enum.TextXAlignment.Right
			W.frame(area,"Rule",O(0,y+26),O(room,1),W.key).BackgroundTransparency=.5
			y+=32
		end
		local function press(str:string,fn:()->(),primary:boolean?,sign:string?)
			W.button(area,str,O(0,y),O(room,high),function() click(); fn() end,primary,sign)
			y+=high+8
		end
		if page=="Pause" then
			local ready=s.preview or s.online
			press(if ready then "Продолжить" else "Подключение…",function() if s.preview or s.online then show("") end end,true,"run")
			if s.preview then press("Связаться с проводником",function() s.npc="Седой"; show("Talk") end,false,"chat") end
			if s.online then press("Сохранить и загрузить",function() open("Save") end,false,"journal") end
			press("Настройки",function() open("Settings") end,false,"wrench")
			press("Управление",function() open("Controls") end,false,"info")
			press("Как выжить в Зоне",function() Guide.first(); open("Guide") end,false,"quest")
			press("Выйти в главное меню",function() show("Main") end,false,"lock")
			y+=4
			text("Зона не ждёт: пока открыто меню, время идёт.",14,W.dim)
		elseif page=="Save" then
			local played=player:GetAttribute("ZonePlayTime")
			local saved=player:GetAttribute("ZoneSavedAt")
			if type(played)=="number" then fact("В Зоне проведено",math.floor(played/3600).." ч "..math.floor(played/60)%60 .." мин") end
			fact("Деньги",s.cash.." ₽")
			fact("Последняя запись",if type(saved)=="number" then (if workspace:GetServerTimeNow()-saved<60 then "только что" else math.floor((workspace:GetServerTimeNow()-saved)/60).." мин назад") else "в этом сеансе не было")
			y+=4
			local living=back~="Death"
			for _,index in {1,2,3,4,5,QUICK,0,FINALE} do
				local one=slot(index)
				local full=one.at>0
				if index==FINALE and not full then continue end
				W.label(area,one.name,O(4,y),O(190,20),16,if full then W.brass else W.dim,W.head)
				local note=W.label(area,describe(one),O(4,y+20),O(room-284,20),14,if full then W.paper else W.dim)
				note.TextTruncate=Enum.TextTruncate.AtEnd
				note.TextWrapped=false
				-- у кнопок запрос подтверждения: запись поверх чужой ячейки и загрузка необратимы
				local function act(str:string,x:number,action:string,ask:boolean)
					local token=action..one.index
					local sure=confirm==token
					local b=W.button(area,if sure then "Точно?" else str,O(x,y),O(128,high),function()
						click()
						if sure or not ask then request(action,one.index) else ctx.ask(token) end
					end,sure)
					b.Name=token
				end
				if index>0 and index<=SLOTS and living and s.online then act("Записать",room-264,"save",full) end
				if full then act("Загрузить",room-130,"loadgame",true) end
				W.frame(area,"Rule",O(0,y+high+4),O(room,1),W.key).BackgroundTransparency=.5
				y+=high+10
			end
			text("Быстрое сохранение: "..Keys.text("QuickSave")..", загрузка: "..Keys.text("QuickLoad")..", без вопроса. Загрузка возвращает вас и Зону к тому моменту: всё, что было после, пропадёт. Автосохранение обновляется каждые две минуты, если рядом нет боя, и после отдыха у костра.",14,W.dim)
			if living then press("Начать заново",function() show("NewGame") end,false,"skull") end
		elseif page=="NewGame" then
			local first=player:GetAttribute("ZoneNewGame")==true
			if tier==0 then tier=Difficulty.index(player:GetAttribute("ZoneDifficulty")) end
			local half=(room-8)/2
			for i,one in Difficulty.TIERS do
				local b=W.button(area,one.name,O(((i-1)%2)*(half+8),y+math.floor((i-1)/2)*(high+8)),O(half,high),function() click(); tier=i; draw() end,i==tier)
				b.Name="Tier"..i
			end
			y+=2*(high+8)+4
			text(Difficulty.TIERS[tier].text,17)
			text("Сменить сложность можно в любой момент в настройках.",14,W.dim)
			if not first then text("Рюкзак, деньги, задания и репутация начнутся с нуля. Записанные вами ячейки сохранений останутся, автосохранение перезапишется.",15,W.dim) end
			y+=6
			press(if first then "Начать игру" else "Начать заново",function() request(if first then "difficulty" else "newgame",tier) end,true,"skull")
			press("Отмена",close)
		elseif page=="Ending" then
			text("ИТОГ ЭКСПЕДИЦИИ",13,W.dim,W.mono)
			text(endingNames[s.ending or ""] or "История завершена",30,W.brass,W.head)
			if s.endingText then text(s.endingText,17) end
			text("Запись сохранена в журнале КПК.",14,W.dim)
			press("Вернуться в Зону",function() show("") end,true,"run")
		elseif page=="Settings" then
			if s.online and player:GetAttribute("ZoneNewGame")~=true then
				local now=Difficulty.index(player:GetAttribute("ZoneDifficulty"))
				W.label(area,"Сложность",O(4,y),O(room-190,high),17,W.paper)
				local b=W.button(area,Difficulty.TIERS[now].name,O(room-176,y),O(176,high),function() click(); request("difficulty",now%#Difficulty.TIERS+1) end,true)
				b.Name="Difficulty"
				W.frame(area,"Rule",O(0,y+high+3),O(room,1),W.key).BackgroundTransparency=.5
				y+=high+8
			end
			for _,pair in {{"sound","Весь звук"},{"music","Музыка"},{"bob","Покачивание камеры"},{"fx","Эффекты состояний"},{"stealth","Полоски шума и заметности"}} do
				local id=pair[1]
				local on=s.options[id]
				W.label(area,pair[2],O(4,y),O(room-120,high),17,W.paper)
				local b=W.button(area,if on then "Вкл" else "Выкл",O(room-106,y),O(106,high),function() click(); s.options[id]=not s.options[id]; s.store(); draw() end,on)
				b.Name=id
				W.frame(area,"Rule",O(0,y+high+3),O(room,1),W.key).BackgroundTransparency=.5
				y+=high+8
			end
			-- Строка с полосой: кнопки по краям меняют на шаг, полосу можно тянуть мышью.
			local function range(str:string,low:number,top:number,step:number,shape:(number)->string,get:()->number,set:(number)->())
				W.label(area,str,O(4,y),O(room-300,high),17,W.paper)
				local wide=170
				local value=W.label(area,"",O(room-232,y),O(wide,high/2+4),16,W.paper,W.head)
				value.TextXAlignment=Enum.TextXAlignment.Center
				local fill=W.bar(area,O(room-232,y+high/2+5),O(wide,7),W.brass)
				local function paint() value.Text=shape(get()); fill((get()-low)/(top-low)) end
				local function put(v:number) set(math.clamp(math.round(v/step)*step,low,top)); paint() end
				local grip=Instance.new("TextButton")
				grip.Name="Range "..str
				grip.Text=""
				grip.BackgroundTransparency=1
				grip.Selectable=false
				grip.Position=O(room-238,y)
				grip.Size=O(wide+12,high)
				grip.Parent=area
				local function follow(p:Vector2) put(low+(top-low)*math.clamp((p.X-grip.AbsolutePosition.X)/grip.AbsoluteSize.X*(wide+12)/wide-6/wide,0,1)) end
				grip.InputBegan:Connect(function(input:InputObject)
					if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
						sliding=follow
						follow(point(input))
					end
				end)
				local function nudge(sign:number) click(); put(get()+sign*step); s.store() end
				W.button(area,"−",O(room-290,y),O(46,high),function() nudge(-1) end)
				W.button(area,"+",O(room-50,y),O(50,high),function() nudge(1) end)
				W.frame(area,"Rule",O(0,y+high+3),O(room,1),W.key).BackgroundTransparency=.5
				paint()
				y+=high+8
			end
			local function percent(v:number):string return math.round(v*100).." %" end
			range("Громкость музыки",0,1,.05,percent,function() return s.musicVolume end,function(v) s.musicVolume=v end)
			range("Громкость звуков и голосов",0,1,.05,percent,function() return s.soundVolume end,function(v) s.soundVolume=v end)
			range("Чувствительность мыши",Prefs.SENS_MIN,Prefs.SENS_MAX,.1,function(v) return string.format("%.1f",v) end,function() return s.sens end,function(v) s.sens=v end)
			range("Угол обзора",Prefs.FOV_MIN,Prefs.FOV_MAX,5,function(v) return math.round(v).."°" end,function() return s.fov end,function(v) s.fov=v end)
		elseif page=="Controls" then
			local input=UIS.PreferredInput
			local list:{{string}}
			if input==Enum.PreferredInput.Touch then
				list={{"I I","Пауза"},{"Карта","КПК"},{"Рюкзак","Снаряжение"},{"Взять","Действие"},{"Цель","Прицел"},{"Огонь","Выстрел"},{"↶ ↷","Наклон"},{"1 2 3","Оружие"}}
			elseif input==Enum.PreferredInput.Gamepad then
				list={{"R2","Выстрел"},{"L2","Прицел"},{"X","Перезарядка"},{"Y","Снаряжение"},{"B","Присесть, назад"},{"L3","Бег"},{"L1 R1","Наклон"},{"▼","Действие"},{"▲","КПК"},{"◀ ▶","Оружие"},{"R3","Нож"},{"Select","Пауза"}}
			else
				-- Клавиатура и мышь: каждую клавишу можно заменить.
				text("Нажмите на строку, потом на новую клавишу или кнопку мыши. Если клавиша занята, действия поменяются местами. Esc — отмена.",14,W.dim)
				local cw=room/2
				local rows=math.ceil(#Prefs.ACTIONS/2)
				for i,a in Prefs.ACTIONS do
					local x,py=math.floor((i-1)/rows)*cw,y+((i-1)%rows)*38
					local mine=waiting==a.id
					local b=W.button(area,if mine then "…" else Keys.text(a.id),O(x,py),O(108,34),function() click(); waiting=a.id; draw() end,mine)
					b.Name="Key"..a.id
					W.label(area,if mine then "нажмите клавишу" else a.label,O(x+120,py),O(cw-126,34),16,if mine then W.brass else W.paper)
				end
				y+=rows*38+8
				press("Вернуть обычные клавиши",function() Keys.apply(Prefs.keys()); s.store(); draw() end)
				ctx.fit(area,y)
				return
			end
			local cols=if room>520 then 2 else 1
			local cw=room/cols
			for i,row in list do
				local x,py=((i-1)%cols)*cw,y+math.floor((i-1)/cols)*40
				local cap=W.image(area,"Key",Art.button,O(x,py),O(92,32))
				cap.ScaleType=Enum.ScaleType.Slice
				cap.SliceCenter=Rect.new(20,20,300,60)
				cap.SliceScale=.5
				W.label(cap,row[1],U(),U(1,0,1,0),16,W.brass,W.head).TextXAlignment=Enum.TextXAlignment.Center
				W.label(area,row[2],O(x+104,py),O(cw-112,32),16,W.paper)
			end
			y+=math.ceil(#list/cols)*40
		end
		ctx.fit(area,y)
	end
	-- Загрузка и смерть занимают весь экран, без окна.
	local function bare()
		local size=cover.AbsoluteSize/scale.Scale
		panel.Size=O(size.X,size.Y)
		if page=="Loading" then
			local view=cover.AbsoluteSize
			local k=scale.Scale
			local back=W.image(panel,"Road",Art.road,O(-100,-100),U(1,200,1,200))
			back.ScaleType=Enum.ScaleType.Crop
			Title.shade(panel)
			local x,y,w,h=Title.place(view)
			W.image(panel,"Logo",Art.logo,O(x/k,y/k),O(w/k,h/k))
			local left=(x+w*.04)/k
			local from=math.max(y+h+26,view.Y*.62)/k
			local ready=0
			for i,step in steps() do
				if step.done then ready+=1 end
				local row=from+18+(i-1)*24
				W.frame(panel,"Lamp",O(left,row+8),O(7,7),if step.done then W.brass else W.key)
				W.label(panel,step.text,O(left+20,row),O(size.X-left-30,24),16,if step.done then W.paper else W.dim)
			end
			W.bar(panel,O(left,from),O(math.min(360,size.X-left*2),3),W.brass)(ready/3)
			if os.clock()-opened>20 then W.label(panel,"Сервер отвечает дольше обычного. Подключение продолжается.",O(left,from+96),O(size.X-left-24,40),14,W.brass) end
			return
		end
		W.image(panel,"Dirt",Art.grunge,O(-100,-100),U(1,200,1,200)).ImageColor3=Color3.fromRGB(150,70,54)
		W.glyph(panel,"skull",U(.5,-38,.5,-128),76,W.red)
		local function centre(str:string,y:number,px:number,color:Color3,font:Enum.Font?):TextLabel
			local l=W.label(panel,str,U(0,16,.5,y),U(1,-32,0,px+14),px,color,font)
			l.TextXAlignment=Enum.TextXAlignment.Center
			return l
		end
		centre("СИГНАЛ ПОТЕРЯН",-44,46,Color3.fromRGB(226,196,170),W.head)
		centre(if s.stash then "Загрузите сохранение или очнитесь у костра: рюкзак останется там, где вы упали." else "Зона забрала ещё одного.",20,17,W.dim)
		local wide=math.min(460,size.X-32)
		local y=60
		local function choice(str:string,fn:()->(),primary:boolean?,sign:string)
			local b=W.button(panel,str,U(.5,-wide/2,.5,y),O(wide,40),function() click(); fn() end,primary,sign)
			b.Name=str
			y+=46
		end
		local kept_=slots()
		for i,one in kept_ do
			if i<3 then choice(one.name..": "..describe(one),function() request("loadgame",one.index) end,i==1,"arrow") end
		end
		if #kept_>2 then choice("Другие сохранения",function() open("Save") end,false,"journal") end
		local left=s.respawnAt-workspace:GetServerTimeNow()
		if s.respawnAt>0 and left<=0 then choice("Очнуться у костра",function() s.send("Respawn") end,false,"health") end
		footer=W.label(panel,s.message,U(.5,-wide/2,.5,y+4),O(wide,24),16,W.brass,W.mono)
		if footer then footer.TextXAlignment=Enum.TextXAlignment.Center end
	end
	-- Меню предмета: те же действия, что на карточке, но рядом с курсором.
	local function drawPopup()
		local open=popup
		local item=if open then s.bag[open.k] else nil
		if not open or page~="Bag" or not item or ctx.pick~=open.k then popup=nil; return end
		local list=Bag.actions(ctx,open.k,item)
		if #list==0 then popup=nil; return end
		local k=scale.Scale
		local wide,row=250,34
		local high=#list*row+44
		local shade=Instance.new("TextButton") -- нажатие мимо закрывает меню
		shade.Name="Shade"
		shade.Text=""
		shade.AutoButtonColor=false
		shade.BackgroundTransparency=1
		shade.Selectable=false
		shade.Size=U(1,0,1,0)
		shade.ZIndex=30
		shade.Parent=panel
		shade.Activated:Connect(function() popup=nil; confirm=""; draw() end)
		shade.MouseButton2Click:Connect(function() popup=nil; confirm=""; draw() end)
		local at=(open.at-panel.AbsolutePosition)/k
		local size=panel.AbsoluteSize/k
		local box=W.plate(panel,O(math.clamp(at.X+6,8,math.max(8,size.X-wide-8)),math.clamp(at.Y+6,8,math.max(8,size.Y-high-8))),O(wide,high))
		box.Name="ItemMenu"
		box.SliceScale=.3
		box.ZIndex=31
		box.Active=true
		local head=W.label(box,item.title or item.name,O(14,8),O(wide-28,24),16,W.brass,W.head)
		head.TextTruncate=Enum.TextTruncate.AtEnd
		for i,a in list do
			local b=W.button(box,a.text,O(10,36+(i-1)*row),O(wide-20,row-4),function() click(); a.fn() end,a.primary,a.glyph)
			local caption=b:FindFirstChild("Caption")
			if caption and caption:IsA("TextLabel") then caption.TextSize=if #a.text>46 then 12 else 14 end
		end
		for _,d in box:GetDescendants() do if d:IsA("GuiObject") then d.ZIndex+=32 end end
	end
	draw=function()
		if page=="" or page=="Intro" or page=="Epilogue" or page=="Passage" then return end
		cancel()
		panel.Visible=page~="Main"
		menu.view.Visible=page=="Main"
		if page=="Main" then
			veil.BackgroundTransparency=1
			previous=page
			drawTitle()
			return
		end
		local view=cover.AbsoluteSize
		if view.X<1 or view.Y<1 then return end
		local same=previous==page..ctx.tab
		if same then for name,f in scrolls do if f.Parent then kept[name]=f.CanvasPosition end end else table.clear(kept) end
		if ctx.pick==nil then kept.CardText=nil; kept.CardActions=nil end
		local prior=W.gui.SelectedObject
		local focus=if prior and prior:IsDescendantOf(panel) then prior.Name else nil
		panel:ClearAllChildren()
		table.clear(scrolls)
		table.clear(drops)
		footer=nil
		scale=Instance.new("UIScale")
		scale.Parent=panel
		relocate()
		local want=sizes[page] or LARGE
		ctx.tall=view.X<view.Y*.85
		ctx.compact=view.X<want.X*.82 or view.Y<want.Y*.82
		if page=="Loading" or page=="Death" then
			veil.BackgroundTransparency=if page=="Loading" then 0 else .3
			scale.Scale=math.clamp(math.min(view.X/760,view.Y/520),.62,1.5)
			bare()
			previous=page..ctx.tab
			return
		end
		veil.BackgroundTransparency=if sizes[page] and page~="PDA" then .45 else .28
		local message=if s.message~="" then s.message elseif s.preview then "Тестовый режим" else ""
		local function shut(parent:Instance,pos:UDim2,px:number)
			local b=W.button(parent,"×",pos,O(px,px),function() click(); close() end)
			b.Name="Close"
			local l=b:FindFirstChild("Caption")
			if l and l:IsA("TextLabel") then l.TextSize=24 end
		end
		if ctx.compact then
			-- Телефон: окно на весь экран, рамка тоньше.
			local k=math.clamp(if ctx.tall then view.X/390 else math.min(view.Y/330,view.X/660),.85,1.5)
			scale.Scale=k
			local w,h=math.floor(view.X/k)-6,math.floor(view.Y/k)-6
			panel.Size=O(w,h)
			local case=W.plate(panel,U(),U(1,0,1,0))
			case.SliceScale=.42
			local bar=W.box(panel,"Header",O(12,7),O(w-24,34))
			W.glyph(bar,signs[page] or "info",O(0,7),20,W.brass)
			W.label(bar,title(),O(27,0),O(150,34),19,W.paper,W.head)
			local note=W.label(bar,message,O(150,0),O(w-24-150-44,34),13,W.brass)
			note.TextXAlignment=Enum.TextXAlignment.Right
			note.TextTruncate=Enum.TextTruncate.AtEnd
			footer=note
			if message=="" and page=="Bag" then
				note.Text=s.cash.." ₽    "..string.format("%.1f / %g кг",s.weight,s.maxWeight)
				note.TextSize=15
			end
			shut(bar,O(w-24-36,-1),36)
			ctx.size=V(w-22,h-54)
			local body=W.box(panel,"Body",O(11,44),O(w-22,h-54))
			if page=="Bag" then Bag.draw(body,ctx) elseif page=="Trade" then Trade.draw(body,ctx) elseif page=="Loot" then Loot.draw(body,ctx) elseif page=="Guide" then Guide.draw(body,ctx) elseif page=="Talk" then Talk.draw(body,ctx)
			elseif page=="PDA" then
				W.recess(body,O(-3,-3),U(1,6,1,6))
				ctx.size=V(w-38,h-70)
				Pda.draw(W.box(body,"Inner",O(8,8),O(w-38,h-70)),ctx)
			else simple(body) end
		elseif page=="PDA" then
			local k=math.clamp(math.min(view.X/985,view.Y/585),.82,2)
			scale.Scale=k
			panel.Size=O(960,560)
			W.image(panel,"Device",Art.pda,U(),U(1,0,1,0))
			local screen=W.box(panel,"Glow",O(80,44),O(762,472))
			W.label(screen,"ПОЛЕВАЯ СЕТЬ  146.520",O(14,8),O(260,18),13,W.sage,W.mono)
			local note=W.label(screen,message,O(270,8),O(340,18),14,W.brass)
			note.TextXAlignment=Enum.TextXAlignment.Center
			note.TextTruncate=Enum.TextTruncate.AtEnd
			footer=note
			local clock=game:GetService("Lighting").ClockTime
			W.label(screen,string.format("%02d:%02d",math.floor(clock),math.floor(clock%1*60)),O(640,8),O(108,18),13,W.sage,W.mono).TextXAlignment=Enum.TextXAlignment.Right
			ctx.size=V(734,426)
			Pda.draw(W.box(screen,"Inner",O(14,34),O(734,426)),ctx)
			W.image(screen,"Glass",Art.glass,U(),U(1,0,1,0)).ZIndex=20
			-- Боковые клавиши прибора повторяют вкладки, нижняя закрывает.
			for i=1,5 do
				local b=Instance.new("ImageButton")
				b.Name="Side"..i
				b.BackgroundColor3=W.brass
				b.BackgroundTransparency=1
				b.Position=O(872,150+46*(i-1))
				b.Size=O(46,34)
				b.Parent=panel
				local spec=if i<5 then Pda.tabs[i] else nil
				local g=W.glyph(b,if spec then spec[2] else "lock",O(14,8),18,if ctx.tab==i then W.brass else W.dim)
				b.MouseEnter:Connect(function() g.ImageColor3=W.paper end)
				b.MouseLeave:Connect(function() g.ImageColor3=if ctx.tab==i then W.brass else W.dim end)
				b.Activated:Connect(function() click(); if spec then ctx.tab=i; draw() else close() end end)
			end
		else
			local k=math.clamp(math.min(view.X/(want.X+20),view.Y/(want.Y+20)),.8,if want==LARGE then 2 else math.max(1,view.Y/800))
			scale.Scale=k
			panel.Size=O(want.X,want.Y)
			W.plate(panel,U(),U(1,0,1,0))
			local bar=W.strip(panel,O(24,18),O(want.X-48,42))
			W.glyph(bar,signs[page] or "info",O(12,10),22,W.brass)
			W.label(bar,title(),O(44,0),O(260,42),22,W.paper,W.head)
			if page=="Bag" then
				local heavy=s.maxWeight>0 and s.weight>s.maxWeight
				W.glyph(bar,"weight",O(want.X-368,12),18,if heavy then W.red else W.dim)
				W.label(bar,string.format("%.1f / %g кг",s.weight,s.maxWeight),O(want.X-344,0),O(130,42),17,if heavy then W.red else W.paper)
				W.glyph(bar,"money",O(want.X-212,12),18,W.brass)
				W.label(bar,s.cash.." ₽",O(want.X-188,0),O(90,42),19,W.brass,W.head)
			end
			shut(bar,O(want.X-48-38,4),34)
			footer=W.label(panel,message,O(34,want.Y-44),O(want.X-68,24),15,W.brass)
			ctx.size=V(want.X-48,want.Y-66-(if want==LARGE then 50 else 46))
			local body=W.box(panel,"Body",O(24,66),O(ctx.size.X,ctx.size.Y))
			if page=="Bag" then Bag.draw(body,ctx) elseif page=="Trade" then Trade.draw(body,ctx) elseif page=="Loot" then Loot.draw(body,ctx) elseif page=="Guide" then Guide.draw(body,ctx) elseif page=="Talk" then Talk.draw(body,ctx) else simple(body) end
		end
		drawPopup()
		previous=page..ctx.tab
		if UIS.PreferredInput==Enum.PreferredInput.Gamepad then
			local found:any=nil
			local first:any=nil
			for _,d in panel:GetDescendants() do
				if d:IsA("GuiButton") and d.Selectable then
					if focus and d.Name==focus then found=d; break end
					if not first and d.Name~="Close" and d.Name~="Поговорить" then first=d end
				end
			end
			W.gui.SelectedObject=found or first
		end
	end
	local told="" -- последняя реплика, пришедшая с сервера
	local function hear()
		-- Ответ на взятое или сданное задание: слова собеседника, а награду и запись в КПК объявляет игра.
		local done=s.outcome
		if done then
			s.outcome=nil
			ctx.brief=""
			told=s.greeting
			local function add(who:string,text:string?) if text and text~="" then table.insert(ctx.log,{who=who,text=text,quiet=true}) end end
			if done.turn then
				if done.reward then add("*","Награда: "..done.reward) end
				add(s.npc,done.text)
				add(s.npc,done.after)
				if done.text then voice.say(s.speaker,done.text,done.after) end
			else
				add(s.npc,done.text)
				local key=if UIS.PreferredInput==Enum.PreferredInput.KeyboardAndMouse then " КПК — клавиша "..Keys.text("PDA")..", мини-карта — "..Keys.text("Point").."." else " Коснитесь мини-карты, чтобы рассмотреть значки."
				add("*","Записано в КПК: «"..done.title:gsub("[«»]","").."». Цель: "..done.step..". Место отмечено на карте."..key)
				if done.text then voice.say(s.speaker,done.text) end
			end
			while #ctx.log>24 do table.remove(ctx.log,1) end
			return
		end
		-- Новая реплика собеседника. Повторная рассылка того же приветствия ленту не засоряет.
		local last=ctx.log[#ctx.log]
		if s.greeting=="" then return end
		if not last or (last.who=="" and not last.quiet) or (told~=s.greeting and last.text~=s.greeting and s.greeting~=opener) then
			told=s.greeting
			if not last then opener=s.greeting end
			table.insert(ctx.log,{who=s.npc,text=s.greeting})
			voice.say(s.speaker,s.greeting)
			if #ctx.log>24 then table.remove(ctx.log,1) end
		end
	end
	local paint=draw
	draw=function()
		if page=="Talk" and not pending then hear() end
		paint()
	end
	show=function(nextPage:string)
		if nextPage=="" and not s.preview and not s.online then nextPage="Main" end
		local talking=page=="Talk" or page=="Trade"
		local talks=nextPage=="Talk" or nextPage=="Trade"
		if talking and not talks then s.send("CloseInteraction"); voice.hush() end
		if page=="Loot" and nextPage~="Loot" then s.send("CloseInteraction") end
		if talks and not talking then ctx.log={}; ctx.brief=""; ctx.heard={}; s.outcome=nil; ctx.side="bag" end
		if nextPage=="PDA" then Pda.opened() end
		if nextPage=="Loot" then ctx.side="loot" end
		forget()
		cancel()
		previous=""
		confirm=""
		waiting,sliding=nil,nil
		page=nextPage
		s.message=""
		cover.Visible=page~="" and page~="Intro" and page~="Epilogue" and page~="Passage"
		if not cover.Visible then W.gui.SelectedObject=nil end
		onChange(page)
		draw()
	end
	cover:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() draw() end)
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function() draw() end)
	for i=0,FINALE do
		player:GetAttributeChangedSignal(slotKey(i).."At"):Connect(function() if page=="Save" or page=="Death" then draw() end end)
	end
	player:GetAttributeChangedSignal("ZoneNewGame"):Connect(function() if page=="Main" then draw() end end)
	local function tick()
		if page=="Loading" then
			local state,ready="",true
			for _,step in steps() do state..=tostring(step.done); ready=ready and step.done end
			state..=tostring(os.clock()-opened>20)
			if ready and os.clock()-opened>1.5 then show("Main") elseif state~=shown then shown=state; draw() end
		end
		if page=="Loot" then
			local left=panel:FindFirstChild("LootLeft",true)
			if left and left:IsA("TextLabel") and s.lootCells==0 then
				local rest=math.max(0,math.ceil(s.lootEnds-workspace:GetServerTimeNow()))
				left.Text=string.format("тело исчезнет через %d:%02d",rest//60,rest%60)
			end
		end
		if page=="Death" and s.respawnAt>0 and footer then
			local left=math.max(0,math.ceil(s.respawnAt-workspace:GetServerTimeNow()))
			if left>0 then
				footer.Text="ОЧНУТЬСЯ МОЖНО ЧЕРЕЗ "..left.." С"
				waking=true
			elseif waking then
				waking=false
				draw() -- появилась кнопка «Очнуться у костра»
			end
		end
	end
	-- Открыть КПК на записи задания или на его месте.
	local function journal(id:string,map:boolean)
		Pda.select(id)
		ctx.tab=if map then 1 else 2
		show("PDA")
	end
	return {journal=journal,capturing=function():boolean return waiting~=nil or os.clock()<deafUntil end,takeAll=function() if s.lootCells==0 then request("takeall",0) end end,show=show,close=close,draw=function() draw() end,tick=tick,current=function() return page end}
end
return {new=new}
