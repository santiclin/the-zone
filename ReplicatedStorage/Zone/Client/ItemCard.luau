--!strict
-- Карточка предмета: рисунок, свойства, описание и кнопки. Широкая для большого экрана, узкая для телефона.
local W=require(script.Parent.Widgets)
local Data=require(script.Parent.MockData)
local Types=require(script.Parent.ScreenTypes)
local U=UDim2.new
local O=UDim2.fromOffset
local function hex(c:Color3):string return "#"..c:ToHex() end
local kinds:{[string]:string}={Weapon="оружие",Ammo="боеприпасы",Armor="броня",Helmet="шлем",Consumable="расходник",Artifact="артефакт",Misc="разное",Quest="по заданию"}
local function safe(str:string):string
	return (str:gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;"))
end
local function facts(item:Data.Item):(string,string)
	local rich:{string}={}
	local plain:{string}={}
	local list:{Data.Fact}=item.facts or {}
	for _,f in list do
		local tone=if f.good==true then W.sage elseif f.good==false then W.red else W.paper
		table.insert(rich,safe(f.label).." <font color=\""..hex(tone).."\">"..safe(f.value).."</font>")
		table.insert(plain,f.label.." "..f.value)
	end
	return table.concat(rich,"   "),table.concat(plain,"   ")
end
local function draw(parent:Instance,c:Types.Ctx,item:Data.Item?,actions:{Types.Action},width:number,height:number,wide:boolean,hint:string)
	if not item then
		local g=W.glyph(parent,"info",U(.5,-15,.5,-34),30,W.key)
		g.ImageTransparency=.2
		W.label(parent,hint,U(0,20,.5,0),U(1,-40,0,36),15,W.dim).TextXAlignment=Enum.TextXAlignment.Center
		return
	end
	local art=if wide then math.min(104,height-24) else 60
	local back=W.image(parent,"Art",require(script.Parent.Art).slot,O(12,12),O(art,art))
	W.icon(back,item.id,U(.06,0,.06,0),U(.88,0,.88,0))
	local x=art+24
	local actionsWide=if wide then 246 else width-20
	local textWide=if wide then width-x-actionsWide-22 else width-x-12
	local name=W.label(parent,item.title or item.name,O(x,8),O(textWide,if wide then 26 else 44),if wide then 20 else 17,W.rarity[item.rarity or "Common"] or W.paper,W.head)
	name.TextTruncate=Enum.TextTruncate.AtEnd
	local meta:{string}={}
	if wide then table.insert(meta,kinds[item.kind] or item.kind) end
	if item.weight then table.insert(meta,string.format("%.2g кг",item.weight)) end
	if item.condition then table.insert(meta,(if wide then "состояние " else "")..math.round(item.condition*100).."%") end
	W.label(parent,table.concat(meta,"  •  "),O(x,if wide then 33 else 52),O(textWide,18),13,W.dim)
	local rich,plain=facts(item)
	local area=c.scroll(parent,"CardText",if wide then O(x,54) else O(12,80),if wide then O(textWide+6,height-64) else O(width-20,0))
	local inner=if wide then textWide-4 else width-32
	local y=0
	if rich~="" then
		local h=W.tall(plain,14,inner)
		local l=W.label(area,rich,O(0,0),O(inner,h),14,W.dim)
		l.RichText=true
		l.TextYAlignment=Enum.TextYAlignment.Top
		y=h+4
	end
	local h=W.tall(item.note,14,inner)
	W.label(area,item.note,O(0,y),O(inner,h),14,W.paper).TextYAlignment=Enum.TextYAlignment.Top
	y+=h
	local cols=if wide then (if #actions>2 then 2 else 1) else (if width>300 then 2 else 1)
	local rows=math.ceil(#actions/cols)
	local step=if c.compact then 42 else 36
	if wide then c.fit(area,y) end
	local list:ScrollingFrame
	if wide then list=c.scroll(parent,"CardActions",O(width-actionsWide-8,10),O(actionsWide+2,height-20))
	else
		local room=height-90
		local text=math.max(36,math.min(y,room-math.min(rows,3)*step))
		area.Size=O(width-20,text)
		c.fit(area,y)
		list=c.scroll(parent,"CardActions",O(12,84+text),O(width-20,room-text))
	end
	local cell=(actionsWide-6)/cols
	for i,a in actions do
		local b=W.button(list,a.text,O(((i-1)%cols)*cell,math.floor((i-1)/cols)*step),O(cell-5,step-5),function() c.click(); a.fn() end,a.primary,a.glyph)
		local caption=b:FindFirstChild("Caption")
		if caption and caption:IsA("TextLabel") then caption.TextSize=if #a.text>34 then 12 else 14 end
	end
	c.fit(list,rows*step)
end
return {draw=draw}
