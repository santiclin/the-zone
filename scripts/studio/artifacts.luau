-- Артефакты: ReplicatedStorage.Zone.WorldAssets.Artifacts из scripts/blender/artifacts.py.
-- Невидимая основа Core несёт свет и частицы, на ней стоят детали: оболочка, стекло, свечение. Запускать в Edit, можно повторно.
local ASSET = 101559969355567
local C = Color3.fromRGB
local PARTS: any = { -- art/out/artifacts_centers.txt: центр и размер
	art_cinder = { Vector3.new(-0.0009, -0.0001, -0.0046), Vector3.new(0.9604, 0.8276, 0.8941) },
	art_cinder_glow = { Vector3.new(0.0023, -0.0012, -0.0044), Vector3.new(0.8346, 0.7038, 0.7515) },
	art_shellstone = { Vector3.new(-0.0311, 0.0006, 0.0090), Vector3.new(1.0383, 0.6567, 1.0301) },
	art_moonglass = { Vector3.new(0.0187, -0.2532, 0.0105), Vector3.new(0.8635, 0.4420, 0.7627) },
	art_moonglass_glass = { Vector3.new(0.0001, 0.0879, 0.0044), Vector3.new(0.7860, 0.7505, 0.7687) },
	art_veinroot = { Vector3.new(0.1038, -0.0187, -0.0011), Vector3.new(0.6584, 1.1043, 0.6328) },
	art_veinroot_glow = { Vector3.new(0.1005, 0.0162, -0.0029), Vector3.new(0.6174, 0.7642, 0.5278) },
	art_stormheart = { Vector3.new(0.0029, 0.0068, 0.0047), Vector3.new(0.9349, 0.9512, 0.9382) },
	art_stormheart_glow = { Vector3.new(-0.0014, 0.0004, 0.0006), Vector3.new(0.6971, 0.7047, 0.7172) },
	art_lodestar = { Vector3.new(0.0074, 0.0274, -0.0000), Vector3.new(0.5963, 1.3317, 0.5759) },
	art_lodestar_glow = { Vector3.new(0.0000, 0.0300, -0.0000), Vector3.new(0.0520, 1.0600, 0.4800) },
	art_battery = { Vector3.new(0.0000, 0.0003, 0.0031), Vector3.new(0.5374, 1.0747, 0.5436) },
	art_battery_glow = { Vector3.new(0.0000, 0.0000, -0.0000), Vector3.new(0.3700, 0.7200, 0.3700) },
	art_droplet = { Vector3.new(0.0175, 0.1000, 0.0316), Vector3.new(0.7950, 0.9333, 0.7768) },
	art_twist = { Vector3.new(0.0052, 0.0030, 0.0806), Vector3.new(1.0067, 0.5626, 0.9518) },
	art_goldfish = { Vector3.new(-0.1833, 0.0400, 0.0204), Vector3.new(1.2954, 0.8400, 0.6164) },
	art_bubble_glass = { Vector3.new(0.0000, 0.0800, -0.0050), Vector3.new(0.9200, 0.6800, 0.8900) },
	art_bubble = { Vector3.new(-0.0234, -0.0853, -0.0006), Vector3.new(0.8352, 0.6738, 0.8567) },
	art_bubble_glow = { Vector3.new(-0.0023, 0.0802, -0.0013), Vector3.new(0.2152, 0.2310, 0.2139) },
	art_nightstar = { Vector3.new(-0.0193, -0.0287, 0.0116), Vector3.new(0.9760, 0.9392, 1.0145) },
	art_nightstar_glow = { Vector3.new(-0.0203, -0.0288, 0.0102), Vector3.new(1.0152, 0.9743, 1.0485) },
	art_soul_glass = { Vector3.new(-0.0191, 0.0021, 0.0027), Vector3.new(0.6887, 0.7262, 0.6347) },
	art_soul_glow = { Vector3.new(-0.0057, 0.0585, 0.0019), Vector3.new(0.4779, 0.3995, 0.3029) },
	art_soul = { Vector3.new(0.0077, -0.1937, 0.0089), Vector3.new(0.5970, 0.5988, 0.4903) },
}
-- свет, свечение, стекло, прозрачность стекла; уровень и аномалия для справки
local LOOK: any = {
	art_cinder = { light = C(255, 120, 45), glow = C(255, 104, 28), tier = 1, from = "Thermal" },
	art_droplet = { light = C(255, 160, 80), tier = 2, from = "Thermal" },
	art_shellstone = { light = C(220, 200, 150), tier = 1, from = "Gravity" },
	art_twist = { light = C(190, 185, 170), tier = 1, from = "Gravity" },
	art_goldfish = { light = C(255, 205, 90), tier = 3, from = "Gravity" },
	art_battery = { light = C(110, 175, 255), glow = C(96, 170, 255), tier = 1, from = "Arc" },
	art_stormheart = { light = C(120, 195, 255), glow = C(112, 196, 255), tier = 2, from = "Arc" },
	art_nightstar = { light = C(190, 170, 255), glow = C(196, 178, 255), tier = 2, from = "Shockwave" },
	art_veinroot = { light = C(255, 90, 60), glow = C(220, 48, 26), tier = 1, from = "Acid" },
	art_bubble = { light = C(150, 235, 110), glow = C(150, 240, 96), glass = C(150, 205, 120), clear = 0.45, tier = 2, from = "Acid" },
	art_moonglass = { light = C(185, 215, 255), glass = C(168, 200, 226), clear = 0.25, tier = 1, from = "Psi" },
	art_soul = { light = C(255, 165, 95), glow = C(255, 138, 62), glass = C(232, 124, 62), clear = 0.35, tier = 4, from = "Psi" },
	art_lodestar = { light = C(195, 165, 255), glow = C(172, 128, 255), tier = 5, from = "Gravity" },
}
local folder = game:GetService("ReplicatedStorage").Zone.WorldAssets.Artifacts
local names = (game:GetService("ReplicatedStorage").Zone.Shared.Items :: any).Source -- require в Edit держит старую версию
local source = game:GetService("InsertService"):LoadAsset(ASSET)
local count = 0
for id, look in LOOK do
	local old = folder:FindFirstChild(id)
	local pattern = old or folder:FindFirstChild("art_cinder")
	local model = Instance.new("Model")
	model.Name = id
	local core = Instance.new("Part")
	core.Name, core.Size, core.Transparency = "Core", Vector3.one * 0.44, 1
	core.Anchored, core.CanCollide, core.CanTouch, core.CastShadow = true, false, false, false
	core.CFrame = CFrame.new()
	core.Parent = model
	model.PrimaryPart = core
	for _, class in { "PointLight", "ParticleEmitter" } do
		local fx = pattern:FindFirstChildWhichIsA(class, true):Clone()
		if class == "PointLight" then
			fx.Color = look.light
		else
			fx.Color = ColorSequence.new(look.light)
		end
		fx.Parent = core
	end
	for _, suffix in { "", "_glass", "_glow" } do
		local at = PARTS[id .. suffix]
		if at then
			local group = source:FindFirstChild(id .. suffix, true)
			local mesh = if group:IsA("MeshPart") then group else group:FindFirstChildWhichIsA("MeshPart", true)
			local part = mesh:Clone()
			part.Name = if suffix == "" then "Shell" elseif suffix == "_glass" then "Glass" else "Glow"
			for _, child in part:GetChildren() do
				if not child:IsA("SurfaceAppearance") or suffix ~= "" then
					child:Destroy()
				end
			end
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
			part.CollisionFidelity = Enum.CollisionFidelity.Box
			part.CFrame = CFrame.new(at[1]) * CFrame.Angles(0, math.pi, 0) -- сетки из GLB приходят развёрнутыми
			if suffix ~= "" then
				part.TextureID = ""
				part.CastShadow = false
				part.Material = if suffix == "_glass" then Enum.Material.Glass else Enum.Material.Neon
				part.Color = if suffix == "_glass" then look.glass else look.glow
				part.Transparency = if suffix == "_glass" then look.clear else 0
			end
			part.Parent = model
			count += 1
		end
	end
	model:SetAttribute("Tier", look.tier)
	model:SetAttribute("AnomalyType", look.from)
	model:SetAttribute("DisplayName", names:match('id = "' .. id .. '",%s*name = "(.-)"'))
	if old then
		old:Destroy()
	end
	model.Parent = folder
end
source:Destroy()
return count .. " деталей, моделей " .. #folder:GetChildren()
