--!strict
local W=require(script.Parent.Widgets)
local Title=require(script.Parent.TitleScreen)
local Data=require(script.Parent.MockData)
local UIS=game:GetService("UserInputService")
local U=UDim2.new
type State=Data.State
type Drag={index:number,start:Vector2,input:InputObject,ghost:TextLabel?}
local player=game:GetService("Players").LocalPlayer
local titles:{[string]:string}={Loading="THE ZONE",Save="Сохранения",Pause="Пауза",Controls="Управление",NewGame="Новая игра",Bag="Рюкзак",Trade="Обмен",PDA="КПК",Talk="Разговор",Settings="Настройки",Ending="Тихий сигнал",Death="Сигнал потерян"}
local endingNames:{[string]:string}={tuned="Настройка",silence="Тишина",open_air="Открытый эфир"}
local function new(root:Frame,s:State,click:()->(),onChange:(string)->())
	local cover=W.frame(root,"Overlay",U(),U(1,0,1,0),W.ink)
	cover.BackgroundTransparency=1
	local veil=W.frame(cover,"Veil",U(0,-100,0,-100),U(1,200,1,200),W.ink) -- covers the top bar too
	cover.Active=true
	local menu=Title.new(cover,click)
	local panel=W.frame(cover,"FieldKit",U(.5,0,.5,0),U(1,-20,1,-20),W.sheet)
	panel.ClipsDescendants=true
	panel.AnchorPoint=Vector2.new(.5,.5)
	local constraint=Instance.new("UISizeConstraint")
	constraint.MaxSize=Vector2.new(654,514)
	constraint.Parent=panel
	W.grit(panel)
	W.frame(panel,"Rule",U(),U(1,0,0,3),W.brass)
	local title=W.label(panel,"",U(0,16,0,8),U(1,-93,0,44),24,W.paper)
	local scroll=Instance.new("ScrollingFrame")
	scroll.Name="Pages"
	scroll.Position=U(0,14,0,60)
	scroll.Size=U(1,-28,1,-98)
	scroll.CanvasSize=U()
	scroll.BorderSizePixel=0
	scroll.BackgroundTransparency=1
	scroll.ScrollBarThickness=4
	scroll.ScrollBarImageColor3=W.sage
	scroll.Parent=panel
	local footer=W.label(panel,"",U(0,14,1,-36),U(1,-28,0,34),13,W.sage)
	local page=""
	local previous=""
	local oldSelection:number?=nil
	local back="Main"
	local tab=1
	local selected:number?=nil
	local selectedUid:string?=nil
	local confirm:string?=nil
	local blockedUntil=0
	local pending=false
	local drag:Drag?=nil
	local slots:{[number]:TextButton}={}
	local show:(string)->()
	local draw:()->()
	local function cancel()
		if drag and drag.ghost then drag.ghost:Destroy() end
		drag=nil
		scroll.ScrollingEnabled=true
	end
	local function close()
		if page=="Death" or page=="Main" or page=="Loading" then return end
		if confirm then confirm=nil; draw(); return end
		if selected then selected=nil; draw(); return end
		show(if page=="Settings" or page=="Save" or page=="Controls" or page=="NewGame" then back elseif page=="Trade" and s.preview then "Talk" else "")
	end
	local exit=W.button(panel,"Назад",U(1,-81,0,8),U(0,69,0,44),close)
	-- Modal не ставим: курсор освобождает одна кнопка CursorUnlock в ClientController, пока открыто меню.
	local function request(action:string,i:number,j:number?)
		if pending or os.clock()<blockedUntil then return end
		pending=true
		confirm=nil
		selected=nil
		local origin=page
		footer.Text="Запрос…"
		local message=Data.request(s,action,i,j)
		pending=false
		blockedUntil=os.clock()+.4
		if origin~=page then return end
		if action=="newgame" and message=="Новая игра начата" then show("Intro"); return end
		s.message=message
		draw()
	end
	local function point(input:InputObject):Vector2
		return Vector2.new(input.Position.X,input.Position.Y)
	end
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
			scroll.ScrollingEnabled=false
			local ghost=W.label(cover,slots[d.index].Text,U(),U(0,118,0,46),14,W.ink)
			ghost.BackgroundTransparency=.07
			ghost.BackgroundColor3=W.brass
			ghost.ZIndex=10
			d.ghost=ghost
		end
		if d.ghost then d.ghost.Position=U(0,p.X-cover.AbsolutePosition.X+4,0,p.Y-cover.AbsolutePosition.Y+4) end
	end)
	UIS.InputEnded:Connect(function(input:InputObject)
		local d=drag
		if not d or input~=d.input then return end
		local p=point(input)
		local moved=d.ghost~=nil
		cancel()
		if moved and contains(scroll,p) then
			for i,b in slots do
				if contains(b,p) and i~=d.index then request("move",d.index,i); return end
			end
		end
	end)
	UIS.WindowFocusReleased:Connect(cancel)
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
	local function drawTitle()
		local ready=s.preview or s.online
		local fresh=player:GetAttribute("ZoneNewGame")==true
		local entries:{Title.Entry}={}
		if not ready then table.insert(entries,{text="Подключение…",fn=function() end,off=true})
		elseif fresh then table.insert(entries,{text="Новая игра",fn=function() show("Intro") end})
		else
			table.insert(entries,{text="Продолжить",fn=function() show("") end})
			if s.online then
				table.insert(entries,{text="Новая игра",fn=function() open("NewGame") end})
				table.insert(entries,{text="Сохранение",fn=function() open("Save") end})
			end
		end
		table.insert(entries,{text="Настройки",fn=function() open("Settings") end})
		table.insert(entries,{text="Управление",fn=function() open("Controls") end})
		menu.draw(entries,if s.message~="" then s.message elseif s.preview then "Тестовый режим" else "Наушники помогут услышать Зону")
	end
	draw=function()
		if page=="" or page=="Intro" then return end
		cancel()
		panel.Visible=page~="Main"
		menu.view.Visible=page=="Main"
		if page=="Main" then
			veil.BackgroundTransparency=1
			previous=page
			drawTitle()
			return
		end
		local saved=scroll.CanvasPosition
		local prior=W.gui.SelectedObject
		local focus=if prior and prior.Parent==scroll then prior.Name else nil
		local restored:TextButton?=nil
		scroll:ClearAllChildren()
		table.clear(slots)
		local remember=previous==page and oldSelection==selected
		local y=0
		local width=math.max(200,scroll.AbsoluteSize.X-8)
		local first:TextButton?=nil
		local function add(str:string,fn:()->(),primary:boolean?,index:number?,count:number?):TextButton
			local n=count or 1
			local i=index or 1
			local b=W.button(scroll,str,U((i-1)/n,0,0,y),U(1/n,-8,0,48),function()
				if not drag or not drag.ghost then click(); fn() end
			end,primary)
			if remember and b.Name==focus then restored=b end
			if not first then first=b end
			if i==n then y+=56 end
			return b
		end
		local function line(str:string,highlight:boolean?)
			local height=math.max(32,math.ceil(utf8.len(str) :: number * 9/width)*23+12)
			W.label(scroll,str,U(0,0,0,y),U(1,-8,0,height),15,if highlight then W.brass else W.paper)
			y+=height+6
		end
		title.Text=titles[page]
		title.TextSize=if width<350 then 19 else 24
		exit.Visible=page~="Death" and page~="Loading"
		veil.BackgroundTransparency=if page=="Loading" then 0 else .24
		footer.Text=if s.message~="" then s.message elseif s.preview then "СЕКТОР  07    /    ТЕСТОВЫЙ КАНАЛ" else "ПОЛЕВАЯ СЕТЬ    /    ЗОНА"
		if page=="Pause" then
			line("Управление отключено. Мир продолжает жить.",true)
			local ready=s.preview or s.online
			add(if not ready then "Подключение…" else "Продолжить",function()
				if s.preview or s.online then show("") end
			end,true)
			add("Настройки",function() open("Settings") end)
			if s.online then add("Сохранения",function() open("Save") end) end
			if s.preview then add("Связаться с проводником",function() s.npc="Проводник  /  Седой"; show("Talk") end) end
			add("Управление",function() open("Controls") end)
			add("Выйти в главное меню",function() show("Main") end)
		elseif page=="Controls" then
			line("Shift  бег    •    C  присесть    •    Q / E  наклоны    •    F  действие")
			line("B  рюкзак    •    M  КПК    •    P  пауза    •    ПКМ  прицел    •    R  магазин")
			line("T  бросить болт    •    G  граната    •    1 / 2 / 3  оружие")
		elseif page=="Loading" then
			line("Вход в закрытую зону",true)
			for _,step in steps() do line((if step.done then "+   " else "…   ")..step.text,step.done) end
			if os.clock()-opened>20 then line("Сервер отвечает дольше обычного. Подключение продолжается.") end
		elseif page=="Save" then
			local played=player:GetAttribute("ZonePlayTime")
			local saved=player:GetAttribute("ZoneSavedAt")
			line("Игра хранит одно сохранение. Оно обновляется само каждые две минуты и при выходе.")
			if type(played)=="number" then line("В Зоне проведено   /   "..math.floor(played/3600).." ч "..math.floor(played/60)%60 .." мин") end
			line("Деньги   /   "..s.cash.." ₽")
			line("Последняя запись   /   "..(if type(saved)=="number" then (if workspace:GetServerTimeNow()-saved<60 then "только что" else math.floor((workspace:GetServerTimeNow()-saved)/60).." мин назад") else "в этом сеансе ещё не было"))
			add("Сохранить сейчас",function() request("save",0) end,true)
			add("Начать заново",function() show("NewGame") end)
		elseif page=="NewGame" then
			line("Рюкзак, деньги, задания и репутация будут стёрты. Вернуть их нельзя.",true)
			add("Стереть и начать заново",function() request("newgame",0) end,true)
			add("Отмена",close)
		elseif page=="Ending" then
			line("ИТОГ ЭКСПЕДИЦИИ",true)
			line(endingNames[s.ending or ""] or "История завершена",true)
			if s.endingText then line(s.endingText) end
			line("Запись доступна в журнале КПК.")
			add("Вернуться в Зону",function() show("") end,true)
		elseif page=="Death" then
			line("Связь с отрядом прервана.",true)
			line("Ожидание возрождения…")
		elseif page=="Settings" then
			for _,pair in {{"bob","Покачивание"},{"sound","Звук"},{"music","Музыка"},{"fx","Эффекты состояний"}} do
				local id=pair[1]
				add(pair[2].."     /     "..(if s.options[id] then "Вкл" else "Выкл"),function() s.options[id]=not s.options[id]; draw() end)
			end
			add("Угол обзора    /    "..s.fov.."°",function() s.fov=if s.fov>=90 then 65 else s.fov+5; draw() end)
		elseif page=="Bag" then
			title.Text="Рюкзак   /   "..s.cash.." ₽"
			if selected and (not s.bag[selected] or selectedUid~=s.bag[selected].uid) then selected=nil end
			local idx=selected
			local item=if idx then s.bag[idx] else nil
			if item and idx then
				local k=idx
				line(item.name,true)
				line(item.note)
				if item.usable~=false then add(if s.equipped==k or item.worn then "Убрать" elseif item.slot or item.kind=="Оружие" then "Экипировать" else "Использовать",function() request("use",k) end,true) end
				local changes:{Data.ModAction}=item.mods or {}
				for m,change in changes do
					add(change.label,function() request(if change.from then "attach" else "detach",k,m) end)
				end
				if s.online and item.uid then
					local count=item.count or 1
					if count>1 then
						local half=math.floor(count/2)
						add("Разделить   /   отделить "..half.." из "..count,function() request("split",k,half) end)
					end
					if not item.worn then
						local token="drop:"..item.uid
						add(if confirm==token then "Подтвердить выброс 1 шт." else "Выбросить 1 шт.",function()
							if confirm==token then request("drop",k) else confirm=token; draw() end
						end,confirm==token)
					end
				end
				add(if confirm then "Отмена" else "К ячейкам",close)
			else
				line("Перетащите предмет или выберите ячейку.")
				local cols=math.clamp(math.floor(width/110),2,5)
				for k=1,s.capacity do
					local it=s.bag[k]
					local b=add(if it then (if s.equipped==k or (it and it.worn) then "◆ " else "")..it.name else string.format("· %02d ·",k),function()
						if it then selectedUid=it.uid; selected=k; draw() end
					end,s.equipped==k,(k-1)%cols+1,cols)
					slots[k]=b
					if it then
						b.InputBegan:Connect(function(input:InputObject)
							if input.UserInputType==Enum.UserInputType.MouseButton2 then selectedUid=it.uid; selected=k; draw()
							elseif input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
								cancel()
								drag={input=input,index=k,start=point(input)}
							end
						end)
					end
				end
				if s.capacity%cols~=0 then y+=56 end
			end
		elseif page=="Talk" then
			line(s.npc,true)
			line(s.greeting)
			if s.preview then
				add("Покажи товар",function() show("Trade") end,true)
				add(if s.accepted then "Напомни маршрут" else "Есть работа?",function()
					s.accepted=true
					s.known=true
					s.message="Запись добавлена в КПК"
					draw()
				end)
				if s.accepted then line("Ищи пропавший дозор у вышки к северу от насыпи.") end
			end
			for i,choice in s.choices do
				add(choice.text,function() request("say",i) end)
			end
			if s.online and s.trader~="" then add("К обмену",function() show("Trade") end,true) end
			add("Закончить разговор",function() show("") end)
		elseif page=="Trade" then
			line(s.npc.."    /    "..s.cash.." ₽",true)
			if s.online and #s.choices>0 then add("Поговорить",function() show("Talk") end,true) end
			for i,it in s.shop do add("Купить   •   "..it.name.."   /   "..it.price.." ₽",function() request("buy",i) end) end
			for i,it in s.bag do
				if it.repair then
					add("Ремонт   •   "..it.name.."   /   "..it.repair.." ₽",function() request("repair",i) end)
				end
			end
			line("ИЗ РЮКЗАКА",true)
			for i,it in s.bag do
				if it.sell then add("Продать   •   "..it.name.."   /   "..it.sell.." ₽",function() request("sell",i) end) end
			end
		elseif page=="PDA" then
			for i,name in {"Карта","Журнал","Справочник","Репутация"} do
				add(name,function() tab=i; confirm=nil; draw() end,tab==i,(i-1)%2+1,2)
			end
			if tab==1 then
				local map=W.frame(scroll,"Map",U(0,0,0,y),U(1,-8,0,340),W.ink)
				for k=1,9 do
					W.frame(map,"Grid",U(k/10,0,0,0),U(0,1,1,0),W.sheet)
					W.frame(map,"Grid",U(0,0,k/10,0),U(1,0,0,1),W.sheet)
				end
				local function project(x:number,z:number):UDim2
					return U(math.clamp((x+830)/1660,.05,.95),0,math.clamp((z+1540)/1760,.04,.96),0)
				end
				local names={"Деревня","Станция","Болота","Свалка","Завод","База","Лес","Квартал","Центр"}
				for i,v in {Vector2.zero,Vector2.new(0,-340),Vector2.new(-380,-80),Vector2.new(360,-260),Vector2.new(440,-640),Vector2.new(-460,-560),Vector2.new(-140,-760),Vector2.new(220,-1020),Vector2.new(0,-1380)} do
					local l=W.label(map,names[i],project(v.X,v.Y),U(0,76,0,22),13,W.sage)
					l.AnchorPoint=Vector2.new(.5,1)
					l.TextXAlignment=Enum.TextXAlignment.Center
				end
				W.label(map,"↑ С",U(0,8,0,6),U(0,40,0,20),15,W.brass)
				local char=game:GetService("Players").LocalPlayer.Character
				if char then
					local pos=char:GetPivot().Position
					W.frame(map,"Player",project(pos.X,pos.Z),U(0,8,0,8),W.brass).AnchorPoint=Vector2.new(.5,.5)
				end
				y+=348
				line("■  Ваша позиция при открытии карты",true)
				local function pin(pos:Vector3,icon:string,caption:string)
					local mark=W.label(map,icon,project(pos.X,pos.Z),U(0,22,0,22),19,W.ink)
					mark.AnchorPoint=Vector2.new(.5,.5)
					mark.BackgroundColor3=W.paper
					mark.BackgroundTransparency=.05
					mark.TextXAlignment=Enum.TextXAlignment.Center
					line(icon.."  "..caption)
				end
				if s.stash then pin(s.stash,"×","Место последней потери рюкзака") end
				if s.eventPoint and s.eventEnds>workspace:GetServerTimeNow() then
					pin(s.eventPoint,"!",if s.eventName=="SupplyDrop" then "Сброс припасов" else "Стая")
				end
			elseif tab==2 then
				if s.ending then
					add("Итог   /   "..(endingNames[s.ending] or "История завершена"),function() show("Ending") end,true)
				end
				if s.accepted then line("Пропавший дозор   /   Проверить вышку у насыпи.",true)
				elseif #s.journal==0 then line("Активных заданий нет.") end
				for _,entry in s.journal do line(entry) end
				for i,q in s.sideQuests do
					local token="quest:"..q.id
					add((if confirm==token then "Подтвердить отказ" else "Отказаться").."   /   "..q.title,function()
						if confirm==token then request("abandon",i) else confirm=token; draw() end
					end,confirm==token)
				end
				if confirm then add("Отмена",close) end
			elseif tab==3 then
				line("Выброс",true)
				line("По сигналу тревоги ищите укрытие. Подземные помещения безопаснее открытой местности.")
				line("Радиация",true)
				line("Треск счётчика предупреждает об облучении. Покиньте опасный участок и проверьте дозу.")
				if s.known then line("Седой   /   Проводник из деревни. Ищет дозор.") end
			else
				if s.preview then line("Бродяги    /    Нейтрально") end
				for _,entry in s.rep do line(entry) end
			end
		end
		if page=="Talk" or page=="Trade" then
			for i,q in s.offers do
				add(q.label,function() request("quest",i) end)
			end
		end
		scroll.CanvasSize=U(0,0,0,y)
		scroll.CanvasPosition=if remember then saved else Vector2.zero
		previous=page
		oldSelection=selected
		panel.SelectionGroup=true
		if UIS.PreferredInput==Enum.PreferredInput.Gamepad then W.gui.SelectedObject=restored or first or (if exit.Visible then exit else nil) end
	end
	show=function(nextPage:string)
		if nextPage=="" and not s.preview and not s.online then nextPage="Main" end
		if (page=="Talk" or page=="Trade") and nextPage~="Talk" and nextPage~="Trade" then s.send("CloseInteraction") end
		selected=nil
		cancel()
		previous=""
		confirm=nil
		page=nextPage
		s.message=""
		cover.Visible=page~="" and page~="Intro"
		if not cover.Visible then W.gui.SelectedObject=nil end
		onChange(page)
		draw()
	end
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if page~="Main" then draw() end end)
	menu.view:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if page=="Main" then draw() end end)
	player:GetAttributeChangedSignal("ZoneNewGame"):Connect(function() if page=="Main" then draw() end end)
	local function tick()
		if page=="Loading" then
			local state,ready="",true
			for _,step in steps() do state..=tostring(step.done); ready=ready and step.done end
			state..=tostring(os.clock()-opened>20)
			if ready and os.clock()-opened>1.5 then show("Main") elseif state~=shown then shown=state; draw() end
		end
		if page=="Death" and s.respawnAt>0 then
			local left=math.max(0,math.ceil(s.respawnAt-workspace:GetServerTimeNow()))
			footer.Text=if left>0 then "Возрождение через "..left.." с" else "Восстановление связи…"
		end
	end
	return {show=show,close=close,draw=draw,tick=tick,current=function() return page end}
end
return {new=new}
