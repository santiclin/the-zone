--!strict
-- Главное меню: стойка радиостанции с названием, строками и осциллографом.
local W=require(script.Parent.Widgets)
local Art=require(script.Parent.Art)
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local U=UDim2.new
local O=UDim2.fromOffset
local rgb=Color3.fromRGB
export type Entry={text:string,fn:()->(),off:boolean?}
local BARS=64
local function new(parent:Frame,click:()->())
	local view=W.box(parent,"Title",U(),U(1,0,1,0))
	view.Visible=false
	local shade=W.frame(view,"Shade",O(-100,-100),U(.75,100,1,200),Color3.new()) -- covers the top bar too
	local gradient=Instance.new("UIGradient")
	gradient.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(.5,.45),NumberSequenceKeypoint.new(1,1)})
	gradient.Parent=shade
	local dirt=W.image(view,"Dirt",Art.grunge,O(-100,-100),U(1,200,1,200))
	dirt.ImageTransparency=.35
	local rack=W.box(view,"Rack",U(),U())
	local scale=Instance.new("UIScale")
	scale.Parent=rack
	local bars:{Frame}={}
	local noise=0
	local picked=1
	local function draw(entries:{Entry},message:string)
		local size=view.AbsoluteSize
		if size.X<1 or size.Y<1 then return end
		rack:ClearAllChildren()
		scale=Instance.new("UIScale")
		scale.Parent=rack
		table.clear(bars)
		local flat=size.Y<480 -- телефон боком: название и строки рядом
		local row=if flat then 40 else 46
		local listH=#entries*row+24
		local w,h=if flat then 640 else 400,if flat then math.max(listH+56,270) else 178+listH+118
		local k=math.clamp(math.min((size.Y-16)/h,(size.X-16)/w),.6,1.6)
		if not flat then k=math.min(k,math.max(1,size.Y/900)) end
		scale.Scale=k
		rack.Size=O(w,h)
		rack.Position=if size.X<620 or flat then O((size.X-w*k)/2,(size.Y-h*k)/2) else O(math.floor(size.X*.055),(size.Y-h*k)/2)
		W.plate(rack,U(),U(1,0,1,0))
		local nameW=if flat then 270 else w-56
		local name=W.label(rack,"THE ZONE",O(28,if flat then 34 else 30),O(nameW,72),if flat then 56 else 68,rgb(226,214,176),W.head)
		name.TextWrapped=false
		name.TextStrokeColor3=rgb(12,12,10)
		name.TextStrokeTransparency=.2
		local worn=Instance.new("UIGradient")
		worn.Rotation=78
		worn.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,rgb(255,246,214)),ColorSequenceKeypoint.new(.55,rgb(226,190,120)),ColorSequenceKeypoint.new(1,rgb(140,84,44))})
		worn.Parent=name
		W.glyph(rack,"radiation",O(28+nameW-50,if flat then 46 else 44),44,rgb(196,150,70)).ImageTransparency=.25
		local sub=W.strip(rack,O(26,if flat then 110 else 108),O(nameW+4,34))
		W.label(sub,"ТИХИЙ СИГНАЛ",O(12,0),O(200,34),17,W.brass,W.head)
		W.label(sub,"146.520",O(nameW-88,0),O(82,34),15,W.sage,W.mono).TextXAlignment=Enum.TextXAlignment.Right
		local lx,ly=if flat then 316 else 24,if flat then 28 else 154
		local lw=if flat then w-lx-24 else w-48
		local well=W.recess(rack,O(lx,ly),O(lw,listH))
		local list=W.box(well,"Lines",O(12,12),O(lw-24,listH-24))
		list.SelectionGroup=true
		picked=math.clamp(picked,1,math.max(1,#entries))
		if entries[picked] and entries[picked].off then picked=1 end
		local first:TextButton?=nil
		local paint:{()->()}={}
		local function over(i:number)
			if picked~=i then noise=1 end
			picked=i
			for _,fn in paint do fn() end
		end
		for i,entry in entries do
			local b=Instance.new("TextButton")
			b.Name=entry.text
			b.Text=""
			b.AutoButtonColor=false
			b.BorderSizePixel=0
			b.BackgroundColor3=rgb(214,150,60)
			b.BackgroundTransparency=1
			b.Position=O(0,(i-1)*row)
			b.Size=U(1,0,0,row-2)
			b.Active=not entry.off
			b.Selectable=not entry.off
			b.Parent=list
			local fade=Instance.new("UIGradient")
			fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)})
			fade.Parent=b
			local lamp=W.frame(b,"Lamp",U(0,2,.5,-7),O(4,14),W.brass)
			local caption=W.label(b,entry.text,O(18,0),U(1,-24,1,0),if flat then 20 else 23,W.paper,W.head)
			if i<#entries then W.frame(b,"Rule",U(0,0,1,0),U(1,0,0,1),W.key).BackgroundTransparency=.6 end
			table.insert(paint,function()
				local on=i==picked and not entry.off
				b.BackgroundTransparency=if on then .62 else 1
				lamp.Visible=on
				caption.TextColor3=if entry.off then W.dim elseif on then rgb(255,232,180) else W.paper
			end)
			if not entry.off then
				b.MouseEnter:Connect(function() over(i) end)
				b.SelectionGained:Connect(function() over(i) end)
				b.Activated:Connect(function() click(); entry.fn() end)
				first=first or b
			end
		end
		for _,fn in paint do fn() end
		local sy=if flat then 152 else ly+listH+8
		local sw=if flat then nameW+4 else w-48
		local scope=W.recess(rack,O(if flat then 26 else 24,sy),O(sw,if flat then h-sy-52 else 58))
		for i=1,BARS do
			local bar=W.frame(scope,"Bar",U(0,12+(i-1)*(sw-24)/BARS,.5,0),O(2,2),rgb(136,190,104))
			bar.AnchorPoint=Vector2.new(0,.5)
			bar.BackgroundTransparency=.25
			bars[i]=bar
		end
		local status=W.label(rack,message,O(30,h-46),O(if flat then nameW else w-60,24),14,W.dim)
		status.TextTruncate=Enum.TextTruncate.AtEnd
		if UIS.PreferredInput==Enum.PreferredInput.Gamepad and first then W.gui.SelectedObject=first end
	end
	Run.Heartbeat:Connect(function(dt:number)
		if not view.Visible or not parent.Visible then return end
		noise=math.max(0,noise-dt*1.8)
		local t=os.clock()
		for i,bar in bars do
			local calm=math.abs(math.sin(i*.42+t*1.7)*math.sin(i*.13-t*.6))*(.35+.12*picked)
			local hiss=math.abs(math.noise(i*.9,t*14))*1.6
			bar.Size=O(2,2+30*math.clamp(calm*(1-noise)+hiss*noise,0,1))
		end
	end)
	return {view=view,draw=draw}
end
return {new=new}
