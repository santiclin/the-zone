-- ART:meadow_set
-- Луг последней сцены: заготовки (Edit, можно повторно). Кладёт в ReplicatedStorage.Zone.WorldAssets.Meadow:
-- Ground (земля, scripts/blender/meadow.py), Trees и Grass (летние варианты своих деревьев и трав, scripts/fx/meadow.py), Sky, Hero (Меченый без оружия), Rock (камень сада).
-- Сцену собирает клиент (Client/MeadowScene.luau) и сразу убирает.
local GROUND = 109351746746845
local MID = Vector3.new(0, 28.5176, -350.5445) -- середина сетки земли, печатает meadow.py
local TEX = {
	leaf = "rbxassetid://72773185856014",
	pine = "rbxassetid://80734678591458",
	bush = "rbxassetid://78111410793044",
	grass = "rbxassetid://103408288195032",
	flowers = "rbxassetid://94491014558139",
	ground = "rbxassetid://125775735231353",
}
local assets = (game:GetService("ServerStorage") :: any).ZoneWorldAssets
local shared = (game:GetService("ReplicatedStorage") :: any).Zone.WorldAssets
local old = shared:FindFirstChild("Meadow")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Meadow"

local function still(p: BasePart)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
end
local function dress(p: MeshPart, map: string, tint: Color3?)
	local was = p:FindFirstChildOfClass("SurfaceAppearance")
	local s = Instance.new("SurfaceAppearance")
	s.ColorMap = map
	s.AlphaMode = if was then was.AlphaMode else Enum.AlphaMode.Overlay
	if tint then
		s.Color = tint
	end
	if was then
		was:Destroy()
	end
	s.Parent = p
end

for _, d in game:GetService("InsertService"):LoadAsset(GROUND):GetDescendants() do
	if d:IsA("MeshPart") then
		local g = d:Clone()
		g:ClearAllChildren()
		g.Name = "Ground"
		g.TextureID = ""
		g.CFrame = CFrame.new(MID) * CFrame.Angles(0, math.pi, 0)
		g.Material, g.Color = Enum.Material.Plastic, Color3.new(1, 1, 1)
		g.DoubleSided = true
		g.CastShadow = false
		still(g)
		dress(g, TEX.ground)
		g.Parent = folder
	end
end

local function plants(name: string, list: { { any } })
	local f = Instance.new("Folder")
	f.Name = name
	for _, q in list do
		local t = assets.Vegetation[q[2]]:Clone()
		t.Name = q[1]
		local pivot = t:GetPivot()
		for _, d in t:GetDescendants() do
			if d:IsA("BasePart") then
				still(d)
				if d.Transparency >= 1 then
					d:Destroy()
				elseif d.Name == "Leaf" then
					dress(d, q[3], q[4])
				end
			end
		end
		t.PrimaryPart = nil
		t.WorldPivot = pivot
		t.Parent = f
	end
	f.Parent = folder
end
local SOFT = Color3.fromRGB(214, 220, 190)
local DEEP = Color3.fromRGB(196, 210, 176)
plants("Trees", {
	{ "Birch1", "Birch1", TEX.leaf, DEEP }, { "Birch2", "Birch2", TEX.leaf, DEEP }, { "Birch3", "Birch3", TEX.leaf, SOFT },
	{ "Oak1", "Poplar1", TEX.leaf, Color3.fromRGB(180, 196, 156) }, { "Oak2", "Poplar2", TEX.leaf, Color3.fromRGB(196, 206, 160) },
	{ "Pine1", "Pine1", TEX.pine }, { "Pine2", "Pine2", TEX.pine }, { "Pine3", "Pine3", TEX.pine },
	{ "Bush1", "Bush1", TEX.bush, DEEP }, { "Bush2", "Bush2", TEX.bush, DEEP },
})
plants("Grass", {
	{ "Tuft1", "Tuft1", TEX.grass, DEEP }, { "Tuft2", "Tuft2", TEX.grass, SOFT },
	{ "Flower1", "Weed1", TEX.flowers }, { "Flower2", "Weed2", TEX.flowers },
})

local sky = Instance.new("Sky")
sky.Name = "MeadowSky"
for _, side in { "Ft", "Bk", "Lf", "Rt" } do
	(sky :: any)["Skybox" .. side] = "rbxassetid://104248344553126"
end
sky.SkyboxUp, sky.SkyboxDn = "rbxassetid://93678102897172", "rbxassetid://79634074204948"
local now = game:GetService("Lighting"):FindFirstChildOfClass("Sky") :: Sky
sky.SunTextureId, sky.MoonTextureId = now.SunTextureId, now.MoonTextureId
sky.SunAngularSize, sky.StarCount = 12, 0
sky.Parent = folder

-- камень сада (Client/GardenScene.luau): тот же валун, что у лагеря бродяг
local boulder = (workspace :: any).ZoneWorld.Regions.DriftersCamp.Foliage.Boulder_20.Rock:Clone()
boulder:ClearAllChildren()
boulder.Name = "Rock"
still(boulder)
boulder.Parent = folder

local hero = assets.NPCModels.Drifter_Green:Clone()
hero.Name = "Hero"
for _, d in hero:GetDescendants() do
	for _, tag in d:GetTags() do
		d:RemoveTag(tag)
	end
	if d:IsA("LuaSourceContainer") then
		d:Destroy()
	elseif d:IsA("BasePart") then
		d.CanCollide, d.CanQuery, d.CanTouch, d.Massless = false, false, false, true
	end
end
for _, tag in hero:GetTags() do
	hero:RemoveTag(tag)
end
hero.HumanoidRootPart.Anchored = true
hero.Parent = folder
folder.Parent = shared
return #folder:GetDescendants()
