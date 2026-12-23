--!strict
local function new()
	local model=Instance.new("Model")
	model.Name="ZoneCarbine"
	local function piece(name:string,size:Vector3,pos:Vector3,color:Color3):Part
		local p=Instance.new("Part")
		p.Name=name
		p.Anchored=true
		p.CanCollide=false
		p.CanTouch=false
		p.CanQuery=false
		p.CastShadow=false
		p.Material=Enum.Material.SmoothPlastic
		p.Size=size
		p.Position=pos
		p.Color=color
		p.Parent=model
		return p
	end
	local vec=Vector3.new
	local steel=Color3.fromRGB(55,59,55)
	local dark=Color3.fromRGB(29,31,29)
	local wood=Color3.fromRGB(106,70,44)
	local body=piece("Receiver",vec(.23,.26,1.05),Vector3.zero,steel)
	model.PrimaryPart=body
	piece("Cover",vec(.19,.07,.87),vec(0,.15,0),dark)
	piece("Handguard",vec(.24,.23,.7),vec(0,0,-.87),wood)
	piece("Barrel",vec(.1,.1,.78),vec(0,.02,-1.58),dark)
	piece("Sight",vec(.035,.22,.05),vec(0,.15,-1.77),steel)
	for _,side in {-1,1} do
		piece("Post",vec(.04,.06,.07),vec(side*.063,.21,-.35),dark)
	end
	for i=1,5 do piece("Rib",vec(.245,.24,.02),vec(0,0,-.56-i*.1),dark) end
	local mag=piece("Magazine",vec(.18,.55,.3),vec(0,-.35,-.24),dark)
	local bolt=piece("Bolt",vec(.13,.06,.09),vec(.16,.04,-.23),steel)
	local kick=0
	local elapsed=2
	local duration=1.65
	local function update(camera:Camera,dt:number,active:boolean,aim:number,sway:number,bob:number,reduced:boolean)
		elapsed+=dt
		if not active then
			if model.Parent then model.Parent=nil end
			kick=0
			return
		end
		if model.Parent~=camera then model.Parent=camera end
		kick=math.max(0,kick-dt*7)
		local t=math.clamp(elapsed/duration,0,1)
		local tilt=math.sin(t*math.pi)
		local hip=CFrame.new(.46+sway,-.49+bob,-.97)*CFrame.Angles(.03,.085,0)
		local frame=camera.CFrame*hip:Lerp(CFrame.new(0,-.253,-.84),aim)
			*CFrame.new(0,-.12*tilt,.15*kick)*CFrame.Angles(if reduced then 0 else .13*kick,.25*tilt,.83*tilt)
		model:PivotTo(frame)
		mag.CFrame=frame*CFrame.new(0,-.35-.8*math.sin(math.pi*math.clamp((t-.1)/.62,0,1)),-.24)
		bolt.CFrame=frame*CFrame.new(.16,.04,-.23+.27*math.sin(math.pi*math.clamp((t-.73)/.23,0,1)))
	end
	return {update=update,busy=function() return elapsed<duration end,
		reload=function(seconds:number) duration=math.max(.01,seconds); elapsed=if seconds>0 then 0 else duration end,fire=function() kick=1 end}
end
return {new=new}
