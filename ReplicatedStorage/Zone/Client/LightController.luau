--!strict
-- Свет, небо, дымка и цвет кадра. Сервер ведёт только часы и погоду (WorldAssets.WorldState),
-- картинку по ним собирает клиент: ключи по часам + поправка погоды + привыкание глаз под крышей.
-- Снаружи свет «как в Сталкере»: блёклый и туманный. В бункере Якова и в подземельях вид реалистичный,
-- с чистыми цветами и чёткими тенями; он не зависит от часа и погоды.
local Lighting=game:GetService("Lighting")
local Run=game:GetService("RunService")
local rgb=Color3.fromRGB

-- Вид в один час суток.
export type Look={
	sun:number, exposure:number, density:number, haze:number, glare:number, offset:number,
	rays:number, bloom:number, saturation:number, contrast:number,
	ambient:Color3, sky:Color3, shift:Color3, air:Color3, decay:Color3, cloud:Color3, tint:Color3,
}
-- Поправка погоды. paint перекрашивает воздух целиком: так сделан выброс.
export type Weather={
	sun:number, exposure:number, fog:number, haze:number, cover:number, thick:number, saturation:number,
	cloud:Color3, tint:Color3, paint:number, air:Color3, decay:Color3,
}
-- Отделка кадра: чем снаружи отличается от помещений, кроме самого света.
export type Finish={
	tone:Enum.TonemapperPreset, softness:number, diffuse:number, specular:number,
	bloomSize:number, bloomFrom:number, blur:number,
}

local WHITE=Color3.new(1,1,1)
local BLACK=Color3.new()

local function weather(sun:number,exposure:number,fog:number,haze:number,cover:number,thick:number,saturation:number,cloud:Color3?,tint:Color3?):Weather
	return {sun=sun,exposure=exposure,fog=fog,haze=haze,cover=cover,thick=thick,saturation=saturation,
		cloud=cloud or WHITE,tint=tint or WHITE,paint=0,air=BLACK,decay=BLACK}
end
local function painted(base:Weather,amount:number,air:Color3,decay:Color3):Weather
	base.paint,base.air,base.decay=amount,air,decay
	return base
end

local OUTSIDE:Finish={tone=Enum.TonemapperPreset.Retro,softness=.8,diffuse=.7,specular=.35,bloomSize=32,bloomFrom=1.1,blur=.12}
local INSIDE:Finish={tone=Enum.TonemapperPreset.Default,softness=.18,diffuse=.4,specular=.8,bloomSize=20,bloomFrom=1.6,blur=.05}

local ADAPT=.1 -- насколько глаз привыкает к темноте в обычном доме днём
local LAMP_OUTSIDE,LAMP_INSIDE=1.15,1.25 -- яркость ламп относительно карты
local FIRE=2.6 -- яркость костра

-- Подземелья: ни солнца, ни неба.
local CAVE:Look={sun=0,exposure=.35,density=.08,haze=0,glare=0,offset=0,rays=0,bloom=.35,saturation=-.05,contrast=.08,
	ambient=rgb(20,22,24),sky=rgb(20,22,24),shift=BLACK,air=rgb(20,22,24),decay=rgb(12,13,14),cloud=rgb(60,62,66),tint=WHITE}

-- Бункер: солнце и небо остаются уличными, их видно через лестницу.
local function bunkerLook(out:Look):Look
	local look=table.clone(out)
	look.exposure,look.density,look.haze=.7,.36,1.8
	look.bloom,look.saturation,look.contrast=.3,-.22,.06
	look.ambient,look.tint=rgb(38,40,45),WHITE
	return look
end

-- «Как в Сталкере»: низкое грязно-жёлтое небо, ровный свет почти без резких теней, даль тонет в дымке.
local HOURS:{{at:number,look:Look}}={
	{at=0,look={sun=.9,exposure=.75,density=.42,haze=1.8,glare=0,offset=.05,rays=0,bloom=.35,saturation=-.42,contrast=.16,
		ambient=rgb(34,41,44),sky=rgb(64,76,82),shift=BLACK,air=rgb(40,50,54),decay=rgb(20,25,28),cloud=rgb(58,66,70),tint=rgb(206,224,222)}},
	{at=5,look={sun=.9,exposure=.65,density=.46,haze=2.2,glare=0,offset=.05,rays=0,bloom=.35,saturation=-.4,contrast=.16,
		ambient=rgb(36,43,45),sky=rgb(70,82,84),shift=BLACK,air=rgb(52,60,60),decay=rgb(32,36,36),cloud=rgb(62,68,68),tint=rgb(210,226,220)}},
	{at=6.6,look={sun=1.3,exposure=.4,density=.5,haze=2.8,glare=.15,offset=.1,rays=.04,bloom=.45,saturation=-.3,contrast=.16,
		ambient=rgb(44,42,36),sky=rgb(98,94,82),shift=rgb(70,46,20),air=rgb(148,134,108),decay=rgb(118,100,74),cloud=rgb(150,136,114),tint=rgb(238,228,204)}},
	{at=9,look={sun=2,exposure=.42,density=.42,haze=2.4,glare=.1,offset=.12,rays=.04,bloom=.4,saturation=-.3,contrast=.18,
		ambient=rgb(56,56,46),sky=rgb(126,124,106),shift=rgb(52,42,20),air=rgb(148,146,124),decay=rgb(98,92,70),cloud=rgb(150,147,130),tint=rgb(238,234,208)}},
	{at=13,look={sun=2.3,exposure=.45,density=.4,haze=2.3,glare=.1,offset=.12,rays=.04,bloom=.4,saturation=-.3,contrast=.18,
		ambient=rgb(58,58,48),sky=rgb(132,130,112),shift=rgb(46,40,22),air=rgb(150,149,130),decay=rgb(98,94,74),cloud=rgb(152,150,134),tint=rgb(238,235,210)}},
	{at=16.4,look={sun=2.1,exposure=.42,density=.42,haze=2.5,glare=.2,offset=.1,rays=.06,bloom=.45,saturation=-.26,contrast=.18,
		ambient=rgb(54,50,40),sky=rgb(122,114,94),shift=rgb(84,58,24),air=rgb(158,144,112),decay=rgb(118,94,62),cloud=rgb(156,144,120),tint=rgb(242,230,202)}},
	{at=17.8,look={sun=1.7,exposure=.55,density=.46,haze=2.9,glare=.35,offset=.08,rays=.08,bloom=.5,saturation=-.2,contrast=.18,
		ambient=rgb(54,48,40),sky=rgb(112,100,82),shift=rgb(120,62,20),air=rgb(164,134,94),decay=rgb(116,96,58),cloud=rgb(158,140,100),tint=rgb(244,222,194)}},
	{at=19.4,look={sun=.9,exposure=.6,density=.46,haze=2.2,glare=.1,offset=.05,rays=0,bloom=.4,saturation=-.34,contrast=.16,
		ambient=rgb(38,42,43),sky=rgb(78,84,84),shift=BLACK,air=rgb(76,74,70),decay=rgb(56,48,42),cloud=rgb(82,80,76),tint=rgb(224,224,212)}},
	{at=21.5,look={sun=.9,exposure=.75,density=.42,haze=1.8,glare=0,offset=.05,rays=0,bloom=.35,saturation=-.42,contrast=.16,
		ambient=rgb(34,41,44),sky=rgb(64,76,82),shift=BLACK,air=rgb(40,50,54),decay=rgb(20,25,28),cloud=rgb(58,66,70),tint=rgb(206,224,222)}},
}

local WEATHER:{[string]:Weather}={
	Overcast=weather(1,0,0,0,.86,.72,0),
	Fog=weather(.7,0,.2,1.8,.94,.85,-.06,rgb(238,240,234),rgb(244,248,240)),
	LightRain=weather(.55,-.05,.08,.6,.95,.86,-.06,rgb(196,202,204),rgb(232,240,244)),
	HeavyStorm=weather(.35,-.12,.14,1,1,.98,-.1,rgb(138,144,150),rgb(214,226,236)),
	ClearDusk=weather(1.3,.05,-.06,-.6,.62,.6,.1,rgb(255,248,236)),
	BlowoutWarning=painted(weather(.8,0,.08,1,.96,.92,.12,rgb(230,130,100),rgb(255,216,192)),.75,rgb(166,88,58),rgb(104,40,30)),
	BlowoutActive=painted(weather(.7,.05,.2,2.6,1,1,.3,rgb(255,92,74),rgb(255,150,128)),.95,rgb(196,48,34),rgb(118,16,22)),
	BlowoutAftermath=painted(weather(.7,0,.12,1.2,.92,.85,-.08,rgb(214,200,206),rgb(238,230,240)),.5,rgb(120,110,116),rgb(68,58,64)),
}

local function mixLook(a:Look,b:Look,t:number):Look
	local out:any={}
	for key,from in a::any do
		local to=(b::any)[key]
		out[key]=if type(from)=="number" then from+(to-from)*t else from:Lerp(to,t)
	end
	return out
end
local function mixWeather(a:Weather,b:Weather,t:number):Weather
	return mixLook(a::any,b::any,t)::any
end
local function times(a:Color3,b:Color3):Color3 return Color3.new(a.R*b.R,a.G*b.G,a.B*b.B) end

local function hourly(hour:number):Look
	local list=HOURS
	for i,key in list do
		local after=list[i+1]
		local ends=if after then after.at else 24
		if hour>=key.at and hour<ends then
			local to=if after then after.look else list[1].look
			return mixLook(key.look,to,(hour-key.at)/(ends-key.at))
		end
	end
	return list[1].look
end

-- 0 ночью, 1 днём: по силе солнца в ключе часа.
local function daylight(base:Look):number return math.clamp((base.sun-1.3)/1,0,1) end

local Light={}

local DEEP=-30 -- ниже этой высоты на карте только подземелья
-- Насколько точка внутри бункера Якова (0..1). На верхнем марше значение растёт плавно.
-- Размеры те же, что в scripts/studio/bunker_hill.luau: комната под холмом и три марша к порталу.
function Light.bunker(at:Vector3):number
	if at.Y<-12 or at.Y>18 then return 0 end
	if at.Z>43 and at.Z<=70 then return if at.X>-63 and at.X<-40 and at.Y<0 then 1 else 0 end
	if at.Z>70 and at.Z<95 and at.X>-74 and at.X<-48 then return math.clamp((18-at.Y)/6,0,1) end
	return 0
end

-- Вид с учётом погоды, крыши над головой, бункера и подземелья (всё 0..1).
function Light.look(hour:number,w:Weather,roof:number,bunker:number,cave:number):Look
	local base=hourly(hour)
	local day=daylight(base)
	local out=table.clone(base)
	out.sun=base.sun*w.sun
	out.exposure=base.exposure+w.exposure+ADAPT*roof*day
	out.density=base.density+w.fog
	out.haze=math.max(0,base.haze+w.haze)
	out.rays=base.rays*math.clamp(w.sun,0,1)
	out.glare=base.glare*math.clamp(w.sun,0,1)
	out.saturation=base.saturation+w.saturation
	out.shift=BLACK:Lerp(base.shift,math.clamp(w.sun,0,1))
	-- воздух темнеет вместе с тучами, а при выбросе красится целиком
	local gloom=times(base.air,w.cloud:Lerp(WHITE,.35))
	local level=.25+.75*day
	out.air=gloom:Lerp(BLACK:Lerp(w.air,level),w.paint)
	out.decay=times(base.decay,w.cloud:Lerp(WHITE,.35)):Lerp(BLACK:Lerp(w.decay,level),w.paint)
	out.cloud=times(base.cloud,w.cloud)
	out.tint=times(base.tint,w.tint)
	if bunker>0 then out=mixLook(out,bunkerLook(out),bunker) end
	return if cave>0 then mixLook(out,CAVE,cave) else out
end

local function effect(kind:string,name:string):any
	local found=Lighting:FindFirstChild(name)
	if found then return found end
	local made=Instance.new(kind::any)
	made.Name=name
	made.Parent=Lighting
	return made
end

-- Записать только то, что заметно изменилось: каждая запись в Lighting стоит пересчёта неба.
local function put(target:any,key:string,value:any)
	local now=target[key]
	if type(value)=="number" then
		if math.abs(now-value)<.002 then return end
	elseif typeof(value)=="Color3" then
		if math.abs(now.R-value.R)+math.abs(now.G-value.G)+math.abs(now.B-value.B)<.006 then return end
	elseif now==value then return end
	target[key]=value
end

function Light.apply(look:Look,w:Weather,inside:number)
	local L:any=Lighting
	local finish=if inside>=.5 then INSIDE else OUTSIDE
	local function blend(key:string):number
		local from=(OUTSIDE::any)[key]
		return from+((INSIDE::any)[key]-from)*inside
	end
	put(L,"Brightness",look.sun)
	put(L,"ExposureCompensation",look.exposure)
	put(L,"Ambient",look.ambient)
	put(L,"OutdoorAmbient",look.sky)
	put(L,"ColorShift_Top",look.shift)
	put(L,"ColorShift_Bottom",BLACK)
	put(L,"ShadowSoftness",blend("softness"))
	put(L,"EnvironmentDiffuseScale",blend("diffuse"))
	put(L,"EnvironmentSpecularScale",blend("specular"))
	local air=effect("Atmosphere","ZoneAtmosphere")
	put(air,"Density",look.density)
	put(air,"Haze",look.haze)
	put(air,"Glare",look.glare)
	put(air,"Offset",look.offset)
	put(air,"Color",look.air)
	put(air,"Decay",look.decay)
	local grade=effect("ColorCorrectionEffect","ZoneColorGrade")
	put(grade,"TintColor",look.tint)
	put(grade,"Saturation",look.saturation)
	put(grade,"Contrast",look.contrast)
	put(grade,"Brightness",0)
	put(effect("ColorGradingEffect","ZoneTone"),"TonemapperPreset",finish.tone)
	local bloom=effect("BloomEffect","ZoneBloom")
	put(bloom,"Intensity",look.bloom)
	put(bloom,"Size",blend("bloomSize"))
	put(bloom,"Threshold",blend("bloomFrom"))
	put(effect("SunRaysEffect","ZoneSunRays"),"Intensity",look.rays)
	put(effect("DepthOfFieldEffect","ZoneDepthOfField"),"FarIntensity",blend("blur"))
	local clouds=workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		put(clouds,"Cover",w.cover)
		put(clouds,"Density",w.thick)
		put(clouds,"Color",look.cloud)
	end
end

-- Лампы карты: тени у ближайших, под землёй часть ламп мигает.
-- Костры живут ниже, аномалии мигают на сервере.
type Lamp={light:Light,at:BasePart,base:number,faulty:boolean,phase:number,huge:boolean,bounce:PointLight?}
local BOUNCE=.28 -- доля света, которая возвращается от пола и стен
local SHADOWS=8
local SHADOW_RANGE=80

local function lamps(world:Instance):(eye:Vector3)->()
	local list:{[Light]:Lamp}={}
	local function add(d:Instance)
		if not d:IsA("Light") or list[d] then return end
		local part=d.Parent
		if not (part and part:IsA("BasePart")) or part.Name=="Core" or part.Name=="Embers" then return end
		local seed=math.floor(math.abs(part.Position.X*7+part.Position.Z*13))
		local deep=part.Position.Y<DEEP
		local power=if deep or Light.bunker(part.Position)>0 then LAMP_INSIDE else LAMP_OUTSIDE
		-- ядро или кристалл светит из середины самого себя: с тенями оно закрыло бы весь свой свет
		local huge=math.max(part.Size.X,part.Size.Y,part.Size.Z)>7
		-- Под землёй движок не учитывает Ambient, и всё вне прямого света было бы чёрным. Бункер торговца тоже под холмом.
		-- Отражённый свет лампы заменяет слабый источник без теней ближе к полу.
		local bounce:PointLight?=nil
		if (deep or Light.bunker(part.Position)>0) and not huge then
			local at=Instance.new("Attachment")
			at.Name="ZoneBounce"
			at.Parent=part
			at.WorldPosition=part.Position-Vector3.new(0,5,0)
			local soft=Instance.new("PointLight")
			soft.Color=d.Color:Lerp(WHITE,.25)
			soft.Range=if d:IsA("PointLight") then d.Range else 30
			soft.Brightness=d.Brightness*power*BOUNCE
			soft.Shadows=false
			soft.Parent=at
			bounce=soft
		end
		list[d]={bounce=bounce,huge=huge,light=d,at=part,base=d.Brightness*power,faulty=deep and seed%3==0,phase=seed%17}
	end
	for _,d in world:GetDescendants() do add(d) end
	world.DescendantAdded:Connect(add)
	world.DescendantRemoving:Connect(function(d) if d:IsA("Light") then list[d]=nil end end)
	local near:{{lamp:Lamp,far:number}}={}
	local sortAt=0
	return function(eye)
		local now=os.clock()
		if now>=sortAt then
			sortAt=now+.5
			table.clear(near)
			for _,lamp in list do
				table.insert(near,{lamp=lamp,far=(lamp.at.Position-eye).Magnitude})
			end
			table.sort(near,function(a,b) return a.far<b.far end)
			for i,item in near do
				local cast=i<=SHADOWS and item.far<SHADOW_RANGE and not item.lamp.huge
				if item.lamp.light.Shadows~=cast then item.lamp.light.Shadows=cast end
				if not item.lamp.faulty then put(item.lamp.light,"Brightness",item.lamp.base) end
			end
		end
		for _,item in near do
			if item.far>150 then break end
			local lamp=item.lamp
			if lamp.faulty then
				-- старая лампа: долго горит ровно, потом несколько раз сбивается
				local fit=math.noise(now*.35,lamp.phase)>.18 and math.noise(now*14,lamp.phase+9)>.05
				local level=lamp.base*(if fit then .25 else 1)
				put(lamp.light,"Brightness",level)
				if lamp.bounce then put(lamp.bounce,"Brightness",level*BOUNCE) end
			end
		end
	end
end

-- Костры. На карте свет лежит в самых углях и упирается в поленья, поэтому клиент держит свой огонь
-- над костром: он мягко дрожит и чуть ходит из стороны в сторону, отчего живут и тени.
local FIRE_RANGE=140

local function fires(world:Instance):(eye:Vector3,day:number)->()
	type Fire={ember:BasePart,source:Light,at:Attachment,light:PointLight,seed:number}
	local list:{[Instance]:Fire}={}
	local function add(d:Instance)
		if d.Name~="CampfireLight" or not d:IsA("Light") or list[d] then return end
		local ember=d.Parent
		if not (ember and ember:IsA("BasePart")) then return end
		local at=Instance.new("Attachment")
		at.Name="ZoneFire"
		at.Parent=ember
		local light=Instance.new("PointLight")
		light.Color=Color3.fromRGB(255,156,84)
		light.Range=42
		light.Shadows=true
		light.Parent=at
		d.Enabled=false
		local flame=ember:FindFirstChild("Flame")
		if flame and flame:IsA("ParticleEmitter") then
			flame.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1.5),NumberSequenceKeypoint.new(.35,2.3),NumberSequenceKeypoint.new(1,.3)})
			flame.LightInfluence=0
			flame.Brightness=2.5
			flame.ZOffset=.6
		end
		list[d]={ember=ember,source=d,at=at,light=light,seed=math.abs(ember.Position.X*.37+ember.Position.Z*.71)%50}
	end
	for _,d in world:GetDescendants() do add(d) end
	world.DescendantAdded:Connect(function(d) task.defer(add,d) end)
	world.DescendantRemoving:Connect(function(d) list[d]=nil end)
	return function(eye,day)
		local t=os.clock()
		local power=FIRE*(1-.8*day) -- днём огонь почти не виден на свету
		for _,fire in list do
			local near=(fire.ember.Position-eye).Magnitude<FIRE_RANGE
			local lit=near and fire.ember.Transparency<1 and (fire.ember.Parent::Instance):GetAttribute("IsLit")~=false
			if fire.light.Enabled~=lit then fire.light.Enabled=lit end
			if lit then
				local a,b=math.noise(t*2.6,fire.seed),math.noise(t*7,fire.seed+20)
				fire.light.Brightness=power*(1+a*.35+b*.25)
				fire.at.WorldPosition=fire.ember.Position+Vector3.new(b*.35,2.3+a*.3,a*.35)
			end
		end
	end
end

local UP={Vector3.new(0,1,0),Vector3.new(.7,1,0),Vector3.new(-.7,1,0),Vector3.new(0,1,.7),Vector3.new(0,1,-.7)}

function Light.start(zone:Instance)
	local assets=zone:WaitForChild("WorldAssets",30)
	local state=assets and assets:WaitForChild("WorldState",30)
	local world=workspace:WaitForChild("ZoneWorld",30)
	if not (state and world) then return end
	local tend=lamps(world)
	local burn=fires(world)
	local day=0
	local function target():Weather
		local name=state:GetAttribute("WeatherState")
		return WEATHER[if type(name)=="string" then name else ""] or WEATHER.Overcast
	end
	local from,to=target(),target()
	local since,length=os.clock(),0
	local current=to
	local function turn(seconds:number)
		from,to=current,target()
		since,length=os.clock(),seconds
	end
	state:GetAttributeChangedSignal("WeatherState"):Connect(function()
		turn(if state:GetAttribute("WeatherState")=="BlowoutActive" then 3 else 9)
	end)
	local params=RaycastParams.new()
	params.RespectCanCollide=true
	params.IgnoreWater=true
	local roof,covered,cave,bunker=0,0,0,0
	local look:Look?=nil
	local nextLook,nextRoof=0,0
	local flash,nextFlash=0,os.clock()+8
	local fresh=true
	Run.PreRender:Connect(function(dt)
		local camera=workspace.CurrentCamera
		if not camera then return end
		local now=os.clock()
		local eye=camera.CFrame.Position
		if now>=nextRoof then
			nextRoof=now+.25
			local hits=0
			for _,up in UP do
				if workspace:Raycast(eye,up*45,params) then hits+=1 end
			end
			covered=hits/#UP
		end
		local under=if eye.Y<DEEP then 1 else 0
		local room=Light.bunker(eye)
		if fresh then roof,cave,bunker,fresh=covered,under,room,false end
		-- на свет глаз перестраивается быстрее, чем к темноте
		roof+=(covered-roof)*(1-math.exp(-dt*(if covered>roof then .9 else 2)))
		bunker=if math.abs(room-bunker)>.9 then room else bunker+(room-bunker)*(1-math.exp(-dt*4))
		cave=if math.abs(under-cave)>.5 then under else cave+(under-cave)*(1-math.exp(-dt*3))
		burn(eye,day)
		if now>=nextLook then
			nextLook=now+.1
			local t=if length>0 then math.clamp((now-since)/length,0,1) else 1
			current=if t>=1 then to else mixWeather(from,to,t*t*(3-2*t))
			look=Light.look(Lighting.ClockTime,current,roof,bunker,cave)
			Light.apply(look::Look,current,math.max(bunker,cave))
			day=daylight(hourly(Lighting.ClockTime))
			tend(eye)
		end
		-- молнии в грозу и толчки света на пике выброса
		local name=state:GetAttribute("WeatherState")
		if name=="HeavyStorm" or name=="BlowoutActive" then
			if now>=nextFlash then
				flash=1
				nextFlash=now+(if name=="HeavyStorm" then math.random(5,16) else 3)
			end
		elseif nextFlash<now then nextFlash=now+4 end
		if flash>0 and look then
			flash=math.max(0,flash-dt*3)
			local beat=flash*(if flash>.55 and flash<.7 then .2 else 1) -- разряд двойной
			Lighting.ExposureCompensation=look.exposure+beat*1.1*(1-roof*.7)*(1-math.max(bunker,cave))
		end
	end)
end

return Light
