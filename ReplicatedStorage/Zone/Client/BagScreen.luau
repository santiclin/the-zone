--!strict
-- Снаряжение: фигура с ячейками, самочувствие, рюкзак и карточка предмета.
local W=require(script.Parent.Widgets)
local Art=require(script.Parent.Art)
local Card=require(script.Parent.ItemCard)
local Data=require(script.Parent.MockData)
local Items=require(script.Parent.Parent.Shared.Items)
local Types=require(script.Parent.ScreenTypes)
local O=UDim2.fromOffset
local lastTap=0
local lastIndex=0
local function cell(item:Data.Item?):W.Cell?
	if not item then return nil end
	return {id=item.id,count=item.count,condition=item.condition,worn=item.worn~=nil,rarity=item.rarity}
end
local function actions(c:Types.Ctx,k:number,item:Data.Item):{Types.Action}
	local s=c.s
	local out:{Types.Action}={}
	if item.usable~=false then
		local text=if s.equipped==k or item.worn then "Снять" elseif item.kind=="Artifact" then "На пояс" elseif item.slot or item.kind=="Оружие" then "Надеть" else "Использовать"
		if text=="Надеть" and (item.kind=="Weapon" or item.kind=="Оружие") then text="Снарядить" end
		table.insert(out,{text=text,fn=function() c.request("use",k) end,primary=true})
	end
	local loaded=item.loaded or 0
	if s.online and loaded>0 then
		table.insert(out,{text="Достать патроны ("..loaded..")",fn=function() c.request("unload",k) end,glyph="bullet"})
	end
	local feeds:{Data.Feed}=item.feeds or {}
	for m,feed in feeds do
		table.insert(out,{text=feed.label,fn=function() c.request("load",k,m) end,glyph="bullet"})
	end
	local changes:{Data.ModAction}=item.mods or {}
	for m,change in changes do
		table.insert(out,{text=change.label,fn=function() c.request(if change.from then "attach" else "detach",k,m) end})
	end
	if s.online and item.uid then
		local count=item.count or 1
		if count>1 then
			local half=math.floor(count/2)
			table.insert(out,{text="Отделить "..half,fn=function() c.request("split",k,half) end})
		end
		if not item.worn and not Items.isKey(item.id or "") then
			local token="drop:"..item.uid
			local sure=c.asked(token)
			table.insert(out,{text=if sure then "Точно выбросить?" elseif count>1 then "Выбросить 1 шт." else "Выбросить",primary=sure,fn=function()
				if sure then c.request("drop",k) else c.ask(token) end
			end})
			if count>1 then
				-- без вопроса: брошенное лежит под ногами, его можно поднять
				table.insert(out,{text="Выбросить всё ("..count..")",fn=function() c.request("dropall",k) end})
			end
		end
	end
	return out
end
local slots={{"Primary","Основное","bullet"},{"Secondary","Пистолет","bullet"},{"Melee","Нож","claw"},{"Helmet","Голова","shield"},{"Armor","Костюм","shield"}}
local function draw(body:Frame,c:Types.Ctx)
	local s=c.s
	local width,height=c.size.X,c.size.Y
	local worn:{[string]:number}={}
	for k,item in s.bag do if item.worn then worn[item.worn]=k end end
	local picked=if c.pick then s.bag[c.pick] else nil
	local function tap(k:number)
		c.click()
		local now=os.clock()
		local item=s.bag[k]
		if lastIndex==k and now-lastTap<.35 and item and item.usable~=false then
			lastTap=0
			c.request("use",k)
			return
		end
		lastTap,lastIndex=now,k
		c.choose("bag",k)
	end
	-- Патроны, брошенные на оружие, идут в магазин: и в рюкзаке, и в ячейке снаряжения.
	local function charge(from:number,to:number):boolean
		local rounds,gun=s.bag[from],s.bag[to]
		local feeds:{Data.Feed}=if gun and gun.feeds then gun.feeds else {}
		for m,feed in feeds do
			if rounds and rounds.id==feed.ammo then c.request("load",to,m); return true end
		end
		return false
	end
	local function gear(parent:Instance,slotName:string,title:string,sign:string,pos:UDim2,px:number,caption:boolean)
		local k=worn[slotName]
		local item=if k then s.bag[k] else nil
		if caption then
			local l=W.label(parent,title,pos-O(8,15),O(px+16,14),12,W.dim)
			l.TextXAlignment=Enum.TextXAlignment.Center
		end
		local b=W.slot(parent,"Gear"..slotName,pos,px,if item then {id=item.id,condition=item.condition} else nil,k~=nil and c.pick==k,sign)
		if k then
			local at=k
			b.Activated:Connect(function() tap(at) end)
			b.InputBegan:Connect(function(input:InputObject)
				if input.UserInputType==Enum.UserInputType.MouseButton2 then c.click(); c.menu(at,input) end
			end)
			c.grab(b,at)
		end
		c.drop(b,function(from)
			if k and charge(from,k) then return end
			local it=s.bag[from]
			local cellAt=tonumber(slotName:match("^Artifact(%d)$"))
			if cellAt then
				-- на пояс: в эту самую ячейку, прежний артефакт остаётся в рюкзаке
				if it and it.kind=="Artifact" and it.worn~=slotName then c.request("belt",from,cellAt) end
				return
			end
			if it and not it.worn and it.slot then c.request("use",from) end
		end)
	end
	local function vitals(parent:Instance,x:number,y:number,w:number,row:number,cols:number)
		local dose=s.dose
		local list:{{any}}={
			{"health","Здоровье",(s.stats["Здоровье"] or 0)/100,W.red,tostring(math.round(s.stats["Здоровье"] or 0))},
			{"stamina","Силы",(s.stats["Силы"] or 0)/100,Color3.fromRGB(116,158,190),tostring(math.round(s.stats["Силы"] or 0))},
			{"food","Сытость",(s.stats["Еда"] or 0)/100,W.brass,tostring(math.round(s.stats["Еда"] or 0))},
			{"water","Вода",(s.stats["Вода"] or 0)/100,Color3.fromRGB(110,172,176),tostring(math.round(s.stats["Вода"] or 0))},
			{"radiation","Радиация",dose/math.max(1,s.maxDose),Color3.fromRGB(178,196,74),tostring(math.round(dose))},
		}
		if s.bleeding>0 or cols==2 then
			local blood:{any}={"blood","Кровь",s.bleeding/10,W.red,string.format("%.1f",s.bleeding)}
			table.insert(list,blood)
		end
		local cw=w/cols
		for i,v in list do
			local px,py=x+((i-1)%cols)*cw,y+math.floor((i-1)/cols)*row
			W.glyph(parent,v[1] :: string,O(px,py+1),17,W.dim)
			local named=cw>210
			if named then W.label(parent,v[2] :: string,O(px+24,py),O(70,19),14,W.paper) end
			local bx=if named then 98 else 24
			W.bar(parent,O(px+bx,py+7),O(cw-bx-44,6),v[4] :: Color3)(v[3] :: number)
			local n=W.label(parent,v[5] :: string,O(px+cw-40,py),O(32,19),14,W.paper,W.body)
			n.TextXAlignment=Enum.TextXAlignment.Right
		end
	end
	local function grid(parent:Instance,w:number,h:number,want:number)
		local area=c.scroll(parent,"Grid",O(10,9),O(w-16,h-18))
		local cols=math.max(4,math.floor((w-24)/want))
		local px=math.floor((w-26)/cols)
		local capacity=s.capacity
		for k in s.bag do capacity=math.max(capacity,k) end
		for k=1,capacity do
			local item=s.bag[k]
			local b=W.slot(area,"Cell"..k,O(((k-1)%cols)*px+2,math.floor((k-1)/cols)*px+2),px-3,cell(item),item~=nil and c.pick==k)
			if item then
				b.Activated:Connect(function() tap(k) end)
				b.InputBegan:Connect(function(input:InputObject)
					if input.UserInputType==Enum.UserInputType.MouseButton2 then c.click(); c.menu(k,input) end
				end)
				c.grab(b,k)
			end
			c.drop(b,function(from)
				if from==k then return end
				if not charge(from,k) then c.request("move",from,k) end
			end)
		end
		c.fit(area,math.ceil(capacity/cols)*px+3)
	end
	local list=if picked and c.pick then actions(c,c.pick,picked) else {}
	local function card(parent:Instance,w:number,h:number,wide:boolean)
		Card.draw(parent,c,picked,list,w,h,wide,"Выберите предмет. Двойное нажатие надевает или использует его, правая кнопка открывает действия.")
	end
	if not c.compact then
		local left=310
		local right=width-left-12
		local gridHigh=338
		local figure=W.recess(body,O(0,0),O(left,316))
		local halo=W.frame(figure,"Halo",O(75,14),O(160,236),Color3.fromRGB(96,104,78))
		local soft=Instance.new("UIGradient")
		soft.Rotation=90
		soft.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.78),NumberSequenceKeypoint.new(1,1)})
		soft.Parent=halo
		local doll=W.image(figure,"Doll","",O(97,8),O(116,232))
		local suit=worn.Armor
		Art.doll(doll,if suit then s.bag[suit].id else nil)
		for i,g in slots do
			local pos=if i<=3 then O(left-72,28+(i-1)*76) else O(14,28+(i-4)*76)
			gear(figure,g[1],g[2],g[3],pos,58,true)
		end
		local title=W.label(figure,"Пояс: артефакты действуют только здесь",O(8,241),O(left-16,15),12,W.brass)
		title.TextXAlignment=Enum.TextXAlignment.Center
		for i=1,s.artifactSlots do gear(figure,"Artifact"..i,"","radiation",O(10+(i-1)*59,257),54,false) end
		local state=W.recess(body,O(0,326),O(left,height-326))
		vitals(state,14,12,left-24,if s.bleeding>0 then 22 else 26,1)
		grid(W.recess(body,O(left+12,0),O(right,gridHigh)),right,gridHigh,64)
		card(W.recess(body,O(left+12,gridHigh+10),O(right,height-gridHigh-10)),right,height-gridHigh-10,true)
		return
	end
	local function quick(parent:Instance,w:number)
		local px=math.floor((w-20)/5)
		local all={{"Primary","bullet"},{"Secondary","bullet"},{"Melee","claw"},{"Helmet","shield"},{"Armor","shield"},{"Artifact1","radiation"},{"Artifact2","radiation"},{"Artifact3","radiation"},{"Artifact4","radiation"},{"Artifact5","radiation"}}
		for i,g in all do
			gear(parent,g[1],"",g[2],O(10+((i-1)%5)*px,10+math.floor((i-1)/5)*px),px-4,false)
		end
		return px*2+14
	end
	if c.tall then
		local top=W.recess(body,O(0,0),O(width,0))
		local used=quick(top,math.min(width,300))
		top.Size=O(width,used+70)
		vitals(top,12,used+2,width-20,20,2)
		local cardHigh=if picked then math.min(260,height*.42) else 0
		local gridHigh=height-used-76-cardHigh-(if picked then 6 else 0)
		grid(W.recess(body,O(0,used+76),O(width,gridHigh)),width,gridHigh,62)
		if picked then card(W.recess(body,O(0,height-cardHigh),O(width,cardHigh)),width,cardHigh,false) end
	else
		local left=math.floor(math.clamp(width*.34,224,300))
		local panel=W.recess(body,O(0,0),O(left,height))
		if picked then card(panel,left,height,false)
		else
			local used=quick(panel,left)
			vitals(panel,12,used+4,left-20,math.min(24,math.floor((height-used-14)/3)),2)
		end
		grid(W.recess(body,O(left+6,0),O(width-left-6,height)),width-left-6,height,60)
	end
end
return {draw=draw,actions=actions}
