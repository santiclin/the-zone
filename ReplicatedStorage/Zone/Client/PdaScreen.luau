--!strict
-- КПК: карта местности, журнал, справочник и отношения группировок.
local W=require(script.Parent.Widgets)
local Art=require(script.Parent.Art)
local Data=require(script.Parent.MockData)
local Types=require(script.Parent.ScreenTypes)
local Card=require(script.Parent.QuestCard)
local Factions=require(script.Parent.Parent.Shared.Factions)
local Ranks=require(script.Parent.Parent.Shared.Ranks)
local player=game:GetService("Players").LocalPlayer
local U=UDim2.new
local O=UDim2.fromOffset
local V=Vector2.new
local rgb=Color3.fromRGB
local endingNames:{[string]:string}={refusal="Отказ"}
-- КПК открывает «Карту» и «Журнал» по номерам 1 и 2 (PanelController)
local tabs={{"Карта","map"},{"Журнал","journal"},{"Зона","emission"},{"Рейтинг","skull"},{"Люди","people"},{"Справочник","info"}}
-- Что показано на карте и какие записи открыты: переживает перерисовку страницы.
local zoom=1.6
local centre:Vector2?=nil
local quest=""
local aim:Vector2?=nil -- куда навести карту при следующем показе
local shown="" -- карточка этого задания открыта на карте
local article=1
local function markPlayer():(Vector2?,number)
	local char=player.Character
	if not char then return nil,0 end
	local at=char:GetPivot()
	if at.Position.Y<-30 then return nil,0 end
	return Art.project(at.Position.X,at.Position.Z),math.deg(math.atan2(at.LookVector.X,-at.LookVector.Z))
end
-- Заголовок раздела в списке и цвет строки: основные задания отдельно от побочных.
local function header(parent:Instance,name:string,color:Color3,y:number,width:number)
	W.label(parent,name,O(2,y+2),O(width-4,16),12,color,W.mono)
	W.frame(parent,"HeadLine",O(0,y+20),O(width,1),color).BackgroundTransparency=.45
end
local function mark(b:ImageButton,color:Color3)
	local g=b:FindFirstChild("Glyph")
	if g and g:IsA("ImageLabel") then g.ImageColor3=color end
	W.frame(b,"Side",U(0,2,0,5),U(0,3,1,-10),color)
end
local function drawMap(area:Frame,c:Types.Ctx,w:number,h:number)
	local s=c.s
	local listW=if c.tall then 0 else (if c.compact then 170 else 196)
	local viewW=if c.tall then w else w-listW-10
	local viewH=if c.tall then h-150 else h
	local view=W.frame(area,"Map",O(0,0),O(viewW,viewH),rgb(16,20,15))
	view.ClipsDescendants=true
	view.Active=true
	local ratio=Art.ground.depth/Art.ground.width
	local sheet=W.ground(view,rgb(214,218,190))
	local pins=W.box(sheet,"Pins",U(),U(1,0,1,0))
	for i=1,9 do
		W.frame(pins,"Grid",U(i/10,0,0,0),U(0,1,1,0),rgb(20,26,18)).BackgroundTransparency=.72
		W.frame(pins,"Grid",U(0,0,i/10,0),U(1,0,0,1),rgb(20,26,18)).BackgroundTransparency=.72
	end
	local at,turn=markPlayer()
	if not centre then centre=at or V(.5,.75) end
	local function place()
		local mapW=viewW*zoom
		local mapH=mapW*ratio
		local mid=centre or V(.5,.5)
		local halfX,halfY=math.min(.5,viewW/mapW/2),math.min(.5,viewH/mapH/2)
		mid=V(math.clamp(mid.X,halfX,1-halfX),math.clamp(mid.Y,halfY,1-halfY))
		centre=mid
		sheet.Size=O(mapW,mapH)
		sheet.Position=O(viewW/2-mid.X*mapW,viewH/2-mid.Y*mapH)
	end
	-- Место в середине карты; если открыта карточка — в середине того, что она не закрыла.
	local function look(p:Vector2)
		local aside=if shown~="" and viewW>420 then 152 else 0
		centre=p-V(aside/(viewW*zoom),0)
		place()
	end
	for _,region in Art.regions do
		if not region.x or not region.z then continue end
		local p=Art.project(region.x,region.z)
		local b=Instance.new("TextButton")
		b.Name="Region "..region.name
		b.BackgroundTransparency=1
		b.AnchorPoint=V(.5,.5)
		b.Position=U(p.X,0,p.Y,0)
		b.Size=O(130,22)
		b.Font=W.head
		b.TextSize=15
		b.Text=region.name
		b.TextColor3=rgb(240,232,204)
		b.TextStrokeColor3=rgb(14,16,12)
		b.TextStrokeTransparency=.15
		b.Parent=pins
		b.Activated:Connect(function() c.click(); look(p) end)
	end
	type Pin={text:string,glyph:string,color:Color3,at:Vector2,extra:boolean?,quest:Data.Quest?,lead:any?,note:any?}
	local list:{Pin}={}
	if at then table.insert(list,{text="Вы здесь",glyph="arrow",color=rgb(255,206,96),at=at}) end
	if s.stash then table.insert(list,{text="Потерянный рюкзак",glyph="stash",color=W.paper,at=Art.project(s.stash.X,s.stash.Z)}) end
	for _,n in s.stashes do table.insert(list,{text="Тайник: "..n.title,glyph="stash",color=W.sage,at=Art.project(n.x,n.z),note=n}) end
	for _,e in s.events do
		if e.x and e.z and e.endsAt>workspace:GetServerTimeNow() then
			table.insert(list,{text=e.title,glyph=e.glyph,color=if e.danger then W.red else W.brass,at=Art.project(e.x,e.z)})
		end
	end
	for _,l in s.leads do
		if l.at then
			table.insert(list,{text="Сюжет: "..l.giverName,glyph="chat",color=Card.MAIN,at=Art.project(l.at.X,l.at.Z),lead=l})
		end
	end
	-- точки группировок: цвет щита — хозяин
	for _,point in s.points do
		local p=Art.project(point.at.X,point.at.Z)
		local flag=W.frame(pins,"Point",U(p.X,0,p.Y,18),O(22,22),point.color:Lerp(rgb(20,22,18),.25))
		flag.AnchorPoint=V(.5,.5)
		flag.BackgroundTransparency=0
		Instance.new("UICorner",flag).CornerRadius=UDim.new(0,4)
		W.stroke(flag,if point.taker then rgb(255,90,60) else rgb(14,16,12),if point.taker then 2.5 else 1.5)
		W.glyph(flag,"shield",O(3,3),16,W.paper)
		flag.ZIndex=4
	end
	-- Места всех взятых заданий. Подземное место отмечено своим спуском, поэтому смотрим как с поверхности.
	local followed=Card.focus(s)
	local stand=Card.here() or Vector3.zero
	for _,q in s.quests do
		for _,spot in Card.places(q,Vector3.new(stand.X,0,stand.Z)) do
			table.insert(list,{text=if spot.glyph=="chat" then "Вернуться: "..q.giver else q.title,glyph=spot.glyph,color=Card.tint(q),at=Art.project(spot.at.X,spot.at.Z),extra=not spot.first,quest=q})
		end
	end
	for i,pin in list do
		local side=if pin.extra then 21 elseif pin.quest and pin.quest==followed then 32 else 26 -- запасные места цели мельче ближайшего
		local back=Instance.new("ImageButton")
		back.Name="Pin"
		back.AutoButtonColor=false
		back.BorderSizePixel=0
		back.BackgroundColor3=rgb(14,16,12)
		back.Position=U(pin.at.X,0,pin.at.Y,0)
		back.Size=O(side,side)
		back.Parent=pins
		back.AnchorPoint=V(.5,.5)
		back.BackgroundTransparency=.3
		back.Active=pin.quest~=nil or pin.lead~=nil or pin.note~=nil
		back.Interactable=back.Active
		local owner=pin.quest
		local lead=pin.lead
		local card=if lead then "lead:"..lead.id elseif pin.note then "stash:"..pin.note.id else ""
		if owner then
			back.Activated:Connect(function() c.click(); shown=if shown==owner.id then "" else owner.id; if shown~="" then aim=pin.at end; c.draw() end)
		elseif card~="" then
			back.Activated:Connect(function() c.click(); shown=if shown==card then "" else card; if shown~="" then aim=pin.at end; c.draw() end)
		end
		local corner=Instance.new("UICorner")
		corner.Parent=back
		corner.CornerRadius=UDim.new(1,0)
		local edge=W.stroke(back,pin.color,1.5)
		local g=W.glyph(back,pin.glyph,U(.5,0,.5,0),side-8,pin.color)
		g.AnchorPoint=V(.5,.5)
		if owner then Card.shape(back,corner,g,edge,owner,side,owner==followed) end
		if pin.glyph=="arrow" then g.Rotation=turn end
		back.ZIndex=if pin.extra then 5 elseif owner and owner==followed then 40 elseif lead then 35 elseif owner and owner.story then 30 else 5+math.min(i,20)
	end
	place()
	local function scale(k:number) zoom=math.clamp(zoom*k,1,4); place() end
	local from:Vector2?=nil
	local pressed:Vector2?=nil -- где нажали: если карту не потащили, щелчок мимо значков закрывает карточку
	view.InputBegan:Connect(function(input:InputObject)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then from=V(input.Position.X,input.Position.Y); pressed=from end
	end)
	view.InputEnded:Connect(function(input:InputObject)
		if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
		local start=pressed
		from,pressed=nil,nil
		if start and shown~="" and (V(input.Position.X,input.Position.Y)-start).Magnitude<6 then
			c.click()
			shown=""
			c.draw()
		end
	end)
	view.MouseLeave:Connect(function() from,pressed=nil,nil end)
	view.InputChanged:Connect(function(input:InputObject)
		if input.UserInputType==Enum.UserInputType.MouseWheel then scale(if input.Position.Z>0 then 1.2 else 1/1.2); return end
		local start=from
		if not start or not centre then return end
		local now=V(input.Position.X,input.Position.Y)
		local size=sheet.AbsoluteSize
		centre-=V((now.X-start.X)/size.X,(now.Y-start.Y)/size.Y)
		from=now
		place()
	end)
	if aim then look(aim); aim=nil end
	-- Карточка задания, на значок которого нажали.
	for _,q in s.quests do
		if q.id~=shown then continue end
		local buttons:{Card.Button}={
			{text=if q==followed then "Отслеживается" else "Отследить",primary=q==followed,glyph="map",fn=function() c.click(); s.track=q.id; c.draw() end},
			{text="Подробнее в журнале",glyph="journal",fn=function() c.click(); quest=q.id; c.tab=2; c.draw() end},
			{text="Закрыть",glyph="arrow",fn=function() c.click(); shown=""; c.draw() end},
		}
		local wide=math.min(290,viewW-16)
		Card.draw(view,q,O(8,8),wide,viewH-16,buttons)
		for _,d in view:GetDescendants() do
			if d:IsA("GuiObject") and (d.Name=="QuestCard" or d:FindFirstAncestor("QuestCard")) then d.ZIndex+=60 end
		end
	end
	-- Карточка наводки на следующее сюжетное задание.
	local function small(key:string,color:Color3,over:string,title:string,sub:string,hint:string)
		if shown~=key then return end
		local wide=math.min(290,viewW-16)
		local card=W.frame(view,"QuestCard",O(8,8),O(wide,196),rgb(20,24,18))
		card.BackgroundTransparency=.06
		W.stroke(card,color,1.5)
		W.label(card,over,O(12,10),O(wide-24,16),12,color,W.mono)
		W.label(card,title,O(12,28),O(wide-24,24),18,W.paper,W.head).TextTruncate=Enum.TextTruncate.AtEnd
		W.label(card,sub,O(12,56),O(wide-24,20),15,W.sage,W.body)
		local hintH=W.tall(hint,14,wide-24)
		W.label(card,hint,O(12,80),O(wide-24,math.min(68,hintH)),14,W.dim).TextYAlignment=Enum.TextYAlignment.Top
		W.button(card,"Закрыть",O(12,150),O(wide-24,34),function() c.click(); shown=""; c.draw() end,false,"arrow")
		for _,d in view:GetDescendants() do
			if d:IsA("GuiObject") and (d.Name=="QuestCard" or d:FindFirstAncestor("QuestCard")) then d.ZIndex+=60 end
		end
	end
	for _,l in s.leads do small("lead:"..l.id,Card.MAIN,"СЛЕДУЮЩЕЕ ПО СЮЖЕТУ",l.title,"Поговорить: "..l.giverName,l.hint) end
	for _,n in s.stashes do small("stash:"..n.id,W.sage,"ЗАПИСЬ В КПК",n.title,"Тайник",n.hint) end
	-- Масштаб, список меток, координаты.
	local lx=if c.tall then 0 else viewW+10
	local ly=if c.tall then viewH+8 else 0
	local lw=if c.tall then w else listW
	W.button(area,"−",O(lx,ly),O(44,36),function() c.click(); scale(1/1.4) end)
	W.button(area,"+",O(lx+48,ly),O(44,36),function() c.click(); scale(1.4) end)
	local region=Art.regions[tostring(player:GetAttribute("ZoneRegion") or "")]
	local rowsY=ly+44
	local rows=c.scroll(area,"Pins",O(lx,rowsY),O(lw,if c.tall then h-rowsY else h-44-(if c.compact then 0 else 92)))
	local down=0
	local function group(name:string,color:Color3,fits:(Pin)->boolean)
		local head=false
		for _,pin in list do
			if pin.extra or not fits(pin) then continue end -- в списке только ближайшее место, на карте все
			if not head then
				head=true
				header(rows,name,color,down,lw-8)
				down+=24
			end
			local b=W.button(rows,pin.text,O(0,down),O(lw-8,38),function()
				c.click()
				if pin.quest then shown=pin.quest.id; aim=pin.at; c.draw() elseif pin.lead then shown="lead:"..pin.lead.id; aim=pin.at; c.draw() elseif pin.note then shown="stash:"..pin.note.id; aim=pin.at; c.draw() else look(pin.at) end
			end,pin.quest~=nil and pin.quest==followed,pin.glyph)
			mark(b,pin.color)
			down+=42
		end
		if head then down+=6 end
	end
	group("СЛЕДУЮЩЕЕ ПО СЮЖЕТУ",Card.MAIN,function(pin) return pin.lead~=nil end)
	group("ОСНОВНЫЕ",Card.MAIN,function(pin) return pin.quest~=nil and pin.quest.story end)
	group("ПОБОЧНЫЕ",Card.SIDE,function(pin) return pin.quest~=nil and not pin.quest.story end)
	group("ТАЙНИКИ",W.sage,function(pin) return pin.note~=nil end)
	group("МЕТКИ",W.dim,function(pin) return pin.quest==nil and pin.lead==nil and pin.note==nil end)
	c.fit(rows,down)
	if not at then W.label(rows,"Под землёй сигнала нет.",O(2,down),O(lw-10,40),14,W.dim) end
	if not c.compact then
		W.label(area,"МЕСТО",O(lx,h-86),O(lw,16),12,W.dim,W.mono)
		W.label(area,if region then region.name else "Окраина",O(lx,h-70),O(lw,24),17,W.paper,W.head)
		local char=player.Character
		local pos=if char then char:GetPivot().Position else Vector3.zero
		W.label(area,string.format("X %04d\nY %04d",pos.X+1000,2000-pos.Z),O(lx,h-42),O(lw,38),13,W.sage,W.mono)
	end
end
-- Список записей и открытая запись рядом (или под ним на вертикальном экране).
type Entry={text:string,glyph:string,on:boolean,fn:()->(),group:string?,color:Color3?,badge:string?}
local function split(area:Frame,c:Types.Ctx,w:number,h:number,name:string,entries:{Entry}):(ScrollingFrame,number)
	local listW=if c.tall then w else math.floor(w*(if c.compact then .38 else .34))
	local full,last=0,nil::string?
	for _,e in entries do
		full+=42
		if e.group and e.group~=last then full+=if last then 32 else 24 end
		last=e.group or last
	end
	local listH=if c.tall then math.min(full+4,h*.36) else h
	local list=c.scroll(area,name.."List",O(0,0),O(listW,listH))
	local y=0
	last=nil
	for _,e in entries do
		if e.group and e.group~=last then
			if last then y+=8 end
			last=e.group
			header(list,e.group,e.color or W.dim,y,listW-10)
			y+=24
		end
		local b=W.button(list,e.text,O(0,y),O(listW-10,38),function() c.click(); e.fn() end,e.on,e.glyph)
		y+=42
		if e.color then mark(b,e.color) end
		local caption=b:FindFirstChild("Caption")
		if caption and caption:IsA("TextLabel") then
			caption.TextTruncate=Enum.TextTruncate.AtEnd
			if e.badge then caption.Size-=O(24,0) end
		end
		if e.badge then W.glyph(b,e.badge,U(1,-26,.5,-8),16,W.paper) end
	end
	c.fit(list,full)
	if c.tall then
		W.frame(area,"Rule",O(0,listH+5),O(w,1),W.key)
		return c.scroll(area,name.."Text",O(0,listH+12),O(w,h-listH-12)),w-14
	end
	W.frame(area,"Rule",O(listW+4,0),O(1,h),W.key)
	return c.scroll(area,name.."Text",O(listW+16,0),O(w-listW-16,h)),w-listW-32
end
local function writer(page:ScrollingFrame,room:number):((string,number,Color3,Enum.Font?)->(),()->number,(number)->())
	local y=0
	return function(str:string,px:number,color:Color3,font:Enum.Font?)
		local high=W.tall(str,px,room)
		W.label(page,str,O(0,y),O(room,high),px,color,font).TextYAlignment=Enum.TextYAlignment.Top
		y+=high+5
	end,function() return y end,function(n:number) y+=n end
end
local function drawJournal(area:Frame,c:Types.Ctx,w:number,h:number)
	local s=c.s
	if s.preview and s.accepted and #s.quests==0 then
		s.quests={{id="preview",title="Пропавший дозор",text="Дозор ушёл к вышке у насыпи и не вернулся.",story=true,ready=false,giver="Седой",reward="",steps={{text="Проверить вышку",current=0,required=1,done=false}}}}
	end
	local followed=Card.focus(s)
	local open=followed
	local openLead:any=nil
	for _,q in s.quests do if q.id==quest then open=q end end
	for _,l in s.leads do if "lead:"..l.id==quest then open=nil; openLead=l end end
	if open==nil and openLead==nil and #s.leads>0 then openLead=s.leads[1] end
	local signal=s.signal -- что стало с сигналом: остаётся в журнале после выбора стороны
	if signal and quest=="signal" then open=nil; openLead=nil end
	local entries:{Entry}={}
	for _,l in s.leads do
		table.insert(entries,{text=l.title,glyph="chat",group="СЛЕДУЮЩЕЕ ПО СЮЖЕТУ",color=Card.MAIN,badge="map",on=openLead==l,fn=function() quest="lead:"..l.id; c.ask(""); c.draw() end})
	end
	for _,q in s.quests do
		table.insert(entries,{text=q.title,glyph=Card.symbol(q),group=if q.story then "ОСНОВНЫЕ" else "ПОБОЧНЫЕ",color=Card.tint(q),
			badge=if q.ready then "chat" elseif q==followed then "map" else nil,on=q==open,fn=function() quest=q.id; c.ask(""); c.draw() end})
	end
	if signal then
		table.insert(entries,{text="Сигнал: "..signal.title,glyph="emission",group="ИСТОРИЯ",on=quest=="signal",fn=function() quest="signal"; c.ask(""); c.draw() end})
	end
	if s.ending then
		table.insert(entries,{text="Итог: "..(endingNames[s.ending] or "история завершена"),glyph="emission",group="ИСТОРИЯ",on=false,fn=function() c.show("Ending") end})
	end
	local page,room=split(area,c,w,h,"Journal",entries)
	local add,where,gap=writer(page,room)
	if signal and quest=="signal" then
		add(signal.title,20,W.brass,W.head)
		add("Судьба сигнала",14,W.dim)
		gap(2)
		add(signal.text,15,W.paper)
		c.fit(page,where())
		return
	end
	if openLead then
		add("СЛЕДУЮЩЕЕ ПО СЮЖЕТУ",12,Card.MAIN,W.mono)
		add(openLead.title,20,Card.MAIN,W.head)
		add("Обратиться к: "..openLead.giverName,15,W.sage)
		gap(4)
		add(openLead.hint,15,W.paper)
		if openLead.at then
			gap(10)
			W.button(page,"Показать на карте",O(0,where()),O(math.min(room,220),36),function()
				c.click()
				shown="lead:"..openLead.id
				zoom=math.max(zoom,2.2)
				aim=Art.project(openLead.at.X,openLead.at.Z)
				c.tab=1
				c.draw()
			end,true,"map")
			gap(44)
		end
		add("Выполнено заданий: "..s.finished,13,W.dim,W.mono)
		c.fit(page,where())
		return
	end
	if not open then
		add("Активных заданий нет",19,W.paper,W.head)
		add("Поговорите с торговцами и жителями лагерей: работа в Зоне есть всегда.",15,W.dim)
		add("Выполнено заданий: "..s.finished,14,W.sage,W.mono)
		c.fit(page,where())
		return
	end
	add(open.title,20,Card.tint(open),W.head)
	add(Card.kind(open).."  •  "..open.giver,14,W.dim)
	gap(2)
	add(open.text,15,W.paper)
	gap(6)
	for _,step in open.steps do
		local y=where()
		local done=step.done
		W.stroke(W.frame(page,"Box",O(2,y+4),O(11,11),if done then W.sage else W.ink),if done then W.sage else W.dim,1)
		local str=step.text..(if step.required>1 then "   "..step.current.." / "..step.required else "")
		local high=W.tall(str,15,room-26)
		W.label(page,str,O(24,y),O(room-26,high),15,if done then W.dim else W.paper).TextYAlignment=Enum.TextYAlignment.Top
		gap(high+5)
		if step.hint and not done then
			local tall=W.tall(step.hint,14,room-26)
			W.label(page,step.hint,O(24,where()),O(room-26,tall),14,W.sage).TextYAlignment=Enum.TextYAlignment.Top
			gap(tall+7)
		end
	end
	if open.ready then add("Всё сделано. Вернитесь: "..open.giver,15,W.sage) end
	-- За чем следит мини-карта и где это на карте.
	gap(6)
	local half=math.min(math.floor((room-8)/2),210)
	local at=where()
	W.button(page,if open==followed then "Отслеживается" else "Отследить",O(0,at),O(half,36),function() c.click(); s.track=open.id; c.draw() end,open==followed,"map")
	W.button(page,"На карте",O(half+8,at),O(half,36),function()
		c.click()
		local stand=Card.here() or Vector3.zero
		local spot=Card.places(open,Vector3.new(stand.X,0,stand.Z))[1]
		shown=open.id
		if spot then zoom=math.max(zoom,2.2); aim=Art.project(spot.at.X,spot.at.Z) end
		c.tab=1
		c.draw()
	end,false,"quest")
	gap(44)
	if open.reward~="" then
		gap(4)
		add("НАГРАДА",12,W.dim,W.mono)
		add(open.reward,15,W.brass)
	end
	for i,side in s.sideQuests do
		if side.id~=open.id then continue end
		local token="quest:"..side.id
		local sure=c.asked(token)
		gap(8)
		W.button(page,if sure then "Точно отказаться?" else "Отказаться от задания",O(0,where()),O(math.min(room,220),38),function()
			c.click()
			if sure then c.request("abandon",i) else c.ask(token) end
		end,sure)
		gap(42)
	end
	gap(6)
	add("Выполнено заданий: "..s.finished,13,W.dim,W.mono)
	c.fit(page,where())
end
local articles={
	{"Выброс","emission","После сигнала тревоги остаётся примерно полторы минуты. Бегите в укрытие: пока идёт тревога, ближние отмечены на мини-карте. Под землёй безопаснее, на открытой местности выброс смертелен."},
	{"Радиация","radiation","Треск счётчика предупреждает о фоне. Малая доза выходит сама за несколько минут, большая отнимает здоровье. Уйдите с пятна, затем примите антирад. Костюм с защитой от радиации копит дозу медленнее."},
	{"Аномалии","electric","Аномалию выдаёт дрожание воздуха, пар или искры. Бросьте болт [T]: он разрядит ловушку на несколько секунд, и этого хватит, чтобы проскочить. Электричество, жар и химия требуют разной защиты."},
	{"Артефакты","chemical","Артефакты рождаются рядом с аномалиями. С детектором в рюкзаке внизу мини-карты появляется уровень сигнала: чем он выше, тем ближе находка. Чтобы свойства работали, артефакт нужно положить в одну из пяти ячеек на поясе: в рюкзаке он не действует. Многие излучают, и пока такой на поясе, доза сама не выходит: снимайте его вовремя или носите рядом «Каплю», «Лунное стекло» либо «Пузырь»."},
	{"Раны","blood","Пули и когти вызывают кровотечение, и здоровье уходит, пока его не остановить. Бинт лучше всего закрывает рану, аптечка возвращает здоровье. Применение занимает время, поэтому сначала спрячьтесь."},
	{"Голод и жажда","food","Значок еды или воды желтеет, когда пора подкрепиться, и краснеет, когда организм уже сдаёт. Держите при себе хотя бы одну банку и флягу."},
	{"Добыча","money","Подойдите к телу и нажмите «Обыскать». У человека откроется окно: слева ваш рюкзак, справа его вещи. Берите нужное двойным нажатием или мышью, лишнее можно оставить там же. С мутанта шкура или клык сразу попадают в рюкзак. У крысы шкура есть всегда. Тела исчезают через три минуты."},
	{"Подмога","people","Бандиты на блокпосту ждут вас, а не чужие отряды: пока они на своём месте, бродяги с ними не связываются. В автопарк Крейн посылает своих людей: они возьмут ворота, но дома обыскивать вам. Тяжело одному — раньте бандита и отступайте в лагерь. Он побежит следом, а там его встретит охрана. Такое убийство засчитается вам."},
	{"Война за точки","shield","Группировки воюют за шесть точек: свалку, завод, промзону, Мёртвый лес, Затон и НИИ. На карте точка отмечена щитом цвета хозяина, красная рамка — её прямо сейчас занимают. Перебейте охрану врагов бродяг, подождите рядом сорок пять секунд, и точка перейдёт к бродягам: смена придёт сама."},
	{"Наступления","shield","Время от времени группировка собирает отряды и идёт отбивать чужую точку. О начале скажут по радио, место появится на карте. Вмешиваться не обязательно. Но если вы перебьёте кого-то у самой точки, та сторона, которой это помогло, запомнит: растут отношения и рейтинг. Кто чем владеет и сколько у кого людей, видно на странице «Зона»."},
	{"Ранги и рейтинг","skull","Рейтинг растёт за убитых врагов, сданные задания, артефакты, помощь в событиях и взятые точки. Рангов пять: новичок, опытный, ветеран, мастер, легенда Зоны. На странице «Рейтинг» двадцать лучших сталкеров. Они живут своей жизнью: ходят на охоту, торгуют и гибнут, и место погибшего занимает следующий. Убийство мирных очков не даёт."},
	{"События","emission","Сбросы припасов, сигналы бедствия, логова, упавшие вертолёты и всплески аномалий случаются сами. О каждом сообщают по радио, место видно на карте, а подробности и время — на странице «Зона». Можно пройти мимо. За помощь люди отдают вещи, а не деньги."},
	{"Ночь","chemical","Ночью мутанты видят и слышат дальше, а люди хуже: от патруля в темноте уйти проще, от стаи труднее. Фонарь [L] освещает дорогу, но с ним люди видят вас как днём. Прибор ночного видения [J] света не даёт: его продают на Затоне и у военных, заряда хватает на пять минут, а выключенный он заряжается сам. Кто долго бродит в поле, того находят псы. У горящего костра можно поспать до утра: раны затянутся, но есть и пить захочется сильнее. Не уснёте, если рядом враги, течёт кровь или идёт выброс."},
	{"Зверь и Зона","skull","Люди обходят аномалии стороной, а зверь в погоне дороги не разбирает: заманите его в разряд. Выброс убивает мутантов под открытым небом, и после него на земле остаются туши."},
	{"Вес","weight","До 50 кг вы идёте свободно, дальше шаг становится тяжёлым, а потом вы едва плетётесь. Лишнее продайте. Некоторые костюмы и артефакты прибавляют запас веса."},
	{"Оружие","wrench","Оружие и броня изнашиваются. Полоска под ячейкой показывает состояние. Починить вещь может торговец. Глушитель, прицел и магазин ставятся прямо из рюкзака: выберите оружие и нажмите нужную кнопку."},
	{"Проводники","map","В лагерях у костра стоят проводники: у бродяг, на Болотах, «Перекрёстке», «Агропроме», Янтаре и Затоне. За деньги доведут до лагеря, где вы уже были. Чем дальше, тем дороже. В дороге проходит несколько часов, есть и пить захочется сильнее. С раной, с перегрузом, под выброс и от погони не поведут."},
	{"Смерть","skull","После гибели рюкзак и часть денег остаются там, где вы упали. Надетое остаётся при вас. Место отмечено на карте, но рюкзак лежит только двадцать минут."},
}
local function drawInfo(area:Frame,c:Types.Ctx,w:number,h:number)
	local entries:{Entry}={}
	for i,a in articles do
		table.insert(entries,{text=a[1],glyph=a[2],on=i==article,fn=function() article=i; c.draw() end})
	end
	local page,room=split(area,c,w,h,"Info",entries)
	local a=articles[article]
	local add,where,gap=writer(page,room)
	W.glyph(page,a[2],O(0,0),40,W.brass)
	W.label(page,a[1],O(52,0),O(room-52,40),22,W.brass,W.head)
	gap(52)
	add(a[3],16,W.paper)
	if c.s.known then gap(8); add("Седой: проводник из деревни. Ищет дозор.",15,W.dim) end
	c.fit(page,where())
end
local attitudes:{[string]:{any}}={Friendly={"друзья",W.sage},Neutral={"нейтрально",W.dim},Hostile={"враги",W.red}}
local function drawPeople(area:Frame,c:Types.Ctx,w:number,h:number)
	local s=c.s
	local page=c.scroll(area,"People",O(0,0),O(w,h))
	local room=w-14
	local cols=if room>620 then 2 else 1
	local cw=math.floor((room-(cols-1)*10)/cols)
	local tops={0,0}
	for i,f in s.factions do
		local col=(i-1)%cols+1
		local held:{string}={}
		for _,p in s.points do
			if p.owner==f.id then table.insert(held,p.name..(if p.taker then " (идёт бой)" else "")) end
		end
		local about=if #held>0 then f.note.."\nДержат: "..table.concat(held,", ") else f.note
		local note=W.tall(about,13,cw-26)
		local high=58+note
		local card=W.frame(page,f.id,O((col-1)*(cw+10),tops[col]),O(cw,high),rgb(24,30,23))
		card.BackgroundTransparency=.25
		W.frame(card,"Colour",U(),U(0,4,1,0),f.color)
		W.label(card,f.name,O(14,4),O(cw-130,24),17,W.paper,W.head)
		local mood=attitudes[f.attitude] or attitudes.Neutral
		local value=W.label(card,(f.mood or mood[1] :: string).."  "..(if f.value>0 then "+" else "")..math.round(f.value),O(cw-126,4),O(118,24),14,mood[2])
		value.TextXAlignment=Enum.TextXAlignment.Right
		-- Шкала от −1000 до +1000 с нулём посередине.
		local track=W.frame(card,"Track",O(14,34),O(cw-28,5),rgb(8,10,8))
		local part=math.clamp(f.value/1000,-1,1)/2
		W.frame(track,"Level",U(if part<0 then .5+part else .5,0,0,0),U(math.abs(part),0,1,0),if part<0 then W.red else W.sage)
		W.frame(track,"Zero",U(.5,0,0,-2),O(1,9),W.dim)
		W.label(card,about,O(14,46),O(cw-26,note),13,W.dim).TextYAlignment=Enum.TextYAlignment.Top
		tops[col]+=high+8
	end
	if #s.factions==0 then W.label(page,"Сведений пока нет.",O(0,0),O(room,24),15,W.dim) end
	c.fit(page,math.max(tops[1],tops[2]))
end
local function sideName(id:string):(string,Color3)
	local def=Factions.get(id)
	return if def then def.name else id,if def then def.color else W.dim
end
local function left(endsAt:number):string
	-- страница не перерисовывается каждую секунду, поэтому минуты
	return string.format("%d мин",math.max(1,math.ceil((endsAt-workspace:GetServerTimeNow())/60)))
end
-- Что происходит в Зоне: события, расклад сил, эфир.
local function drawZone(area:Frame,c:Types.Ctx,w:number,h:number)
	local s=c.s
	local wide=not c.tall
	local leftW=if wide then math.floor(w*.5) else w
	local topH=if wide then h else math.floor(h*.55)
	local page=c.scroll(area,"Events",O(0,0),O(leftW-6,topH))
	local room=leftW-22
	local y=0
	header(page,"СЕЙЧАС В ЗОНЕ",W.brass,y,room)
	y+=28
	local now=workspace:GetServerTimeNow()
	local some=false
	for _,e in s.events do
		if e.endsAt<=now then continue end
		some=true
		local note=W.tall(e.text,14,room-48)
		local card=W.frame(page,"Event",O(0,y),O(room,34+note),rgb(24,30,23))
		card.BackgroundTransparency=.25
		local color=if e.danger then W.red else W.brass
		W.frame(card,"Side",U(),U(0,3,1,0),color)
		W.glyph(card,e.glyph,O(12,8),22,color)
		W.label(card,e.title,O(42,4),O(room-110,22),16,W.paper,W.head).TextTruncate=Enum.TextTruncate.AtEnd
		local clock=W.label(card,left(e.endsAt),O(room-64,5),O(54,20),14,W.brass,W.mono)
		clock.TextXAlignment=Enum.TextXAlignment.Right
		W.label(card,e.text,O(42,26),O(room-48,note),14,W.dim).TextYAlignment=Enum.TextYAlignment.Top
		-- на место события ведёт карта
		if e.x and e.z then
			local go=Instance.new("TextButton")
			go.Name="Go"
			go.Text=""
			go.BackgroundTransparency=1
			go.Size=U(1,0,1,0)
			go.Parent=card
			local spot=Art.project(e.x,e.z)
			go.Activated:Connect(function() c.click(); centre=spot; zoom=math.max(zoom,2.4); c.tab=1; c.draw() end)
		end
		y+=40+note
	end
	if not some then W.label(page,"Пока тихо. О событиях сообщают по радио.",O(0,y),O(room,22),14,W.dim); y+=28 end
	y+=6
	header(page,"РАССТАНОВКА СИЛ",W.brass,y,room)
	y+=28
	local most=1
	for _,f in s.sides do most=math.max(most,f.points) end
	for _,f in s.sides do
		local name,color=sideName(f.id)
		W.label(page,name,O(0,y),O(room*.4,20),15,W.paper,W.head).TextTruncate=Enum.TextTruncate.AtEnd
		local bar=W.frame(page,"Bar",O(room*.4,y+7),O(room*.24,6),rgb(8,10,8))
		W.frame(bar,"Level",U(),U(f.points/most,0,1,0),color:Lerp(rgb(230,230,210),.15))
		local count=W.label(page,string.format("точек %d  бойцов %d",f.points,f.people),O(room*.66,y),O(room*.34,20),12,W.dim,W.mono)
		count.TextXAlignment=Enum.TextXAlignment.Right
		y+=22
	end
	y+=6
	for _,p in s.points do
		local name=sideName(p.owner)
		W.glyph(page,"shield",O(0,y+1),15,p.color)
		W.label(page,p.name,O(22,y),O(room*.5-22,18),14,W.paper).TextTruncate=Enum.TextTruncate.AtEnd
		local who=W.label(page,if p.taker then name..", занимают: "..p.taker else name,O(room*.5,y),O(room*.5,18),13,if p.taker then W.red else W.dim)
		who.TextXAlignment=Enum.TextXAlignment.Right
		who.TextTruncate=Enum.TextTruncate.AtEnd
		y+=20
	end
	c.fit(page,y+6)
	if wide then W.frame(area,"Rule",O(leftW,0),O(1,h),W.key) end
	local radio=c.scroll(area,"Radio",if wide then O(leftW+12,0) else O(0,topH+8),if wide then O(w-leftW-12,h) else O(w,h-topH-8))
	local lineW=(if wide then w-leftW-12 else w)-16
	header(radio,"ЭФИР",W.brass,0,lineW)
	local ry=28
	for i,n in s.news do
		local high=W.tall(n.text,14,lineW-52)
		W.label(radio,string.format("%02d:%02d",math.floor(n.hour),math.floor(n.hour%1*60)),O(0,ry),O(46,18),13,W.sage,W.mono)
		W.label(radio,n.text,O(52,ry),O(lineW-52,high),14,if i==1 then W.paper else W.dim).TextYAlignment=Enum.TextYAlignment.Top
		ry+=high+8
	end
	if #s.news==0 then W.label(radio,"Эфир молчит.",O(0,ry),O(lineW,20),14,W.dim); ry+=24 end
	c.fit(radio,ry)
end
-- Рейтинг сталкеров: ваш ранг, двадцать лучших и те, кого больше нет.
local function drawLadder(area:Frame,c:Types.Ctx,w:number,h:number)
	local v=c.s.ladder
	if not v then W.label(area,"Сведений пока нет.",O(0,0),O(w,24),15,W.dim); return end
	local wide=not c.tall
	local mineW=if wide then math.floor(w*.36) else w
	local mineH=if wide then h else math.floor(h*.42)
	local mine=c.scroll(area,"Mine",O(0,0),O(mineW-6,mineH))
	local room=mineW-22
	local rank=Ranks.of(v.score)
	local ahead=Ranks.next(v.score)
	W.label(mine,"МЕЧЕНЫЙ",O(0,0),O(room,18),13,W.sage,W.mono)
	W.label(mine,rank.name,O(0,18),O(room,30),24,W.brass,W.head)
	W.label(mine,string.format("Рейтинг %d.  Место %d из %d",v.score,v.place,v.total),O(0,50),O(room,20),15,W.paper)
	local track=W.frame(mine,"Track",O(0,76),O(room,7),rgb(8,10,8))
	W.frame(track,"Level",U(),U(if ahead then math.clamp((v.score-rank.from)/(ahead.from-rank.from),0,1) else 1,0,1,0),W.brass)
	W.label(mine,if ahead then string.format("До ранга «%s»: %d",ahead.name,ahead.from-v.score) else "Выше ранга в Зоне нет",O(0,87),O(room,18),13,W.dim)
	local y=118
	header(mine,"НЕ ВЕРНУЛИСЬ",W.dim,y,room)
	y+=28
	for _,g in v.graves do
		local side=sideName(g.faction)
		W.label(mine,g.name,O(0,y),O(room,18),14,W.paper).TextTruncate=Enum.TextTruncate.AtEnd
		W.label(mine,string.format("«%s», место %d%s",side,g.place,if g.killer then ". Убил: "..g.killer else ""),O(0,y+17),O(room,16),12,W.dim).TextTruncate=Enum.TextTruncate.AtEnd
		y+=38
	end
	if #v.graves==0 then W.label(mine,"Пока все живы.",O(0,y),O(room,18),14,W.dim); y+=22 end
	c.fit(mine,y)
	if wide then W.frame(area,"Rule",O(mineW,0),O(1,h),W.key) end
	local list=c.scroll(area,"Top",if wide then O(mineW+12,0) else O(0,mineH+8),if wide then O(w-mineW-12,h) else O(w,h-mineH-8))
	local tw=(if wide then w-mineW-12 else w)-16
	header(list,"ДВАДЦАТЬ ЛУЧШИХ СТАЛКЕРОВ",W.brass,0,tw)
	local ty=28
	local function row(place:number,name:string,faction:string,score:number,you:boolean)
		local line=W.frame(list,"Row",O(0,ty),O(tw,24),if you then rgb(70,58,28) else rgb(24,30,23))
		line.BackgroundTransparency=if you then .1 elseif place%2==0 then .45 else 1
		local side,color=sideName(faction)
		W.label(line,tostring(place),O(4,2),O(26,20),14,if place<=3 then W.brass else W.dim,W.mono)
		W.frame(line,"Side",O(34,5),O(3,14),color)
		W.label(line,name,O(44,2),O(tw*.42-44,20),15,if you then W.brass else W.paper,W.head).TextTruncate=Enum.TextTruncate.AtEnd
		W.label(line,side,O(tw*.42,2),O(tw*.24,20),13,W.dim).TextTruncate=Enum.TextTruncate.AtEnd
		W.label(line,(Ranks.of(score)).name,O(tw*.66,2),O(tw*.2,20),13,W.dim).TextTruncate=Enum.TextTruncate.AtEnd
		W.label(line,tostring(score),O(tw*.86,2),O(tw*.14-6,20),14,W.paper,W.mono).TextXAlignment=Enum.TextXAlignment.Right
		ty+=25
	end
	for _,r in v.rows do row(r.place,r.name,r.faction,r.score,r.you) end
	if v.place>#v.rows then
		W.label(list,"…",O(4,ty-4),O(26,18),14,W.dim)
		ty+=16
		row(v.place,"Меченый","Drifters",v.score,true)
	end
	c.fit(list,ty)
end
local function draw(body:Frame,c:Types.Ctx)
	local w,h=c.size.X,c.size.Y
	local high=if c.compact then 36 else 32
	local each=math.floor(w/#tabs)
	for i,t in tabs do
		local on=c.tab==i
		local b=Instance.new("ImageButton")
		b.Name="Tab"..i
		b.BackgroundTransparency=1
		b.AutoButtonColor=false
		b.Image=Art.tab
		b.ScaleType=Enum.ScaleType.Slice
		b.SliceCenter=Rect.new(20,20,300,48)
		b.SliceScale=.5
		b.ImageColor3=if on then rgb(255,226,160) else rgb(150,160,140)
		b.Position=O((i-1)*each,0)
		b.Size=O(each-4,high)
		b.Parent=body
		local tint=if on then W.brass else W.dim
		local short=each<96
		W.glyph(b,t[2],if short then U(.5,-10,.5,-10) else U(0,10,.5,-9),if short then 20 else 18,tint)
		if not short then W.label(b,t[1],O(34,0),O(each-42,high),16,if on then W.paper else W.dim,W.head).TextTruncate=Enum.TextTruncate.AtEnd end
		b.Activated:Connect(function() c.click(); c.tab=i; c.draw() end)
	end
	W.frame(body,"Line",O(0,high+3),O(w-4,1),W.key)
	local area=W.box(body,"Screen",O(0,high+10),O(w,h-high-10))
	local pages={drawMap,drawJournal,drawZone,drawLadder,drawPeople,drawInfo}
	pages[c.tab](area,c,w,h-high-10)
end
return {draw=draw,tabs=tabs,opened=function() centre=nil end,select=function(id:string) quest=id; shown=id end}
