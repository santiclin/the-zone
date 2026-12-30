--!strict
-- Полевой HUD: мини-карта в корпусе прибора, табличка оружия с полосами, значки состояний, лента сообщений.
local W=require(script.Parent.Widgets)
local Art=require(script.Parent.Art)
local Data=require(script.Parent.MockData)
local Card=require(script.Parent.QuestCard)
local Keys=require(script.Parent.Keys)
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local player=game:GetService("Players").LocalPlayer
local U=UDim2.new
local O=UDim2.fromOffset
local V=Vector2.new
local rgb=Color3.fromRGB
local NEAR,FAR=190,420 -- сколько studs видно на мини-карте: обычной и раскрытой
local GROW=1.75 -- во сколько раз раскрытая больше
local function new(root:Frame,s:Data.State)
	local hud=W.box(root,"HUD",U(),U(1,0,1,0))
	local function group(name:string,size:Vector2,anchor:Vector2):(Frame,UIScale)
		local g=W.box(hud,name,U(),O(size.X,size.Y))
		g.AnchorPoint=anchor
		local scale=Instance.new("UIScale")
		scale.Parent=g
		return g,scale
	end

	-- Мини-карта -----------------------------------------------------------------
	local radar,radarScale=group("Radar",V(184,226),V(0,0))
	local face=W.frame(radar,"Face",O(18,18),O(148,148),rgb(13,17,13))
	Instance.new("UICorner",face).CornerRadius=UDim.new(1,0)
	-- CanvasGroup обрезает содержимое по скруглению, обычный Frame так не умеет.
	local lens=Instance.new("CanvasGroup")
	lens.Name="Lens"
	lens.BackgroundTransparency=1
	lens.ClipsDescendants=true
	lens.Size=U(1,0,1,0)
	lens.Parent=face
	Instance.new("UICorner",lens).CornerRadius=UDim.new(1,0)
	local ground=W.ground(lens,rgb(196,204,170))
	local span,wide,deep=NEAR,0,0
	local function zoom(to:number)
		span=to
		wide,deep=148*Art.ground.width/span,148*Art.ground.depth/span
		ground.Size=O(wide,deep)
	end
	zoom(NEAR)
	local lost=W.label(face,"НЕТ СИГНАЛА",U(0,0,1,-40),U(1,0,0,20),13,W.dim,W.head)
	lost.TextXAlignment=Enum.TextXAlignment.Center
	local pins=W.box(face,"Pins",U(),U(1,0,1,0))
	local arrow=W.glyph(face,"arrow",U(.5,-9,.5,-9),18,rgb(255,214,120))
	W.image(radar,"Case",Art.ring,U(),O(184,184))
	local north=W.label(radar,"С",O(82,14),O(20,18),15,W.brass,W.head)
	north.TextXAlignment=Enum.TextXAlignment.Center
	north.TextStrokeTransparency=.2
	local board=W.strip(radar,O(14,186),O(156,34))
	local place=W.label(board,"",U(0,8,0,2),U(1,-16,0,16),14,W.paper,W.head)
	place.TextXAlignment=Enum.TextXAlignment.Center
	place.TextTruncate=Enum.TextTruncate.AtEnd
	place.TextWrapped=false
	local hour=W.label(board,"",U(0,8,0,17),U(1,-16,0,14),12,W.brass,W.mono)
	hour.TextXAlignment=Enum.TextXAlignment.Center

	-- Детектор -------------------------------------------------------------------
	local detector,detectorScale=group("Detector",V(184,34),V(0,0))
	W.strip(detector,U(),U(1,0,1,0))
	W.glyph(detector,"bolt",O(10,8),18,W.brass)
	local level=W.bar(detector,O(36,14),O(136,7),W.brass)
	detector.Visible=false

	-- Шум и заметность: числа считает сервер (StealthService). Красная полоса: вас уже заметили.
	local sneak,sneakScale=group("Stealth",V(184,38),V(0,0))
	W.strip(sneak,U(),U(1,0,1,0))
	W.label(sneak,"ШУМ",O(10,3),O(66,16),13,W.paper,W.head)
	W.label(sneak,"ВИДНО",O(10,19),O(66,16),13,W.paper,W.head)
	local loudBar=W.bar(sneak,O(62,8),O(110,6),W.brass)
	local seenBar=W.bar(sneak,O(62,24),O(110,6),W.sage)
	local seenFill=(sneak:GetChildren()[#sneak:GetChildren()]:FindFirstChild("Level") :: Frame)
	sneak.Visible=false
	local loudNow,seenNow=0,0

	-- Оружие, здоровье и силы ----------------------------------------------------
	local gun,gunScale=group("Weapon",V(300,104),V(1,1))
	W.image(gun,"Case",Art.weapon,U(),U(1,0,1,0))
	local picture=W.image(gun,"Gun","",O(18,14),O(164,52))
	picture.ScaleType=Enum.ScaleType.Fit
	local empty=W.label(gun,"РУКИ СВОБОДНЫ",O(18,14),O(164,52),15,W.dim,W.head)
	empty.TextXAlignment=Enum.TextXAlignment.Center
	local wear=W.bar(gun,O(20,63),O(160,3),W.sage)
	local rounds=W.label(gun,"",O(200,15),O(86,32),30,W.paper,W.head)
	rounds.TextXAlignment=Enum.TextXAlignment.Center
	local reserve=W.label(gun,"",O(200,46),O(86,18),13,W.dim,W.body)
	reserve.TextXAlignment=Enum.TextXAlignment.Center
	local health=W.bar(gun,O(13,78),O(274,6),rgb(196,58,44))
	local stamina=W.bar(gun,O(13,90),O(274,4),rgb(116,158,190))

	-- Подсумок: болты, гранаты, стойка -------------------------------------------
	local pouch,pouchScale=group("Pouch",V(150,26),V(1,1))
	local stance=W.glyph(pouch,"stand",O(122,0),26,W.paper)
	local function counter(name:string,x:number):(ImageLabel,TextLabel)
		local g=W.glyph(pouch,name,O(x,4),18,W.paper)
		local l=W.label(pouch,"",O(x+22,3),O(34,20),16,W.paper,W.head)
		l.TextStrokeTransparency=.3
		return g,l
	end
	local boltIcon,boltCount=counter("bolt",0)
	local nadeIcon,nadeCount=counter("grenade",58)

	-- Лекарства с клавиш: сколько осталось и чем применить ------------------------
	local belt,beltScale=group("Quick",V(176,58),V(0,1))
	type Quick={action:string,ids:{string},icon:ImageLabel,count:TextLabel,key:TextLabel}
	local quicks:{Quick}={}
	for i,q in {{"Bandage","med_bandage"},{"Medkit","med_kit","med_kit_army"},{"Energy","drink_energy"}} do
		local back=W.image(belt,q[1],Art.slot,O((i-1)*60,0),O(56,56))
		back.ImageColor3=rgb(200,200,186)
		local icon=W.icon(back,q[2],O(8,6),O(42,42))
		local count=W.label(back,"0",O(22,36),O(30,18),17,W.paper,W.head)
		count.TextXAlignment=Enum.TextXAlignment.Right
		count.TextStrokeTransparency=.15
		local key=W.label(back,"",O(5,2),O(48,15),13,W.brass,W.head)
		key.TextStrokeTransparency=.15
		local ids:{string}={}
		for n=2,#q do table.insert(ids,q[n]) end
		quicks[i]={action=q[1],ids=ids,icon=icon,count=count,key=key}
	end
	local function supplies()
		for _,q in quicks do
			local n=0
			for _,item in s.bag do
				if item.id and table.find(q.ids,item.id) then n+=item.count or 1 end
			end
			q.count.Text=tostring(n)
			q.count.TextColor3=if n==0 then W.red else W.paper
			q.icon.ImageTransparency=if n==0 then .65 else 0
			q.key.Text=Keys.text(q.action)
		end
	end

	-- Значки состояний -----------------------------------------------------------
	local column,columnScale=group("Conditions",V(34,240),V(1,1))
	local list=Instance.new("UIListLayout")
	list.VerticalAlignment=Enum.VerticalAlignment.Bottom
	list.Padding=UDim.new(0,5)
	list.Parent=column
	local signs:{[string]:ImageLabel}={}
	local holders:{[string]:ImageLabel}={}
	for _,name in {"blood","radiation","food","water","weight","emission"} do
		local back=W.image(column,name,Art.slot,U(),O(34,34))
		back.ImageColor3=rgb(200,200,186)
		back.Visible=false
		holders[name]=back
		signs[name]=W.glyph(back,name,O(6,6),22,W.sage)
	end
	-- 0 нет, 1 терпимо, 2 плохо, 3 опасно
	local tones={rgb(150,190,96),rgb(232,190,70),rgb(222,66,44)}
	local function sign(name:string,grade:number)
		holders[name].Visible=grade>0
		if grade>0 then signs[name].ImageColor3=tones[grade] end
	end

	-- Текущее задание ------------------------------------------------------------
	local task_,taskScale=group("Objective",V(290,150),V(1,0))
	local mark=W.glyph(task_,"quest",O(268,4),20,W.brass)
	local goal=W.label(task_,"",O(0,0),O(260,24),17,W.brass,W.head)
	local step=W.label(task_,"",O(0,24),O(260,44),15,W.paper,W.body)
	local way=W.label(task_,"",O(0,46),O(260,20),14,W.sage,W.body) -- куда идти: расстояние и сторона света
	local tip=W.label(task_,"",O(0,66),O(260,76),14,W.paper,W.body)
	tip.TextYAlignment=Enum.TextYAlignment.Top
	tip.TextWrapped=true
	for _,l in {goal,step,way,tip} do
		l.TextXAlignment=Enum.TextXAlignment.Right
		l.TextStrokeTransparency=.35
	end
	step.TextYAlignment=Enum.TextYAlignment.Top

	-- Лента сообщений ------------------------------------------------------------
	local feed,feedScale=group("Feed",V(360,150),V(0,1))
	type Line={row:Frame,text:TextLabel,icon:ImageLabel,fade:number}
	local lines:{Line}={}
	local said=""
	local function push(text:string)
		local row=W.frame(feed,"Message",U(0,0,1,-30),U(1,0,0,28),W.ink)
		row.BackgroundTransparency=.35
		local fade=Instance.new("UIGradient")
		fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.55,.25),NumberSequenceKeypoint.new(1,1)})
		fade.Parent=row
		local lower=text:lower()
		local alarm=text:find("ыброс") or text:find("ЫБРОС")
		local g=W.glyph(row,if alarm then "emission" elseif lower:find("задани") or lower:find("цель") then "quest" elseif lower:find("₽") then "money" else "info",O(6,5),18,if alarm then W.red else W.brass)
		local l=W.label(row,text,O(32,0),U(1,-36,1,0),15,W.paper,W.body)
		l.TextStrokeTransparency=.45
		local height=math.max(28,W.tall(text,15,320)+8)
		row.Size=U(1,0,0,height)
		table.insert(lines,1,{row=row,text=l,icon=g,fade=os.clock()+math.max(6,s.hold)})
		s.hold=0
		if #lines>4 then lines[5].row:Destroy(); table.remove(lines,5) end
		local y=0
		for _,line in lines do
			y+=line.row.Size.Y.Offset+3
			line.row.Position=U(0,0,1,-y)
		end
	end
	local function age()
		for i=#lines,1,-1 do
			local line=lines[i]
			local t=math.clamp((os.clock()-line.fade)/1.2,0,1)
			line.row.BackgroundTransparency=.35+.65*t
			line.text.TextTransparency=t
			line.text.TextStrokeTransparency=.45+.55*t
			line.icon.ImageTransparency=t
			if t>=1 then line.row:Destroy(); table.remove(lines,i) end
		end
	end

	-- Выброс ---------------------------------------------------------------------
	local alarm,alarmScale=group("Alarm",V(340,46),V(.5,0))
	W.strip(alarm,U(),U(1,0,1,0)).ImageColor3=rgb(255,150,120)
	W.glyph(alarm,"emission",O(14,11),24,rgb(255,214,150))
	local alarmText=W.label(alarm,"",O(46,0),U(1,-60,1,0),20,rgb(255,232,200),W.head)
	alarm.Visible=false

	-- Прицел, подсказка, применение ----------------------------------------------
	local cross=W.box(hud,"Focus",U(),O(30,30))
	cross.AnchorPoint=V(.5,.5)
	local lines:{{at:Vector2,way:Vector2,line:Frame}}={}
	for _,b in {{14,0,2,8,0,-1},{14,22,2,8,0,1},{0,14,8,2,-1,0},{22,14,8,2,1,0},{14,14,2,2,0,0}} do
		local line=W.frame(cross,"Line",O(b[1],b[2]),O(b[3],b[4]),rgb(226,226,206))
		line.BackgroundTransparency=.25
		table.insert(lines,{at=V(b[1],b[2]),way=V(b[5],b[6]),line=line})
	end
	-- Перекрестие расходится от выстрелов и ходьбы, gap в пикселях.
	local parted=0
	local function spread(gap:number)
		gap=math.round(gap)
		if gap==parted then return end
		parted=gap
		for _,l in lines do
			local p=l.at+l.way*gap
			l.line.Position=O(p.X,p.Y)
		end
	end
	local hint,hintScale=group("Prompt",V(320,34),V(.5,0))
	local hintBack=W.strip(hint,U(),U(1,0,1,0))
	local cap=W.frame(hintBack,"Key",O(8,6),O(22,22),rgb(224,216,188))
	Instance.new("UICorner",cap).CornerRadius=UDim.new(0,3)
	local letter=W.label(cap,"F",U(),U(1,0,1,0),16,W.ink,W.head)
	letter.TextXAlignment=Enum.TextXAlignment.Center
	local text=W.label(hintBack,"",O(38,0),U(1,-48,1,0),16,W.paper,W.body)
	hint.Visible=false
	local progress,progressScale=group("UseProgress",V(220,16),V(.5,0))
	W.frame(progress,"Back",U(),U(1,0,1,0),W.ink).BackgroundTransparency=.3
	local fill=W.bar(progress,O(4,5),O(212,6),W.sage)
	progress.Visible=false
	-- Удержание кнопки: обыскать, сесть у костра, включить пульт.
	local grip,gripScale=group("HoldProgress",V(300,30),V(.5,0))
	W.frame(grip,"Back",U(),U(1,0,1,0),W.ink).BackgroundTransparency=.2
	W.stroke(grip,W.brass,1)
	local gripFill=W.bar(grip,O(8,8),O(220,14),W.brass)
	local gripLeft=W.label(grip,"",O(236,0),O(58,30),16,W.paper,W.mono)
	grip.Visible=false
	local function hold(value:number?,left:number)
		grip.Visible=value~=nil
		if value then
			gripFill(value)
			gripLeft.Text=if value>=1 then "готово" else string.format("%.1f с",left)
		end
	end

	-- Полосы вокруг прицела показывают, откуда пришёл урон ------------------------
	type Mark={pivot:Frame,bar:Frame,life:number,source:Vector3?}
	local marks:{Mark}={}
	for i=1,4 do
		local pivot=W.box(hud,"Hit",U(),O(190,190))
		pivot.AnchorPoint=V(.5,.5)
		pivot.Visible=false
		pivot.Rotation=(i-1)*90
		local bar=W.frame(pivot,"Bar",U(.5,-32,0,0),O(64,7),rgb(214,66,48))
		local taper=Instance.new("UIGradient")
		taper.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,1)})
		taper.Parent=bar
		marks[i]={pivot=pivot,bar=bar,life=0,source=nil}
	end
	local function hurt(source:Vector3?)
		if not source then
			for i,m in marks do
				m.life=1
				m.source=nil
				m.pivot.Rotation=(i-1)*90
			end
			return
		end
		local pick=marks[1]
		for _,m in marks do
			if m.life>0 and m.source and (m.source-source).Magnitude<4 then pick=m; break end
			if m.life<pick.life then pick=m end
		end
		pick.life=1
		pick.source=source
	end
	local blind=false
	local function track(camera:Camera,dt:number)
		for _,m in marks do
			m.life=math.max(0,m.life-dt/1.2)
			m.pivot.Visible=m.life>0
			if m.life>0 then
				m.bar.BackgroundTransparency=1-.9*m.life
				if m.source then
					local offset=camera.CFrame:PointToObjectSpace(m.source)
					m.pivot.Rotation=math.deg(math.atan2(offset.X,-offset.Z))
				end
			end
		end
		if not hud.Visible then return end
		local pos,look=camera.CFrame.Position,camera.CFrame.LookVector
		blind=pos.Y<-30
		lens.Visible=not blind -- под землёй снимка нет, но направление на цель видно
		lost.Visible=blind
		local at=Art.project(pos.X,pos.Z)
		ground.Position=O(74-at.X*wide,74-at.Y*deep)
		arrow.Rotation=math.deg(math.atan2(look.X,-look.Z))
	end

	-- Метки на мини-карте: событие, потерянный рюкзак, собеседники рядом ----------
	local Collection=game:GetService("CollectionService")
	local pool:{ImageLabel}={}
	-- Ближайшее место, где выполняется отслеживаемое задание (или наводка на следующий сюжетный квест).
	local function target():(Vector3?,number,string)
		local quest,from=Card.focus(s),Card.here()
		if not from then return nil,0,"" end
		if quest then
			local spot=Card.places(quest,from)[1]
			if not spot then return nil,0,"" end
			local far,side=Card.way(from,spot.at)
			return spot.at,far,side
		end
		local lead=s.leads[1]
		if lead and lead.at then
			local far,side=Card.way(from,lead.at)
			return lead.at,far,side
		end
		return nil,0,""
	end
	-- Значки всех взятых заданий. На каждый можно нажать: откроется карточка.
	type Spot={button:ImageButton,glyph:ImageLabel,edge:UIStroke,corner:UICorner,quest:string,at:Vector2}
	local spots:{Spot}={}
	local picked="" -- чья карточка открыта
	local expanded=false
	local showCard=function() end
	local onPoint:()->()=function() end
	local function tap(index:number)
		if not expanded then onPoint(); if not expanded then return end end
		-- под одним значком может лежать несколько заданий: повторное нажатие берёт следующее
		local here_:{string}={}
		for _,m in spots do
			if m.button.Visible and (m.at-spots[index].at).Magnitude<.07 and not table.find(here_,m.quest) then table.insert(here_,m.quest) end
		end
		table.sort(here_)
		local now=table.find(here_,picked)
		picked=if now then here_[now%#here_+1] else spots[index].quest
		showCard()
	end
	local function questPins(from:Vector3)
		local used=0
		local followed=Card.focus(s)
		local function put(q:Data.Quest,place_:Card.Place)
			local d=V(place_.at.X-from.X,place_.at.Z-from.Z)/span
			local r=d.Magnitude
			if r>.45 then
				if not place_.first then return end -- у края карты стоит только ближайшее место
				d*=.45/r
			end
			used+=1
			local mine=used
			if used>#spots then
				local b=Instance.new("ImageButton")
				b.Name="QuestPin"
				b.AutoButtonColor=false
				b.AnchorPoint=V(.5,.5)
				b.BackgroundColor3=rgb(14,16,12)
				b.BackgroundTransparency=.25
				b.BorderSizePixel=0
				b.Selectable=false
				b.Parent=pins
				local g=W.glyph(b,"quest",U(.13,0,.13,0),14,W.brass)
				g.Size=U(.74,0,.74,0)
				local corner=Instance.new("UICorner")
				corner.Parent=b
				table.insert(spots,{button=b,glyph=g,edge=W.stroke(b,W.brass,1),corner=corner,quest=q.id,at=d})
				b.Activated:Connect(function() tap(mine) end)
			end
			local m=spots[used]
			local main=q==followed
			m.quest,m.at=q.id,d
			Art.glyph(m.glyph,place_.glyph)
			local chosen=main or picked==q.id and expanded
			Card.shape(m.button,m.corner,m.glyph,m.edge,q,if main then 21 else 16,chosen)
			m.edge.Thickness=if chosen then 1.6 else 1
			m.button.ZIndex=if main then 6 elseif place_.first then 5 else 4
			m.glyph.ZIndex=m.button.ZIndex
			m.button.Position=U(.5+d.X,0,.5+d.Y,0)
			m.button.Visible=true
		end
		for _,q in s.quests do
			for _,p in Card.places(q,from) do put(q,p) end
		end
		for i=used+1,#spots do spots[i].button.Visible=false end
	end
	local function radarPins()
		local cam=workspace.CurrentCamera
		if not cam then return end
		local from=cam.CFrame.Position
		local used=0
		questPins(from)
		local function put(at:Vector3,name:string,color:Color3,clampEdge:boolean)
			local d=V(at.X-from.X,at.Z-from.Z)/span
			if blind then return end
			local r=d.Magnitude
			if r>.45 then
				if not clampEdge then return end
				d*=.45/r
			end
			used+=1
			if used>#pool then
				local fresh=W.glyph(pins,name,U(),14,color)
				fresh.AnchorPoint=V(.5,.5)
				table.insert(pool,fresh)
			end
			local pin=pool[used]
			Art.glyph(pin,name)
			pin.ImageColor3=color
			pin.Position=U(.5+d.X,0,.5+d.Y,0)
			pin.Visible=true
		end
		for _,tag in {"Zone_Trader","Zone_QuestGiver"} do
			for _,npc in Collection:GetTagged(tag) do
				if npc:IsA("PVInstance") and npc:IsDescendantOf(workspace) then put(npc:GetPivot().Position,if tag=="Zone_Trader" then "money" else "chat",W.brass,false) end
			end
		end
		for _,shelter in Collection:GetTagged("Zone_BlowoutShelter") do
			if (s.eventPhase=="Warning" or s.eventPhase=="Active") and shelter:IsA("PVInstance") and shelter:IsDescendantOf(workspace) then put(shelter:GetPivot().Position,"shelter",W.sage,false) end
		end
		if s.stash then put(s.stash,"stash",W.paper,true) end
		if Card.focus(s)==nil then
			for _,l in s.leads do
				if l.at then put(l.at,"quest",Card.MAIN,true) end
			end
		end
		for _,e in s.events do
			if e.x and e.z and e.endsAt>workspace:GetServerTimeNow() then put(Vector3.new(e.x,0,e.z),e.glyph,if e.danger then W.red else W.brass,true) end
		end
		for i=used+1,#pool do pool[i].Visible=false end
	end

	-- Раскрытая мини-карта: свободный курсор, крупные значки и карточка задания рядом.
	local lastCard=""
	local rim=Instance.new("TextButton") -- нажатие на саму карту раскрывает и закрывает её
	rim.Name="Open"
	rim.Text=""
	rim.AutoButtonColor=false
	rim.BackgroundTransparency=1
	rim.Selectable=false
	rim.Size=U(1,0,1,0)
	rim.ZIndex=1
	rim.Parent=pins
	rim.Activated:Connect(function()
		-- мимо значков: сначала закрывается карточка задания, следующим нажатием — сама карта
		if expanded and picked~="" then picked=""; showCard() else onPoint() end
	end)
	local tell=W.label(radar,"",O(-10,222),O(204,34),12,W.paper,W.body)
	tell.TextXAlignment=Enum.TextXAlignment.Center
	tell.TextYAlignment=Enum.TextYAlignment.Top
	tell.TextStrokeTransparency=.2
	tell.Visible=false
	local onJournal:(string)->()=function(_:string) end
	local function signature():string
		local out=picked..s.track
		for _,q in s.quests do if q.id==picked then for _,step in q.steps do out..=step.current end; out..=tostring(q.ready) end end
		return out
	end
	showCard=function()
		local old=hud:FindFirstChild("QuestCard")
		if old then old:Destroy() end
		lastCard=signature()
		if not expanded then return end
		for _,q in s.quests do
			if q.id~=picked then continue end
			local k=radarScale.Scale/GROW
			local card=W.box(hud,"QuestCard",O(math.floor(radar.Position.X.Offset+196*radarScale.Scale),radar.Position.Y.Offset),O(300,440))
			local size=Instance.new("UIScale")
			size.Scale=math.max(k*1.2,.85)
			size.Parent=card
			local main=Card.focus(s)==q
			Card.draw(card,q,O(0,0),300,math.min(440,math.floor(root.AbsoluteSize.Y/size.Scale)-30),{
				{text=if main then "Отслеживается" else "Отследить",primary=main,glyph="map",fn=function() s.track=q.id; showCard() end},
				{text="Открыть в КПК",glyph="journal",fn=function() onJournal(q.id) end},
			})
		end
	end
	local align=function() end
	local function point(on:boolean)
		if on==expanded then return end
		expanded=on
		zoom(if on then FAR else NEAR)
		tell.Visible=on
		tell.Text=if #s.quests>0 then "Нажмите на значок задания" else "Заданий пока нет"
		if on then
			local lead=Card.focus(s)
			picked=if lead then lead.id else ""
		end
		align()
		showCard()
		task.defer(function() if hud.Parent then radarPins() end end)
	end
	align=function()
		local cam=workspace.CurrentCamera
		if not cam then return end
		local size=root.AbsoluteSize
		local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
		local narrow=size.X<620
		local k=math.clamp(math.min(size.Y/720,size.X/1100),.62,1.5)
		if touch and not narrow then k=math.clamp(size.Y/700,.62,1.1) end
		for _,scale in {radarScale,detectorScale,sneakScale,gunScale,pouchScale,columnScale,taskScale,feedScale,beltScale,alarmScale,hintScale,progressScale,gripScale} do scale.Scale=k end
		if touch then
			-- На телефоне мелкие подписи нечитаемы: крупнее шрифт, меньше строк.
			for _,scale in {hintScale,feedScale,alarmScale,progressScale,gripScale} do scale.Scale=math.max(k,.85) end
		end
		if expanded then radarScale.Scale=math.min(k*GROW,size.Y*.8/226) end
		place.TextSize=if touch then 20 else 14
		place.Size=U(1,-16,0,if touch then 30 else 16)
		hour.Visible=not touch
		reserve.TextSize=if touch then 18 else 13
		local edge=math.floor(12*k)
		radar.Position=O(edge,edge)
		sneak.Position=O(edge,edge+226*k)
		detector.Position=O(edge,edge+268*k)
		if touch then
			-- Низ экрана занят пальцами, поэтому табличка стоит рядом с картой.
			gun.AnchorPoint=V(0,0)
			pouch.AnchorPoint=V(0,0)
			column.AnchorPoint=V(0,0)
			list.FillDirection=Enum.FillDirection.Horizontal
			column.Size=O(240,34)
			if narrow then
				gunScale.Scale=.5
				gun.Position=O(edge,edge+232*k)
				pouch.Position=O(edge,edge+232*k+58)
				column.Position=O(edge,edge+232*k+80)
				sneak.Position=O(edge,edge+232*k+106)
				detector.Position=O(edge,edge+274*k+106)
			else
				gun.Position=O(edge+190*k,edge)
				pouch.Position=O(edge+194*k,edge+110*k)
				column.Position=O(edge+190*k,edge+142*k)
			end
		else
			gun.AnchorPoint=V(1,1)
			pouch.AnchorPoint=V(1,1)
			column.AnchorPoint=V(1,1)
			list.FillDirection=Enum.FillDirection.Vertical
			column.Size=O(34,240)
			gun.Position=U(1,-edge,1,-edge)
			pouch.Position=U(1,-edge-4*k,1,-edge-110*k)
			column.Position=U(1,-edge,1,-edge-146*k)
		end
		task_.Visible=not touch
		task_.Position=U(1,-edge,0,edge)
		belt.Visible=not touch
		belt.Position=U(0,edge,1,-edge)
		feed.Position=if touch then U(0,edge,.72,0) else U(0,edge,1,-edge-64*k)
		alarm.Position=U(.5,0,0,edge)
		local center=cam.ViewportSize*.5-W.gui:GetGuiInset()-root.AbsolutePosition
		cross.Position=O(center.X,center.Y)
		hint.Position=O(center.X,center.Y+34*k)
		progress.Position=O(center.X,center.Y+76*k)
		grip.Position=O(center.X,center.Y+76*k)
		for _,m in marks do m.pivot.Position=O(center.X,center.Y) end
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() align() end)
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function() align() end)
	task.defer(function() align() end)

	local function signal(value:number)
		detector.Visible=value>0
		if value>0 then level(value) end
	end
	local function stealth(noise:number,sight:number,spotted:boolean,shown:boolean)
		sneak.Visible=shown and not expanded
		if not sneak.Visible then return end
		-- шум вскакивает сразу и опадает плавно
		loudNow=if noise>loudNow then noise else loudNow+(noise-loudNow)*.4
		seenNow+=(sight-seenNow)*.5
		loudBar(loudNow)
		seenBar(seenNow)
		seenFill.BackgroundColor3=if spotted then W.red else W.sage
	end
	local shownGun=""
	local ticks=0
	-- pose: "stand" | "crouch" | "run"; status: строка для ленты
	local function update(stats:{[string]:number},prompt:string,status:string,ads:boolean,pose:string,emission:string)
		health((stats["Здоровье"] or 0)/100)
		stamina((stats["Силы"] or 0)/100)
		local held=if s.equipped then s.weapon else ""
		if held~=shownGun then
			shownGun=held
			picture.Visible=held~="" and Art.gun(picture,held)
			empty.Visible=held==""
		end
		wear(s.gunCondition or 0)
		if held~="" and s.glMode and s.glAmmo then
			rounds.Text=tostring(s.glLoaded).."/1"
			rounds.TextColor3=if s.glLoaded==0 then W.red else W.brass
			reserve.Text="подств.  "..s.glReserve
		else
			rounds.Text=if held=="" or not s.magazine then "—" else (s.loaded or 0).."/"..s.magazine
			rounds.TextColor3=if s.magazine and (s.loaded or 0)<=s.magazine*.25 then W.red else W.paper
			local feed=s.feed
			local word,left=if feed then feed.tag else "запас",if feed then feed.count else s.reserve
			reserve.Text=if held=="" then "" elseif s.magazine then (if s.glAmmo then word.." "..left.."  [ГП:"..s.glLoaded.."]" else word.."  "..left) else "ближний бой"
		end
		boltIcon.Visible,boltCount.Text=s.bolts>0,if s.bolts>0 then tostring(s.bolts) else ""
		nadeIcon.Visible,nadeCount.Text=s.grenades>0,if s.grenades>0 then tostring(s.grenades) else ""
		Art.glyph(stance,pose)
		local food,water=stats["Еда"] or 100,stats["Вода"] or 100
		local function need(n:number):number return if n<8 then 3 elseif n<25 then 2 elseif n<45 then 1 else 0 end
		sign("food",need(food))
		sign("water",need(water))
		sign("blood",if s.bleeding>6 then 3 elseif s.bleeding>2.5 then 2 elseif s.bleeding>0 then 1 else 0)
		sign("radiation",if s.dose>500 then 3 elseif s.dose>150 then 2 elseif s.dose>20 then 1 else 0)
		sign("weight",if s.hardWeight>0 and s.weight>s.maxWeight then (if s.weight>(s.maxWeight+s.hardWeight)/2 then 3 else 2) elseif s.maxWeight>0 and s.weight>s.maxWeight*.9 then 1 else 0)
		sign("emission",if emission~="" then 3 else 0)
		alarm.Visible=emission~=""
		alarmText.Text=emission
		local quest=Card.focus(s)
		goal.Text,step.Text,tip.Text="","",""
		if quest then
			goal.Text=quest.title
			goal.TextColor3=Card.tint(quest)
			Art.glyph(mark,Card.symbol(quest))
			mark.ImageColor3=goal.TextColor3
			for _,q in quest.steps do
				if not q.done then step.Text=q.text..(if q.required>1 then "  "..q.current.."/"..q.required else ""); tip.Text=q.hint or ""; break end
			end
			if quest.ready or step.Text=="" then step.Text="Вернуться: "..quest.giver end
		elseif #s.leads>0 then
			local lead=s.leads[1]
			goal.Text=lead.title
			goal.TextColor3=Card.MAIN
			Art.glyph(mark,"chat")
			mark.ImageColor3=Card.MAIN
			step.Text="Поговорить: "..lead.giverName
			tip.Text=lead.hint
		end
		mark.Visible=quest~=nil or #s.leads>0
		local left=s.useEnds-os.clock()
		progress.Visible=left>0 and s.useTime>0 and not grip.Visible
		if progress.Visible then fill(1-left/s.useTime) end
		hint.Visible=prompt~=""
		if hint.Visible then
			local body,count=prompt:gsub("^%[Use%]%s*","")
			local input=UIS.PreferredInput
			cap.Visible=count>0 and input~=Enum.PreferredInput.Touch
			letter.Text=if input==Enum.PreferredInput.Gamepad then "▼" else Keys.text("Use")
			local keyWide=math.max(22,(utf8.len(letter.Text) or 1)*9+12)
			cap.Size=O(keyWide,22)
			text.Text=body
			local indent=if cap.Visible then keyWide+16 else 12
			text.Position=O(indent,0)
			local width=math.clamp((utf8.len(body) or 20)*9.6+indent+18,90,420)
			hint.Size=O(width,34)
		end
		cross.Visible=not ads
		if status~=said then
			said=status
			if status~="" then push(status) end
		end
		age()
		ticks+=1
		if ticks%5==0 then
			radarPins()
			supplies()
			if expanded and signature()~=lastCard then showCard() end
			local _,far,side=target()
			local lead=Card.focus(s)
			local ready=lead~=nil and lead.ready
			way.Text=if side=="" then "" elseif far<45 then "Это где-то рядом" else string.format(if ready then "Идти: %d м, %s" else "Ближайшее место: %d м, %s",math.round(far/10)*10,side)
			local high=if step.TextBounds.Y>20 then 40 else 20
			way.Position=O(0,24+high)
			tip.Position=O(0,24+high+(if way.Text=="" then 0 else 20))
			local region=Art.regions[tostring(player:GetAttribute("ZoneRegion") or "")]
			place.Text=if region then region.name else "Окраина"
			local clock=game:GetService("Lighting").ClockTime
			hour.Text=string.format("%02d:%02d",math.floor(clock),math.floor(clock%1*60))
		end
	end
	-- Сон у костра: экран гаснет, а когда светлеет, вокруг уже утро ----------
	local night=Instance.new("ScreenGui")
	night.Name="ZoneSleep"
	night.IgnoreGuiInset=true
	night.ResetOnSpawn=false
	night.DisplayOrder=50
	night.Enabled=false
	night.Parent=player:WaitForChild("PlayerGui")
	local shade=W.frame(night,"Shade",U(),UDim2.fromScale(1,1),Color3.new(0,0,0))
	local dream=W.label(shade,"",U(0,0,.5,-20),U(1,0,0,40),24,W.paper,W.head)
	dream.TextXAlignment=Enum.TextXAlignment.Center
	local sleeping=0
	local function sleep(duration:number,hours:number)
		sleeping+=1
		local mine=sleeping
		local whole=math.max(1,math.round(hours))
		dream.Text=string.format("Вы спите %d ч",whole)
		shade.BackgroundTransparency,dream.TextTransparency=1,1
		night.Enabled=true
		local fade=TweenInfo.new(duration*.25)
		Tween:Create(shade,fade,{BackgroundTransparency=0}):Play()
		Tween:Create(dream,fade,{TextTransparency=0}):Play()
		task.wait(duration*.75)
		if mine~=sleeping then return end
		Tween:Create(shade,fade,{BackgroundTransparency=1}):Play()
		Tween:Create(dream,fade,{TextTransparency=1}):Play()
		task.wait(duration*.25)
		if mine==sleeping then night.Enabled=false end
	end
	return {root=hud,point=point,events=function(open:()->(),journal:(string)->()) onPoint,onJournal=open,journal end,sleep=sleep,update=update,signal=signal,stealth=stealth,hurt=hurt,track=track,hold=hold,spread=spread}
end
return {new=new}
