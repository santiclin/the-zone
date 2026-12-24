-- ART:light_and_ground
-- Цвет грунтов под новые текстуры и пасмурный осенний свет.
for _,n in {"M_build","M_detail","M_ground","M_soil"} do local m=workspace.ArtStaging:FindFirstChild(n) if m then m:Destroy() end end
local T=workspace.Terrain
local function c(m,r,g,b) T:SetMaterialColor(Enum.Material[m],Color3.fromRGB(r,g,b)) end
c("Grass",150,150,104) c("LeafyGrass",112,100,80) c("Ground",150,134,110) c("Mud",122,106,86) c("Asphalt",132,132,128) c("Rock",150,146,136) c("Slate",136,136,130) c("Concrete",168,166,156) c("Sand",166,152,124) c("Cobblestone",150,148,138) c("CrackedLava",96,78,66) c("Basalt",120,118,116)
local L=game.Lighting
L.LightingStyle=Enum.LightingStyle.Realistic
L.Brightness=2.4 L.ExposureCompensation=.35 L.EnvironmentDiffuseScale=.85 L.EnvironmentSpecularScale=.6 L.ShadowSoftness=.55
L.Ambient=Color3.fromRGB(70,74,68) L.OutdoorAmbient=Color3.fromRGB(128,132,124)
local cc=L.ZoneColorGrade cc.Contrast=.08 cc.Saturation=-.22 cc.TintColor=Color3.fromRGB(240,240,226)
local s=game.ServerScriptService.ZoneWorld.ZoneWorldAtmosphere
local src=s.Source
local function rep(a,b) local i,j=src:find(a,1,true) assert(i,a) src=src:sub(1,i-1)..b..src:sub(j+1) end
rep("Lighting.Brightness = 2.15 - nightFactor * 1.25","Lighting.Brightness = 2.4 - nightFactor * 1.5")
rep("Lighting.Ambient = Color3.fromRGB(112, 118, 106):Lerp(Color3.fromRGB(22, 26, 32), nightFactor)","Lighting.Ambient = Color3.fromRGB(70, 74, 68):Lerp(Color3.fromRGB(20, 24, 30), nightFactor)")
rep("Lighting.OutdoorAmbient = Color3.fromRGB(112, 118, 106):Lerp(Color3.fromRGB(34, 40, 48), nightFactor)","Lighting.OutdoorAmbient = Color3.fromRGB(128, 132, 124):Lerp(Color3.fromRGB(34, 40, 48), nightFactor)")
s.Source=src
local lights={} for _,d in workspace.ZoneWorld:GetDescendants() do if d:IsA("Light") then local k=d.Parent.Name.."/"..d.Name.." r"..d.Range.." b"..math.floor(d.Brightness*10)/10 lights[k]=(lights[k] or 0)+1 end end
local o={} for k,v in lights do table.insert(o,k.." x"..v) end table.sort(o)
return table.concat(o,"\n")
