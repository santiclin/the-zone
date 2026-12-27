--!strict
-- Обмен: слева своё, справа товар торговца, внизу карточка с ценой.
local W=require(script.Parent.Widgets)
local Art=require(script.Parent.Art)
local Card=require(script.Parent.ItemCard)
local Data=require(script.Parent.MockData)
local Types=require(script.Parent.ScreenTypes)
local O=UDim2.fromOffset
local lastTap=0
local lastKey=""
local bench="" -- uid вещи, которую разбирают на верстаке вместо просмотра товара
-- Патроны берут обоймами, остальное поштучно.
local PACK=30
local function pack(it:Data.Item):number
	return if it.kind=="Ammo" then math.clamp(it.count or 1,1,PACK) else 1
end
local function draw(body:Frame,c:Types.Ctx)
	local s=c.s
	local width,height=c.size.X,c.size.Y
	local mine=c.side~="shop"
	local item:Data.Item?=nil
	if c.pick then item=if mine then s.bag[c.pick] else s.shop[c.pick] end
	local upgrades:{Data.Upgrade}=if mine and item and item.upgrades then item.upgrades else {}
	local working=item~=nil and item.uid~=nil and item.uid==bench and #upgrades>0
	-- Верстак: список улучшений выбранной вещи, у каждого ступени и цена следующей.
	local function workshop(parent:Instance,w:number,h:number)
		local pick=c.pick
		if not item or not pick then return end
		local area=c.scroll(parent,"Workshop",O(12,10),O(w-18,h-20))
		local inner=w-36
		local priceWide=if inner>380 then 150 else 116
		local row=if c.compact then 58 else 66
		for i,u in upgrades do
			local y=(i-1)*row
			if i>1 then W.frame(area,"Line",O(0,y-4),O(inner,1),W.key).BackgroundTransparency=.4 end
			local textWide=inner-priceWide-14
			W.label(area,u.name,O(0,y+4),O(textWide,20),17,W.paper,W.head)
			for n=1,u.max do
				local pip=W.frame(area,"Pip",O((n-1)*24,y+29),O(20,5),if n<=u.level then W.brass else Color3.fromRGB(12,14,12))
				W.stroke(pip,W.key,1)
			end
			W.label(area,u.note,O(u.max*24+8,y+22),O(textWide-u.max*24-8,if c.compact then 32 else 36),13,W.dim)
			local x=inner-priceWide
			if u.price then
				local price:number=u.price
				local enough=s.cash>=price
				W.button(area,(if enough then "" else "Нужно ")..price.." ₽",O(x,y+10),O(priceWide,34),function() c.click(); c.request("upgrade",pick,i) end,enough,"wrench")
			else
				local done=W.label(area,if u.level>=u.max then "Готово" else u.locked or "",O(x,y+8),O(priceWide,38),13,if u.level>=u.max then W.sage else W.dim)
				done.TextXAlignment=Enum.TextXAlignment.Center
			end
		end
		c.fit(area,#upgrades*row)
	end
	local function grid(parent:Instance,w:number,h:number,side:string)
		local area=c.scroll(parent,"Grid"..side,O(9,8),O(w-14,h-16))
		local cols=math.max(4,math.floor((w-24)/(if c.compact then 56 else 62)))
		local px=math.floor((w-24)/cols)
		local n=0
		local function put(k:number,it:Data.Item,price:number?)
			local pos=O((n%cols)*px+2,math.floor(n/cols)*px+2)
			n+=1
			local b=W.slot(area,side..k,pos,px-3,{id=it.id,count=it.count,condition=it.condition,worn=it.worn~=nil,price=price},c.side==side and c.pick==k)
			if not price and not it.repair then b.ImageColor3=Color3.fromRGB(112,112,104) end
			b.Activated:Connect(function()
				c.click()
				local now,tag=os.clock(),side..k
				if lastKey==tag and now-lastTap<.35 and price then
					lastTap=0
					if side=="shop" then
						local n=pack(it)
						c.request("buy",k,if s.cash>=it.price*n then n else 1)
					else c.request("sell",k) end
					return
				end
				lastTap,lastKey=now,tag
				c.choose(side,k)
			end)
		end
		if side=="shop" then
			for k,it in s.shop do put(k,it,it.price) end
		else
			for k=1,math.max(s.capacity,40) do
				local it=s.bag[k]
				if it then put(k,it,it.sell) end
			end
		end
		local shown=math.max(math.ceil(n/cols),math.floor((h-18)/px))
		for k=n,shown*cols-1 do W.slot(area,"Empty",O((k%cols)*px+2,math.floor(k/cols)*px+2),px-3,nil).Selectable=false end
		c.fit(area,shown*px+3)
	end
	local list:{Types.Action}={}
	local pick=c.pick
	if item and pick then
		if not mine then
			local enough=s.cash>=item.price
			local n=pack(item)
			if n>1 then
				local sum=item.price*n
				local rich=s.cash>=sum
				table.insert(list,{text=(if rich then "Обойма ×"..n.." за " else "Обойма ×"..n..", нужно ")..sum.." ₽",glyph="bullet",primary=rich,fn=function() c.request("buy",pick,n) end})
			end
			table.insert(list,{text=(if not enough then "Не хватает: " elseif n>1 then "Одну штуку за " else "Купить за ")..item.price.." ₽",glyph="money",primary=enough and n==1,fn=function() c.request("buy",pick) end})
		else
			local count=math.min(item.count or 1,500)
			if item.sell then
				table.insert(list,{text=(if count>1 then "Продать одну за " else "Продать за ")..item.sell.." ₽",glyph="money",primary=true,fn=function() c.request("sell",pick) end})
				if count>1 then table.insert(list,{text="Продать все ×"..count.." за "..item.sell*count.." ₽",glyph="money",fn=function() c.request("sell",pick,count) end}) end
			end
			if item.repair then table.insert(list,{text="Починить за "..item.repair.." ₽",glyph="wrench",fn=function() c.request("repair",pick) end}) end
			if #upgrades>0 then
				table.insert(list,{text=if working then "Вернуться к товару" else "Улучшить",glyph=if working then "money" else "wrench",fn=function()
					bench=if working then "" else item.uid or ""
					c.draw()
				end})
			end
		end
	end
	local hint="Выберите вещь слева, чтобы продать, или справа, чтобы купить."
	local head=if c.compact then 30 else 48
	local function heads(leftW:number,x:number,rightW:number,y:number)
		W.glyph(body,"stash",O(2,(head-22)/2),22,W.brass)
		W.label(body,"Мой рюкзак",O(32,0),O(leftW-150,head),if c.compact then 16 else 19,W.paper,W.head)
		local cash=W.label(body,s.cash.." ₽",O(leftW-130,0),O(126,head),if c.compact then 17 else 21,W.brass,W.head)
		cash.TextXAlignment=Enum.TextXAlignment.Right
		if not c.compact then
			local face=W.image(body,"Face","",O(x,y),O(38,head))
			Art.face(face,s.speaker)
			W.stroke(face,W.key,1)
		end
		local shift=if c.compact then 2 else 48
		W.label(body,s.npc,O(x+shift,y),O(rightW-shift-130,head),if c.compact then 16 else 19,W.paper,W.head)
		W.button(body,"Поговорить",O(x+rightW-122,y+(head-(if c.compact then 30 else 34))/2),O(120,if c.compact then 30 else 34),function() c.click(); c.show("Talk") end,false,"chat")
	end
	if c.tall then
		local cardHigh=if item then 200 else 0
		local each=math.floor((height-head*2-cardHigh-12)/2)
		heads(width,0,width,head+each+4)
		grid(W.recess(body,O(0,head),O(width,each)),width,each,"bag")
		local other=W.recess(body,O(0,head*2+each+4),O(width,each))
		if working then workshop(other,width,each) else grid(other,width,each,"shop") end
		if item then Card.draw(W.recess(body,O(0,height-cardHigh),O(width,cardHigh)),c,item,list,width,cardHigh,false,hint) end
		return
	end
	local half=math.floor((width-12)/2)
	local cardHigh=if c.compact then (if item then 112 else 0) else 134
	local gridHigh=height-head-cardHigh-(if cardHigh>0 then 10 else 0)
	heads(half,half+12,half,0)
	grid(W.recess(body,O(0,head),O(half,gridHigh)),half,gridHigh,"bag")
	local other=W.recess(body,O(half+12,head),O(half,gridHigh))
	if working then workshop(other,half,gridHigh) else grid(other,half,gridHigh,"shop") end
	if cardHigh>0 then Card.draw(W.recess(body,O(0,height-cardHigh),O(width,cardHigh)),c,item,list,width,cardHigh,true,hint) end
end
return {draw=draw}
