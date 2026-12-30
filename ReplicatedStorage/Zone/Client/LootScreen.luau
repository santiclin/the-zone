--!strict
-- Обыск убитого человека и личный ящик: слева свой рюкзак, справа вещи, внизу карточка выбранного.
local W=require(script.Parent.Widgets)
local Card=require(script.Parent.ItemCard)
local Data=require(script.Parent.MockData)
local Items=require(script.Parent.Parent.Shared.Items)
local Types=require(script.Parent.ScreenTypes)
local O=UDim2.fromOffset
local lastTap=0
local lastKey=""
local function draw(body:Frame,c:Types.Ctx)
	local s=c.s
	local chest=s.lootCells>0
	local function movable(it:Data.Item):boolean
		local id=it.id or ""
		return not it.worn and not (if chest then Items.isStory(id) else Items.isKey(id))
	end
	local width,height=c.size.X,c.size.Y
	local mine=c.side~="loot"
	local item:Data.Item?=nil
	if c.pick then item=if mine then s.bag[c.pick] else s.loot[c.pick] end
	local function move(side:string,k:number,count:number?) c.request(if side=="loot" then "take" else "put",k,count) end
	local foot=(if s.lootNote then 44 else 0)+(if s.lootDrag then 44 else 0) -- кнопки под вещами убитого
	local function grid(parent:ImageLabel,w:number,h:number,side:string)
		local area=c.scroll(parent,"Grid"..side,O(9,8),O(w-14,h-16-(if side=="loot" then foot else 0)))
		local cols=math.max(4,math.floor((w-24)/(if c.compact then 56 else 62)))
		local px=math.floor((w-24)/cols)
		local n=0
		local function put(k:number,it:Data.Item)
			local pos=O((n%cols)*px+2,math.floor(n/cols)*px+2)
			n+=1
			local b=W.slot(area,side..k,pos,px-3,{id=it.id,count=it.count,condition=it.condition,worn=it.worn~=nil},c.side==side and c.pick==k)
			local free=side=="loot" or movable(it)
			if not free then b.ImageColor3=Color3.fromRGB(112,112,104) end
			b.Activated:Connect(function()
				c.click()
				local now,tag=os.clock(),side..k
				if lastKey==tag and now-lastTap<.35 and free then lastTap=0; move(side,k); return end
				lastTap,lastKey=now,tag
				c.choose(side,k)
			end)
			if free then c.grab(b,k,side) end
		end
		if side=="loot" then
			for k,it in s.loot do put(k,it) end
		else
			for k=1,math.max(s.capacity,40) do
				local it=s.bag[k]
				if it then put(k,it) end
			end
		end
		if side=="loot" and chest then
			while n<s.lootCells do W.slot(area,"Empty",O((n%cols)*px+2,math.floor(n/cols)*px+2),px-3,nil).Selectable=false; n+=1 end
		end
		local shown=math.max(math.ceil(n/cols),math.floor((h-18)/px))
		for k=n,shown*cols-1 do W.slot(area,"Empty",O((k%cols)*px+2,math.floor(k/cols)*px+2),px-3,nil).Selectable=false end
		c.fit(area,shown*px+3)
		-- запись о тайнике в КПК убитого
		if side=="loot" and s.lootNote then
			W.button(parent,"Запись в КПК: прочитать",O(9,h-foot),O(w-18,36),function() c.click(); c.request("note",0) end,true,"journal")
		end
		if side=="loot" and s.lootDrag then
			W.button(parent,"Тащить тело",O(9,h-44),O(w-18,36),function() c.click(); c.request("drag",0) end,false,"arrow").Name="Drag"
		end
		-- вещь с другой стороны, брошенная в любое место окна, переходит сюда
		c.drop(parent,function(from) move(if side=="loot" then "bag" else "loot",from) end,if side=="loot" then "bag" else "loot")
	end
	local leave=if chest then "Убрать в ящик" else "Оставить здесь"
	local list:{Types.Action}={}
	local pick=c.pick
	if item and pick then
		local count=item.count or 1
		local half=math.floor(count/2)
		if not mine then
			table.insert(list,{text=if count>1 then "Забрать ×"..count else "Забрать",glyph="stash",primary=true,fn=function() move("loot",pick) end})
			local loaded=item.loaded or 0
			if loaded>0 then
				table.insert(list,{text="Забрать только патроны ("..loaded..")",glyph="bullet",fn=function() c.request("rounds",pick) end})
			end
			if count>1 then
				table.insert(list,{text="Забрать половину ×"..half,fn=function() move("loot",pick,half) end})
				table.insert(list,{text="Забрать одну штуку",fn=function() move("loot",pick,1) end})
			end
		elseif movable(item) then
			table.insert(list,{text=leave..(if count>1 then " ×"..count else ""),glyph="arrow",primary=true,fn=function() move("bag",pick) end})
			if count>1 then
				table.insert(list,{text=(if chest then "Убрать" else "Оставить").." половину ×"..half,fn=function() move("bag",pick,half) end})
				table.insert(list,{text=(if chest then "Убрать" else "Оставить").." одну штуку",fn=function() move("bag",pick,1) end})
			end
		end
	end
	local hint="Двойное нажатие перекладывает вещь, её можно и перетащить мышью. "..(if chest then "Сложенное не пропадёт, даже если вы погибнете." else "Ненужное просто оставьте.")
	local head=if c.compact then 30 else 48
	local function heads(leftW:number,x:number,rightW:number,y:number)
		W.glyph(body,"stash",O(2,(head-22)/2),22,W.brass)
		W.label(body,"Мой рюкзак",O(32,0),O(leftW-170,head),if c.compact then 16 else 19,W.paper,W.head)
		local heavy=s.maxWeight>0 and s.weight>s.maxWeight
		W.label(body,string.format("%.1f / %g кг",s.weight,s.maxWeight),O(leftW-134,0),O(130,head),if c.compact then 15 else 17,if heavy then W.red else W.dim).TextXAlignment=Enum.TextXAlignment.Right
		W.glyph(body,if chest then "lock" else "skull",O(x+2,y+(head-22)/2),22,W.brass)
		local high=if c.compact then 28 else 34
		local name=W.label(body,s.lootName,O(x+32,y),O(rightW-32-160,if c.compact then head else 27),if c.compact then 16 else 19,W.paper,W.head)
		name.TextTruncate=Enum.TextTruncate.AtEnd
		if not c.compact then
			local left=W.label(body,"",O(x+32,y+26),O(rightW-32-160,18),13,W.dim)
			left.Name="LootLeft" -- отсчёт ведёт PanelController.tick
			if chest then left.Text="веса нет, при гибели всё останется" end
		end
		if chest then
			local full=#s.loot>=s.lootCells
			W.label(body,#s.loot.." / "..s.lootCells,O(x+rightW-134,y),O(130,head),if c.compact then 15 else 17,if full then W.red else W.dim).TextXAlignment=Enum.TextXAlignment.Right
			return
		end
		local key=if game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.KeyboardAndMouse then " ["..require(script.Parent.Keys).text("Use").."]" else ""
		W.button(body,"Забрать всё"..key,O(x+rightW-152,y+(head-high)/2),O(150,high),function() c.click(); c.request("takeall",0) end,true,"stash")
	end
	if c.tall then
		local cardHigh=if item then 200 else 0
		local each=math.floor((height-head*2-cardHigh-12)/2)
		heads(width,0,width,head+each+4)
		grid(W.recess(body,O(0,head),O(width,each)),width,each,"bag")
		grid(W.recess(body,O(0,head*2+each+4),O(width,each)),width,each,"loot")
		if item then Card.draw(W.recess(body,O(0,height-cardHigh),O(width,cardHigh)),c,item,list,width,cardHigh,false,hint) end
		return
	end
	local half=math.floor((width-12)/2)
	local cardHigh=if c.compact then (if item then 112 else 0) else 134
	local gridHigh=height-head-cardHigh-(if cardHigh>0 then 10 else 0)
	heads(half,half+12,half,0)
	grid(W.recess(body,O(0,head),O(half,gridHigh)),half,gridHigh,"bag")
	grid(W.recess(body,O(half+12,head),O(half,gridHigh)),half,gridHigh,"loot")
	if cardHigh>0 then Card.draw(W.recess(body,O(0,height-cardHigh),O(width,cardHigh)),c,item,list,width,cardHigh,true,hint) end
end
return {draw=draw}
