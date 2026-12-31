--!strict
-- Дождь вокруг камеры. Погоду задаёт сервер (WorldState.WeatherState), капли рисует клиент:
-- только рядом с игроком и только под открытым небом, поэтому в домах и под землёй сухо.
local Run=game:GetService("RunService")
local Fx=require(script.Parent.Fx)
local RATE:{[string]:number}={LightRain=450,HeavyStorm=1100,BlowoutAftermath=160}
local LAYERS=3 -- один излучатель движок ограничивает, густой ливень собирается из трёх
local HEIGHT=24
local SPEED=78

local Rain={}
local held:string?=nil
-- Сцена меню задаёт дождь сама; nil возвращает погоду сервера.
function Rain.hold(kind:string?) held=kind end
-- Идёт сцена со своей погодой: тумана в ней нет (MistController).
function Rain.staged():boolean return held~=nil end

function Rain.start(zone:Instance)
	local assets=zone:WaitForChild("WorldAssets",30)
	local state=assets and assets:WaitForChild("WorldState",30)
	if not state then return end
	local sky=Instance.new("Part")
	sky.Name="ZoneRain"
	sky.Size=Vector3.new(40,1,40)
	sky.Anchored=true
	sky.CanCollide=false
	sky.CanTouch=false
	sky.CanQuery=false
	sky.CastShadow=false
	sky.Transparency=1
	local layers:{ParticleEmitter}={}
	for i=1,LAYERS do
		local drops=Instance.new("ParticleEmitter")
		drops.Texture=Fx.GLOW
		drops.EmissionDirection=Enum.NormalId.Bottom
		drops.Orientation=Enum.ParticleOrientation.FacingCameraWorldUp
		drops.Speed=NumberRange.new(SPEED*.9,SPEED*1.1)
		drops.Lifetime=NumberRange.new(.34,.42)
		drops.Size=NumberSequence.new(.26)
		drops.Squash=NumberSequence.new(3.4)
		drops.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.1,.2),NumberSequenceKeypoint.new(1,.35)})
		drops.Color=ColorSequence.new(Color3.fromRGB(196,206,212))
		drops.LightEmission=.1
		drops.LightInfluence=.6
		drops.Enabled=false
		drops.Parent=sky
		layers[i]=drops
	end
	sky.Parent=workspace
	local params=RaycastParams.new()
	params.RespectCanCollide=true
	params.IgnoreWater=true
	local rate=0
	local nextLook=0
	local falling=false
	Run.PreRender:Connect(function(dt)
		local camera=workspace.CurrentCamera
		if not camera then return end
		local name=state:GetAttribute("WeatherState")
		local kind=held or (if type(name)=="string" then name else "")
		if held then rate=RATE[kind] or 0 end
		rate+=((RATE[kind] or 0)-rate)*(1-math.exp(-dt*.5))
		local eye=camera.CFrame.Position
		local now=os.clock()
		if now>=nextLook then
			nextLook=now+.15
			falling=rate>10 and eye.Y>-30 and workspace:Raycast(eye,Vector3.new(0,60,0),params)==nil
			for _,drops in layers do
				drops.Rate=math.floor(rate)
				drops.Enabled=falling
			end
		end
		if not falling then return end
		local ahead=camera.CFrame.LookVector*Vector3.new(1,0,1)
		sky.CFrame=CFrame.new(eye+ahead*(if held then 27 else 18)+Vector3.new(0,HEIGHT,0))
	end)
end

return Rain
