-- ART:own_textures
-- Убирает с карты картинки Roblox: каждому базовому материалу свой вариант, своё небо, солнце, луна и частицы.
-- Перед первым запуском в Workspace.ArtStaging лежат плоскости M_rest и M_rest2 (scripts/blender/materials.py rest, rest2).
-- Запуск: Studio, режим Edit. Повторный запуск безопасен. После запуска сохранить место.
local MS = game:GetService("MaterialService")
local Lighting = game:GetService("Lighting")
local M = Enum.Material
local id = function(n) return "rbxassetid://" .. n end
local out = {}

-- новые карты
local TILE = { Pebble = 9, Cobblestone = 12, Pavement = 14, Rubber = 8, Cardboard = 6, SmoothPlastic = 9, CeramicTiles = 9 }
local REGULAR = { Pavement = true, Cardboard = true, CeramicTiles = true, SmoothPlastic = true }
local function variant(name, from, tile, regular)
	local old = MS:FindFirstChild("Zone" .. name)
	if old then old:Destroy() end
	local v = Instance.new("MaterialVariant")
	v.Name, v.BaseMaterial = "Zone" .. name, M[name]
	v.ColorMap, v.NormalMap, v.RoughnessMap, v.MetalnessMap = from.ColorMap, from.NormalMap, from.RoughnessMap, from.MetalnessMap
	v.StudsPerTile = tile
	v.MaterialPattern = if regular then Enum.MaterialPattern.Regular else Enum.MaterialPattern.Organic
	v.Parent = MS
	MS:SetBaseMaterialOverride(M[name], v.Name)
end
local stage = workspace:FindFirstChild("ArtStaging")
for _, g in { "M_rest", "M_rest2" } do
	local model = stage and stage:FindFirstChild(g)
	for _, d in if model then model:GetDescendants() else {} do
		local sa = d:IsA("MeshPart") and d:FindFirstChildOfClass("SurfaceAppearance")
		local name = d.Name:match("^Z_(%a+)")
		if sa and name then variant(name, sa, TILE[name], REGULAR[name]) end
	end
end
-- материалы, которых на карте почти нет: берут подходящие свои карты
local SAME = {
	Marble = "Plaster", Limestone = "Concrete", Granite = "Rock", Basalt = "Rock", CrackedLava = "Slate", Sandstone = "Rock",
	Foil = "Metal", Snow = "Plaster", Salt = "Sand", Ice = "SmoothPlastic", Glacier = "SmoothPlastic", Carpet = "Fabric",
	ClayRoofTiles = "CeramicTiles", RoofShingles = "WoodPlanks",
}
for name, source in SAME do
	local from = MS:FindFirstChild("Zone" .. source)
	if from then variant(name, from, from.StudsPerTile, from.MaterialPattern == Enum.MaterialPattern.Regular) else table.insert(out, "нет " .. source) end
end

-- небо
local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
sky.Name = "ZoneSky"
sky.SkyboxFt, sky.SkyboxBk, sky.SkyboxLf, sky.SkyboxRt = id "80416145078411", id "95054816177787", id "129015636123376", id "95026511168701"
sky.SkyboxUp, sky.SkyboxDn = id "110229854467217", id "95835169496576"
sky.SunTextureId, sky.MoonTextureId = id "137407721055599", id "81702299340536"
sky.Parent = Lighting

-- частицы. SPARK, GLOW и остальные те же, что в Client/Fx.luau
local FX = { sparkles_main = id "91020856530711", smoke_main = id "92007036909249", explosion01_core_main = id "130758610459516", fire_main = id "108791908556756" }
local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
local swapped, objects, cores = 0, 0, 0
local function emitter(parent, name, props)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	for k, v in props do e[k] = v end
	e.Parent = parent
end
for _, root in { workspace, game.ReplicatedStorage, game.ServerStorage } do
	for _, d in root:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			local key = d.Texture:match("textures/particles/([%w_]+)")
			if key and FX[key] then
				d.Texture = FX[key]
				swapped += 1
				if key == "fire_main" and d:IsA("ParticleEmitter") then
					d.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
					d.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
				elseif key == "sparkles_main" and d:IsA("ParticleEmitter") and d.Name == "Sparks" then
					d.Orientation = Enum.ParticleOrientation.VelocityParallel
					d.Size = NS(0.16, 0.05)
				end
			end
		elseif d:IsA("Fire") or d:IsA("Smoke") then
			local p = d.Parent
			if d:IsA("Fire") then
				emitter(p, "Flame", { Texture = FX.fire_main, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
					Color = ColorSequence.new(Color3.fromRGB(255, 214, 150), Color3.fromRGB(214, 84, 30)), Size = NS({ NK(0, d.Size * 0.3), NK(0.4, d.Size * 0.45), NK(1, 0.2) }),
					Transparency = NS({ NK(0, 1), NK(0.12, 0.3), NK(0.7, 0.5), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 1), Rate = 18, Speed = NumberRange.new(1.5, 3),
					SpreadAngle = Vector2.new(9, 9), LightEmission = 0.85, LightInfluence = 0, Enabled = d.Enabled })
			else
				emitter(p, "SmokeRise", { Texture = FX.smoke_main, Color = ColorSequence.new(d.Color), Size = NS({ NK(0, 1 + d.Size * 0.4), NK(1, 5 + d.Size) }),
					Transparency = NS({ NK(0, 1), NK(0.15, math.clamp(1 - d.Opacity, 0.5, 0.9)), NK(1, 1) }), Lifetime = NumberRange.new(4, 7), Rate = 6, Speed = NumberRange.new(2.5, 4),
					SpreadAngle = Vector2.new(9, 9), Acceleration = Vector3.new(0.35, 0.1, 0.1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-15, 15), LightInfluence = 1, Enabled = d.Enabled })
			end
			d:Destroy()
			objects += 1
		elseif d:IsA("BasePart") and d.Material == M.ForceField then
			-- у силового поля рисунок Roblox: ядро артефакта становится светящимся стеклом
			d.Material = M.Glass
			d.Transparency = math.max(d.Transparency, 0.35)
			cores += 1
		end
	end
end
table.insert(out, ("частиц %d, Fire/Smoke %d, ядер %d"):format(swapped, objects, cores))

-- проверка: что из Roblox осталось
local left = {}
local function note(d, v) if typeof(v) == "string" and v:find("rbxasset://") then left[d.ClassName .. " " .. v] = (left[d.ClassName .. " " .. v] or 0) + 1 end end
for _, root in { workspace, game.ReplicatedStorage, game.ServerStorage, Lighting, game.StarterGui } do
	for _, d in root:GetDescendants() do
		if d:IsA("Decal") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then note(d, d.Texture) elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then note(d, d.Image) elseif d:IsA("MeshPart") then note(d, d.TextureID) elseif d:IsA("SpecialMesh") then note(d, d.TextureId) end
	end
end
for k, n in left do table.insert(out, "ОСТАЛОСЬ " .. k .. " ×" .. n) end
for _, m in M:GetEnumItems() do
	if m ~= M.Air and m ~= M.Water and m ~= M.Neon and m ~= M.Glass and m ~= M.ForceField then
		local ok, name = pcall(function() return MS:GetBaseMaterialOverride(m) end)
		if ok and (name == "" or name == m.Name) then table.insert(out, "без своего варианта: " .. m.Name) end
	end
end
return table.concat(out, "\n")
