--!strict
-- Съёмочная площадка для иконок, фигур и портретов интерфейса (Edit). Модели игры не меняет, снимает копии.
-- build(лист) ставит сетку, backdrop(true/false) меняет фон, clear() убирает площадку и возвращает свет.
-- Два кадра (чёрный и белый фон) сводит scripts/ui/atlas.py. Studio сбрасывает камеру между вызовами:
-- снимайте screen_capture с camera_position и look_at_position из строки cam, которую вернул build.
local Lighting = game:GetService("Lighting")
local assets = game:GetService("ReplicatedStorage"):FindFirstChild("Zone"):FindFirstChild("WorldAssets") :: any
local store = (game:GetService("ServerStorage") :: any).ZoneWorldAssets
local ORIGIN = Vector3.new(0, 3000, 0)
local FOV, DIST = 25, 24
local HEIGHT = 2 * DIST * math.tan(math.rad(FOV / 2))
local ASPECT = workspace.CurrentCamera.ViewportSize.X / workspace.CurrentCamera.ViewportSize.Y -- сетка кадра по фактическому окну
local rad = math.rad
local A = CFrame.Angles
local EFFECTS = { "ZoneDepthOfField", "ZoneBloom", "ZoneSunRays", "ZoneColorGrade" }

type Cell = { src: { Instance }, turn: CFrame, fill: number?, head: boolean?, arms: boolean? }
local V, Q, G = assets.ViewWeapons, assets.Equipment, assets.Weapons
local side = A(0, rad(90), 0)
local FIT = A(rad(14), 0, 0) * A(0, rad(62), 0)
local three = A(rad(18), rad(32), 0)
local function kit(name: string): { Instance }
	local list = {}
	for _, p in store.PropMeshes.Kit:GetChildren() do
		if p.Name:match("^(.-)__") == name then table.insert(list, p) end
	end
	return list
end
local function art(id: string): Cell return { src = { assets.Artifacts[id] }, turn = three } end
-- бродяги, кроме Ники, смотрят в другую сторону: у их генератора другая ось модели
local function npc(name: string, head: boolean): Cell
	local yaw = (if head then 200 else 194) + (if name == "Trader_Yakov" or name == "Bandit_Scout" or name:match("^Drifter_") and name ~= "Drifter_Medic" and name ~= "Drifter_Armor" and name ~= "Drifter_Wolf" and name ~= "Drifter_Runner" then 180 else 0)
	return { src = { store.NPCModels:FindFirstChild(name) }, turn = A(0, rad(yaw), 0), head = head, arms = true }
end
local sheets: { [string]: { cols: number, rows: number, cells: { Cell } } } = {
	guns = { cols = 3, rows = 3, cells = {
		{ src = { V.knife_field }, turn = side }, { src = { V.pistol_vektor }, turn = side }, { src = { V.smg_kestrel }, turn = side },
		{ src = { V.shotgun_hound }, turn = side }, { src = { V.rifle_kvr }, turn = side }, { src = { V.dmr_lance }, turn = side },
		{ src = { V.rifle_val }, turn = side }, { src = { V.shotgun_chaser }, turn = side },
	} },
	guns2 = { cols = 3, rows = 3, cells = {
		{ src = { V.pistol_hawk }, turn = side },
		{ src = { V.rifle_aks74u }, turn = side },
		{ src = { V.rifle_tr301 }, turn = side },
		{ src = { V.rifle_vintar }, turn = side },
		{ src = { V.mg_pkm }, turn = side },
		{ src = { V.rifle_gauss }, turn = side },
		{ src = { V.launcher_rg6 }, turn = side },
		{ src = { V.launcher_rpg7 }, turn = side },
	} },
	-- обвесы со своими сетками (view_fittings2.luau): стволом влево, как остальные обвесы на листе
	fittings = { cols = 3, rows = 2, cells = {
		{ src = { V.Fittings.PSO1 }, turn = FIT }, { src = { V.Fittings.SUSAT }, turn = FIT }, { src = { V.Fittings.GP25 }, turn = FIT },
		{ src = { V.Fittings.M203 }, turn = FIT }, { src = { V.Fittings.CompSoviet }, turn = FIT }, { src = { V.Fittings.CompNATO }, turn = FIT },
	} },
	goods = { cols = 5, rows = 4, cells = {
		art("art_cinder"), art("art_shellstone"), art("art_moonglass"), art("art_veinroot"), art("art_stormheart"),
		art("art_lodestar"), { src = { Q.Equip_Medkit }, turn = three }, { src = { Q.Equip_Bandage }, turn = three }, { src = { Q.Equip_AntiRad }, turn = three }, { src = { Q.Equip_CannedFood }, turn = three },
		{ src = { Q.Equip_GeigerDetector }, turn = three }, { src = { Q.Equip_GasMask }, turn = three }, { src = { Q.Equip_Backpack }, turn = three }, { src = { G.Grenade_F1 }, turn = three }, { src = { G.Bolt_Throw }, turn = three },
		{ src = kit("PDA"), turn = three }, { src = kit("Radio"), turn = three }, { src = kit("Pills"), turn = three }, { src = kit("Can"), turn = three }, { src = kit("Case"), turn = three },
	} },
	arts = { cols = 5, rows = 3, cells = {
		art("art_cinder"), art("art_shellstone"), art("art_moonglass"), art("art_veinroot"), art("art_stormheart"),
		art("art_lodestar"), art("art_battery"), art("art_droplet"), art("art_twist"), art("art_goldfish"),
		art("art_bubble"), art("art_nightstar"), art("art_soul"),
	} },
	dolls = { cols = 4, rows = 1, cells = { npc("Drifter_Leather", false), npc("Drifter_Glasses", false), npc("Military_Trooper", false), npc("Researcher_Scientist", false) } },
	suits = { cols = 4, rows = 1, cells = { npc("Drifter_Raincoat", false), npc("Drifter_Armor", false), npc("Military_Exo", false) } },
	faces = { cols = 4, rows = 2, cells = {
		npc("Trader_Yakov", true), npc("Tavern_Keeper", true), npc("Drifter_Medic", true), npc("Researcher_Scientist", true),
		npc("Military_Trooper", true), npc("Drifter_Vest", true), npc("Drifter_Green", true), npc("Bandit_Scout", true),
	} },
	crowd1 = { cols = 4, rows = 2, cells = {
		npc("Drifter_Leather", true), npc("Drifter_Green", true), npc("Drifter_Balaclava", true), npc("Drifter_Grey", true),
		npc("Drifter_Raincoat", true), npc("Drifter_Gasmask", true), npc("Drifter_Armor", true), npc("Drifter_Glasses", true),
	} },
	crowd2 = { cols = 4, rows = 2, cells = {
		npc("Drifter_Vest", true), npc("Drifter_Rookie", true), npc("Bandit_Scout", true), npc("Military_Trooper", true),
		npc("Military_Exo", true), npc("Researcher_Scientist", true),
	} },
	crowd3 = { cols = 4, rows = 2, cells = { npc("Drifter_Wolf", true), npc("Drifter_Runner", true) } },
}

local M = {}
local function view(): CFrame
	local sun = Lighting:GetSunDirection()
	local flat = Vector3.new(sun.X, 0, sun.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.zAxis
	return CFrame.lookAt(ORIGIN, ORIGIN - (A(0, rad(-38), 0) * flat)) -- солнце сзади и слева от камеры
end
local function bounds(parts: { BasePart }, frame: CFrame): (Vector3, Vector3)
	local lo, hi = Vector3.one * 1e9, Vector3.one * -1e9
	for _, p in parts do
		for i = 0, 7 do
			local k = Vector3.new(if i % 2 == 0 then -0.5 else 0.5, if i % 4 < 2 then -0.5 else 0.5, if i < 4 then -0.5 else 0.5)
			local q = frame:PointToObjectSpace(p.CFrame * (p.Size * k))
			lo, hi = lo:Min(q), hi:Max(q)
		end
	end
	return lo, hi
end

-- Опускает руки из А-позы: плечо, предплечье и кисть поворачиваются вокруг плечевого сустава.
local function pose(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored = true end
	end
	for _, s in { "Left", "Right" } do
		local up = model:FindFirstChild(s .. "UpperArm", true) :: BasePart
		local hand = model:FindFirstChild(s .. "Hand", true) :: BasePart
		local at = (up:FindFirstChild(s .. "ShoulderRigAttachment", true) :: Attachment).WorldPosition
		local dir = (hand.Position - at).Unit
		local angle = math.acos(math.clamp(-dir.Y, -1, 1)) - rad(24)
		local spin = CFrame.new(at) * CFrame.fromAxisAngle(dir:Cross(-Vector3.yAxis).Unit, angle) * CFrame.new(-at)
		for _, n in { s .. "UpperArm", s .. "LowerArm", s .. "Hand", "Exo_" .. s .. "UpperArm", "Exo_" .. s .. "LowerArm" } do
			local p = model:FindFirstChild(n, true) :: BasePart?
			if p then p.CFrame = spin * p.CFrame end
		end
	end
end

function M.build(name: string): string
	M.clear()
	local sheet = sheets[name]
	local folder = Instance.new("Folder")
	folder.Name = "ZoneIconStage"
	folder:SetAttribute("Clock", Lighting.ClockTime)
	Lighting.ClockTime = 10
	for _, e in EFFECTS do (Lighting :: any)[e].Enabled = false end
	local cam = view()
	local cw, ch = HEIGHT * ASPECT / sheet.cols, HEIGHT / sheet.rows
	local note = {}
	folder.Parent = workspace
	for i, cell in sheet.cells do
		local holder = Instance.new("Model")
		holder.Parent = folder
		for _, src in cell.src do src:Clone().Parent = holder end
		for _, d in holder:GetDescendants() do
			for _, tag in d:GetTags() do d:RemoveTag(tag) end
			if d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("BillboardGui") or d:IsA("ProximityPrompt") or d:IsA("Highlight") then d:Destroy() end
		end
		if cell.arms then pose(holder) end
		local parts: { BasePart } = {}
		for _, d in holder:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				local hide = d.Transparency >= 0.95 or cell.head and not (d.Name == "Head" or d.Name == "Hair" or (d.Parent :: Instance).Name == "Headgear" or d.Name == "UpperTorso" or d.Name:match("UpperArm$"))
				if hide then d.Transparency = 1 else table.insert(parts, d) end
			end
		end
		local framing = parts
		if cell.head then framing = { holder:FindFirstChild("Head", true) :: BasePart } end
		local col, row = (i - 1) % sheet.cols, math.floor((i - 1) / sheet.cols)
		local slot = cam * CFrame.new((col + 0.5) * cw - HEIGHT * ASPECT / 2, HEIGHT / 2 - (row + 0.5) * ch, -DIST)
		-- масштаб через ScaleTo: вместе с костями скиннинга, иначе расходятся швы
		local lo, hi = bounds(framing, cell.turn:Inverse())
		local size = hi - lo
		local scale = if cell.head then ch * 0.36 / 1.0 else math.min(cw * 0.86 / size.X, ch * 0.86 / size.Y)
		holder.WorldPivot = CFrame.new()
		holder:ScaleTo(scale)
		holder:PivotTo(slot * cell.turn)
		lo, hi = bounds(framing, slot)
		local mid = (lo + hi) / 2
		local up = if cell.head then ch * 0.2 else 0
		holder:PivotTo((slot * CFrame.new(-mid.X, up - mid.Y, -mid.Z)) * slot:Inverse() * holder:GetPivot())
		table.insert(note, string.format("%d parts=%d size=%.2f %.2f %.2f k=%.2f", i, #parts, size.X, size.Y, size.Z, scale))
	end
	local wall = Instance.new("Part")
	wall.Name = "Backdrop"
	wall.Anchored = true
	wall.CastShadow = false
	wall.Material = Enum.Material.Neon
	wall.Size = Vector3.new(60, 60, 0.2)
	wall.CFrame = cam * CFrame.new(0, 0, -DIST - 14)
	wall.Color = Color3.new()
	wall.Parent = folder
	local c = workspace.CurrentCamera
	c.CameraType = Enum.CameraType.Scriptable
	c.FieldOfView = FOV
	c.CFrame = cam
	local look = cam.Position + cam.LookVector * 10
	return string.format("cam %.3f %.3f %.3f look %.3f %.3f %.3f\n", cam.X, cam.Y, cam.Z, look.X, look.Y, look.Z) .. table.concat(note, "\n")
end
function M.backdrop(white: boolean)
	local folder = workspace:FindFirstChild("ZoneIconStage")
	local wall = folder and folder:FindFirstChild("Backdrop") :: BasePart?
	if wall then wall.Color = if white then Color3.new(1, 1, 1) else Color3.new() end
end
function M.clear()
	local folder = workspace:FindFirstChild("ZoneIconStage")
	if not folder then return end
	Lighting.ClockTime = folder:GetAttribute("Clock") :: number
	for _, e in EFFECTS do (Lighting :: any)[e].Enabled = true end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed
	workspace.CurrentCamera.FieldOfView = 70
	folder:Destroy()
end
return M
