-- ART:world_kit
-- Общие детали для скриптов новых локаций. Сам по себе ничего не строит: текст ставится перед скриптом локации
-- (loadstring(world_kit.Source .. "\n" .. pripyat.Source)). Модели: scripts/blender/town.py.
-- Библиотека сеток собирается один раз из Workspace.ArtStaging (P_City, P_Park, P_Npp2, P_Wild) и лежит в ServerStorage.ZoneWorldAssets.Town.
local CS = game:GetService("CollectionService")
local M = Enum.Material
local C = Color3.fromRGB
local V3, CF = Vector3.new, CFrame.new
local ASSETS = game.ServerStorage.ZoneWorldAssets
local WORLD = workspace.ZoneWorld
local CEN: { [string]: Vector3 } = {
	["Hotel__Concrete"]=Vector3.new(0.0000,44.9000,7.4000),
	["Hotel__CorrodedMetal"]=Vector3.new(0.0000,46.6051,0.0000),
	["Hotel__Glass"]=Vector3.new(0.0000,40.9000,0.0000),
	["Hotel__Metal"]=Vector3.new(-6.0000,86.8098,8.4000),
	["Hotel__Plaster"]=Vector3.new(0.0000,45.9000,0.0000),
	["Hotel__Slate"]=Vector3.new(0.0000,41.8500,0.0000),
	["Hotel__Wood"]=Vector3.new(0.0000,40.9000,0.0000),
	["Hotel__WoodPlanks"]=Vector3.new(0.2350,41.8250,-0.0000),
	["Palace__Concrete"]=Vector3.new(0.0000,21.0000,6.4500),
	["Palace__CorrodedMetal"]=Vector3.new(0.0000,18.7400,2.3934),
	["Palace__Glass"]=Vector3.new(0.0000,13.0000,-0.1500),
	["Palace__Metal"]=Vector3.new(0.0000,33.3088,31.4000),
	["Palace__Plaster"]=Vector3.new(0.0000,21.0000,3.7250),
	["Palace__Slate"]=Vector3.new(0.0000,21.6250,0.0000),
	["Palace__Wood"]=Vector3.new(0.0000,13.0000,-0.1500),
	["Palace__WoodPlanks"]=Vector3.new(0.1100,12.7500,0.0000),
	["School__Concrete"]=Vector3.new(0.0000,17.3000,4.3500),
	["School__CorrodedMetal"]=Vector3.new(0.0000,22.5909,0.0000),
	["School__Glass"]=Vector3.new(0.0000,18.3500,0.0000),
	["School__Rubber"]=Vector3.new(0.0000,16.5000,-0.0000),
	["School__Slate"]=Vector3.new(0.0000,18.1000,0.0000),
	["School__Wood"]=Vector3.new(0.0000,18.3500,0.0000),
	["School__WoodPlanks"]=Vector3.new(12.2600,18.4000,-0.0000),
	["Slab9A__Concrete"]=Vector3.new(0.0000,45.2625,4.3750),
	["Slab9A__CorrodedMetal"]=Vector3.new(0.0000,48.3509,2.7111),
	["Slab9A__Glass"]=Vector3.new(0.0000,43.9440,0.0000),
	["Slab9A__Plaster"]=Vector3.new(4.5000,48.0000,0.0000),
	["Slab9A__Rubber"]=Vector3.new(0.0000,42.0400,0.0000),
	["Slab9A__Slate"]=Vector3.new(0.0000,46.5000,0.0000),
	["Slab9A__Wood"]=Vector3.new(0.0000,43.9890,0.0000),
	["Slab9A__WoodPlanks"]=Vector3.new(-1.0100,43.8000,-0.0000),
	["Slab9B__Concrete"]=Vector3.new(0.0000,45.2625,4.3750),
	["Slab9B__CorrodedMetal"]=Vector3.new(0.0000,48.8200,2.7111),
	["Slab9B__Glass"]=Vector3.new(0.0000,43.9440,0.0000),
	["Slab9B__Plaster"]=Vector3.new(4.5000,48.0000,0.0000),
	["Slab9B__Rubber"]=Vector3.new(0.0000,42.0400,0.0000),
	["Slab9B__Slate"]=Vector3.new(0.0000,46.5000,0.0000),
	["Slab9B__Wood"]=Vector3.new(0.0000,43.9890,0.0000),
	["Slab9B__WoodPlanks"]=Vector3.new(0.0000,43.8000,-0.0000),
	["Store__Concrete"]=Vector3.new(0.0000,13.2000,5.2000),
	["Store__CorrodedMetal"]=Vector3.new(0.0000,7.9400,4.9050),
	["Store__Glass"]=Vector3.new(0.0000,11.0500,-0.1000),
	["Store__Metal"]=Vector3.new(5.7224,22.9491,20.5000),
	["Store__Slate"]=Vector3.new(0.0000,12.6000,0.0000),
	["Store__Wood"]=Vector3.new(0.0000,11.0500,-0.1000),
	["Store__WoodPlanks"]=Vector3.new(-40.5000,17.0000,-20.1000),
	["Tower16__Concrete"]=Vector3.new(0.0000,74.3000,4.3500),
	["Tower16__CorrodedMetal"]=Vector3.new(0.0000,83.3900,0.0000),
	["Tower16__Glass"]=Vector3.new(0.0000,72.1680,0.0000),
	["Tower16__Metal"]=Vector3.new(0.0000,153.5661,15.9625),
	["Tower16__Plaster"]=Vector3.new(0.0000,76.1000,0.0000),
	["Tower16__Rubber"]=Vector3.new(0.0000,70.3400,0.0000),
	["Tower16__Slate"]=Vector3.new(0.0000,71.9000,0.0000),
	["Tower16__Wood"]=Vector3.new(0.0000,72.2130,0.0000),
	["Tower16__WoodPlanks"]=Vector3.new(0.0000,80.6312,0.0000),
	["Autodrom__Concrete"]=Vector3.new(0.0000,0.1500,0.0000),
	["Autodrom__CorrodedMetal"]=Vector3.new(0.0000,8.2333,0.0000),
	["Autodrom__DiamondPlate"]=Vector3.new(0.0000,0.5000,0.0000),
	["Autodrom__Metal"]=Vector3.new(-0.4003,14.8970,0.0000),
	["Autodrom__Rubber"]=Vector3.new(0.0000,1.1000,0.0000),
	["Bench__Concrete"]=Vector3.new(0.0000,0.8000,0.0000),
	["Bench__WoodPlanks"]=Vector3.new(0.0000,2.5289,-0.1030),
	["Bumper__CorrodedMetal"]=Vector3.new(0.0000,5.1000,-2.5000),
	["Bumper__Metal"]=Vector3.new(0.0000,2.5086,0.6288),
	["Bumper__Plastic"]=Vector3.new(0.0000,1.2000,0.0000),
	["Bumper__Rubber"]=Vector3.new(0.0000,1.8409,0.0000),
	["Bus__CorrodedMetal"]=Vector3.new(0.0000,3.1619,0.0000),
	["Bus__Glass"]=Vector3.new(0.0000,6.9000,-0.5750),
	["Bus__Metal"]=Vector3.new(0.0000,5.8750,0.0000),
	["Bus__Plaster"]=Vector3.new(0.0000,4.0000,0.0000),
	["Bus__Rubber"]=Vector3.new(0.0000,1.4000,0.5000),
	["Bus__Slate"]=Vector3.new(0.0000,6.9000,5.5250),
	["Bus__Wood"]=Vector3.new(0.0000,6.9000,-0.0100),
	["Kiosk__CorrodedMetal"]=Vector3.new(0.0000,4.4000,0.0000),
	["Kiosk__Glass"]=Vector3.new(0.0750,5.0000,0.0750),
	["Kiosk__Metal"]=Vector3.new(0.0000,7.4000,0.0000),
	["Kiosk__Plaster"]=Vector3.new(0.0000,7.5016,3.7500),
	["Kiosk__Slate"]=Vector3.new(0.0000,5.0000,-3.3000),
	["Kiosk__WoodPlanks"]=Vector3.new(0.0000,3.4000,3.9000),
	["Lamp__Concrete"]=Vector3.new(0.0000,10.0000,0.0000),
	["Lamp__CorrodedMetal"]=Vector3.new(0.0000,20.5000,2.3000),
	["Lamp__Glass"]=Vector3.new(0.0000,21.3000,5.6000),
	["Lamp__Metal"]=Vector3.new(0.0000,21.6000,5.6000),
	["NppSign__Concrete"]=Vector3.new(0.0000,6.2500,0.0000),
	["NppSign__Metal"]=Vector3.new(-1.3055,6.9491,1.3000),
	["Phone__CorrodedMetal"]=Vector3.new(0.0000,4.1750,0.0000),
	["Phone__Glass"]=Vector3.new(0.0000,3.8000,0.0000),
	["Phone__Metal"]=Vector3.new(0.0000,5.9903,0.1750),
	["Phone__Rubber"]=Vector3.new(-0.7500,4.8000,-0.9000),
	["Slogan__CorrodedMetal"]=Vector3.new(0.0000,7.4684,-2.9748),
	["Slogan__Metal"]=Vector3.new(-2.0000,8.4948,0.4000),
	["Stele__Concrete"]=Vector3.new(0.0000,7.5000,0.0000),
	["Stele__Metal"]=Vector3.new(-13.0000,13.4117,1.4000),
	["Stop__Concrete"]=Vector3.new(0.0000,5.5247,0.0000),
	["Stop__Metal"]=Vector3.new(0.0000,11.5521,5.2000),
	["Stop__WoodPlanks"]=Vector3.new(0.0000,2.2000,-2.4000),
	["SwingBoats__CorrodedMetal"]=Vector3.new(0.0000,6.6352,-1.0329),
	["SwingBoats__Plastic"]=Vector3.new(0.0000,4.7697,-1.6655),
	["SwingBoats__WoodPlanks"]=Vector3.new(0.0000,4.5161,-1.6753),
	["Cooling__Concrete"]=Vector3.new(-0.0000,45.6247,-0.8332),
	["Cooling__CorrodedMetal"]=Vector3.new(0.0000,85.9961,0.0000),
	["Fence__Concrete"]=Vector3.new(0.0000,4.5500,0.0000),
	["Pylon__CorrodedMetal"]=Vector3.new(0.0000,46.0248,0.0000),
	["Pylon__Glass"]=Vector3.new(0.0000,72.3500,0.0000),
	["Sarc__Concrete"]=Vector3.new(-10.7750,51.9442,5.9533),
	["Sarc__CorrodedMetal"]=Vector3.new(-10.2500,59.7714,-2.7500),
	["Sarc__Metal"]=Vector3.new(0.0000,87.8479,-7.4996),
	["Sarc__Rubber"]=Vector3.new(-23.0000,35.0000,34.0400),
	["Stack__CorrodedMetal"]=Vector3.new(0.0000,83.9064,0.0000),
	["Stack__Metal"]=Vector3.new(0.0000,80.0000,0.0000),
	["Stack__Plaster"]=Vector3.new(0.0000,125.0000,0.0000),
	["Stack__Slate"]=Vector3.new(0.0000,169.1000,0.0000),
	["Turbohall__Concrete"]=Vector3.new(0.0000,23.2500,0.0000),
	["Turbohall__CorrodedMetal"]=Vector3.new(0.0000,31.6400,0.0000),
	["Turbohall__Glass"]=Vector3.new(0.0000,30.8500,0.0000),
	["Turbohall__Metal"]=Vector3.new(0.0000,54.0000,0.0000),
	["Turbohall__Slate"]=Vector3.new(-5.0000,23.0000,0.0500),
	["Turbohall__Wood"]=Vector3.new(0.0000,23.0000,0.0000),
	["Turbohall__WoodPlanks"]=Vector3.new(-25.0000,9.0000,-28.1000),
	["Unit3__Concrete"]=Vector3.new(0.0000,53.0000,0.0000),
	["Unit3__CorrodedMetal"]=Vector3.new(-1.8505,30.2000,4.5854),
	["Unit3__Glass"]=Vector3.new(0.0000,26.7500,41.4000),
	["Unit3__Metal"]=Vector3.new(30.0000,95.5000,12.0000),
	["Unit3__Plaster"]=Vector3.new(0.0000,56.0000,4.7000),
	["Unit3__Rubber"]=Vector3.new(6.0000,72.0000,-4.0000),
	["Unit3__Slate"]=Vector3.new(0.0000,57.6250,0.0000),
	["Unit3__Wood"]=Vector3.new(0.0000,26.7500,41.5200),
	["Barge__CorrodedMetal"]=Vector3.new(0.0000,9.2250,0.0000),
	["Barge__DiamondPlate"]=Vector3.new(0.0000,9.0000,0.0000),
	["Barge__Glass"]=Vector3.new(24.4000,14.6000,0.0000),
	["Barge__Ground"]=Vector3.new(-6.0000,12.0000,0.0000),
	["Barge__Plaster"]=Vector3.new(30.0000,13.4000,0.0000),
	["Crane__Concrete"]=Vector3.new(0.0000,33.0000,-13.0000),
	["Crane__CorrodedMetal"]=Vector3.new(0.0000,35.6353,20.6470),
	["Crane__Glass"]=Vector3.new(3.0000,34.0000,3.7000),
	["Crane__Metal"]=Vector3.new(0.0000,20.3500,-1.0000),
	["Crane__Rubber"]=Vector3.new(0.0000,50.0000,50.0000),
	["Duga__Concrete"]=Vector3.new(-30.0000,0.8000,0.0000),
	["Duga__CorrodedMetal"]=Vector3.new(-1.8670,56.0411,-16.9287),
	["Duga__Metal"]=Vector3.new(0.0000,57.6000,1.5873),
	["DugaMast__Concrete"]=Vector3.new(0.0000,0.8000,0.0000),
	["DugaMast__CorrodedMetal"]=Vector3.new(0.0000,56.0411,-17.2551),
	["Ship__CorrodedMetal"]=Vector3.new(2.6897,30.0000,0.0000),
	["Ship__Glass"]=Vector3.new(42.1500,33.8500,0.0000),
	["Ship__Metal"]=Vector3.new(0.0133,25.4000,0.0000),
	["Ship__Plaster"]=Vector3.new(8.0000,27.5771,1.8750),
	["Ship__Slate"]=Vector3.new(40.1500,25.9500,0.0000),
	["Ship__Wood"]=Vector3.new(42.1950,30.6500,0.0000),
	["Ship__WoodPlanks"]=Vector3.new(3.0000,15.0000,0.0000),
	["Bleacher__Concrete"]=Vector3.new(0.0000,2.3500,0.0000),
	["Bleacher__CorrodedMetal"]=Vector3.new(0.0000,3.4100,-0.2000),
	["Bleacher__WoodPlanks"]=Vector3.new(-0.0001,3.8481,-0.2000),
	["Dugout__CorrodedMetal"]=Vector3.new(0.0000,4.0687,-0.8143),
	["Dugout__Metal"]=Vector3.new(0.0000,4.0300,-0.7800),
	["Dugout__WoodPlanks"]=Vector3.new(0.0000,1.7000,-1.4500),
	["FloodMast__Concrete"]=Vector3.new(0.0000,0.4000,0.0000),
	["FloodMast__CorrodedMetal"]=Vector3.new(0.0000,36.4516,0.0000),
	["FloodMast__Glass"]=Vector3.new(0.0000,66.6100,3.3850),
	["FloodMast__Metal"]=Vector3.new(0.0000,66.6000,2.9602),
	["Goal__CorrodedMetal"]=Vector3.new(0.0000,3.5723,-3.0372),
	["Goal__Metal"]=Vector3.new(0.0000,3.5586,0.0000),
	["Goal__Plaster"]=Vector3.new(0.0000,3.3925,-4.1955),
	["Scoreboard__CorrodedMetal"]=Vector3.new(0.0000,10.8895,-3.2660),
	["Scoreboard__Plaster"]=Vector3.new(-0.6843,15.0372,0.6000),
	["Scoreboard__Slate"]=Vector3.new(0.0000,15.5000,0.0000),
	["StadiumGate__Concrete"]=Vector3.new(0.0000,8.6500,0.0000),
	["StadiumGate__CorrodedMetal"]=Vector3.new(0.0000,9.0354,-2.6072),
	["StadiumGate__Glass"]=Vector3.new(0.0000,5.0000,3.6000),
	["StadiumGate__Metal"]=Vector3.new(0.0000,13.9680,2.5400),
	["StadiumGate__Plaster"]=Vector3.new(0.0000,4.5000,0.0000),
	["StadiumGate__Wood"]=Vector3.new(0.0000,5.0000,3.7200),
	["Stand__Concrete"]=Vector3.new(0.0000,15.0000,-0.6000),
	["Stand__CorrodedMetal"]=Vector3.new(0.0000,18.1919,-0.2692),
	["Stand__Glass"]=Vector3.new(16.0000,6.6000,-11.3000),
	["Stand__Metal"]=Vector3.new(0.0022,31.9678,-0.5442),
	["Stand__Plaster"]=Vector3.new(0.0000,32.8000,10.6000),
	["Stand__Rubber"]=Vector3.new(0.0000,9.4000,-12.0200),
	["Stand__Slate"]=Vector3.new(-33.5000,6.6000,-11.2000),
	["Stand__Wood"]=Vector3.new(0.0000,6.6000,-11.4200),
	["Stand__WoodPlanks"]=Vector3.new(0.0006,10.6874,-2.3619),
	["Barn__Metal"]=Vector3.new(-0.1019,14.5605,-0.0607),
	["Barn__Plaster"]=Vector3.new(0.0000,14.0600,0.0000),
	["Barn__Slate"]=Vector3.new(0.0000,14.0600,0.0000),
	["Barn__Wood"]=Vector3.new(0.0000,9.4667,1.8284),
	["Barn__WoodPlanks"]=Vector3.new(-0.0007,9.8452,2.4828),
	["Bones__Plaster"]=Vector3.new(-0.1617,0.6201,0.0428),
	["Bones__Slate"]=Vector3.new(0.0587,0.6600,-1.2682),
	["Burnt__Brick"]=Vector3.new(0.0000,9.2000,0.0000),
	["Burnt__Plaster"]=Vector3.new(3.0000,5.2271,-1.5000),
	["Burnt__Slate"]=Vector3.new(0.0000,2.2750,0.0000),
	["Burnt__Wood"]=Vector3.new(-0.0347,4.1905,-0.0000),
	["Cart__CorrodedMetal"]=Vector3.new(2.1482,1.8250,-0.0000),
	["Cart__Wood"]=Vector3.new(2.0586,2.1005,2.9718),
	["Cart__WoodPlanks"]=Vector3.new(0.1354,3.2046,0.0000),
	["Cellar__Brick"]=Vector3.new(0.0000,5.1000,0.5250),
	["Cellar__Concrete"]=Vector3.new(0.0000,7.9250,12.2000),
	["Cellar__CorrodedMetal"]=Vector3.new(1.5000,11.3500,-5.0000),
	["Cellar__Ground"]=Vector3.new(-0.0379,5.0700,-4.0000),
	["Cellar__Wood"]=Vector3.new(0.0000,3.1768,0.0000),
	["Cellar__WoodPlanks"]=Vector3.new(-3.7477,4.0000,15.0515),
	["HutFallen__Brick"]=Vector3.new(0.0000,6.9500,0.0000),
	["HutFallen__Glass"]=Vector3.new(0.0000,6.3000,-3.2700),
	["HutFallen__Metal"]=Vector3.new(-0.3981,9.2111,0.8947),
	["HutFallen__Plaster"]=Vector3.new(0.0000,7.3180,0.0000),
	["HutFallen__Slate"]=Vector3.new(0.0000,7.6180,0.0000),
	["HutFallen__Wood"]=Vector3.new(0.1855,8.4986,1.5271),
	["HutFallen__WoodPlanks"]=Vector3.new(-0.4798,5.3810,2.1295),
	["HutHoled__Brick"]=Vector3.new(0.0000,9.3600,0.0000),
	["HutHoled__Glass"]=Vector3.new(-2.0200,6.3000,0.0000),
	["HutHoled__Metal"]=Vector3.new(-0.0394,12.9161,1.3245),
	["HutHoled__Plaster"]=Vector3.new(-0.1800,7.4180,0.0000),
	["HutHoled__Slate"]=Vector3.new(0.0000,7.7180,0.0000),
	["HutHoled__Wood"]=Vector3.new(0.0000,8.5987,1.5271),
	["HutHoled__WoodPlanks"]=Vector3.new(-0.0010,5.5003,1.9997),
	["HutWhole__Brick"]=Vector3.new(0.0000,9.7800,0.0000),
	["HutWhole__Glass"]=Vector3.new(-1.2200,6.3000,0.0000),
	["HutWhole__Metal"]=Vector3.new(0.0005,13.5692,1.3115),
	["HutWhole__Plaster"]=Vector3.new(0.0000,7.5900,0.0000),
	["HutWhole__Slate"]=Vector3.new(0.0000,7.8900,-0.2200),
	["HutWhole__Wood"]=Vector3.new(0.0000,8.8989,1.5274),
	["HutWhole__WoodPlanks"]=Vector3.new(0.0012,5.6054,2.0030),
	["WarnSign__Plaster"]=Vector3.new(0.0000,5.6724,0.2400),
	["WarnSign__Wood"]=Vector3.new(-0.0528,3.7000,-0.2000),
	["WarnSign__WoodPlanks"]=Vector3.new(-0.0281,5.5317,0.1000),
	["WaterTower__Concrete"]=Vector3.new(0.0000,0.3000,0.0000),
	["WaterTower__CorrodedMetal"]=Vector3.new(0.0000,33.4000,0.0000),
	["WaterTower__Metal"]=Vector3.new(0.0000,31.0000,0.0000),
	["Arena__Brick"]=Vector3.new(0.0000,8.5000,0.0000),
	["Arena__Concrete"]=Vector3.new(0.0000,8.4750,-0.0000),
	["Arena__CorrodedMetal"]=Vector3.new(-0.4002,11.6710,0.0000),
	["Arena__Glass"]=Vector3.new(-1.0500,13.4000,0.0000),
	["Arena__Ground"]=Vector3.new(7.6000,0.3200,0.0000),
	["Arena__Metal"]=Vector3.new(0.0023,12.3922,0.0001),
	["Arena__Plaster"]=Vector3.new(0.0000,10.3600,0.0000),
	["Arena__Plastic"]=Vector3.new(7.0300,6.4000,0.0000),
	["Arena__Rubber"]=Vector3.new(7.0300,6.4000,0.0000),
	["Arena__Slate"]=Vector3.new(0.0000,16.0850,0.0000),
	["Arena__Wood"]=Vector3.new(0.0000,18.0380,0.0000),
	["Arena__WoodPlanks"]=Vector3.new(0.0000,7.7464,-0.6346),
	["ArenaLamp__CorrodedMetal"]=Vector3.new(0.0000,1.1000,0.0000),
	["ArenaLamp__Metal"]=Vector3.new(0.0000,-0.4500,0.0000),
	["ArenaSign__CorrodedMetal"]=Vector3.new(0.0000,2.6788,1.5120),
	["ArenaSign__Metal"]=Vector3.new(0.0037,2.2000,0.0000),
	["ArenaSign__Plaster"]=Vector3.new(0.0000,2.2067,0.2500),
}
local TINT: { [string]: Color3 } = {
	Concrete = C(134, 132, 124), Plaster = C(172, 164, 142), Glass = C(44, 54, 56), Slate = C(16, 16, 16), Wood = C(128, 118, 98), WoodPlanks = C(112, 94, 76),
	CorrodedMetal = C(112, 88, 72), Metal = C(120, 126, 122), Brick = C(126, 82, 64), Rubber = C(52, 52, 48), Plastic = C(176, 138, 48), DiamondPlate = C(84, 84, 82), Ground = C(92, 80, 64),
}
-- столкновения: центр и размер в осях модели, фасад смотрит в +Z
local SOLID: { [string]: { { number } } } = {
	Slab9A = { { 0, 42, 0, 108, 84, 26 }, { -31.5, 1.5, 15.6, 7, 3, 5.2 }, { 13.5, 1.5, 15.6, 7, 3, 5.2 }, { 40.5, 1.5, 15.6, 7, 3, 5.2 } },
	Slab9B = { { 0, 42, 0, 72, 84, 26 }, { -13.5, 1.5, 15.6, 7, 3, 5.2 }, { 13.5, 1.5, 15.6, 7, 3, 5.2 } },
	Tower16 = { { 0, 70.3, 0, 54, 140.6, 34 }, { 0, 1.5, 20.5, 16, 3, 7 }, { 0, 0.7, 24.8, 16, 1.4, 2 } },
	School = { { 0, 16.5, 0, 96, 33, 24 }, { 0, 1.5, 15.5, 20, 3, 7 }, { 0, 0.7, 19.8, 20, 1.4, 2 } },
	Hotel = { { 0, 47, 0, 72, 70, 24 }, { 0, 11, 20, 34, 1, 16 }, { 0, 0.5, 19, 36, 1, 14 }, { -15, 5.8, 26.6, 1.1, 10, 1.1 }, { -5, 5.8, 26.6, 1.1, 10, 1.1 }, { 5, 5.8, 26.6, 1.1, 10, 1.1 }, { 15, 5.8, 26.6, 1.1, 10, 1.1 } },
	Palace = { { 0, 0.75, 33, 92, 1.5, 12 }, { 0, 0.5, 40, 92, 1, 3 }, { 0, 27.6, 29, 90, 5.2, 8 }, { 0, 35, -14, 52, 14, 22 } },
	Store = { { 0, 0.3, 25, 92, 0.6, 11 }, { 0, 11.6, 25, 92, 1, 10 } },
	Lamp = { { 0, 10, 0, 1, 20, 1 } },
	Bench = { { 0, 0.9, 0, 6.4, 1.8, 2 }, { 0, 2.6, -1, 6.4, 1.6, 0.3 } },
	Phone = { { 0, 4, -1.6, 3.4, 8, 0.4 }, { -1.6, 4, 0, 0.3, 8, 3.4 }, { 1.6, 4, 0, 0.3, 8, 3.4 } },
	Kiosk = { { 0, 1.6, 0, 9, 3.2, 7 }, { 0, 5, -3.3, 9, 4, 0.4 }, { 4.4, 5, 0, 0.4, 4, 7 }, { 0, 7.9, 0, 10, 1.8, 8 } },
	Stop = { { 0, 5, -3.6, 22, 10, 0.8 }, { 0, 10.4, 0, 24, 0.8, 10 }, { 0, 0.25, 0, 24, 0.5, 10 }, { -10.6, 5, -0.8, 0.8, 10, 5.6 }, { 10.6, 5, -0.8, 0.8, 10, 5.6 }, { 0, 1.2, -2.4, 17, 2.2, 1.6 } },
	Bus = { { 0, 5.6, 0, 8.4, 9.4, 32 } },
	Autodrom = { { 0, 0.4, 0, 54, 0.8, 34 } },
	Bumper = { { 0, 1.1, 0, 3.8, 2.2, 5.8 } },
	SwingBoats = { { -9, 3, 0, 0.6, 6, 6 }, { -3, 3, 0, 0.6, 6, 6 }, { 3, 3, 0, 0.6, 6, 6 }, { 9, 3, 0, 0.6, 6, 6 } },
	Slogan = {},
	Stele = { { 0, 0.8, 0, 44, 1.6, 8 }, { 4, 6, 0, 32, 9, 2.4 }, { -19, 8, 0, 2.4, 14, 4 } },
	NppSign = { { 0, 0.8, 0, 70, 1.6, 7 }, { 0, 7, 0, 66, 11, 2 } },
	Sarc = {
		{ -74, 15, -7, 24, 30, 74 }, { -53, 24, -4.5, 26, 48, 79 }, { -29, 33, -3, 30, 66, 82 }, { 27, 33, -3, 26, 66, 82 }, { 0, 47, -4, 28, 38, 80 }, { 0, 14, -36, 28, 28, 16 },
		{ 0, 85, -8, 88, 40, 66 }, { 52, 45, -4, 26, 90, 78 }, { -34, 17, 43, 3.2, 34, 10 }, { -24, 17, 43, 3.2, 34, 10 }, { 24, 17, 43, 3.2, 34, 10 }, { 34, 17, 43, 3.2, 34, 10 },
	},
	Stack = { { 0, 60, 0, 22, 120, 22 } },
	Unit3 = { { 0, 26, 0, 100, 52, 84 }, { 6, 72, -4, 72, 40, 58 } },
	Turbohall = { { 0, 24, 0, 60, 48, 57 } },
	Fence = { { 0, 4.8, 0, 9.8, 8.8, 0.6 } },
	Pylon = { { -9, 6, -9, 1.6, 12, 1.6 }, { 9, 6, -9, 1.6, 12, 1.6 }, { 9, 6, 9, 1.6, 12, 1.6 }, { -9, 6, 9, 1.6, 12, 1.6 } },
	Duga = { { -30, 20, 0, 6.5, 40, 6.5 }, { -30, 0.8, 0, 10, 1.6, 10 }, { 0, 10, 0, 60, 1, 3.4 } },
	DugaMast = { { 0, 20, 0, 6.5, 40, 6.5 }, { 0, 0.8, 0, 10, 1.6, 10 } },
	Barge = { { 0, 4.6, 0, 76, 9, 24 }, { -6, 11, 0, 46, 4, 17 }, { 30, 13.4, 0, 11, 9, 12 } },
	Crane = { { -9, 6, -9, 2, 12, 2 }, { 9, 6, -9, 2, 12, 2 }, { 9, 6, 9, 2, 12, 2 }, { -9, 6, 9, 2, 12, 2 }, { 0, 33, -4, 11, 16, 15 } },
	Ship = {
		{ 8, 7.4, 0, 96, 14.8, 25 }, { -47, 7.4, 0, 14, 14.8, 18 }, { -56, 7.4, 0, 6, 14.8, 8 }, { -24, 16.2, 0, 20, 2.6, 15 }, { 2, 16.2, 0, 20, 2.6, 15 },
		{ 14, 17, -13, 92, 5, 0.5 }, { 34, 17, 13, 54, 5, 0.5 }, { -24, 17, 13, 22, 5, 0.5 }, { 62, 17, 0, 0.5, 5, 24 }, { 43, 30, 0, 26, 9, 18 }, { 38, 39, 0, 14, 8.6, 20 },
	},
	Stand = {
		{ 0, 1.7, 10, 104, 3.4, 4 }, { 0, 30.8, -1, 104, 0.6, 23 },
		{ 0, 3.8, 7, 103, 1.6, 2 }, { 0, 5.0, 5, 103, 1.6, 2 }, { 0, 6.2, 3, 103, 1.6, 2 }, { 0, 7.4, 1, 103, 1.6, 2 }, { 0, 8.6, -1, 103, 1.6, 2 }, { 0, 9.8, -3, 103, 1.6, 2 }, { 0, 11.0, -5, 103, 1.6, 2 }, { 0, 12.2, -7, 103, 1.6, 2 }, { 0, 13.4, -9, 103, 1.6, 2 }, { 0, 14.6, -11, 103, 1.6, 2 },
		{ -51.7, 4, 7, 0.7, 8, 10 }, { -51.7, 6.5, -1, 0.7, 13, 6 }, { -51.7, 8.8, -8, 0.7, 17.6, 8 }, { 51.7, 4, 7, 0.7, 8, 10 }, { 51.7, 6.5, -1, 0.7, 13, 6 }, { 51.7, 8.8, -8, 0.7, 17.6, 8 },
		{ -42.3, 9.4, -11.7, 19.4, 18.8, 0.6 }, { -15, 9.4, -11.7, 24.8, 18.8, 0.6 }, { 15, 9.4, -11.7, 24.8, 18.8, 0.6 }, { 42.3, 9.4, -11.7, 19.4, 18.8, 0.6 }, { -30, 14, -11.7, 5.4, 9.6, 0.6 }, { 0, 14, -11.7, 5.4, 9.6, 0.6 }, { 30, 14, -11.7, 5.4, 9.6, 0.6 },
	},
	Bleacher = { { 0, 0.70, 3, 40, 1.4, 2 }, { 0, 1.25, 1, 40, 2.5, 2 }, { 0, 1.80, -1, 40, 3.6, 2 }, { 0, 2.35, -3, 40, 4.7, 2 } },
	Goal = { { -10.5, 3.6, 0, 0.5, 7.2, 0.5 }, { 10.5, 3.6, 0, 0.5, 7.2, 0.5 }, { 0, 7.2, 0, 21, 0.5, 0.5 } },
	FloodMast = { { 0, 31, 0, 5, 62, 5 } },
	Scoreboard = { { -13, 10, 0, 1.2, 20, 1.2 }, { 13, 10, 0, 1.2, 20, 1.2 }, { 0, 15.5, 0, 32, 12, 1.2 } },
	StadiumGate = {
		{ -13, 8.4, 0, 3, 16.8, 3.4 }, { 13, 8.4, 0, 3, 16.8, 3.4 }, { -21, 4.9, 0, 12, 9.8, 8 }, { 21, 4.9, 0, 12, 9.8, 8 },
		{ -12.8, 4.9, -4.7, 10, 9, 0.4, 1.9 }, { 6.8, 4.9, -2.4, 10, 9, 0.4, 2.64 },
	},
	Dugout = { { 0, 3.5, -3, 20, 7, 0.5 }, { 0, 0.9, -1.5, 19.4, 1.8, 1.8 } },
	Cooling = {},
	HutWhole = {
		{ -11.6, 5.6, 8.65, 2.8, 9, 0.7 },
		{ -8.4, 2.75, 8.65, 3.6, 3.3, 0.7 },
		{ -8.4, 9.15, 8.65, 3.6, 1.9, 0.7 },
		{ -4.5, 5.6, 8.65, 4.2, 9, 0.7 },
		{ 0, 9.7, 8.65, 4.8, 0.8, 0.7 },
		{ 4.6, 5.6, 8.65, 4.4, 9, 0.7 },
		{ 8.6, 2.75, 8.65, 3.6, 3.3, 0.7 },
		{ 8.6, 9.15, 8.65, 3.6, 1.9, 0.7 },
		{ 11.7, 5.6, 8.65, 2.6, 9, 0.7 },
		{ 10.9, 5.6, -8.65, 4.2, 9, 0.7, 3.14 },
		{ 7, 2.75, -8.65, 3.6, 3.3, 0.7, 3.14 },
		{ 7, 9.15, -8.65, 3.6, 1.9, 0.7, 3.14 },
		{ 3.5, 5.6, -8.65, 3.4, 9, 0.7, 3.14 },
		{ 0, 2.75, -8.65, 3.6, 3.3, 0.7, 3.14 },
		{ 0, 9.15, -8.65, 3.6, 1.9, 0.7, 3.14 },
		{ -3.5, 5.6, -8.65, 3.4, 9, 0.7, 3.14 },
		{ -7, 2.75, -8.65, 3.6, 3.3, 0.7, 3.14 },
		{ -7, 9.15, -8.65, 3.6, 1.9, 0.7, 3.14 },
		{ -10.9, 5.6, -8.65, 4.2, 9, 0.7, 3.14 },
		{ -12.65, 5.6, -5.4, 7.2, 9, 0.7, -1.57 },
		{ -12.65, 2.75, -0, 3.6, 3.3, 0.7, -1.57 },
		{ -12.65, 9.15, -0, 3.6, 1.9, 0.7, -1.57 },
		{ -12.65, 5.6, 5.4, 7.2, 9, 0.7, -1.57 },
		{ 12.65, 5.6, 5.4, 7.2, 9, 0.7, 1.57 },
		{ 12.65, 2.75, -0, 3.6, 3.3, 0.7, 1.57 },
		{ 12.65, 9.15, -0, 3.6, 1.9, 0.7, 1.57 },
		{ 12.65, 5.6, -5.4, 7.2, 9, 0.7, 1.57 },
		{ 0, 0.6, 0, 26, 1, 18 },
		{ 0, 10.2, 0, 26, 0.4, 18 },
		{ 0, 0.6, 10.9, 7, 1, 3.8 },
		{ 0, 0.22, 13.3, 5.4, 0.45, 1.2 },
		{ -8.5, 3.9, -3.6, 5, 5.6, 4.6 },
		{ -7.3, 10.1, -4.4, 2, 7, 2 },
	},
	HutHoled = {
		{ -10.9, 5.5, 8.15, 2.2, 8.8, 0.7 },
		{ -8, 2.75, 8.15, 3.6, 3.3, 0.7 },
		{ -8, 9.05, 8.15, 3.6, 1.7, 0.7 },
		{ -4.8, 5.5, 8.15, 2.8, 8.8, 0.7 },
		{ -1, 9.6, 8.15, 4.8, 0.6, 0.7 },
		{ 3.8, 5.5, 8.15, 4.8, 8.8, 0.7 },
		{ 8, 2.75, 8.15, 3.6, 3.3, 0.7 },
		{ 8, 9.05, 8.15, 3.6, 1.7, 0.7 },
		{ 10.9, 5.5, 8.15, 2.2, 8.8, 0.7 },
		{ 9.9, 5.5, -8.15, 4.2, 8.8, 0.7, 3.14 },
		{ 6, 2.75, -8.15, 3.6, 3.3, 0.7, 3.14 },
		{ 6, 9.05, -8.15, 3.6, 1.7, 0.7, 3.14 },
		{ 0, 5.5, -8.15, 8.4, 8.8, 0.7, 3.14 },
		{ -6, 2.75, -8.15, 3.6, 3.3, 0.7, 3.14 },
		{ -6, 9.05, -8.15, 3.6, 1.7, 0.7, 3.14 },
		{ -9.9, 5.5, -8.15, 4.2, 8.8, 0.7, 3.14 },
		{ -11.65, 5.5, -5.15, 6.7, 8.8, 0.7, -1.57 },
		{ -11.65, 2.75, -0, 3.6, 3.3, 0.7, -1.57 },
		{ -11.65, 9.05, -0, 3.6, 1.7, 0.7, -1.57 },
		{ -11.65, 5.5, 5.15, 6.7, 8.8, 0.7, -1.57 },
		{ 11.65, 5.5, -0, 17, 8.8, 0.7, 1.57 },
		{ 0, 0.6, 0, 24, 1, 17 },
		{ 9, 10, 0, 6, 0.4, 17 },
		{ -1, 0.6, 10.4, 7, 1, 3.8 },
		{ -1, 0.22, 12.8, 5.4, 0.45, 1.2 },
		{ 7, 3.9, -3, 5, 5.6, 4.6 },
		{ 8.2, 10.1, -3.8, 2, 7, 2 },
	},
	HutFallen = {
		{ -10.7, 5.4, 8.15, 2.6, 8.6, 0.7 },
		{ -7.6, 2.75, 8.15, 3.6, 3.3, 0.7 },
		{ -7.6, 8.95, 8.15, 3.6, 1.5, 0.7 },
		{ -5.1, 5.4, 8.15, 1.4, 8.6, 0.7 },
		{ -2, 9.5, 8.15, 4.8, 0.4, 0.7 },
		{ 2.15, 5.4, 8.15, 3.5, 8.6, 0.7 },
		{ 7.4, 3.4, 8.15, 7, 4.6, 0.7 },
		{ 11.45, 5.4, 8.15, 1.1, 8.6, 0.7 },
		{ 9.9, 5.4, -8.15, 4.2, 8.6, 0.7, 3.14 },
		{ 6, 2.75, -8.15, 3.6, 3.3, 0.7, 3.14 },
		{ 6, 8.95, -8.15, 3.6, 1.5, 0.7, 3.14 },
		{ 0, 5.4, -8.15, 8.4, 8.6, 0.7, 3.14 },
		{ -6, 2.75, -8.15, 3.6, 3.3, 0.7, 3.14 },
		{ -6, 8.95, -8.15, 3.6, 1.5, 0.7, 3.14 },
		{ -9.9, 5.4, -8.15, 4.2, 8.6, 0.7, 3.14 },
		{ -11.65, 5.4, -5.15, 6.7, 8.6, 0.7, -1.57 },
		{ -11.65, 2.75, -0, 3.6, 3.3, 0.7, -1.57 },
		{ -11.65, 8.95, -0, 3.6, 1.5, 0.7, -1.57 },
		{ -11.65, 5.4, 5.15, 6.7, 8.6, 0.7, -1.57 },
		{ 11.65, 5.4, 5.15, 6.7, 8.6, 0.7, 1.57 },
		{ 11.65, 2.75, -0, 3.6, 3.3, 0.7, 1.57 },
		{ 11.65, 8.95, -0, 3.6, 1.5, 0.7, 1.57 },
		{ 11.65, 5.4, -5.15, 6.7, 8.6, 0.7, 1.57 },
		{ 0, 0.6, 0, 24, 1, 17 },
		{ -5.5, 9.8, 0, 13, 0.4, 17 },
		{ -2, 0.6, 10.4, 7, 1, 3.8 },
		{ -2, 0.22, 12.8, 5.4, 0.45, 1.2 },
		{ -7.4, 3.9, -3, 5, 5.6, 4.6 },
		{ -6.2, 10.1, -3.8, 2, 7, 2 },
		{ 6.5, 1.8, -1, 6, 1.4, 7 },
	},
	Burnt = {
		{ 0, 0.5, 8.1, 24, 1, 1 },
		{ -11.6, 0.5, 0, 1, 1, 15.6 },
		{ 0, 0.5, -8.1, 24, 1, 1 },
		{ 11.6, 0.5, 0, 1, 1, 15.6 },
		{ -10.37, 1.4, 8.1, 3.26, 0.8, 0.7 },
		{ -5.2, 1.4, 8.1, 2.31, 0.8, 0.7 },
		{ 4.89, 2.2, 8.1, 3.53, 2.4, 0.7 },
		{ 8.79, 2.6, 8.1, 4.26, 3.2, 0.7 },
		{ 11.46, 1.8, 8.1, 1.08, 1.6, 0.7 },
		{ 10.43, 1.4, -8.1, 3.14, 0.8, 0.7, 3.14 },
		{ 6.84, 2.2, -8.1, 4.03, 2.4, 0.7, 3.14 },
		{ 2.59, 2.6, -8.1, 4.48, 3.2, 0.7, 3.14 },
		{ -0.8, 2.6, -8.1, 2.3, 3.2, 0.7, 3.14 },
		{ -3.48, 2.2, -8.1, 3.05, 2.4, 0.7, 3.14 },
		{ -6.26, 2.6, -8.1, 2.51, 3.2, 0.7, 3.14 },
		{ -9.33, 2.2, -8.1, 3.63, 2.4, 0.7, 3.14 },
		{ -11.57, 2.6, -8.1, 0.86, 3.2, 0.7, 3.14 },
		{ -11.6, 1.4, -7.1, 2.79, 0.8, 0.7, -1.57 },
		{ -11.6, 3, -3.97, 3.47, 4, 0.7, -1.57 },
		{ -11.6, 2.6, -0.68, 3.11, 3.2, 0.7, -1.57 },
		{ -11.6, 3, 2.68, 3.62, 4, 0.7, -1.57 },
		{ -11.6, 2.6, 6.49, 4.01, 3.2, 0.7, -1.57 },
		{ 11.6, 2.2, 6.7, 3.6, 2.4, 0.7, 1.57 },
		{ 11.6, 2.2, 2.71, 4.37, 2.4, 0.7, 1.57 },
		{ 11.6, 2.2, -1.35, 3.76, 2.4, 0.7, 1.57 },
		{ 11.6, 2.2, -4.56, 2.66, 2.4, 0.7, 1.57 },
		{ 11.6, 2.6, -7.19, 2.61, 3.2, 0.7, 1.57 },
		{ 0, 0.2, 0, 22.4, 0.6, 15.4 },
		{ 3, 3.2, -1.5, 5, 5.6, 4.6 },
		{ 4.2, 9.4, -2.3, 2, 7, 2 },
	},
	Barn = {
		{ -12, 5.5, 11, 12, 11, 0.6 },
		{ 12, 5.5, 11, 12, 11, 0.6 },
		{ 0, 5.5, -11, 36, 11, 0.6 },
		{ -18, 5.5, -0, 22, 11, 0.6, 1.57 },
		{ 18, 5.5, -0, 22, 11, 0.6, 1.57 },
		{ -3.68, 5.1, 13.04, 5.8, 9.4, 0.4, -0.64 },
		{ 7.32, 5.1, 13.88, 5.8, 9.4, 0.4, -1.1 },
		{ -11.5, 6.82, 0, 12.6, 0.3, 21 },
	},
	WaterTower = {
		{ 0, 0.3, 0, 9, 1.8, 9 },
		{ 0, 22, 0, 3.4, 42, 3.4 },
		{ 0, 52, 0, 8.6, 13, 8.6 },
		{ 0, 33.9, -1.3, 11.4, 0.4, 8.6 },
		{ -3.85, 33.9, 4.3, 3.7, 0.4, 2.8 },
		{ 3.85, 33.9, 4.3, 3.7, 0.4, 2.8 },
		{ -3.85, 35.6, 5.7, 3.7, 3.4, 0.3 },
		{ 3.85, 35.6, 5.7, 3.7, 3.4, 0.3 },
		{ 5.7, 35.6, 0, 0.3, 3.4, 11.4 },
		{ -5.7, 35.6, 0, 0.3, 3.4, 11.4 },
		{ 2.3, 35.6, -5.7, 6.6, 3.4, 0.3 },
	},
	Cellar = {
		{ -5.6, 4.6, 0, 0.8, 9.2, 26 },
		{ -5.2, 5, 12.2, 5.4, 11, 1.6 },
		{ -8.2, 2.6, -1.6, 4.6, 5.2, 25 },
		{ 5.6, 4.6, 0, 0.8, 9.2, 26 },
		{ 5.2, 5, 12.2, 5.4, 11, 1.6 },
		{ 8.2, 2.6, -1.6, 4.6, 5.2, 25 },
		{ 0, 4.6, -12.3, 11, 9.2, 0.8 },
		{ 0, 9.4, 0, 11, 0.8, 26 },
		{ 0, 9.6, 12.2, 5.2, 2, 1.6 },
		{ 0, 3, -15, 12, 6, 5 },
	},
	Cart = {
		{ 0, 1.8, 0, 5.6, 3.4, 9 },
	},
	WarnSign = {
		{ 0, 4, 0, 8, 8, 0.6 },
	},
	Arena = {
		{ 0, 8.5, 24.4, 66, 17, 1.2 },
		{ 0, 8.5, -24.4, 66, 17, 1.2, 3.14 },
		{ -32.4, 8.5, -15.5, 19, 17, 1.2, -1.57 },
		{ -32.4, 14, -0, 12, 6, 1.2, -1.57 },
		{ -32.4, 8.5, 15.5, 19, 17, 1.2, -1.57 },
		{ 32.4, 8.5, -0, 50, 17, 1.2, 1.57 },
		{ 0, -0.7, 0, 65, 2, 49 },
		{ 7.6, 0.2, 0, 47.8, 0.44, 47.6 },
		{ -16.5, 4.3, 0, 0.8, 8.6, 48 },
		{ -16.5, 12.8, 0, 0.5, 8.6, 38.2 },
		{ 7.4, 8.4, 21.6, 49.4, 0.4, 4.8 },
		{ -16.6, 4.3, 19.5, 0.6, 8.6, 0.6 },
		{ -7.2, 4.3, 19.5, 0.6, 8.6, 0.6 },
		{ 2.2, 4.3, 19.5, 0.6, 8.6, 0.6 },
		{ 11.6, 4.3, 19.5, 0.6, 8.6, 0.6 },
		{ 21, 4.3, 19.5, 0.6, 8.6, 0.6 },
		{ 30.4, 4.3, 19.5, 0.6, 8.6, 0.6 },
		{ 7.4, 10.4, 19.4, 49, 3.6, 0.3 },
		{ -30.9, 0.54, 21.6, 1.02, 0.7, 4.4 },
		{ -29.9, 1.14, 21.6, 1.02, 0.7, 4.4 },
		{ -28.9, 1.73, 21.6, 1.02, 0.7, 4.4 },
		{ -27.9, 2.32, 21.6, 1.02, 0.7, 4.4 },
		{ -26.9, 2.91, 21.6, 1.02, 0.7, 4.4 },
		{ -25.9, 3.51, 21.6, 1.02, 0.7, 4.4 },
		{ -24.9, 4.1, 21.6, 1.02, 0.7, 4.4 },
		{ -23.9, 4.69, 21.6, 1.02, 0.7, 4.4 },
		{ -22.9, 5.29, 21.6, 1.02, 0.7, 4.4 },
		{ -21.9, 5.88, 21.6, 1.02, 0.7, 4.4 },
		{ -20.9, 6.47, 21.6, 1.02, 0.7, 4.4 },
		{ -19.9, 7.06, 21.6, 1.02, 0.7, 4.4 },
		{ -18.9, 7.66, 21.6, 1.02, 0.7, 4.4 },
		{ -17.9, 8.25, 21.6, 1.02, 0.7, 4.4 },
		{ -33.8, 5.5, 9.7, 0.5, 11, 7 },
		{ 7.4, 8.4, -21.6, 49.4, 0.4, 4.8 },
		{ -16.6, 4.3, -19.5, 0.6, 8.6, 0.6 },
		{ -7.2, 4.3, -19.5, 0.6, 8.6, 0.6 },
		{ 2.2, 4.3, -19.5, 0.6, 8.6, 0.6 },
		{ 11.6, 4.3, -19.5, 0.6, 8.6, 0.6 },
		{ 21, 4.3, -19.5, 0.6, 8.6, 0.6 },
		{ 30.4, 4.3, -19.5, 0.6, 8.6, 0.6 },
		{ 7.4, 10.4, -19.4, 49, 3.6, 0.3 },
		{ -30.9, 0.54, -21.6, 1.02, 0.7, 4.4 },
		{ -29.9, 1.14, -21.6, 1.02, 0.7, 4.4 },
		{ -28.9, 1.73, -21.6, 1.02, 0.7, 4.4 },
		{ -27.9, 2.32, -21.6, 1.02, 0.7, 4.4 },
		{ -26.9, 2.91, -21.6, 1.02, 0.7, 4.4 },
		{ -25.9, 3.51, -21.6, 1.02, 0.7, 4.4 },
		{ -24.9, 4.1, -21.6, 1.02, 0.7, 4.4 },
		{ -23.9, 4.69, -21.6, 1.02, 0.7, 4.4 },
		{ -22.9, 5.29, -21.6, 1.02, 0.7, 4.4 },
		{ -21.9, 5.88, -21.6, 1.02, 0.7, 4.4 },
		{ -20.9, 6.47, -21.6, 1.02, 0.7, 4.4 },
		{ -19.9, 7.06, -21.6, 1.02, 0.7, 4.4 },
		{ -18.9, 7.66, -21.6, 1.02, 0.7, 4.4 },
		{ -17.9, 8.25, -21.6, 1.02, 0.7, 4.4 },
		{ -33.8, 5.5, -9.7, 0.5, 11, 7 },
		{ -5, 1.9, 10, 6.4, 3.1, 2.4, 0.1 },
		{ -3, 3.4, -9, 6.4, 6.1, 2.4, 1.5 },
		{ 10, 1.9, 2, 6.4, 3.1, 2.4, 0.75 },
		{ 19, 1.9, -11, 6.4, 3.1, 2.4, 1.4 },
		{ 18, 3.4, 12, 6.4, 6.1, 2.4, 0.15 },
		{ 26, 1.9, -2, 6.4, 3.1, 2.4, 1.62 },
	},
}
for i = 0, 47 do -- косые опоры градирни, со стороны фасада проход
	local j = i
	if j < 33 or j > 38 then
		local a = (j + 0.5) / 48 * math.pi * 2
		table.insert(SOLID.Cooling, { math.cos(a) * 46.8, 6, -math.sin(a) * 46.8, 6.4, 12, 1.6, math.pi / 2 + a })
	end
end
for ring, r in { 41.5, 35.5, 33.5 } do
	for j = 0, 23 do
		local a = (j + 0.5) / 24 * math.pi * 2
		table.insert(SOLID.Cooling, { math.cos(a) * r, 24 + (ring - 1) * 24, -math.sin(a) * r, r * 0.27, 24, 2, math.pi / 2 + a })
	end
end

local TOWN = ASSETS:FindFirstChild("Town") :: Folder?
local staging = workspace:FindFirstChild("ArtStaging")
if staging and staging:FindFirstChild("P_City") then
	if TOWN then TOWN:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Town"
	for _, n in { "P_City", "P_Park", "P_Npp2", "P_Wild" } do
		for _, p in staging[n]:GetDescendants() do
			if p:IsA("MeshPart") then
				local c = p:Clone()
				c:ClearAllChildren()
				c.PivotOffset = CFrame.identity
				c.CFrame = CF(CEN[p.Name]) * CFrame.Angles(0, math.pi, 0) -- импорт GLB разворачивает сетку на 180°
				c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = true, false, false, false
				c.CollisionFidelity = Enum.CollisionFidelity.Box
				c.Parent = f
			end
		end
	end
	f.Parent = ASSETS
	TOWN = f
end
local town = TOWN :: Folder

-- сетки новой модели в библиотеку; precise: имена, которые нельзя упрощать вдали
local function library(asset: number, precise: { string }?)
	for _, p in game:GetService("InsertService"):LoadAsset(asset):GetDescendants() do
		if p:IsA("MeshPart") and CEN[p.Name] then
			local old = town:FindFirstChild(p.Name)
			if old then old:Destroy() end
			local c = p:Clone()
			c:ClearAllChildren()
			c.PivotOffset = CFrame.identity
			c.CFrame = CF(CEN[p.Name]) * CFrame.Angles(0, math.pi, 0)
			c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = true, false, false, false
			c.CollisionFidelity = Enum.CollisionFidelity.Box
			for _, n in precise or {} do
				if p.Name:find("^" .. n) then c.RenderFidelity = Enum.RenderFidelity.Precise end
			end
			c.Parent = town
		end
	end
end
local function part(parent: Instance, cf: CFrame, size: Vector3, mat: Enum.Material, color: Color3, solid: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanTouch = true, false
	p.CanCollide = solid ~= false
	p.CanQuery = p.CanCollide
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Material, p.Color = size, cf, mat, color
	p.Parent = parent
	return p
end
-- предмет из библиотеки; see: стекло прозрачное (здание открыто внутрь)
local function place(parent: Instance, item: string, cf: CFrame, o: any?): Model
	local opt = o or {}
	local k = opt.scale or 1
	local m = Instance.new("Model")
	m.Name = opt.name or item
	for _, src in town:GetChildren() do
		local n, mat = src.Name:match("^(%w+)__(%w+)$")
		if n == item then
			local c = src:Clone() :: MeshPart
			c.Name = mat :: string
			c.Size = (src :: MeshPart).Size * k
			c.CFrame = cf * CF((src :: MeshPart).Position * k) * CFrame.Angles(0, math.pi, 0)
			c.Material = (M :: any)[mat]
			c.Color = (opt.tint and opt.tint[mat]) or TINT[mat :: string]
			if mat == "Glass" then
				c.Reflectance = 0.06
				if opt.see then c.Transparency = 0.5 end
			end
			if c.Size.Magnitude < 7 then c.CastShadow = false end
			c.Parent = m
		end
	end
	assert(#m:GetChildren() > 0, "нет в библиотеке: " .. item)
	for _, b in SOLID[item] or {} do
		local p = part(m, cf * CF(b[1] * k, b[2] * k, b[3] * k) * CFrame.Angles(0, b[7] or 0, 0), V3(b[4], b[5], b[6]) * k, M.Concrete, C(120, 120, 114), true)
		p.Name, p.Transparency, p.CastShadow = "Solid", 1, false
	end
	m.WorldPivot = cf
	if opt.far then m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end
	m.Parent = parent
	return m
end
-- стена изнутри: cf смотрит вдоль стены (X вправо, Y вверх от пола), holes = {x, низ, ширина, высота}
local function wall(parent: Instance, cf: CFrame, w: number, h: number, holes: { { number } }, color: Color3, mat: Enum.Material?, t: number?)
	local xs = { 0, w }
	for _, q in holes do table.insert(xs, q[1] - q[3] / 2) table.insert(xs, q[1] + q[3] / 2) end
	table.sort(xs)
	for i = 1, #xs - 1 do
		local a, b = math.max(xs[i], 0), math.min(xs[i + 1], w)
		if b - a > 0.05 then
			local cuts: { { number } } = {}
			for _, q in holes do
				if math.abs((a + b) / 2 - q[1]) < q[3] / 2 then table.insert(cuts, { q[2], q[2] + q[4] }) end
			end
			table.sort(cuts, function(p, q) return p[1] < q[1] end)
			local y = 0
			table.insert(cuts, { h, h })
			for _, q in cuts do
				if q[1] - y > 0.05 then part(parent, cf * CF((a + b) / 2, (y + q[1]) / 2, 0), V3(b - a, q[1] - y, t or 0.6), mat or M.Plaster, color) end
				y = math.max(y, q[2])
			end
		end
	end
end
-- предмет из старого набора (ServerStorage...PropMeshes.Kit) или одиночная сетка
local PROPS = ASSETS.PropMeshes
local function prop(parent: Instance, name: string, cf: CFrame, color: Color3?, solid: boolean?): MeshPart
	local c = PROPS[name]:Clone() :: MeshPart
	c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = true, solid ~= false, false, solid ~= false
	c.CFrame = cf * CF(0, c.Size.Y / 2, 0)
	if color then c.Color = color end
	c.Parent = parent
	return c
end
local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { workspace.Terrain }
terrainOnly.IgnoreWater = true
local function ground(x: number, z: number): (number, Enum.Material, Vector3)
	local h = workspace:Raycast(V3(x, 300, z), V3(0, -400, 0), terrainOnly)
	if not h then return 0, M.Air, Vector3.yAxis end
	return h.Position.Y, h.Material, h.Normal
end
-- занято ли место постройкой
local solidOnly = OverlapParams.new()
solidOnly.FilterType = Enum.RaycastFilterType.Exclude
solidOnly.FilterDescendantsInstances = { workspace.Terrain, WORLD.WorldMarkers }
local fromSky = RaycastParams.new()
fromSky.FilterType = Enum.RaycastFilterType.Exclude
fromSky.FilterDescendantsInstances = { WORLD.WorldMarkers }
fromSky.RespectCanCollide = true
local function free(x: number, y: number, z: number, r: number): boolean
	local roof = workspace:Raycast(V3(x, 320, z), V3(0, -400, 0), fromSky)
	if roof and roof.Position.Y > y + 1.5 then return false end -- под крышей ничего не растёт
	for _, p in workspace:GetPartBoundsInBox(CF(x, y + 5, z), V3(r * 2, 9, r * 2), solidOnly) do
		if p.CanCollide then return false end
	end
	return true
end
local VEG = ASSETS.Vegetation
local function plant(parent: Instance, name: string, x: number, z: number, scale: number, rng: Random, tint: Color3?, y: number?)
	local c = VEG[name]:Clone() :: Model
	c:ScaleTo(scale)
	c:PivotTo(CF(x, y or ground(x, z), z) * CFrame.Angles(0, rng:NextNumber() * 6.28, 0))
	for _, p in c:GetChildren() do
		if p.Name == "_GroundPivot" then
			p:Destroy()
		elseif p:IsA("BasePart") then
			p.Anchored, p.CanTouch = true, false
			if p.Name == "Trunk" then p.Transparency, p.CastShadow = 1, false end
			local skin = p:FindFirstChildOfClass("SurfaceAppearance")
			if p.Name == "Leaf" and tint and skin then -- у листвы текстура: цвет задаётся ей
				local top = math.max(tint.R, tint.G, tint.B)
				skin.Color = Color3.new(tint.R / top, tint.G / top, tint.B / top)
			end
			if name:find("Tuft") then p.CastShadow = false end
		end
	end
	c.Parent = parent
end
-- дорога по земле: материал рельефа меняется вдоль ломаной
local function paint(points: { Vector3 }, width: number, mat: Enum.Material)
	local T = workspace.Terrain
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local n = math.max(1, math.ceil((b - a).Magnitude / 24))
		for j = 0, n - 1 do
			local p, q = a:Lerp(b, j / n), a:Lerp(b, (j + 1) / n)
			local lo = V3(math.min(p.X, q.X) - width, 0, math.min(p.Z, q.Z) - width)
			local hi = V3(math.max(p.X, q.X) + width, 44, math.max(p.Z, q.Z) + width)
			local r = Region3.new(lo, hi):ExpandToGrid(4)
			local mm, oo = T:ReadVoxels(r, 4)
			local o0 = r.CFrame.Position - r.Size / 2
			local d = (b - a) * V3(1, 0, 1)
			for x = 1, #mm do
				for y = 1, #mm[1] do
					for z = 1, #mm[1][1] do
						if mm[x][y][z] ~= M.Air and mm[x][y][z] ~= M.Water then
							local w = o0 + V3(x * 4 - 2, 0, z * 4 - 2) - a * V3(1, 0, 1)
							local t = math.clamp(w:Dot(d) / d:Dot(d), 0, 1)
							if (w - d * t).Magnitude < width / 2 + math.noise(w.X / 7, w.Z / 7) * 2 then mm[x][y][z] = mat end
						end
					end
				end
			end
			T:WriteVoxels(r, 4, mm, oo)
		end
	end
end
-- метки игры
local function mark(parent: Instance, tag: string, name: string, cf: CFrame, size: Vector3, attrs: { [string]: any }): Part
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, 1
	p.CanQuery = size.Magnitude > 12 -- объёмы ищутся запросом, точки нет
	p.Size, p.CFrame = size, cf
	for k, v in attrs do p:SetAttribute(k, v) end
	p.Parent = parent
	CS:AddTag(p, tag)
	return p
end
-- копия готовой метки с моделью (ящик, тайник, аномалия, костёр)
local function copy(parent: Instance, from: string, name: string, cf: CFrame, attrs: { [string]: any }): Instance
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local src = WORLD.Regions:FindFirstChild(from, true)
	assert(src, "нет образца " .. from)
	local c = src:Clone() :: any
	c.Name = name
	for k, v in attrs do c:SetAttribute(k, v) end
	c:PivotTo(cf) -- опорная точка ящиков и костров на полу, у аномалий на 2.2 выше
	c.Parent = parent
	return c
end
local function fresh(parent: Instance, name: string): Folder
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function yaw(deg: number): CFrame return CFrame.Angles(0, math.rad(deg), 0) end
-- мебель из набора Kit: низ на полу, столкновение одной коробкой
local function furn(parent: Instance, item: string, cf: CFrame, o: any?): Model
	local opt = o or {}
	local k = opt.scale or 1
	local m = Instance.new("Model")
	m.Name = item
	local lo, hi = V3(1, 1, 1) * 1e4, V3(1, 1, 1) * -1e4
	local list = {}
	for _, src in PROPS.Kit:GetChildren() do
		if src.Name:match("^(%w+)__") == item then
			list[#list + 1] = src
			lo, hi = lo:Min(src.Position - src.Size / 2), hi:Max(src.Position + src.Size / 2)
		end
	end
	assert(#list > 0, "нет в наборе: " .. item)
	local base = cf * CF(0, -lo.Y * k, 0)
	for _, src in list do
		local mat = src.Name:match("__(%w+)$")
		local c = src:Clone()
		c.Name = mat
		c.Size = src.Size * k
		c.CFrame = base * CF(src.Position * k) * CFrame.Angles(0, math.pi, 0)
		c.Material = (M :: any)[mat]
		c.Color = (opt.tint and opt.tint[mat]) or TINT[mat] or C(120, 116, 104)
		c.CastShadow = c.Size.Magnitude > 5
		c.Parent = m
	end
	if opt.solid ~= false then
		local p = part(m, base * CF((lo + hi) / 2 * k), (hi - lo) * k * 0.94, M.Wood, C(110, 100, 90), true)
		p.Name, p.Transparency, p.CastShadow = "Solid", 1, false
	end
	m.Parent = parent
	return m
end
