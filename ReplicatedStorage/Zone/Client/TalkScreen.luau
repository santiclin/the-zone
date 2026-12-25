--!strict
-- Разговор: портрет, лента реплик, список ответов.
local W=require(script.Parent.Widgets)
local Art=require(script.Parent.Art)
local Types=require(script.Parent.ScreenTypes)
local O=UDim2.fromOffset
local moods:{[string]:{any}}={Friendly={"Относится дружески",W.sage},Neutral={"Относится ровно",W.dim},Hostile={"Относится враждебно",W.red}}
local function draw(body:Frame,c:Types.Ctx)
	local s=c.s
	local width,height=c.size.X,c.size.Y
	local side=if c.compact then 0 else 236
	if not c.compact then
		local back=W.recess(body,O(0,0),O(side,height))
		local face=W.image(back,"Face","",O(14,14),O(208,260))
		Art.face(face,s.speaker)
		W.image(back,"Glass",Art.glass,O(14,14),O(208,260)).ImageTransparency=.45
		local name=W.strip(back,O(10,284),O(216,40))
		W.label(name,s.npc,O(10,0),O(196,40),19,W.paper,W.head).TextXAlignment=Enum.TextXAlignment.Center
		local mood=moods[s.attitude]
		if mood then W.label(back,mood[1],O(14,332),O(208,20),14,mood[2]).TextXAlignment=Enum.TextXAlignment.Center end
		W.glyph(back,"money",O(18,height-38),20,W.brass)
		W.label(back,s.cash.." ₽",O(46,height-42),O(160,28),19,W.brass,W.head)
	end
	local x=if c.compact then 0 else side+12
	local w=width-x
	type Reply={text:string,glyph:string?,fn:()->()}
	local replies:{Reply}={}
	for i,choice in s.choices do
		table.insert(replies,{text=choice.text,fn=function()
			table.insert(c.log,{who="",text=choice.text})
			c.request("say",i)
		end})
	end
	for i,q in s.offers do
		table.insert(replies,{text=q.label,glyph="quest",fn=function() c.request("quest",i) end})
	end
	if s.preview then
		table.insert(replies,{text=if s.accepted then "Напомни маршрут." else "Есть работа?",fn=function()
			s.accepted=true
			s.known=true
			s.message="Запись добавлена в КПК"
			c.draw()
		end})
	end
	if s.trader~="" or s.preview then table.insert(replies,{text="Покажи, что есть на обмен.",glyph="money",fn=function() c.show("Trade") end}) end
	table.insert(replies,{text="Мне пора.",glyph="arrow",fn=function() c.show("") end})
	local row=if c.compact then 40 else 32
	local listHigh=math.min(#replies*row+20,math.floor(height*(if c.compact then .5 else .58)))
	local talkHigh=height-listHigh-10
	local talk=W.recess(body,O(x,0),O(w,talkHigh))
	local inset=14
	if c.compact then
		local px=math.min(84,talkHigh*.62)
		local face=W.image(talk,"Face","",O(10,10),O(px,px*1.25))
		Art.face(face,s.speaker)
		inset=px+22
	end
	local feed=c.scroll(talk,"Feed",O(inset,10),O(w-inset-10,talkHigh-20))
	local y=0
	local room=w-inset-34
	for _,line in c.log do
		local own=line.who==""
		W.label(feed,if own then "Вы" else line.who,O(0,y),O(room,20),15,if own then W.sage else W.brass,W.head)
		y+=20
		local h=W.tall(line.text,16,room)
		W.label(feed,line.text,O(0,y),O(room,h),16,if own then W.dim else W.paper).TextYAlignment=Enum.TextYAlignment.Top
		y+=h+10
	end
	feed.CanvasSize=O(0,y)
	feed.CanvasPosition=Vector2.new(0,math.max(0,y-(talkHigh-20))) -- последняя реплика всегда на виду
	local back=W.recess(body,O(x,talkHigh+10),O(w,listHigh))
	local list=c.scroll(back,"Replies",O(10,9),O(w-16,listHigh-18))
	for i,r in replies do
		local b=Instance.new("TextButton")
		b.Name="Reply"..i
		b.Text=""
		b.AutoButtonColor=false
		b.BorderSizePixel=0
		b.BackgroundColor3=W.brass
		b.BackgroundTransparency=1
		b.Position=O(0,(i-1)*row)
		b.Size=O(w-30,row-2)
		b.Parent=list
		local number=W.label(b,i..".",O(8,0),O(22,row-2),16,W.brass,W.head)
		local shift=34
		if r.glyph then W.glyph(b,r.glyph,O(34,(row-18)/2),16,W.brass); shift=58 end
		local l=W.label(b,r.text,O(shift,0),O(w-34-shift,row-2),if c.compact and #r.text>110 then 14 else 16,W.paper)
		local function lit(on:boolean)
			b.BackgroundTransparency=if on then .82 else 1
			l.TextColor3=if on then Color3.fromRGB(255,240,206) else W.paper
			number.TextColor3=if on then Color3.fromRGB(255,240,206) else W.brass
		end
		b.MouseEnter:Connect(function() lit(true) end)
		b.MouseLeave:Connect(function() lit(false) end)
		b.SelectionGained:Connect(function() lit(true) end)
		b.SelectionLost:Connect(function() lit(false) end)
		b.Activated:Connect(function() c.click(); r.fn() end)
	end
	c.fit(list,#replies*row)
end
return {draw=draw}
