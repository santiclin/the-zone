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
	["CarStack__CorrodedMetal"]=Vector3.new(2.4553,3.4038,0.0432),
	["CarStack__Metal"]=Vector3.new(2.4310,3.3837,-0.0594),
	["ConcreteRings__Concrete"]=Vector3.new(2.0965,2.4598,-3.4681),
	["DigShack__CorrodedMetal"]=Vector3.new(0.0021,4.9019,0.0000),
	["DigShack__Metal"]=Vector3.new(0.0148,4.9026,0.0000),
	["DigShack__Rubber"]=Vector3.new(0.0000,9.4000,0.1787),
	["DigShack__Wood"]=Vector3.new(0.0000,4.4000,0.0000),
	["DigShack__WoodPlanks"]=Vector3.new(0.0000,0.1200,0.0000),
	["Dozer__CorrodedMetal"]=Vector3.new(0.0000,3.7500,1.0631),
	["Dozer__Metal"]=Vector3.new(0.0000,4.9849,0.1487),
	["Dozer__Slate"]=Vector3.new(0.0000,3.4284,-0.0364),
	["ScrapHeapA__Concrete"]=Vector3.new(-0.3115,4.0996,-1.7894),
	["ScrapHeapA__CorrodedMetal"]=Vector3.new(-0.5251,4.6851,-0.6272),
	["ScrapHeapA__Ground"]=Vector3.new(0.0000,1.4868,0.0000),
	["ScrapHeapA__Metal"]=Vector3.new(-2.5651,3.3482,-2.9775),
	["ScrapHeapA__Plaster"]=Vector3.new(0.8169,4.0670,1.5147),
	["ScrapHeapA__Rubber"]=Vector3.new(4.2889,4.1181,2.0666),
	["ScrapHeapA__Slate"]=Vector3.new(0.7390,4.2043,1.7132),
	["ScrapHeapA__WoodPlanks"]=Vector3.new(-0.7164,3.5292,-5.7230),
	["ScrapHeapB__Concrete"]=Vector3.new(1.0591,2.5468,1.0909),
	["ScrapHeapB__CorrodedMetal"]=Vector3.new(-0.2915,3.8617,0.1947),
	["ScrapHeapB__Ground"]=Vector3.new(0.0000,0.5290,0.0000),
	["ScrapHeapB__Metal"]=Vector3.new(1.6645,4.0322,-0.6192),
	["ScrapHeapB__Plaster"]=Vector3.new(0.5390,2.9081,-0.7792),
	["ScrapHeapB__Rubber"]=Vector3.new(1.3386,2.6175,-0.7154),
	["ScrapHeapB__Slate"]=Vector3.new(0.5177,3.3223,-0.6895),
	["ScrapHeapB__WoodPlanks"]=Vector3.new(-1.8211,1.7339,-0.9084),
	["ScrapHeapC__Concrete"]=Vector3.new(-1.2759,0.9260,1.3268),
	["ScrapHeapC__CorrodedMetal"]=Vector3.new(1.5540,3.3292,0.0800),
	["ScrapHeapC__Ground"]=Vector3.new(0.0000,-0.1757,0.0000),
	["ScrapHeapC__Metal"]=Vector3.new(0.1047,1.2178,-0.0428),
	["ScrapHeapC__Plaster"]=Vector3.new(-0.8310,1.9898,1.9008),
	["ScrapHeapC__Rubber"]=Vector3.new(-0.7930,2.8381,1.3439),
	["ScrapHeapC__Slate"]=Vector3.new(-0.8685,2.2201,2.1419),
	["ScrapHeapC__WoodPlanks"]=Vector3.new(1.1376,2.2777,-0.9098),
	["TyrePile__Rubber"]=Vector3.new(1.6364,2.4334,0.0707),
	["Cowshed__Brick"]=Vector3.new(0.0000,4.9423,0.0000),
	["Cowshed__Concrete"]=Vector3.new(0.0000,0.8750,-0.0000),
	["Cowshed__CorrodedMetal"]=Vector3.new(0.0000,8.7438,0.0000),
	["Cowshed__Glass"]=Vector3.new(0.0000,6.6000,0.0000),
	["Cowshed__Ground"]=Vector3.new(0.0079,0.2985,0.0084),
	["Cowshed__Metal"]=Vector3.new(0.1182,8.7965,0.5609),
	["Cowshed__Plaster"]=Vector3.new(0.0000,6.9500,0.0000),
	["Cowshed__Slate"]=Vector3.new(0.0000,12.7000,0.0000),
	["Cowshed__Wood"]=Vector3.new(0.0000,8.7306,0.0000),
	["Cowshed__WoodPlanks"]=Vector3.new(0.0003,8.7861,-0.0000),
	["FarmOffice__Brick"]=Vector3.new(0.0000,6.4000,0.0000),
	["FarmOffice__Concrete"]=Vector3.new(0.0000,5.9250,2.2750),
	["FarmOffice__CorrodedMetal"]=Vector3.new(-3.6993,11.8374,6.3446),
	["FarmOffice__Glass"]=Vector3.new(0.0000,6.6000,0.0000),
	["FarmOffice__Metal"]=Vector3.new(8.0000,10.2000,10.2000),
	["FarmOffice__Plaster"]=Vector3.new(0.0000,6.4250,0.4200),
	["FarmOffice__Slate"]=Vector3.new(0.0000,11.7000,0.0000),
	["FarmOffice__Wood"]=Vector3.new(0.0000,5.5100,1.8179),
	["FarmOffice__WoodPlanks"]=Vector3.new(0.7850,4.6770,-0.0000),
	["HayBale__Ground"]=Vector3.new(-0.1647,2.0534,-0.0081),
	["KolhozSign__Concrete"]=Vector3.new(0.0000,7.6685,0.0000),
	["KolhozSign__Metal"]=Vector3.new(0.1813,8.4404,0.7761),
	["Paddock__CorrodedMetal"]=Vector3.new(-0.0488,1.8000,0.0000),
	["Silo__Brick"]=Vector3.new(0.0000,21.9892,0.0000),
	["Silo__Concrete"]=Vector3.new(0.0000,-0.3250,0.0000),
	["Silo__CorrodedMetal"]=Vector3.new(0.4607,25.0643,0.0000),
	["Silo__Metal"]=Vector3.new(3.1817,46.4500,0.1660),
	["Tractor__CorrodedMetal"]=Vector3.new(0.0000,4.2883,0.7423),
	["Tractor__Metal"]=Vector3.new(0.0000,5.6172,0.5500),
	["Tractor__Rubber"]=Vector3.new(0.0000,2.6955,0.2342),
	["Tractor__Slate"]=Vector3.new(0.0000,4.2002,1.0150),
	["Tractor__WoodPlanks"]=Vector3.new(-1.9000,0.5000,4.0000),
	["ArmyTent__Fabric"]=Vector3.new(0.0000,5.0984,0.5819),
	["ArmyTent__Rubber"]=Vector3.new(0.0000,2.7000,0.0000),
	["ArmyTent__Wood"]=Vector3.new(0.0000,4.7861,0.0000),
	["FieldLab__Concrete"]=Vector3.new(0.0000,7.9500,4.2500),
	["FieldLab__CorrodedMetal"]=Vector3.new(0.2908,13.3500,5.9031),
	["FieldLab__DiamondPlate"]=Vector3.new(0.0000,1.2200,4.0500),
	["FieldLab__Glass"]=Vector3.new(0.0000,8.2473,0.0000),
	["FieldLab__Metal"]=Vector3.new(0.9500,7.5000,5.6340),
	["FieldLab__Plaster"]=Vector3.new(0.0000,6.1500,0.6200),
	["FieldLab__Plastic"]=Vector3.new(4.8250,6.6000,5.5650),
	["FieldLab__Rubber"]=Vector3.new(0.0000,7.5995,3.6624),
	["Probe__CorrodedMetal"]=Vector3.new(0.0200,3.6288,0.4044),
	["Probe__Glass"]=Vector3.new(0.6000,7.8000,-0.3000),
	["Probe__Metal"]=Vector3.new(-0.0219,4.6250,0.0000),
	["Probe__Plastic"]=Vector3.new(0.0000,4.7000,0.0000),
	["Probe__Rubber"]=Vector3.new(0.0000,4.1000,0.6200),
	["PumpHouse__Brick"]=Vector3.new(0.0000,7.1759,0.0000),
	["PumpHouse__Concrete"]=Vector3.new(0.0000,6.9000,-0.6500),
	["PumpHouse__CorrodedMetal"]=Vector3.new(0.0000,1.7496,-11.2970),
	["PumpHouse__Glass"]=Vector3.new(0.0000,8.0500,0.0000),
	["PumpHouse__Metal"]=Vector3.new(-1.2239,4.2000,-6.9000),
	["PumpHouse__Plaster"]=Vector3.new(0.0000,7.3000,0.6050),
	["PumpHouse__Rubber"]=Vector3.new(-10.1600,5.4000,-3.0000),
	["PumpHouse__Slate"]=Vector3.new(0.0000,13.9000,0.0000),
	["WeatherMast__Concrete"]=Vector3.new(3.3750,0.0000,0.0000),
	["WeatherMast__CorrodedMetal"]=Vector3.new(0.3750,22.0138,0.0000),
	["WeatherMast__Glass"]=Vector3.new(0.0000,47.6000,0.0000),
	["WeatherMast__Metal"]=Vector3.new(0.0000,25.5000,0.0000),
	["WeatherMast__Rubber"]=Vector3.new(3.3738,18.0000,0.0001),
	["BoilerHouse__Brick"]=Vector3.new(0.0000,7.0630,0.0000),
	["BoilerHouse__Concrete"]=Vector3.new(-0.0180,6.3620,1.4375),
	["BoilerHouse__CorrodedMetal"]=Vector3.new(0.9567,6.8577,3.0438),
	["BoilerHouse__Glass"]=Vector3.new(1.2500,8.5500,0.0000),
	["BoilerHouse__Metal"]=Vector3.new(2.0000,6.8541,-3.0000),
	["BoilerHouse__Plaster"]=Vector3.new(0.0000,7.1000,0.5250),
	["BoilerHouse__Slate"]=Vector3.new(0.0000,6.9984,0.0000),
	["Chimney__Brick"]=Vector3.new(0.0000,38.0000,0.0000),
	["Chimney__Concrete"]=Vector3.new(0.0000,36.2648,0.0000),
	["Chimney__CorrodedMetal"]=Vector3.new(0.0000,38.3000,0.0000),
	["Chimney__Slate"]=Vector3.new(0.0000,73.6500,0.0000),
	["Harvester__CorrodedMetal"]=Vector3.new(0.0000,6.1379,1.3904),
	["Harvester__Glass"]=Vector3.new(0.1000,10.1000,5.0000),
	["Harvester__Metal"]=Vector3.new(0.0060,6.2679,2.0311),
	["Harvester__Rubber"]=Vector3.new(0.0000,2.1826,-1.9986),
	["Harvester__Slate"]=Vector3.new(0.0000,6.6983,-3.3329),
	["Harvester__Wood"]=Vector3.new(0.0000,3.4971,12.6098),
	["Lathe__CorrodedMetal"]=Vector3.new(0.1201,2.6797,0.2201),
	["Lathe__Metal"]=Vector3.new(-0.0629,2.6120,0.0000),
	["Lathe__Plastic"]=Vector3.new(-3.0000,4.5000,1.1300),
	["WorksHall__Brick"]=Vector3.new(0.0000,12.8991,-2.1921),
	["WorksHall__Concrete"]=Vector3.new(0.0000,11.9374,2.9844),
	["WorksHall__CorrodedMetal"]=Vector3.new(-0.0238,13.1129,5.9443),
	["WorksHall__DiamondPlate"]=Vector3.new(-0.0145,5.7340,-12.3855),
	["WorksHall__Glass"]=Vector3.new(-0.2500,15.6000,0.0000),
	["WorksHall__Metal"]=Vector3.new(-0.0005,19.5442,0.2435),
	["WorksHall__Plaster"]=Vector3.new(0.0000,10.3000,0.5900),
	["WorksHall__Plastic"]=Vector3.new(2.0000,9.5914,0.0000),
	["WorksHall__Rubber"]=Vector3.new(-3.0000,13.8000,4.0000),
	["WorksOffice__Brick"]=Vector3.new(0.0000,12.8175,-0.0945),
	["WorksOffice__Concrete"]=Vector3.new(0.0000,11.4500,2.1113),
	["WorksOffice__CorrodedMetal"]=Vector3.new(-2.5941,16.3526,5.3022),
	["WorksOffice__Glass"]=Vector3.new(0.0000,12.3000,0.0000),
	["WorksOffice__Plaster"]=Vector3.new(0.0000,12.4000,0.0000),
	["WorksOffice__Slate"]=Vector3.new(0.0000,24.1000,0.0000),
	["WorksOffice__Wood"]=Vector3.new(0.0000,10.5789,0.0000),
	["PoolGarage__Brick"]=Vector3.new(0.0000,7.4344,0.4000),
	["PoolGarage__Concrete"]=Vector3.new(-0.1500,5.5500,2.4500),
	["PoolGarage__CorrodedMetal"]=Vector3.new(0.0000,9.3480,6.4710),
	["PoolGarage__Glass"]=Vector3.new(0.0000,8.6000,0.0000),
	["PoolGarage__Metal"]=Vector3.new(-8.1271,6.5750,6.9453),
	["PoolGarage__Plaster"]=Vector3.new(0.0000,7.5000,0.6100),
	["PoolGarage__Rubber"]=Vector3.new(-18.0000,8.8000,-3.0000),
	["PoolGarage__Slate"]=Vector3.new(0.0000,14.9000,0.0000),
	["PoolGate__Brick"]=Vector3.new(0.0000,4.7000,0.0000),
	["PoolGate__Concrete"]=Vector3.new(0.7000,3.8250,0.4000),
	["PoolGate__CorrodedMetal"]=Vector3.new(-3.0000,10.3000,-1.0000),
	["PoolGate__Glass"]=Vector3.new(-1.0000,5.4000,1.0000),
	["PoolGate__Plaster"]=Vector3.new(-0.0250,4.7000,0.0100),
	["PoolGate__Slate"]=Vector3.new(0.0000,9.7000,0.4000),
	["PoolGate__Wood"]=Vector3.new(1.8977,4.1000,0.5417),
	["PoolOffice__Brick"]=Vector3.new(0.0000,11.3195,0.0000),
	["PoolOffice__Concrete"]=Vector3.new(0.0000,10.2000,0.6500),
	["PoolOffice__CorrodedMetal"]=Vector3.new(0.4096,15.6676,4.4174),
	["PoolOffice__Glass"]=Vector3.new(0.0000,11.0000,0.0000),
	["PoolOffice__Plaster"]=Vector3.new(0.0000,11.1000,0.0000),
	["PoolOffice__Slate"]=Vector3.new(0.0000,21.7000,0.0000),
	["PoolOffice__Wood"]=Vector3.new(0.0000,9.5250,0.0000),
	["PoolOffice__WoodPlanks"]=Vector3.new(-14.1600,16.1250,3.0000),
	["PoolShed__Brick"]=Vector3.new(0.0000,6.8000,-1.0000),
	["PoolShed__Concrete"]=Vector3.new(0.0000,6.9250,-0.0000),
	["PoolShed__CorrodedMetal"]=Vector3.new(0.0000,14.7886,0.6218),
	["PoolShed__Metal"]=Vector3.new(0.0076,15.5044,0.4992),
	["PoolShed__Plaster"]=Vector3.new(0.0000,6.8000,-12.2000),
	["HubAdmin__Brick"]=Vector3.new(0.0000,11.4045,-0.0000),
	["HubAdmin__Concrete"]=Vector3.new(6.5500,20.7000,2.2000),
	["HubAdmin__CorrodedMetal"]=Vector3.new(4.1543,16.5500,1.9287),
	["HubAdmin__Glass"]=Vector3.new(4.8000,20.3500,0.0000),
	["HubAdmin__Plaster"]=Vector3.new(29.3000,20.8000,1.5000),
	["HubAdmin__Rubber"]=Vector3.new(0.0000,11.3000,0.0000),
	["HubAdmin__Slate"]=Vector3.new(6.4000,22.4000,0.0000),
	["HubAdmin__Wood"]=Vector3.new(4.7550,18.8550,0.0000),
	["HubAdmin__WoodPlanks"]=Vector3.new(29.3000,17.3000,8.6000),
	["HubCabin__CorrodedMetal"]=Vector3.new(1.8855,6.9502,0.0000),
	["HubCabin__Glass"]=Vector3.new(4.8500,7.4000,0.0000),
	["HubCabin__Metal"]=Vector3.new(0.0000,6.5000,0.0000),
	["HubCabin__Rubber"]=Vector3.new(0.0000,1.0000,0.0000),
	["HubCabin__Wood"]=Vector3.new(1.3045,4.7637,1.6507),
	["HubCanopy__Concrete"]=Vector3.new(0.0000,0.1000,0.0000),
	["HubCanopy__CorrodedMetal"]=Vector3.new(0.0000,6.8559,-0.0022),
	["HubCanopy__Metal"]=Vector3.new(0.0090,12.7155,-0.0004),
	["HubDome__Concrete"]=Vector3.new(0.0000,5.5000,0.0000),
	["HubDome__CorrodedMetal"]=Vector3.new(0.0000,20.5500,0.0000),
	["HubDome__Plaster"]=Vector3.new(0.0000,19.0000,0.0000),
	["HubFence__Concrete"]=Vector3.new(0.0500,4.0750,0.0000),
	["HubGallery__Brick"]=Vector3.new(0.0000,5.7000,0.0000),
	["HubGallery__Concrete"]=Vector3.new(0.0000,6.1250,0.0000),
	["HubGallery__CorrodedMetal"]=Vector3.new(0.0000,10.2750,2.4907),
	["HubGallery__Metal"]=Vector3.new(0.0014,11.1240,2.3377),
	["HubGallery__Rubber"]=Vector3.new(-1.3002,4.9720,8.1790),
	["HubGallery__Slate"]=Vector3.new(1.0000,17.2000,0.0000),
	["HubGarages__Brick"]=Vector3.new(0.0000,6.9000,0.3250),
	["HubGarages__Concrete"]=Vector3.new(0.0000,6.2500,1.6000),
	["HubGarages__CorrodedMetal"]=Vector3.new(-0.0297,8.6250,2.6623),
	["HubGarages__Glass"]=Vector3.new(0.0000,9.4000,-9.4900),
	["HubGarages__Metal"]=Vector3.new(0.0666,5.4150,12.2346),
	["HubGarages__Plaster"]=Vector3.new(0.0000,6.9000,0.0700),
	["HubGarages__Rubber"]=Vector3.new(0.7303,4.5580,11.8156),
	["HubGarages__Slate"]=Vector3.new(0.0000,13.7000,0.0000),
	["HubHall__Brick"]=Vector3.new(-0.2150,11.9440,0.0000),
	["HubHall__Concrete"]=Vector3.new(-1.2500,11.0311,0.0000),
	["HubHall__CorrodedMetal"]=Vector3.new(-3.7511,10.2315,0.0000),
	["HubHall__Glass"]=Vector3.new(-3.7429,8.1250,0.0000),
	["HubHall__Metal"]=Vector3.new(-3.0917,12.3506,-0.4236),
	["HubHall__Plaster"]=Vector3.new(0.0000,10.3600,0.0000),
	["HubHall__Rubber"]=Vector3.new(-31.3059,4.4480,-4.4913),
	["HubHall__Slate"]=Vector3.new(0.0000,18.9000,0.0000),
	["HubHall__Wood"]=Vector3.new(0.0000,19.6889,0.0000),
	["HubPipe__Concrete"]=Vector3.new(-11.4000,0.3000,0.0000),
	["HubPipe__CorrodedMetal"]=Vector3.new(0.0000,8.7105,0.0105),
	["HubPipe__Metal"]=Vector3.new(0.0000,15.7000,-1.5000),
	["HubPipeEnd__Concrete"]=Vector3.new(0.6000,0.3000,0.0000),
	["HubPipeEnd__CorrodedMetal"]=Vector3.new(3.4453,8.0766,0.0453),
	["HubPipeEnd__Metal"]=Vector3.new(3.1011,7.7511,-1.5000),
	["HubShield__CorrodedMetal"]=Vector3.new(0.0000,3.2000,0.0000),
	["HubShield__Metal"]=Vector3.new(0.0000,3.1505,-1.4754),
	["HubShield__Slate"]=Vector3.new(0.0000,4.9000,0.1300),
	["HubSign__CorrodedMetal"]=Vector3.new(0.0000,3.0000,-0.0400),
	["HubSign__Metal"]=Vector3.new(0.0000,3.0000,-0.1000),
	["HubTanks__Concrete"]=Vector3.new(0.0000,0.3000,0.0000),
	["HubTanks__CorrodedMetal"]=Vector3.new(0.0000,18.6500,0.0000),
	["HubTanks__Metal"]=Vector3.new(0.0000,19.5000,2.2146),
}
local TINT: { [string]: Color3 } = {
	Concrete = C(134, 132, 124), Plaster = C(172, 164, 142), Glass = C(44, 54, 56), Slate = C(16, 16, 16), Wood = C(128, 118, 98), WoodPlanks = C(112, 94, 76),
	CorrodedMetal = C(112, 88, 72), Metal = C(120, 126, 122), Brick = C(126, 82, 64), Rubber = C(52, 52, 48), Plastic = C(176, 138, 48), DiamondPlate = C(84, 84, 82), Ground = C(92, 80, 64), Fabric = C(92, 96, 74),
}
-- столкновения: центр и размер в осях модели, фасад смотрит в +Z
local SOLID: { [string]: { { number } } } = {
	HubHall = {
		{ -26.8, 8.5, 17.5, 2.4, 16, 1 },
		{ -22.5, 2.3, 17.5, 6.2, 3.6, 1 },
		{ -22.5, 14.3, 17.5, 6.2, 4.4, 1 },
		{ -18, 8.5, 17.5, 2.8, 16, 1 },
		{ -13.5, 2.3, 17.5, 6.2, 3.6, 1 },
		{ -13.5, 14.3, 17.5, 6.2, 4.4, 1 },
		{ -9, 8.5, 17.5, 2.8, 16, 1 },
		{ -4.5, 2.3, 17.5, 6.2, 3.6, 1 },
		{ -4.5, 14.3, 17.5, 6.2, 4.4, 1 },
		{ 0, 8.5, 17.5, 2.8, 16, 1 },
		{ 4.5, 2.3, 17.5, 6.2, 3.6, 1 },
		{ 4.5, 14.3, 17.5, 6.2, 4.4, 1 },
		{ 9, 8.5, 17.5, 2.8, 16, 1 },
		{ 13.5, 2.3, 17.5, 6.2, 3.6, 1 },
		{ 13.5, 14.3, 17.5, 6.2, 4.4, 1 },
		{ 18, 8.5, 17.5, 2.8, 16, 1 },
		{ 22.5, 2.3, 17.5, 6.2, 3.6, 1 },
		{ 22.5, 14.3, 17.5, 6.2, 4.4, 1 },
		{ 26.8, 8.5, 17.5, 2.4, 16, 1 },
		{ 26.8, 8.5, -17.5, 2.4, 16, 1, 3.14 },
		{ 22.5, 2.3, -17.5, 6.2, 3.6, 1, 3.14 },
		{ 22.5, 14.3, -17.5, 6.2, 4.4, 1, 3.14 },
		{ 18, 8.5, -17.5, 2.8, 16, 1, 3.14 },
		{ 13.5, 2.3, -17.5, 6.2, 3.6, 1, 3.14 },
		{ 13.5, 14.3, -17.5, 6.2, 4.4, 1, 3.14 },
		{ 9, 8.5, -17.5, 2.8, 16, 1, 3.14 },
		{ 4.5, 2.3, -17.5, 6.2, 3.6, 1, 3.14 },
		{ 4.5, 14.3, -17.5, 6.2, 4.4, 1, 3.14 },
		{ 0, 8.5, -17.5, 2.8, 16, 1, 3.14 },
		{ -4.5, 2.3, -17.5, 6.2, 3.6, 1, 3.14 },
		{ -4.5, 14.3, -17.5, 6.2, 4.4, 1, 3.14 },
		{ -9, 8.5, -17.5, 2.8, 16, 1, 3.14 },
		{ -13.5, 2.3, -17.5, 6.2, 3.6, 1, 3.14 },
		{ -13.5, 14.3, -17.5, 6.2, 4.4, 1, 3.14 },
		{ -18, 8.5, -17.5, 2.8, 16, 1, 3.14 },
		{ -22.5, 2.3, -17.5, 6.2, 3.6, 1, 3.14 },
		{ -22.5, 14.3, -17.5, 6.2, 4.4, 1, 3.14 },
		{ -26.8, 8.5, -17.5, 2.4, 16, 1, 3.14 },
		{ -27.5, 8.5, -12.75, 10.5, 16, 1, -1.57 },
		{ -27.5, 14.5, -0, 15, 4, 1, -1.57 },
		{ -27.5, 8.5, 12.75, 10.5, 16, 1, -1.57 },
		{ 27.5, 8.5, 15.25, 5.5, 16, 1, 1.57 },
		{ 27.5, 12.5, 10, 5, 8, 1, 1.57 },
		{ 27.5, 8.5, 3.25, 8.5, 16, 1, 1.57 },
		{ 27.5, 3.75, -6, 10, 6.5, 1, 1.57 },
		{ 27.5, 14.25, -6, 10, 4.5, 1, 1.57 },
		{ 27.5, 8.5, -14.5, 7, 16, 1, 1.57 },
		{ -22, 8.5, 16.2, 1.3, 16, 1.5 },
		{ -22, 8.5, -16.2, 1.3, 16, 1.5 },
		{ -11, 8.5, 16.2, 1.3, 16, 1.5 },
		{ -11, 8.5, -16.2, 1.3, 16, 1.5 },
		{ 0, 8.5, 16.2, 1.3, 16, 1.5 },
		{ 0, 8.5, -16.2, 1.3, 16, 1.5 },
		{ 11, 8.5, 16.2, 1.3, 16, 1.5 },
		{ 11, 8.5, -16.2, 1.3, 16, 1.5 },
		{ 22, 8.5, 16.2, 1.3, 16, 1.5 },
		{ 22, 8.5, -16.2, 1.3, 16, 1.5 },
		{ 0, -0.75, 0, 56.6, 2.5, 36.6 },
		{ -30.6, -0.55, 0, 5.4, 1.7, 17 },
		{ 29.4, -0.5, 10, 2.8, 1.6, 7 },
		{ 0, 20.6, 9, 56, 0.8, 18.01 },
		{ 0, 20.6, -9, 56, 0.8, 18.01 },
		{ -31.78, 6.4, -8.53, 7.2, 11.8, 0.4, 2.79 },
		{ -28.4, 6.4, 3.7, 7.2, 11.8, 0.4, 1.57 },
	},
	HubGarages = {
		{ -28.75, 6.9, 9.55, 2.5, 13, 0.9 },
		{ -22.5, 11.9, 9.55, 10, 3, 0.9 },
		{ -15, 6.9, 9.55, 5, 13, 0.9 },
		{ -7.5, 11.9, 9.55, 10, 3, 0.9 },
		{ 0, 6.9, 9.55, 5, 13, 0.9 },
		{ 7.5, 11.9, 9.55, 10, 3, 0.9 },
		{ 15, 6.9, 9.55, 5, 13, 0.9 },
		{ 22.5, 11.9, 9.55, 10, 3, 0.9 },
		{ 28.75, 6.9, 9.55, 2.5, 13, 0.9 },
		{ 27.75, 6.9, -9.55, 4.5, 13, 0.9, 3.14 },
		{ 22.5, 4.15, -9.55, 6, 7.5, 0.9, 3.14 },
		{ 22.5, 12.15, -9.55, 6, 2.5, 0.9, 3.14 },
		{ 15, 6.9, -9.55, 9, 13, 0.9, 3.14 },
		{ 7.5, 4.15, -9.55, 6, 7.5, 0.9, 3.14 },
		{ 7.5, 12.15, -9.55, 6, 2.5, 0.9, 3.14 },
		{ 0, 6.9, -9.55, 9, 13, 0.9, 3.14 },
		{ -7.5, 4.15, -9.55, 6, 7.5, 0.9, 3.14 },
		{ -7.5, 12.15, -9.55, 6, 2.5, 0.9, 3.14 },
		{ -15, 6.9, -9.55, 9, 13, 0.9, 3.14 },
		{ -22.5, 4.15, -9.55, 6, 7.5, 0.9, 3.14 },
		{ -22.5, 12.15, -9.55, 6, 2.5, 0.9, 3.14 },
		{ -27.75, 6.9, -9.55, 4.5, 13, 0.9, 3.14 },
		{ -29.55, 6.9, -0, 20, 13, 0.9, -1.57 },
		{ 29.55, 6.9, -0, 20, 13, 0.9, 1.57 },
		{ -15, 6.9, 0, 0.7, 13, 18.4 },
		{ 0, 6.9, 0, 0.7, 13, 18.4 },
		{ 15, 6.9, 0, 0.7, 13, 18.4 },
		{ 0, -0.8, 0, 60.5, 2.4, 20.5 },
		{ 0, -0.5, 12, 60, 1.6, 4 },
		{ 0, 13.7, 0, 60, 1, 20 },
		{ -24.98, 5.35, 9.6, 4.95, 9.9, 0.4 },
		{ -20.02, 5.35, 9.6, 4.95, 9.9, 0.4, 3.14 },
		{ -13.25, 5.35, 12.64, 4.95, 9.9, 0.4, -1.9 },
		{ -1.3, 5.35, 12.44, 4.95, 9.9, 0.4, 5.24 },
		{ 5.02, 5.35, 9.6, 4.95, 9.9, 0.4 },
		{ 9.98, 5.35, 9.6, 4.95, 9.9, 0.4, 3.14 },
		{ 20.02, 5.35, 9.6, 4.95, 9.9, 0.4 },
		{ 25.91, 5.35, 12.24, 4.95, 9.9, 0.4, 4.04 },
	},
	HubAdmin = {
		{ 0, 11.5, 0, 46, 23, 20 },
		{ -11, 0, 12.2, 9, 1.6, 4.4 },
		{ 29.3, 21, 1.5, 13, 42, 14 },
	},
	HubGallery = {
		{ -18.5, 5.7, 0, 21, 13.4, 2 },
		{ -8.8, 5.9, 0, 1.8, 13.8, 3 },
		{ 18.5, 5.7, 0, 21, 13.4, 2 },
		{ 8.8, 5.9, 0, 1.8, 13.8, 3 },
		{ 0, 16.6, 0, 58, 8.2, 7.2 },
		{ -8.7, 5.9, 5.04, 7.8, 11.6, 0.4, -1.75 },
		{ 7.53, 5.9, 5.07, 7.8, 11.6, 0.4, 4.59 },
	},
	HubTanks = {
		{ 0, 0.3, 0, 42, 2.6, 14 },
		{ -13.5, 18, 0, 8.6, 36, 8.6 },
		{ -13.5, 18, 0, 8.6, 36, 8.6, 0.79 },
		{ 0, 17, 0, 8.6, 34, 8.6 },
		{ 0, 17, 0, 8.6, 34, 8.6, 0.79 },
		{ 13.5, 18, 0, 8.6, 36, 8.6 },
		{ 13.5, 18, 0, 8.6, 36, 8.6, 0.79 },
	},
	HubDome = {
		{ 0, 10, 0, 14.4, 22, 14.4 },
		{ 0, 10, 0, 14.4, 22, 14.4, 0.79 },
	},
	HubPipe = {
		{ -11.4, 7.2, 0, 0.9, 14.4, 1.4 },
	},
	HubPipeEnd = {
		{ 0.6, 7.2, 0, 0.9, 14.4, 1.4 },
		{ 5.4, 7, 0, 2.4, 15, 4.6 },
	},
	HubCanopy = {
		{ -19, 6, 7.6, 0.8, 12.6, 0.8 },
		{ -19, 6, -7.6, 0.8, 12.6, 0.8 },
		{ -9.5, 6, 7.6, 0.8, 12.6, 0.8 },
		{ -9.5, 6, -7.6, 0.8, 12.6, 0.8 },
		{ 0, 6, 7.6, 0.8, 12.6, 0.8 },
		{ 0, 6, -7.6, 0.8, 12.6, 0.8 },
		{ 9.5, 6, 7.6, 0.8, 12.6, 0.8 },
		{ 9.5, 6, -7.6, 0.8, 12.6, 0.8 },
		{ 19, 6, 7.6, 0.8, 12.6, 0.8 },
		{ 19, 6, -7.6, 0.8, 12.6, 0.8 },
		{ 0, 13, 0, 40, 0.5, 18 },
	},
	HubCabin = {
		{ -5, 0.95, 4.6, 3.8, 1.9, 0.9 },
		{ -5, 0.55, 5.5, 3.8, 1.1, 0.9 },
		{ -5, 0.15, 6.4, 3.8, 0.3, 0.9 },
		{ 0, 5.8, 0, 20, 11.6, 8 },
	},
	HubFence = {
		{ 0, 4, 0, 10, 11.6, 0.8 },
	},
	HubShield = {
		{ 0, 3.2, 0, 5.4, 6.4, 0.5 },
	},
	PoolGarage = {
		{ -28.5, 7.5, 11.5, 3, 14, 1 },
		{ -21.5, 13.1, 11.5, 11, 2.8, 1 },
		{ -14.5, 7.5, 11.5, 3, 14, 1 },
		{ -7.5, 13.1, 11.5, 11, 2.8, 1 },
		{ -0.5, 7.5, 11.5, 3, 14, 1 },
		{ 6.5, 13.1, 11.5, 11, 2.8, 1 },
		{ 13.85, 7.5, 11.5, 3.7, 14, 1 },
		{ 18, 11.5, 11.5, 4.6, 6, 1 },
		{ 21.55, 7.5, 11.5, 2.5, 14, 1 },
		{ 25, 2.55, 11.5, 4.4, 4.1, 1 },
		{ 25, 11.85, 11.5, 4.4, 5.3, 1 },
		{ 28.6, 7.5, 11.5, 2.8, 14, 1 },
		{ 29.5, 7.5, -11.5, 1, 14, 1, 3.14 },
		{ 25, 4.85, -11.5, 8, 8.7, 1, 3.14 },
		{ 25, 13.55, -11.5, 8, 1.9, 1, 3.14 },
		{ 15.75, 7.5, -11.5, 10.5, 14, 1, 3.14 },
		{ 6.5, 4.85, -11.5, 8, 8.7, 1, 3.14 },
		{ 6.5, 13.55, -11.5, 8, 1.9, 1, 3.14 },
		{ -0.5, 7.5, -11.5, 6, 14, 1, 3.14 },
		{ -7.5, 4.85, -11.5, 8, 8.7, 1, 3.14 },
		{ -7.5, 13.55, -11.5, 8, 1.9, 1, 3.14 },
		{ -15.25, 7.5, -11.5, 7.5, 14, 1, 3.14 },
		{ -21.5, 11.5, -11.5, 5, 6, 1, 3.14 },
		{ -27, 7.5, -11.5, 6, 14, 1, 3.14 },
		{ -29.5, 7.5, -7.75, 8.5, 14, 1, -1.57 },
		{ -29.5, 3.75, -0, 7, 6.5, 1, -1.57 },
		{ -29.5, 13.25, -0, 7, 2.5, 1, -1.57 },
		{ -29.5, 7.5, 7.75, 8.5, 14, 1, -1.57 },
		{ 29.5, 7.5, 7.5, 9, 14, 1, 1.57 },
		{ 29.5, 2.75, -0, 6, 4.5, 1, 1.57 },
		{ 29.5, 12.25, -0, 6, 4.5, 1, 1.57 },
		{ 29.5, 7.5, -7.5, 9, 14, 1, 1.57 },
		{ -19.95, -0.75, -0, 20.9, 2.5, 24.8 },
		{ 12.45, -0.75, -0, 35.9, 2.5, 24.8 },
		{ -7.5, -0.75, 10.2, 4, 2.5, 4.4 },
		{ -7.5, -0.75, -9.7, 4, 2.5, 5.4 },
		{ -9.8, -2.4, 0.5, 0.6, 5, 15.6 },
		{ -5.2, -2.4, 0.5, 0.6, 5, 15.6 },
		{ -7.5, -2.4, 8.3, 5.2, 5, 0.6 },
		{ -7.5, -2.4, -7.3, 5.2, 5, 0.6 },
		{ -7.5, -4.6, 0.5, 4.6, 0.8, 16 },
		{ -7.5, -2.23, -6.4, 3.9, 3.95, 1.2 },
		{ -7.5, -2.6, -5.25, 3.9, 3.2, 1.2 },
		{ -7.5, -2.98, -4.1, 3.9, 2.45, 1.2 },
		{ -7.5, -3.35, -2.95, 3.9, 1.7, 1.2 },
		{ -7.5, -3.73, -1.8, 3.9, 0.95, 1.2 },
		{ -7.5, -4.1, -0.65, 3.9, 0.2, 1.2 },
		{ -9, -0.45, 14.8, 44, 1.7, 5.6 },
		{ 13.4, 7.5, 6.75, 0.7, 14, 8.5 },
		{ 13.4, 7.5, -6.55, 0.7, 14, 8.9 },
		{ 13.4, 11.5, 0.2, 0.7, 6, 4.6 },
		{ 0, 14.8, 0, 60, 1, 24 },
		{ -27.48, 6, 14.96, 5.4, 11, 0.4, -1.75 },
		{ -15.02, 6, 14.82, 5.4, 11, 0.4, -1.2 },
		{ 3.7, 6, 12.3, 5.4, 11, 0.4 },
		{ 9.84, 6, 13.92, 5.4, 11, 0.4, -2.5 },
		{ -2.13, 6, 15, 5.4, 11, 0.4, -1.62 },
	},
	PoolOffice = {
		{ -12.65, 11.1, 8.55, 2.7, 21, 0.9 },
		{ -9.9, 7.15, 8.55, 2.8, 13.1, 0.9 },
		{ -9.9, 19.95, 8.55, 2.8, 3.3, 0.9 },
		{ -8, 11.25, 8.55, 1, 4.9, 0.9 },
		{ -8, 19.95, 8.55, 1, 3.3, 0.9 },
		{ -6.4, 15.2, 8.55, 2.2, 12.8, 0.9 },
		{ -4.4, 11.25, 8.55, 1.8, 4.9, 0.9 },
		{ -4.4, 19.95, 8.55, 1.8, 3.3, 0.9 },
		{ -2.5, 7.15, 8.55, 2, 13.1, 0.9 },
		{ -2.5, 19.95, 8.55, 2, 3.3, 0.9 },
		{ 0.3, 11.1, 8.55, 3.6, 21, 0.9 },
		{ 2.35, 7.15, 8.55, 0.5, 13.1, 0.9 },
		{ 2.35, 19.95, 8.55, 0.5, 3.3, 0.9 },
		{ 4.25, 2.15, 8.55, 3.3, 3.1, 0.9 },
		{ 4.25, 11, 8.55, 3.3, 5.4, 0.9 },
		{ 4.25, 19.95, 8.55, 3.3, 3.3, 0.9 },
		{ 7, 2.15, 8.55, 2.2, 3.1, 0.9 },
		{ 7, 14.95, 8.55, 2.2, 13.3, 0.9 },
		{ 8.35, 2.15, 8.55, 0.5, 3.1, 0.9 },
		{ 8.35, 11, 8.55, 0.5, 5.4, 0.9 },
		{ 8.35, 19.95, 8.55, 0.5, 3.3, 0.9 },
		{ 9.05, 7.15, 8.55, 0.9, 13.1, 0.9 },
		{ 9.05, 19.95, 8.55, 0.9, 3.3, 0.9 },
		{ 10.7, 2.15, 8.55, 2.4, 3.1, 0.9 },
		{ 10.7, 11, 8.55, 2.4, 5.4, 0.9 },
		{ 10.7, 19.95, 8.55, 2.4, 3.3, 0.9 },
		{ 12.2, 2.15, 8.55, 0.6, 3.1, 0.9 },
		{ 12.2, 14.95, 8.55, 0.6, 13.3, 0.9 },
		{ 13.25, 11.1, 8.55, 1.5, 21, 0.9 },
		{ 9.25, 11.1, -8.55, 9.5, 21, 0.9, 3.14 },
		{ 2, 7.15, -8.55, 5, 13.1, 0.9, 3.14 },
		{ 2, 19.95, -8.55, 5, 3.3, 0.9, 3.14 },
		{ -4.1, 11.1, -8.55, 7.2, 21, 0.9, 3.14 },
		{ -10, 15.2, -8.55, 4.6, 12.8, 0.9, 3.14 },
		{ -13.15, 11.1, -8.55, 1.7, 21, 0.9, 3.14 },
		{ -13.55, 11.1, -4, 10, 21, 0.9, -1.57 },
		{ -13.55, 7.15, 1.5, 1, 13.1, 0.9, -1.57 },
		{ -13.55, 19.95, 1.5, 1, 3.3, 0.9, -1.57 },
		{ -13.55, 2.15, 3.5, 3, 3.1, 0.9, -1.57 },
		{ -13.55, 11, 3.5, 3, 5.4, 0.9, -1.57 },
		{ -13.55, 19.95, 3.5, 3, 3.3, 0.9, -1.57 },
		{ -13.55, 2.15, 5.5, 1, 3.1, 0.9, -1.57 },
		{ -13.55, 14.95, 5.5, 1, 13.3, 0.9, -1.57 },
		{ -13.55, 11.1, 7.5, 3, 21, 0.9, -1.57 },
		{ 13.55, 11.1, 7.15, 3.7, 21, 0.9, 1.57 },
		{ 13.55, 2.15, 3, 4.6, 3.1, 0.9, 1.57 },
		{ 13.55, 11, 3, 4.6, 5.4, 0.9, 1.57 },
		{ 13.55, 19.95, 3, 4.6, 3.3, 0.9, 1.57 },
		{ 13.55, 11.1, -1.6, 4.6, 21, 0.9, 1.57 },
		{ 13.55, 7.15, -5.4, 3, 13.1, 0.9, 1.57 },
		{ 13.55, 19.95, -5.4, 3, 3.3, 0.9, 1.57 },
		{ 13.55, 11.1, -7.95, 2.1, 21, 0.9, 1.57 },
		{ 0, -0.9, 0, 28.8, 3, 18.8 },
		{ 0, 21.6, 0, 28, 1.2, 18 },
		{ -6, -0.3, 10.8, 8, 1.4, 3.6 },
		{ -6, 9.6, 11, 8.4, 0.5, 4.2 },
		{ -10, -0.3, -10.4, 6, 1.4, 2.8 },
		{ 0, 10.3, 2.2, 26.4, 0.6, 12 },
		{ -8.85, 10.3, -6, 8.7, 0.6, 4.4 },
		{ 10.8, 10.3, -6, 4.8, 0.6, 4.4 },
		{ -6.45, 0.95, -5.95, 1.15, 0.72, 4.3 },
		{ -5.35, 1.67, -5.95, 1.15, 0.72, 4.3 },
		{ -4.25, 2.38, -5.95, 1.15, 0.72, 4.3 },
		{ -3.15, 3.1, -5.95, 1.15, 0.72, 4.3 },
		{ -2.05, 3.81, -5.95, 1.15, 0.72, 4.3 },
		{ -0.95, 4.53, -5.95, 1.15, 0.72, 4.3 },
		{ 0.15, 5.24, -5.95, 1.15, 0.72, 4.3 },
		{ 1.25, 5.95, -5.95, 1.15, 0.72, 4.3 },
		{ 2.35, 6.67, -5.95, 1.15, 0.72, 4.3 },
		{ 3.45, 7.38, -5.95, 1.15, 0.72, 4.3 },
		{ 4.55, 8.1, -5.95, 1.15, 0.72, 4.3 },
		{ 5.65, 8.81, -5.95, 1.15, 0.72, 4.3 },
		{ 6.75, 9.53, -5.95, 1.15, 0.72, 4.3 },
		{ 7.85, 10.24, -5.95, 1.15, 0.72, 4.3 },
		{ 4.3, 12.2, -3.6, 7.8, 3.2, 0.3 },
		{ 2, 5.3, 5.25, 0.6, 9.4, 5.7 },
		{ 2, 5.3, -2.8, 0.6, 9.4, 1.6 },
		{ 2, 9.2, 0.2, 0.6, 1.6, 4.4 },
		{ 0, 15.8, 5.85, 0.6, 10.4, 4.5 },
		{ 0, 15.8, -2.3, 0.6, 10.4, 3 },
		{ 0, 19.6, 1.4, 0.6, 2.8, 4.4 },
		{ -6.4, 15.8, -3.8, 13.4, 10.4, 0.6 },
	},
	PoolShed = {
		{ 23.25, 6.8, -12.6, 9.5, 13.6, 0.8, 3.14 },
		{ 16, 10.8, -12.6, 5, 5.6, 0.8, 3.14 },
		{ -7.25, 6.8, -12.6, 41.5, 13.6, 0.8, 3.14 },
		{ -27.6, 3, 0, 0.8, 6, 22 },
		{ 27.6, 3, 0, 0.8, 6, 22 },
		{ -27.2, 7.6, 12.2, 1.2, 15.2, 1.2 },
		{ -13.6, 7.6, 12.2, 1.2, 15.2, 1.2 },
		{ 0, 7.6, 12.2, 1.2, 15.2, 1.2 },
		{ 13.6, 7.6, 12.2, 1.2, 15.2, 1.2 },
		{ 27.2, 7.6, 12.2, 1.2, 15.2, 1.2 },
		{ 0, 16.2, 9.75, 56, 0.6, 6.5 },
		{ 0, 15.6, 3.25, 56, 0.6, 6.5 },
		{ 0, 15, -3.25, 56, 0.6, 6.5 },
		{ 0, 14.4, -9.75, 56, 0.6, 6.5 },
		{ 0, -0.6, 0, 56, 1.5, 26 },
	},
	PoolGate = {
		{ -4.35, 4.7, 3.65, 2.3, 8.6, 0.7 },
		{ 0, 2, 3.65, 6.4, 3.2, 0.7 },
		{ 0, 8.1, 3.65, 6.4, 1.8, 0.7 },
		{ 4.35, 4.7, 3.65, 2.3, 8.6, 0.7 },
		{ 0, 4.7, -3.65, 11, 8.6, 0.7, 3.14 },
		{ -5.15, 4.7, -2.85, 2.3, 8.6, 0.7, -1.57 },
		{ -5.15, 2, -0, 3.4, 3.2, 0.7, -1.57 },
		{ -5.15, 8.1, -0, 3.4, 1.8, 0.7, -1.57 },
		{ -5.15, 4.7, 2.85, 2.3, 8.6, 0.7, -1.57 },
		{ 5.15, 4.7, 2.7, 2.6, 8.6, 0.7, 1.57 },
		{ 5.15, 8.5, -0.6, 4, 1, 0.7, 1.57 },
		{ 5.15, 4.7, -3.3, 1.4, 8.6, 0.7, 1.57 },
		{ 0, -0.8, 0, 11.6, 2.4, 8.6 },
		{ 0, 9.3, 0.4, 13, 0.7, 10.4 },
		{ 6.7, -0.5, -0.6, 2.4, 1.4, 5 },
	},
	WorksHall = {
		{ -28.75, 10.3, 19.5, 6.5, 19, 1 },
		{ -19, 16.8, 19.5, 13, 6, 1 },
		{ -10.75, 10.3, 19.5, 3.5, 19, 1 },
		{ -5, 3.35, 19.5, 8, 5.1, 1 },
		{ -5, 17.35, 19.5, 8, 4.9, 1 },
		{ 1, 10.3, 19.5, 4, 19, 1 },
		{ 7, 3.35, 19.5, 8, 5.1, 1 },
		{ 7, 17.35, 19.5, 8, 4.9, 1 },
		{ 13, 10.3, 19.5, 4, 19, 1 },
		{ 19, 3.35, 19.5, 8, 5.1, 1 },
		{ 19, 17.35, 19.5, 8, 4.9, 1 },
		{ 24.3, 10.3, 19.5, 2.6, 19, 1 },
		{ 27.6, 3.35, 19.5, 4, 5.1, 1 },
		{ 27.6, 17.35, 19.5, 4, 4.9, 1 },
		{ 30.8, 10.3, 19.5, 2.4, 19, 1 },
		{ 30.5, 10.3, -19.5, 3, 19, 1, 3.14 },
		{ 25, 6.35, -19.5, 8, 11.1, 1, 3.14 },
		{ 25, 18.35, -19.5, 8, 2.9, 1, 3.14 },
		{ 19, 10.3, -19.5, 4, 19, 1, 3.14 },
		{ 13, 6.35, -19.5, 8, 11.1, 1, 3.14 },
		{ 13, 18.35, -19.5, 8, 2.9, 1, 3.14 },
		{ 7, 10.3, -19.5, 4, 19, 1, 3.14 },
		{ 1, 6.35, -19.5, 8, 11.1, 1, 3.14 },
		{ 1, 18.35, -19.5, 8, 2.9, 1, 3.14 },
		{ -6, 10.3, -19.5, 6, 19, 1, 3.14 },
		{ -13, 14.9, -19.5, 8, 9.8, 1, 3.14 },
		{ -19, 10.3, -19.5, 4, 19, 1, 3.14 },
		{ -25, 6.35, -19.5, 8, 11.1, 1, 3.14 },
		{ -25, 18.35, -19.5, 8, 2.9, 1, 3.14 },
		{ -30.5, 10.3, -19.5, 3, 19, 1, 3.14 },
		{ -31.5, 10.3, -17.15, 5.7, 19, 1, -1.57 },
		{ -31.5, 3.35, -11, 6.6, 5.1, 1, -1.57 },
		{ -31.5, 17.35, -11, 6.6, 4.9, 1, -1.57 },
		{ -31.5, 10.3, -5.5, 4.4, 19, 1, -1.57 },
		{ -31.5, 3.35, -0, 6.6, 5.1, 1, -1.57 },
		{ -31.5, 17.35, -0, 6.6, 4.9, 1, -1.57 },
		{ -31.5, 10.3, 5.5, 4.4, 19, 1, -1.57 },
		{ -31.5, 3.35, 11, 6.6, 5.1, 1, -1.57 },
		{ -31.5, 17.35, 11, 6.6, 4.9, 1, -1.57 },
		{ -31.5, 10.3, 17.15, 5.7, 19, 1, -1.57 },
		{ 31.5, 10.3, 13.25, 13.5, 19, 1, 1.57 },
		{ 31.5, 14.6, 4, 5, 10.4, 1, 1.57 },
		{ 31.5, 10.3, -3.1, 9.2, 19, 1, 1.57 },
		{ 31.5, 3.35, -11, 6.6, 5.1, 1, 1.57 },
		{ 31.5, 17.35, -11, 6.6, 4.9, 1, 1.57 },
		{ 31.5, 10.3, -17.15, 5.7, 19, 1, 1.57 },
		{ 0, -0.8, 0, 65, 3.2, 41 },
		{ -19, -0.5, 23.4, 15, 2, 6.8 },
		{ 0, 21.2, 0, 64, 1.6, 40 },
		{ -20, 8.4, 18, 1.5, 15.2, 1.7 },
		{ -20, 8.4, -18, 1.5, 15.2, 1.7 },
		{ -4, 8.4, 18, 1.5, 15.2, 1.7 },
		{ -4, 8.4, -18, 1.5, 15.2, 1.7 },
		{ 12, 8.4, 18, 1.5, 15.2, 1.7 },
		{ 12, 8.4, -18, 1.5, 15.2, 1.7 },
		{ 28, 8.4, 18, 1.5, 15.2, 1.7 },
		{ 28, 8.4, -18, 1.5, 15.2, 1.7 },
		{ 0, 9.75, -14.95, 62, 0.5, 8.1 },
		{ -27.9, 9.75, -8.35, 6.2, 0.5, 5.1 },
		{ -9.6, 11.6, -11.2, 27.2, 3.2, 0.2 },
		{ 19.8, 11.6, -11, 21.6, 3.2, 0.3 },
		{ -28, 11.6, -5.7, 5.4, 3.2, 0.2 },
		{ -10.55, 1.42, -8.4, 1.6, 0.6, 4.8 },
		{ -12.05, 2.34, -8.4, 1.6, 0.6, 4.8 },
		{ -13.55, 3.26, -8.4, 1.6, 0.6, 4.8 },
		{ -15.05, 4.18, -8.4, 1.6, 0.6, 4.8 },
		{ -16.55, 5.1, -8.4, 1.6, 0.6, 4.8 },
		{ -18.05, 6.02, -8.4, 1.6, 0.6, 4.8 },
		{ -19.55, 6.94, -8.4, 1.6, 0.6, 4.8 },
		{ -21.05, 7.86, -8.4, 1.6, 0.6, 4.8 },
		{ -22.55, 8.78, -8.4, 1.6, 0.6, 4.8 },
		{ -24.05, 9.7, -8.4, 1.6, 0.6, 4.8 },
	},
	WorksOffice = {
		{ -20.7, 12.4, 10.55, 2.6, 23.2, 0.9 },
		{ -17.4, 2.55, 10.55, 4, 3.5, 0.9 },
		{ -17.4, 12.3, 10.55, 4, 6, 0.9 },
		{ -17.4, 22.15, 10.55, 4, 3.7, 0.9 },
		{ -14.2, 12.4, 10.55, 2.4, 23.2, 0.9 },
		{ -11, 2.55, 10.55, 4, 3.5, 0.9 },
		{ -11, 12.3, 10.55, 4, 6, 0.9 },
		{ -11, 22.15, 10.55, 4, 3.7, 0.9 },
		{ -6.25, 12.4, 10.55, 5.5, 23.2, 0.9 },
		{ -3.1, 8.05, 10.55, 0.8, 14.5, 0.9 },
		{ -3.1, 22.15, 10.55, 0.8, 3.7, 0.9 },
		{ 0, 12.35, 10.55, 5.4, 5.9, 0.9 },
		{ 0, 22.15, 10.55, 5.4, 3.7, 0.9 },
		{ 3.1, 8.05, 10.55, 0.8, 14.5, 0.9 },
		{ 3.1, 22.15, 10.55, 0.8, 3.7, 0.9 },
		{ 6.25, 12.4, 10.55, 5.5, 23.2, 0.9 },
		{ 11, 2.55, 10.55, 4, 3.5, 0.9 },
		{ 11, 12.3, 10.55, 4, 6, 0.9 },
		{ 11, 22.15, 10.55, 4, 3.7, 0.9 },
		{ 14.2, 12.4, 10.55, 2.4, 23.2, 0.9 },
		{ 17.4, 2.55, 10.55, 4, 3.5, 0.9 },
		{ 17.4, 12.3, 10.55, 4, 6, 0.9 },
		{ 17.4, 22.15, 10.55, 4, 3.7, 0.9 },
		{ 20.7, 12.4, 10.55, 2.6, 23.2, 0.9 },
		{ 20.7, 12.4, -10.55, 2.6, 23.2, 0.9, 3.14 },
		{ 17.4, 2.55, -10.55, 4, 3.5, 0.9, 3.14 },
		{ 17.4, 12.3, -10.55, 4, 6, 0.9, 3.14 },
		{ 17.4, 22.15, -10.55, 4, 3.7, 0.9, 3.14 },
		{ 14.2, 12.4, -10.55, 2.4, 23.2, 0.9, 3.14 },
		{ 11, 2.55, -10.55, 4, 3.5, 0.9, 3.14 },
		{ 11, 12.3, -10.55, 4, 6, 0.9, 3.14 },
		{ 11, 22.15, -10.55, 4, 3.7, 0.9, 3.14 },
		{ 5.5, 12.4, -10.55, 7, 23.2, 0.9, 3.14 },
		{ 0, 4.25, -10.55, 4, 6.9, 0.9, 3.14 },
		{ 0, 20.35, -10.55, 4, 7.3, 0.9, 3.14 },
		{ -5.5, 12.4, -10.55, 7, 23.2, 0.9, 3.14 },
		{ -11, 2.55, -10.55, 4, 3.5, 0.9, 3.14 },
		{ -11, 12.3, -10.55, 4, 6, 0.9, 3.14 },
		{ -11, 22.15, -10.55, 4, 3.7, 0.9, 3.14 },
		{ -14.2, 12.4, -10.55, 2.4, 23.2, 0.9, 3.14 },
		{ -17.4, 2.55, -10.55, 4, 3.5, 0.9, 3.14 },
		{ -17.4, 12.3, -10.55, 4, 6, 0.9, 3.14 },
		{ -17.4, 22.15, -10.55, 4, 3.7, 0.9, 3.14 },
		{ -20.7, 12.4, -10.55, 2.6, 23.2, 0.9, 3.14 },
		{ -21.55, 12.4, -9.25, 3.5, 23.2, 0.9, -1.57 },
		{ -21.55, 16.7, -5, 5, 14.6, 0.9, -1.57 },
		{ -21.55, 12.4, 0.75, 6.5, 23.2, 0.9, -1.57 },
		{ -21.55, 8.05, 6, 4, 14.5, 0.9, -1.57 },
		{ -21.55, 22.15, 6, 4, 3.7, 0.9, -1.57 },
		{ -21.55, 12.4, 9.5, 3, 23.2, 0.9, -1.57 },
		{ 21.55, 12.4, 9, 4, 23.2, 0.9, 1.57 },
		{ 21.55, 2.55, 5, 4, 3.5, 0.9, 1.57 },
		{ 21.55, 12.3, 5, 4, 6, 0.9, 1.57 },
		{ 21.55, 22.15, 5, 4, 3.7, 0.9, 1.57 },
		{ 21.55, 12.4, 0.1, 5.8, 23.2, 0.9, 1.57 },
		{ 21.55, 16.6, -2.9, 0.2, 14.8, 0.9, 1.57 },
		{ 21.55, 12.25, -5, 4, 6.1, 0.9, 1.57 },
		{ 21.55, 22.15, -5, 4, 3.7, 0.9, 1.57 },
		{ 21.55, 16.6, -7.1, 0.2, 14.8, 0.9, 1.57 },
		{ 21.55, 12.4, -9.1, 3.8, 23.2, 0.9, 1.57 },
		{ 0, -0.8, 0, 44.8, 3.2, 22.8 },
		{ 0, 24, 0, 44, 1.2, 22 },
		{ 0, -0.1, 13.2, 9, 1, 4.4 },
		{ 0, 10.4, 13.2, 10, 0.5, 4.6 },
		{ -14.2, 11.5, 0, 14.6, 0.6, 20.4 },
		{ 14.2, 11.5, 0, 14.6, 0.6, 20.4 },
		{ 0, 11.5, 7.2, 14, 0.6, 6 },
		{ -7.2, 6, 9.95, 0.3, 10.4, 0.6, 1.57 },
		{ -7.2, 10, 7.1, 5.4, 2.4, 0.6, 1.57 },
		{ -7.2, 6, -2.85, 14.5, 10.4, 0.6, 1.57 },
		{ 7.2, 6, 9.95, 0.3, 10.4, 0.6, 1.57 },
		{ 7.2, 10, 7.1, 5.4, 2.4, 0.6, 1.57 },
		{ 7.2, 6, -2.85, 14.5, 10.4, 0.6, 1.57 },
		{ -7.2, 17, 9.95, 0.3, 10.4, 0.6, 1.57 },
		{ -7.2, 21, 7.1, 5.4, 2.4, 0.6, 1.57 },
		{ -7.2, 17, -2.85, 14.5, 10.4, 0.6, 1.57 },
		{ 7.2, 17, 9.95, 0.3, 10.4, 0.6, 1.57 },
		{ 7.2, 21, 7.1, 5.4, 2.4, 0.6, 1.57 },
		{ 7.2, 17, -2.85, 14.5, 10.4, 0.6, 1.57 },
		{ 3.86, 1.42, 2.92, 6.1, 0.6, 1.45 },
		{ -3.86, 6.92, -3.77, 6.1, 0.6, 1.45 },
		{ 3.86, 2.33, 1.57, 6.1, 0.6, 1.45 },
		{ -3.86, 7.83, -2.32, 6.1, 0.6, 1.45 },
		{ 3.86, 3.25, 0.22, 6.1, 0.6, 1.45 },
		{ -3.86, 8.75, -0.88, 6.1, 0.6, 1.45 },
		{ 3.86, 4.17, -1.13, 6.1, 0.6, 1.45 },
		{ -3.86, 9.67, 0.57, 6.1, 0.6, 1.45 },
		{ 3.86, 5.08, -2.48, 6.1, 0.6, 1.45 },
		{ -3.86, 10.58, 2.02, 6.1, 0.6, 1.45 },
		{ 3.86, 6, -3.83, 6.1, 0.6, 1.45 },
		{ -3.86, 11.5, 3.48, 6.1, 0.6, 1.45 },
		{ 0, 6, -7.3, 13.8, 0.6, 5.6 },
		{ 3.8, 13.4, 4, 6.2, 3.2, 0.3 },
	},
	BoilerHouse = {
		{ -9.5, 7.1, 7.55, 3, 13, 0.9 },
		{ -5, 11.7, 7.55, 6, 3.8, 0.9 },
		{ -0.2, 7.1, 7.55, 3.6, 13, 0.9 },
		{ 4.6, 2.8, 7.55, 6, 4.4, 0.9 },
		{ 4.6, 12.3, 7.55, 6, 2.6, 0.9 },
		{ 9.3, 7.1, 7.55, 3.4, 13, 0.9 },
		{ 9.5, 7.1, -7.55, 3, 13, 0.9, 3.14 },
		{ 6, 4.85, -7.55, 4, 8.5, 0.9, 3.14 },
		{ 6, 12.85, -7.55, 4, 1.5, 0.9, 3.14 },
		{ 0, 7.1, -7.55, 8, 13, 0.9, 3.14 },
		{ -6, 4.85, -7.55, 4, 8.5, 0.9, 3.14 },
		{ -6, 12.85, -7.55, 4, 1.5, 0.9, 3.14 },
		{ -9.5, 7.1, -7.55, 3, 13, 0.9, 3.14 },
		{ -10.55, 7.1, -0, 16, 13, 0.9, -1.57 },
		{ 10.55, 7.1, 5.5, 5, 13, 0.9, 1.57 },
		{ 10.55, 2.8, -0, 6, 4.4, 0.9, 1.57 },
		{ 10.55, 12.3, -0, 6, 2.6, 0.9, 1.57 },
		{ 10.55, 7.1, -5.5, 5, 13, 0.9, 1.57 },
		{ 0, -0.7, 0, 22.8, 2.6, 16.8 },
		{ 0, 13.7, 0, 22, 0.8, 16 },
		{ -5, -0.2, 9.8, 7.4, 1.2, 3.4 },
		{ -1.6, 4.4, -3, 5.2, 7.6, 8 },
		{ 5.6, 4.4, -3, 5.2, 7.6, 8 },
		{ -8.4, 1.4, -5, 3.6, 1.6, 4.6 },
	},
	Chimney = {
		{ 0, 0.6, 0, 11, 4, 11 },
		{ 0, 14, 0, 6.6, 26, 6.6 },
		{ 0, 50, 0, 5, 48, 5 },
	},
	Harvester = {
		{ 0, 5.2, -3, 6, 8, 14 },
		{ 0, 8, 4.9, 5, 8, 4 },
		{ 0, 2.4, 11.8, 15.4, 4.4, 5 },
		{ 0, 4, 7.6, 3, 3, 5 },
		{ -3.9, 2.2, 2.2, 1.9, 4.6, 5 },
		{ 3.9, 2.2, 2.2, 1.9, 4.6, 5 },
	},
	Lathe = {
		{ 0, 2.5, 0, 8.2, 5, 2.3 },
	},
	ScrapHeapA = {
		{ -5, 5.7, 4, 8.4, 2.7, 3.8, 0.5 },
		{ 6, 5.66, -3, 8.4, 2.25, 3.8, 2.3 },
		{ 0, 0.25, 0, 21.42, 2.5, 17.14, 0.4 },
		{ 0, 1.37, 0, 15.3, 4.74, 12.24, 0.4 },
		{ 0, 2.35, 0, 8.67, 6.7, 6.94, 0.4 },
	},
	ScrapHeapB = {
		{ 1, 5.2, 3, 8.4, 2.4, 3.8, -0.4 },
		{ 0, -0.05, 0, 17.14, 1.9, 13.71, 0.4 },
		{ 0, 0.75, 0, 12.24, 3.5, 9.79, 0.4 },
		{ 0, 1.45, 0, 6.94, 4.9, 5.55, 0.4 },
	},
	ScrapHeapC = {
		{ 0, -0.29, 0, 12.85, 1.42, 10.28, 0.4 },
		{ 0, 0.25, 0, 9.18, 2.51, 7.34, 0.4 },
		{ 0, 0.73, 0, 5.2, 3.46, 4.16, 0.4 },
	},
	CarStack = {
		{ 0, 3.6, 0, 4.2, 7.2, 9.4 },
		{ 5, 1.8, 0, 4.2, 3.6, 9.4 },
	},
	TyrePile = {
		{ 0, 2.7, 0, 2.8, 5.4, 2.8 },
		{ 3.3, 1.8, -0.4, 2.8, 3.6, 2.8 },
		{ 1.5, 2.25, -3, 2.8, 4.5, 2.8 },
		{ -3, 1.35, -1.2, 2.8, 2.7, 2.8 },
	},
	ConcreteRings = {
		{ 0, 2.6, 2.2, 3.6, 3.4, 0.7 },
		{ 0, 2.6, -2.2, 3.6, 3.4, 0.7 },
		{ 0, 4.9, 0, 3.6, 0.5, 3.4 },
		{ 0, 0.2, 0, 3.6, 0.5, 3.2 },
		{ 5.6, 2.6, 1.4, 3.6, 3.4, 0.7 },
		{ 5.6, 2.6, -3, 3.6, 3.4, 0.7 },
		{ 5.6, 4.9, -0.8, 3.6, 0.5, 3.4 },
		{ 5.6, 0.2, -0.8, 3.6, 0.5, 3.2 },
		{ -1, 1.7, -7, 4.6, 3.6, 4.6 },
	},
	Dozer = {
		{ 0, 1.6, 0, 9, 3.2, 10.4 },
		{ 0, 4.4, 2, 3.8, 2, 6 },
		{ 0, 2, 6.8, 10.8, 4, 1.4 },
		{ 0, 6, -2.6, 5, 5.2, 3.8 },
	},
	DigShack = {
		{ 0, 0, 0, 15.6, 0.5, 11.6 },
		{ -5, 4.4, 6.1, 6, 8.8, 0.4 },
		{ 5.6, 4.4, 6.1, 4.8, 8.8, 0.4 },
		{ 0.6, 8.5, 6.1, 5.2, 1.4, 0.4 },
		{ 0, 4, -6.1, 16, 8, 0.4 },
		{ -8.1, 4.2, 0, 0.4, 8.4, 12 },
		{ 8.1, 4.2, 0, 0.4, 8.4, 12 },
		{ 0, 8.9, 0, 17, 0.3, 14 },
	},
	Cowshed = {
		{ -33.85, 5, 13.45, 4.3, 10, 1.1 },
		{ -30, 2.6, 13.45, 3.4, 5.2, 1.1 },
		{ -30, 9, 13.45, 3.4, 2, 1.1 },
		{ -26.25, 5, 13.45, 4.1, 10, 1.1 },
		{ -22.5, 2.6, 13.45, 3.4, 5.2, 1.1 },
		{ -22.5, 9, 13.45, 3.4, 2, 1.1 },
		{ -18.75, 5, 13.45, 4.1, 10, 1.1 },
		{ -15, 2.6, 13.45, 3.4, 5.2, 1.1 },
		{ -15, 9, 13.45, 3.4, 2, 1.1 },
		{ -11.25, 5, 13.45, 4.1, 10, 1.1 },
		{ -7.5, 2.6, 13.45, 3.4, 5.2, 1.1 },
		{ -7.5, 9, 13.45, 3.4, 2, 1.1 },
		{ -3.75, 5, 13.45, 4.1, 10, 1.1 },
		{ 0, 2.6, 13.45, 3.4, 5.2, 1.1 },
		{ 0, 9, 13.45, 3.4, 2, 1.1 },
		{ 3.75, 5, 13.45, 4.1, 10, 1.1 },
		{ 7.5, 2.6, 13.45, 3.4, 5.2, 1.1 },
		{ 7.5, 9, 13.45, 3.4, 2, 1.1 },
		{ 11.25, 5, 13.45, 4.1, 10, 1.1 },
		{ 15, 2.6, 13.45, 3.4, 5.2, 1.1 },
		{ 15, 9, 13.45, 3.4, 2, 1.1 },
		{ 18.75, 5, 13.45, 4.1, 10, 1.1 },
		{ 22.5, 2.6, 13.45, 3.4, 5.2, 1.1 },
		{ 22.5, 9, 13.45, 3.4, 2, 1.1 },
		{ 26.25, 5, 13.45, 4.1, 10, 1.1 },
		{ 30, 2.6, 13.45, 3.4, 5.2, 1.1 },
		{ 30, 9, 13.45, 3.4, 2, 1.1 },
		{ 33.85, 5, 13.45, 4.3, 10, 1.1 },
		{ 33.85, 5, -13.45, 4.3, 10, 1.1, 3.14 },
		{ 30, 2.6, -13.45, 3.4, 5.2, 1.1, 3.14 },
		{ 30, 9, -13.45, 3.4, 2, 1.1, 3.14 },
		{ 26.25, 5, -13.45, 4.1, 10, 1.1, 3.14 },
		{ 22.5, 2.6, -13.45, 3.4, 5.2, 1.1, 3.14 },
		{ 22.5, 9, -13.45, 3.4, 2, 1.1, 3.14 },
		{ 18.75, 5, -13.45, 4.1, 10, 1.1, 3.14 },
		{ 15, 2.6, -13.45, 3.4, 5.2, 1.1, 3.14 },
		{ 15, 9, -13.45, 3.4, 2, 1.1, 3.14 },
		{ 11.25, 5, -13.45, 4.1, 10, 1.1, 3.14 },
		{ 7.5, 2.6, -13.45, 3.4, 5.2, 1.1, 3.14 },
		{ 7.5, 9, -13.45, 3.4, 2, 1.1, 3.14 },
		{ 4.15, 5, -13.45, 3.3, 10, 1.1, 3.14 },
		{ 2.1, 3.2, -13.45, 0.8, 6.4, 1.1, 3.14 },
		{ 0, 2.6, -13.45, 3.4, 5.2, 1.1, 3.14 },
		{ -3.75, 3.2, -13.45, 4.1, 6.4, 1.1, 3.14 },
		{ -6.15, 2.6, -13.45, 0.7, 5.2, 1.1, 3.14 },
		{ -7.85, 2.6, -13.45, 2.7, 5.2, 1.1, 3.14 },
		{ -7.85, 9, -13.45, 2.7, 2, 1.1, 3.14 },
		{ -11.25, 5, -13.45, 4.1, 10, 1.1, 3.14 },
		{ -15, 2.6, -13.45, 3.4, 5.2, 1.1, 3.14 },
		{ -15, 9, -13.45, 3.4, 2, 1.1, 3.14 },
		{ -18.75, 5, -13.45, 4.1, 10, 1.1, 3.14 },
		{ -22.5, 2.6, -13.45, 3.4, 5.2, 1.1, 3.14 },
		{ -22.5, 9, -13.45, 3.4, 2, 1.1, 3.14 },
		{ -26.25, 5, -13.45, 4.1, 10, 1.1, 3.14 },
		{ -30, 2.6, -13.45, 3.4, 5.2, 1.1, 3.14 },
		{ -30, 9, -13.45, 3.4, 2, 1.1, 3.14 },
		{ -33.85, 5, -13.45, 4.3, 10, 1.1, 3.14 },
		{ -35.45, 5, -9.5, 9, 10, 1.1, -1.57 },
		{ -35.45, 9.6, -0, 10, 0.8, 1.1, -1.57 },
		{ -35.45, 5, 9.5, 9, 10, 1.1, -1.57 },
		{ 35.45, 5, 9.5, 9, 10, 1.1, 1.57 },
		{ 35.45, 9.6, -0, 10, 0.8, 1.1, 1.57 },
		{ 35.45, 5, -9.5, 9, 10, 1.1, 1.57 },
		{ 0, -0.7, 0, 71, 1.9, 27 },
		{ -30, 5, 5, 0.6, 10, 0.6 },
		{ -30, 2.4, 9.4, 0.3, 4.4, 8 },
		{ -22.5, 5, 5, 0.6, 10, 0.6 },
		{ -22.5, 2.4, 9.4, 0.3, 4.4, 8 },
		{ -15, 5, 5, 0.6, 10, 0.6 },
		{ -15, 2.4, 9.4, 0.3, 4.4, 8 },
		{ -7.5, 5, 5, 0.6, 10, 0.6 },
		{ -7.5, 2.4, 9.4, 0.3, 4.4, 8 },
		{ 0, 5, 5, 0.6, 10, 0.6 },
		{ 0, 2.4, 9.4, 0.3, 4.4, 8 },
		{ 7.5, 5, 5, 0.6, 10, 0.6 },
		{ 7.5, 2.4, 9.4, 0.3, 4.4, 8 },
		{ 15, 5, 5, 0.6, 10, 0.6 },
		{ 15, 2.4, 9.4, 0.3, 4.4, 8 },
		{ 22.5, 5, 5, 0.6, 10, 0.6 },
		{ 22.5, 2.4, 9.4, 0.3, 4.4, 8 },
		{ 30, 5, 5, 0.6, 10, 0.6 },
		{ 30, 2.4, 9.4, 0.3, 4.4, 8 },
		{ -30, 5, -5, 0.6, 10, 0.6 },
		{ -30, 2.4, -9.4, 0.3, 4.4, 8 },
		{ -22.5, 5, -5, 0.6, 10, 0.6 },
		{ -22.5, 2.4, -9.4, 0.3, 4.4, 8 },
		{ -15, 5, -5, 0.6, 10, 0.6 },
		{ -15, 2.4, -9.4, 0.3, 4.4, 8 },
		{ -7.5, 5, -5, 0.6, 10, 0.6 },
		{ -7.5, 2.4, -9.4, 0.3, 4.4, 8 },
		{ 0, 5, -5, 0.6, 10, 0.6 },
		{ 0, 2.4, -9.4, 0.3, 4.4, 8 },
		{ 7.5, 5, -5, 0.6, 10, 0.6 },
		{ 7.5, 2.4, -9.4, 0.3, 4.4, 8 },
		{ 15, 5, -5, 0.6, 10, 0.6 },
		{ 15, 2.4, -9.4, 0.3, 4.4, 8 },
		{ 22.5, 5, -5, 0.6, 10, 0.6 },
		{ 22.5, 2.4, -9.4, 0.3, 4.4, 8 },
		{ 30, 5, -5, 0.6, 10, 0.6 },
		{ 30, 2.4, -9.4, 0.3, 4.4, 8 },
		{ 1, 1, -7, 9, 1.4, 6 },
	},
	Silo = {
		{ 0.99, 10.8, 7.53, 2.21, 6.4, 1, 0.13 },
		{ 2.91, 22, 7.02, 2.21, 44, 1, 0.39 },
		{ 4.63, 22, 6.03, 2.21, 44, 1, 0.65 },
		{ 6.03, 22, 4.63, 2.21, 44, 1, 0.92 },
		{ 7.02, 22, 2.91, 2.21, 44, 1, 1.18 },
		{ 7.53, 22, 0.99, 2.21, 44, 1, 1.44 },
		{ 7.53, 22, -0.99, 2.21, 44, 1, 1.7 },
		{ 7.02, 22, -2.91, 2.21, 44, 1, 1.96 },
		{ 6.03, 22, -4.63, 2.21, 44, 1, 2.23 },
		{ 4.63, 22, -6.03, 2.21, 44, 1, 2.49 },
		{ 2.91, 22, -7.02, 2.21, 44, 1, 2.75 },
		{ 0.99, 22, -7.53, 2.21, 44, 1, 3.01 },
		{ -0.99, 22, -7.53, 2.21, 44, 1, 3.27 },
		{ -2.91, 22, -7.02, 2.21, 44, 1, 3.53 },
		{ -4.63, 22, -6.03, 2.21, 44, 1, 3.8 },
		{ -6.03, 22, -4.63, 2.21, 44, 1, 4.06 },
		{ -7.02, 22, -2.91, 2.21, 44, 1, 4.32 },
		{ -7.53, 22, -0.99, 2.21, 44, 1, 4.58 },
		{ -7.53, 22, 0.99, 2.21, 44, 1, 4.84 },
		{ -7.02, 22, 2.91, 2.21, 44, 1, 5.11 },
		{ -6.03, 22, 4.63, 2.21, 44, 1, 5.37 },
		{ -4.63, 22, 6.03, 2.21, 44, 1, 5.63 },
		{ -2.91, 22, 7.02, 2.21, 44, 1, 5.89 },
		{ -0.99, 10.8, 7.53, 2.21, 6.4, 1, 6.15 },
		{ 0, -0.4, 0, 16.6, 1.5, 16.6 },
	},
	FarmOffice = {
		{ -16.15, 6.4, 9.5, 1.7, 10.4, 1 },
		{ -13.4, 2.8, 9.5, 3.8, 3.2, 1 },
		{ -13.4, 10.2, 9.5, 3.8, 2.8, 1 },
		{ -10.5, 6.4, 9.5, 2, 10.4, 1 },
		{ -7, 10.4, 9.5, 5, 2.4, 1 },
		{ -2.7, 6.4, 9.5, 3.6, 10.4, 1 },
		{ 1, 2.8, 9.5, 3.8, 3.2, 1 },
		{ 1, 10.2, 9.5, 3.8, 2.8, 1 },
		{ 4, 6.4, 9.5, 2.2, 10.4, 1 },
		{ 7, 2.8, 9.5, 3.8, 3.2, 1 },
		{ 7, 10.2, 9.5, 3.8, 2.8, 1 },
		{ 10, 6.4, 9.5, 2.2, 10.4, 1 },
		{ 13, 2.8, 9.5, 3.8, 3.2, 1 },
		{ 13, 10.2, 9.5, 3.8, 2.8, 1 },
		{ 15.95, 6.4, 9.5, 2.1, 10.4, 1 },
		{ 15.45, 6.4, -9.5, 3.1, 10.4, 1, 3.14 },
		{ 12, 2.8, -9.5, 3.8, 3.2, 1, 3.14 },
		{ 12, 10.2, -9.5, 3.8, 2.8, 1, 3.14 },
		{ 7.5, 6.4, -9.5, 5.2, 10.4, 1, 3.14 },
		{ 3, 2.8, -9.5, 3.8, 3.2, 1, 3.14 },
		{ 3, 10.2, -9.5, 3.8, 2.8, 1, 3.14 },
		{ -2, 6.4, -9.5, 6.2, 10.4, 1, 3.14 },
		{ -7, 2.8, -9.5, 3.8, 3.2, 1, 3.14 },
		{ -7, 10.2, -9.5, 3.8, 2.8, 1, 3.14 },
		{ -12.95, 6.4, -9.5, 8.1, 10.4, 1, 3.14 },
		{ -16.5, 6.4, -5.95, 8.1, 10.4, 1, -1.57 },
		{ -16.5, 2.8, -0, 3.8, 3.2, 1, -1.57 },
		{ -16.5, 10.2, -0, 3.8, 2.8, 1, -1.57 },
		{ -16.5, 6.4, 5.95, 8.1, 10.4, 1, -1.57 },
		{ 16.5, 6.4, 5.95, 8.1, 10.4, 1, 1.57 },
		{ 16.5, 2.8, -0, 3.8, 3.2, 1, 1.57 },
		{ 16.5, 10.2, -0, 3.8, 2.8, 1, 1.57 },
		{ 16.5, 6.4, -5.95, 8.1, 10.4, 1, 1.57 },
		{ 0, 0.1, 0, 34.6, 2.26, 20.6 },
		{ 2, 6.4, 5.5, 0.6, 10.4, 7 },
		{ 2, 6.4, -6, 0.6, 10.4, 6 },
		{ 2, 10.4, -0.5, 0.6, 2.4, 5 },
		{ 0, 11.7, 0, 34, 0.6, 20 },
		{ -7, 0.7, 12, 7.4, 1, 3.8 },
		{ -7, 0.15, 14.4, 7.4, 0.6, 1.3 },
	},
	Tractor = {
		{ 0, 3, -1.6, 7.2, 6, 5.4 },
		{ 0, 2.6, 3, 4.6, 5, 5 },
	},
	Paddock = {
		{ 0, 2.2, 0, 12, 4.4, 0.4 },
	},
	HayBale = {
		{ 0, 2.2, 0, 4.8, 4.4, 4.4 },
	},
	KolhozSign = {
		{ 0, 0.5, 0, 15, 1.4, 4 },
		{ -5.6, 8, 0, 2.2, 15, 1.6 },
		{ 1.4, 6, 0, 11.6, 5, 1 },
	},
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
	FieldLab = {
		{ 0, 0.15, 0, 43, 2.1, 23 },
		{ -15.3, 5, 9.65, 9.4, 8, 0.7 },
		{ 7.3, 5, 9.65, 25.4, 8, 0.7 },
		{ -8, 9, 9.65, 5.2, 1.6, 0.7 },
		{ 0, 5, -9.65, 40, 8, 0.7 },
		{ -19.65, 6, 0, 0.7, 11, 20 },
		{ 19.65, 6, 0, 0.7, 11, 20 },
		{ 0, 11.5, 0, 40, 0.7, 16 },
		{ 0, 10.2, 8.7, 40, 1.2, 3 },
		{ 0, 10.2, -8.7, 40, 1.2, 3 },
		{ -12, 5.2, 13.4, 0.5, 8, 7.2 },
		{ -11.35, 5.2, 17, 1.5, 8, 0.5 },
		{ -4, 5.2, 13.4, 0.5, 8, 7.2 },
		{ -4.65, 5.2, 17, 1.5, 8, 0.5 },
		{ -8, 9.4, 13.5, 9, 0.5, 7.8 },
		{ -8, 0.15, 14, 10.4, 2.1, 8.4 },
		{ -8, -0.1, 19, 7, 1.4, 2 },
		{ -11.76, 4.9, 19.72, 5.2, 7.2, 0.5, -1.95 },
		{ 21, 3, -4.6, 1.8, 4.4, 5 },
	},
	PumpHouse = {
		{ -10.75, 7.3, 8.5, 4.5, 13, 1 },
		{ -5, 11.7, 8.5, 7, 4.2, 1 },
		{ 0.4, 7.3, 8.5, 3.8, 13, 1 },
		{ 4, 2.8, 8.5, 3.4, 4, 1 },
		{ 4, 12.3, 8.5, 3.4, 3, 1 },
		{ 6.7, 7.3, 8.5, 2, 13, 1 },
		{ 9.4, 2.8, 8.5, 3.4, 4, 1 },
		{ 9.4, 12.3, 8.5, 3.4, 3, 1 },
		{ 12.05, 7.3, 8.5, 1.9, 13, 1 },
		{ 11.55, 7.3, -8.5, 2.9, 13, 1, 3.14 },
		{ 8.4, 3.55, -8.5, 3.4, 5.5, 1, 3.14 },
		{ 8.4, 12.55, -8.5, 3.4, 2.5, 1, 3.14 },
		{ 4.2, 7.3, -8.5, 5, 13, 1, 3.14 },
		{ 0, 3.55, -8.5, 3.4, 5.5, 1, 3.14 },
		{ 0, 12.55, -8.5, 3.4, 2.5, 1, 3.14 },
		{ -4.2, 7.3, -8.5, 5, 13, 1, 3.14 },
		{ -8.4, 3.55, -8.5, 3.4, 5.5, 1, 3.14 },
		{ -8.4, 12.55, -8.5, 3.4, 2.5, 1, 3.14 },
		{ -11.55, 7.3, -8.5, 2.9, 13, 1, 3.14 },
		{ -12.5, 7.3, -7.35, 3.3, 13, 1, -1.57 },
		{ -12.5, 2.8, -4, 3.4, 4, 1, -1.57 },
		{ -12.5, 12.3, -4, 3.4, 3, 1, -1.57 },
		{ -12.5, 7.3, -0, 4.6, 13, 1, -1.57 },
		{ -12.5, 2.8, 4, 3.4, 4, 1, -1.57 },
		{ -12.5, 12.3, 4, 3.4, 3, 1, -1.57 },
		{ -12.5, 7.3, 7.35, 3.3, 13, 1, -1.57 },
		{ 12.5, 7.3, 7.35, 3.3, 13, 1, 1.57 },
		{ 12.5, 2.8, 4, 3.4, 4, 1, 1.57 },
		{ 12.5, 12.3, 4, 3.4, 3, 1, 1.57 },
		{ 12.5, 7.3, -0, 4.6, 13, 1, 1.57 },
		{ 12.5, 2.8, -4, 3.4, 4, 1, 1.57 },
		{ 12.5, 12.3, -4, 3.4, 3, 1, 1.57 },
		{ 12.5, 7.3, -7.35, 3.3, 13, 1, 1.57 },
		{ 0, -0.3, 0, 27, 2.2, 19 },
		{ 0, 14, 0, 26, 0.8, 18 },
		{ -5, 0, 10.8, 8.6, 1, 3.4 },
		{ 2, 2.7, 1, 4, 3.8, 9.4 },
		{ 2, 3.2, -12, 2, 2, 7 },
		{ 2, -2.4, -25, 2, 2, 1 },
		{ 8, 2.7, 1, 4, 3.8, 9.4 },
		{ 8, 3.2, -12, 2, 2, 7 },
		{ 8, -2.4, -25, 2, 2, 1 },
		{ -11, 4.2, -3, 1.6, 6.6, 7 },
	},
	WeatherMast = {
		{ 0, 4, 0, 3, 9, 3 },
	},
	Probe = {
		{ 0, 2.4, 0, 1.8, 5, 1.5 },
	},
	ArmyTent = {
		{ -8, 2.7, 0, 0.6, 5.8, 24 },
		{ -5.3, 3.6, 12, 5.2, 7.4, 0.5 },
		{ 8, 2.7, 0, 0.6, 5.8, 24 },
		{ 5.3, 3.6, 12, 5.2, 7.4, 0.5 },
		{ 0, 4.5, -12, 16, 9, 0.5 },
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
-- Лепка земли в прямоугольнике. shape(x, z, было) возвращает нужную высоту и, если надо, материал.
-- keep(x, z) решает, остаётся ли дерево: оставшиеся встают на новую землю.
local function sculpt(x0: number, x1: number, z0: number, z1: number, shape: (number, number, number) -> (number, Enum.Material?), keep: (number, number) -> boolean)
	local T = workspace.Terrain
	local moved: { { any } } = {}
	local seen: { [Instance]: boolean } = {}
	for _, p in workspace:GetPartBoundsInBox(CF((x0 + x1) / 2, 60, (z0 + z1) / 2), V3(x1 - x0, 240, z1 - z0)) do
		local m = p:FindFirstAncestorOfClass("Model")
		if m and ASSETS.Vegetation:FindFirstChild(m.Name) and not seen[m] then
			seen[m] = true
			local at = m:GetPivot().Position
			if at.X > x0 and at.X < x1 and at.Z > z0 and at.Z < z1 then
				if keep(at.X, at.Z) then table.insert(moved, { m, at.X, at.Z, (ground(at.X, at.Z)) }) else m:Destroy() end
			end
		end
	end
	local r = Region3.new(V3(x0, -8, z0), V3(x1, 100, z1)):ExpandToGrid(4)
	local lo = r.CFrame.Position - r.Size / 2
	local mm, oo = T:ReadVoxels(r, 4)
	for x = 1, #mm do
		for z = 1, #mm[1][1] do
			local wx, wz = lo.X + x * 4 - 2, lo.Z + z * 4 - 2
			local was, top = ground(wx, wz)
			local want, mat = shape(wx, wz, was)
			if math.abs(want - was) > 0.05 or mat then
				local h = want - 2 -- полный воксель под пустым рисуется на 2 выше своей границы
				if top == M.Air then top = M.Grass end
				for y = 1, #mm[1] do
					local occ = math.clamp((h - (lo.Y + (y - 1) * 4)) / 4, 0, 1)
					if occ > 0 then
						if mm[x][y][z] == M.Air or mm[x][y][z] == M.Water then mm[x][y][z] = top end
						if mat then mm[x][y][z] = mat end
					else
						mm[x][y][z] = M.Air
					end
					oo[x][y][z] = occ
				end
			end
		end
		if x % 24 == 0 then task.wait() end
	end
	T:WriteVoxels(r, 4, mm, oo)
	for _, q in moved do
		local dy = ground(q[2], q[3]) - q[4]
		if math.abs(dy) > 0.05 then q[1]:PivotTo(q[1]:GetPivot() + V3(0, dy, 0)) end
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
