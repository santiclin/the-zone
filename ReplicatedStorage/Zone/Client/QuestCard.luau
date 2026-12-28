--!strict
-- Задания на картах: какое отслеживается, где его места и карточка, которая открывается по щелчку на значке.
local W=require(script.Parent.Widgets)
local Data=require(script.Parent.MockData)
local player=game:GetService("Players").LocalPlayer
local O=UDim2.fromOffset
local soft=Color3.fromRGB(196,192,164)
local V=Vector2.new
local DEEP=-30 -- ниже этого — подземелья
export type Place={at:Vector3,glyph:string,first:boolean} -- first: ближайшее место своей цели
local sides={"север","северо-восток","восток","юго-восток","юг","юго-запад","запад","северо-запад"}
-- Основные задания: янтарный ромб с восклицательным знаком. Побочные: голубой круг с записью.
local MAIN=Color3.fromRGB(255,184,62)
local SIDE=Color3.fromRGB(122,190,232)
local function tint(q:Data.Quest):Color3 return if q.story then MAIN else SIDE end
local function symbol(q:Data.Quest):string return if q.story then "quest" else "journal" end
local function kind(q:Data.Quest):string return if q.story then "Основное задание" else "Побочное задание" end
-- Форма значка на карте и мини-карте. Ромб — повёрнутый квадрат, поэтому рисунок внутри повёрнут обратно.
local function shape(back:ImageButton,corner:UICorner,g:ImageLabel,edge:UIStroke,q:Data.Quest,size:number,chosen:boolean)
	local color=tint(q)
	local dark=Color3.fromRGB(20,20,14)
	corner.CornerRadius=if q.story then UDim.new(0,3) else UDim.new(1,0)
	back.Rotation=if q.story then 45 else 0
	g.Rotation=-back.Rotation
	local px=if q.story then size*.76 else size
	back.Size=O(px,px)
	back.BackgroundColor3=if q.story then color else dark
	back.BackgroundTransparency=if q.story then .05 else .15
	g.ImageColor3=if q.story then dark else color
	edge.Color=if chosen then Color3.fromRGB(255,250,225) elseif q.story then dark else color
	edge.Thickness=if chosen then 2.4 else 1.5
end
local function focus(s:Data.State):Data.Quest?
	for _,q in s.quests do if q.id==s.track then return q end end
	return s.quests[1]
end
local function here():Vector3?
	local char=player.Character
	return if char then char:GetPivot().Position else nil
end
local function flat(a:Vector3,b:Vector3):number return V(a.X-b.X,a.Z-b.Z).Magnitude end
-- Можно ли дойти до места, не меняя уровня: из подземелья видно только то, что в нём же.
local function reachable(from:Vector3,to:Vector3):boolean
	if from.Y>=DEEP then return to.Y>DEEP end
	return to.Y<DEEP and math.abs(to.Y-from.Y)<35 and flat(from,to)<200
end
-- Все места задания, куда сейчас можно идти: ближайшие впереди.
local function places(q:Data.Quest,from:Vector3):{Place}
	local out:{Place}={}
	if q.ready then
		if q.back and reachable(from,q.back) then table.insert(out,{at=q.back,glyph="chat",first=true}) end
		return out
	end
	for _,step in q.steps do
		if step.done or not step.spots then continue end
		local spots:{Vector3}={}
		for _,spot in step.spots do if reachable(from,spot) then table.insert(spots,spot) end end
		table.sort(spots,function(a,b) return flat(a,from)<flat(b,from) end)
		for i,spot in spots do
			if i>8 then break end
			table.insert(out,{at=spot,glyph=symbol(q),first=i==1})
		end
		break -- следующая цель появится, когда закончена эта
	end
	return out
end
local function way(from:Vector3,to:Vector3):(number,string)
	local angle=math.deg(math.atan2(to.X-from.X,-(to.Z-from.Z)))
	return flat(from,to),sides[math.floor((angle+22.5)%360/45)+1]
end
export type Button={text:string,fn:()->(),primary:boolean?,glyph:string?}
-- Рисует карточку и возвращает её высоту.
local function draw(parent:Instance,q:Data.Quest,at:UDim2,width:number,limit:number,buttons:{Button}):number
	local card=W.plate(parent,at,O(width,limit))
	card.Name="QuestCard"
	card.SliceScale=.3
	card.Active=true
	local room=width-40
	local foot=#buttons*36+12
	local page=W.scroll(card,"Text",O(16,14),O(width-28,limit-foot-18))
	local y=0
	local function add(str:string,px:number,color:Color3,font:Enum.Font?,indent:number?)
		local x=indent or 0
		local high=W.tall(str,px,room-x)
		W.label(page,str,O(x,y),O(room-x,high),px,color,font).TextYAlignment=Enum.TextYAlignment.Top
		y+=high+4
	end
	add(q.title,18,tint(q),W.head)
	add(kind(q).."  •  "..q.giver,14,soft)
	local from=here()
	local spot=if from then places(q,from)[1] else nil
	if q.ready then add("Всё сделано. Вернитесь: "..q.giver,15,W.sage) end
	if from and spot then
		local far,side=way(from,spot.at)
		add(if far<45 then "Это где-то рядом" else string.format("Идти %d м, %s",math.round(far/10)*10,side),14,W.sage)
	end
	y+=2
	local current=false
	for _,step in q.steps do
		W.stroke(W.frame(page,"Box",O(2,y+4),O(10,10),if step.done then W.sage else W.ink),if step.done then W.sage else W.dim,1)
		add(step.text..(if step.required>1 then "   "..step.current.." / "..step.required else ""),15,if step.done then W.dim else W.paper,nil,20)
		if not step.done and not current then
			current=true
			if step.hint then add(step.hint,14,soft,nil,20) end
		end
	end
	if q.reward~="" then add("Награда: "..q.reward,14,W.brass) end
	page.CanvasSize=O(0,y)
	local text=math.min(y+4,limit-foot-18)
	page.Size=O(width-28,text)
	local high=text+foot+22
	card.Size=O(width,high)
	for i,b in buttons do
		W.button(card,b.text,O(14,text+18+(i-1)*36),O(width-28,32),b.fn,b.primary,b.glyph)
	end
	return high
end
return {MAIN=MAIN,SIDE=SIDE,tint=tint,symbol=symbol,kind=kind,shape=shape,focus=focus,places=places,way=way,here=here,draw=draw,DEEP=DEEP}
