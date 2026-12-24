-- ART:facades_and_labs
-- Пятиэтажки: окна со всех сторон, швы панелей, балконы с перилами. Подземелья: покраска стен, балки, трубы, лотки,
-- баллоны с телами, пульты, нарост в активной зоне. Модели ZoneFacade без столкновений; повторный запуск пересобирает их.
-- Запускать после kit.luau (берёт сетки набора) и install_characters.luau (тела в баллонах).
local W = workspace.ZoneWorld
local store = game.ServerStorage.ZoneWorldAssets
local kit = store.PropMeshes.Kit
local M = Enum.Material
local C = Color3.fromRGB
local count = 0

for _, d in W:GetDescendants() do
	if d.Name == "ZoneFacade" then d:Destroy() end
end
local function group(parent: Instance): Model
	local g = Instance.new("Model")
	g.Name = "ZoneFacade"
	g.Parent = parent
	return g
end
local function dead(p: BasePart, parent: Instance, cf: CFrame, color: Color3, mat: Enum.Material)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CFrame, p.Color, p.Material = cf, color, mat
	p.Parent = parent
	count += 1
end
local function bit(parent: Instance, cf: CFrame, x: number, y: number, z: number, color: Color3, mat: Enum.Material, shadow: boolean?): Part
	local p = Instance.new("Part")
	p.Size = Vector3.new(x, y, z)
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CastShadow = shadow == true
	dead(p, parent, cf, color, mat)
	return p
end
-- цилиндр вдоль оси X переданного cf
local function rod(parent: Instance, cf: CFrame, length: number, d: number, color: Color3, mat: Enum.Material): Part
	local p = bit(parent, cf, length, d, d, color, mat)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local UP = CFrame.Angles(0, 0, math.pi / 2)
local DARK, FRAME, SEAM = C(22, 26, 28), C(134, 132, 118), C(58, 60, 56)
local RUST, STEEL, PAINT, CONC = C(104, 82, 68), C(86, 90, 88), C(74, 92, 82), C(122, 120, 112)

-- ================================================= пятиэтажки
local function window(g: Instance, c: CFrame, w: number, h: number, rng: Random)
	local pane = bit(g, c * CFrame.new(0, 0, -0.04), w, h, 0.1, DARK, M.Glass)
	pane.Reflectance = if rng:NextNumber() < 0.6 then 0.1 else 0
	for s = -1, 1, 2 do
		bit(g, c * CFrame.new(s * w / 2, 0, -0.1), 0.24, h + 0.24, 0.26, FRAME, M.Wood)
		bit(g, c * CFrame.new(0, s * h / 2, -0.1 - (if s < 0 then 0.14 else 0)), w + 0.24, 0.24, if s < 0 then 0.55 else 0.26, FRAME, M.Wood)
	end
	bit(g, c * CFrame.new(w * 0.16, 0, -0.1), 0.16, h, 0.2, FRAME, M.Wood)
	if rng:NextNumber() < 0.14 then
		for i = 1, 3 do
			bit(g, c * CFrame.new(rng:NextNumber(-0.2, 0.2), -h / 2 + h * (i - 0.4) / 3, -0.3) * CFrame.Angles(0, 0, rng:NextNumber(-0.14, 0.14)), w + 0.8, 0.7, 0.12, C(104, 90, 72), M.WoodPlanks)
		end
	end
end
for _, m in W:GetDescendants() do
	if m:IsA("Model") and m.Name:match("^PanelBlock_") and m:FindFirstChild("Foundation") then
		local g, rng = group(m), Random.new(#m.Name * 13)
		local center = (m :: any).Foundation.Position
		for _, p in m:GetChildren() do
			local name = p.Name
			if p:IsA("BasePart") and name:match("^Wall") then
				local s = p.Size
				local c = if s.X >= s.Z then p.CFrame else p.CFrame * CFrame.Angles(0, math.pi / 2, 0)
				if c.LookVector:Dot((p.Position - center) * Vector3.new(1, 0, 1)) < 0 then c *= CFrame.Angles(0, math.pi, 0) end
				local L, T = math.max(s.X, s.Z), math.min(s.X, s.Z)
				local face = CFrame.new(c.X, 0, c.Z) * c.Rotation * CFrame.new(0, 0, -T / 2)
				local y0, y1 = p.Position.Y - s.Y / 2, p.Position.Y + s.Y / 2
				-- швы между панелями
				for _, y in { 34, 44, 54, 64 } do
					if y > y0 and y < y1 then bit(g, face * CFrame.new(0, y, 0), L, 0.16, 0.06, SEAM, M.Concrete) end
				end
				local n = math.round(L / 10.8)
				for i = 0, n do
					bit(g, face * CFrame.new(math.clamp(-L / 2 + L * i / n, -L / 2 + 0.1, L / 2 - 0.1), (y0 + y1) / 2, 0), 0.16, s.Y, 0.06, SEAM, M.Concrete)
				end
				if name ~= "WallF_Upper" then
					for _, y in { 28, 39, 49, 59 } do
						if y > y0 and y < y1 then
							for i = 1, n do
								local x = -L / 2 + L * (i - 0.5) / n
								-- на торце лестничное окно уже
								window(g, face * CFrame.new(x, y, 0), if L < 30 and i == 1 then 2.6 else 4.8, if y < 30 then 4 else 4.6, rng)
							end
						end
					end
				end
			elseif p:IsA("BasePart") and name == "Balcony" then
				p.Transparency = 1
				p.CastShadow = false
				local c, s = p.CFrame, p.Size
				local out = if c.LookVector:Dot((p.Position - center) * Vector3.new(1, 0, 1)) > 0 then -1 else 1
				bit(g, c * CFrame.new(0, -s.Y / 2 + 0.2, 0), s.X, 0.4, s.Z, CONC, M.Concrete, true)
				bit(g, c * CFrame.new(0, s.Y / 2, out * (s.Z / 2 - 0.1)), s.X, 0.14, 0.18, RUST, M.CorrodedMetal)
				local sheet = rng:NextNumber() < 0.6
				if sheet then
					bit(g, c * CFrame.new(0, -0.05, out * (s.Z / 2 - 0.06)) * CFrame.Angles(0, 0, rng:NextNumber(-0.02, 0.02)), s.X - 0.2, 2, 0.08, C(116, 122, 112):Lerp(C(140, 108, 84), rng:NextNumber()), M.CorrodedMetal, true)
				end
				for i = 0, 8 do
					if not sheet or i % 4 == 0 then
						bit(g, c * CFrame.new(-s.X / 2 + 0.1 + (s.X - 0.2) * i / 8, 0, out * (s.Z / 2 - 0.1)), 0.1, s.Y, 0.1, RUST, M.CorrodedMetal)
					end
				end
				for e = -1, 1, 2 do
					bit(g, c * CFrame.new(e * (s.X / 2 - 0.08), s.Y / 2, 0), 0.14, 0.14, s.Z, RUST, M.CorrodedMetal)
					bit(g, c * CFrame.new(e * (s.X / 2 - 0.08), 0, 0), 0.1, 0.1, s.Z, RUST, M.CorrodedMetal)
				end
			elseif p:IsA("BasePart") and name == "Roof" then
				for i = 1, 3 do
					local x = (i - 2) * p.Size.X * 0.27
					local h = rng:NextNumber(5, 8)
					rod(g, p.CFrame * CFrame.new(x, h / 2, rng:NextNumber(-3, 3)) * UP, h, 0.16, STEEL, M.Metal)
					for k = 1, 4 do bit(g, p.CFrame * CFrame.new(x, h - k * 0.7, 0), 2.8 - k * 0.4, 0.08, 0.08, STEEL, M.Metal) end
				end
			end
		end
	end
end
task.wait()

-- ================================================= подземелья
local function painted(g: Instance, wall: BasePart, inside: Vector3)
	local s = wall.Size
	local c = if s.X >= s.Z then wall.CFrame else wall.CFrame * CFrame.Angles(0, math.pi / 2, 0)
	if c.LookVector:Dot(inside - wall.Position) < 0 then c *= CFrame.Angles(0, math.pi, 0) end
	local L, T = math.max(s.X, s.Z), math.min(s.X, s.Z)
	local floorY = -s.Y / 2 + 0.7
	bit(g, c * CFrame.new(0, floorY + 2.3, -T / 2 - 0.02), L, 4.6, 0.06, PAINT, M.Plaster)
	bit(g, c * CFrame.new(0, floorY + 4.66, -T / 2 - 0.03), L, 0.14, 0.08, C(48, 54, 50), M.Plaster)
	return c, L, T
end
for _, m in W:GetDescendants() do
	if m:IsA("Model") and (m.Name:match("_Complex$") or m.Name:match("_HallComplex$")) then
		local g = group(m)
		local rng = Random.new(#m.Name)
		for _, ceil in m:GetChildren() do
			local room = ceil.Name:match("^(.+)_Ceil$")
			local floor = room and m:FindFirstChild(room .. "_Floor")
			if room and floor and ceil:IsA("BasePart") and floor:IsA("BasePart") then
				local top = ceil.Position.Y - ceil.Size.Y / 2
				local inside = floor.Position
				for _, side in { "WW", "WE", "WN", "WS" } do
					local wall = m:FindFirstChild(room .. "_" .. side)
					if wall and wall:IsA("BasePart") then
						local c, L, T = painted(g, wall, inside)
						local n = math.max(1, math.round(L / 9))
						for i = 0, n do
							local x = math.clamp(-L / 2 + L * i / n, -L / 2 + 0.6, L / 2 - 0.6)
							bit(g, c * CFrame.new(x, 0, -T / 2 - 0.12), 0.9, wall.Size.Y, 0.3, CONC, M.Concrete)
						end
						local y = top - wall.Position.Y
						if side == "WW" then
							rod(g, c * CFrame.new(0, y - 1.3, -T / 2 - 0.75), L, 0.8, RUST, M.CorrodedMetal)
							rod(g, c * CFrame.new(0, y - 2.2, -T / 2 - 0.6), L, 0.36, C(96, 104, 92), M.CorrodedMetal)
							for i = 1, n do
								local x = -L / 2 + L * (i - 0.5) / n
								rod(g, c * CFrame.new(x, y - 1.3, -T / 2 - 0.75), 0.3, 1.1, STEEL, M.CorrodedMetal)
								bit(g, c * CFrame.new(x + 0.6, y - 1.6, -T / 2 - 0.45), 0.16, 1.8, 0.9, STEEL, M.CorrodedMetal)
							end
						elseif side == "WE" then
							-- кабельный лоток и щитки
							bit(g, c * CFrame.new(0, y - 1.5, -T / 2 - 0.55), L, 0.1, 0.9, STEEL, M.CorrodedMetal)
							for k = 0, 2 do rod(g, c * CFrame.new(0, y - 1.34, -T / 2 - 0.3 - k * 0.24), L, 0.2, if k == 1 then C(66, 44, 38) else C(34, 36, 36), M.Plastic) end
							local x = rng:NextNumber(-0.3, 0.3) * L
							local floorY = floor.Position.Y + floor.Size.Y / 2 - wall.Position.Y
							bit(g, c * CFrame.new(x, floorY + 5, -T / 2 - 0.3), 1.8, 2.6, 0.5, C(104, 112, 102), M.CorrodedMetal, true)
							bit(g, c * CFrame.new(x + 0.6, floorY + 5, -T / 2 - 0.6), 0.12, 0.5, 0.12, DARK, M.Metal)
							rod(g, c * CFrame.new(x, (floorY + 6.3 + y - 1.5) / 2, -T / 2 - 0.2) * UP, math.max(0.2, y - 1.5 - floorY - 6.3), 0.16, DARK, M.Plastic)
						end
					end
				end
				-- балки перекрытия и рифлёная дорожка
				local s = ceil.Size
				local alongZ = s.Z >= s.X
				local L, w = math.max(s.X, s.Z), math.min(s.X, s.Z)
				local base = if alongZ then CFrame.new(ceil.Position) else CFrame.new(ceil.Position) * CFrame.Angles(0, math.pi / 2, 0)
				local n = math.max(1, math.round(L / 9))
				for i = 1, n - 1 do
					bit(g, base * CFrame.new(0, -s.Y / 2 - 0.35, -L / 2 + L * i / n), w - 1, 0.7, 0.9, CONC, M.Concrete)
				end
			end
		end
		-- баллоны
		local body = store.MutantModels:FindFirstChild("Crawler")
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and (p.Name == "VatGlass" or p.Name:match("^CoreChamberPod")) then
				p.Material, p.Color, p.Transparency, p.Reflectance = M.Glass, C(120, 140, 122), 0.62, 0.05
				local h, d = p.Size.X, p.Size.Y
				for e = -1, 1, 2 do
					rod(g, p.CFrame * CFrame.new(e * (h / 2 - 0.1), 0, 0), 0.9, d + 0.7, C(92, 96, 90), M.CorrodedMetal)
					rod(g, p.CFrame * CFrame.new(e * (h / 2 - 0.75), 0, 0), 0.24, d + 0.35, RUST, M.CorrodedMetal)
				end
				for i = 1, 4 do
					local a = i * math.pi / 2 + 0.785
					rod(g, p.CFrame * CFrame.new(0, math.cos(a) * d / 2, math.sin(a) * d / 2), h, 0.22, RUST, M.CorrodedMetal)
				end
				rod(g, CFrame.new(p.Position + Vector3.new(0, h / 2 + 1.5, 0)) * UP, 3, 1, RUST, M.CorrodedMetal)
				if body and body:IsA("Model") then
					local shape = Instance.new("Model")
					for _, q in body:GetChildren() do
						if q:IsA("MeshPart") then
							local limb = q:Clone()
							for _, x in limb:GetDescendants() do
								if x:IsA("SurfaceAppearance") then x.Color = C(108, 122, 96) else x:Destroy() end
							end
							limb.CastShadow = false
							dead(limb, shape, limb.CFrame, limb.Color, limb.Material)
						end
					end
					shape:PivotTo(CFrame.new(p.Position) * CFrame.Angles(0.08, rng:NextNumber(0, 6.28), 0.05))
					shape.Parent = g
				end
			elseif p:IsA("BasePart") and (p.Name == "VatFluid" or p.Name:match("^PodGlow")) then
				p.Material, p.Color, p.Transparency = M.Glass, C(66, 96, 52), 0.82
				p.CastShadow = false
			elseif p:IsA("BasePart") and p.Name == "GiantBrainVat" then
				p.Material, p.Color, p.Transparency = M.Glass, C(110, 128, 122), 0.68
				local h, d = p.Size.X, p.Size.Y
				for _, e in { -0.5, -0.17, 0.17, 0.5 } do rod(g, p.CFrame * CFrame.new(e * h, 0, 0), 1, d + 0.8, C(92, 96, 90), M.CorrodedMetal) end
				for i = 1, 8 do
					local a = i * math.pi / 4
					rod(g, p.CFrame * CFrame.new(0, math.cos(a) * d / 2, math.sin(a) * d / 2), h, 0.4, RUST, M.CorrodedMetal)
				end
			elseif p:IsA("BasePart") and p.Name == "PsiBrainCore" then
				p.Transparency = 1
				for i = 1, 9 do
					local src = kit["Boulder" .. (i % 3 + 1) .. "__Rock"]
					local b = src:Clone()
					b.Size = src.Size.Unit * rng:NextNumber(7, 9.5)
					dead(b, g, p.CFrame * CFrame.Angles(i * 0.9, i * 2.1, i) * CFrame.new(0, 0, if i < 3 then 0 else 2.9), C(122, 88, 88):Lerp(C(150, 118, 108), rng:NextNumber()), M.Mud)
				end
			elseif p:IsA("BasePart") and p.Name == "ReactorCoreCrystal" then
				p.Transparency = 1
				local foot = CFrame.new(p.Position - Vector3.new(0, p.Size.Y / 2, 0))
				for i = 1, 15 do
					local src = kit["Boulder" .. (i % 3 + 1) .. "__Rock"]
					local b = src:Clone()
					local h = if i == 1 then 25 else rng:NextNumber(6, 19)
					local t = if i == 1 then 5.5 else rng:NextNumber(1.6, 3.4)
					b.Size = Vector3.new(t, h, t)
					local a = i * 2.4
					local r = if i == 1 then 0 else rng:NextNumber(1.2, 3.6)
					dead(b, g, foot * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, r) * CFrame.Angles(if i == 1 then 0 else rng:NextNumber(0.1, 0.5), 0, 0) * CFrame.new(0, h * 0.42, 0), C(112, 138, 140):Lerp(C(58, 66, 66), rng:NextNumber()), if i % 3 == 0 then M.Slate else M.Glass)
					b.Transparency = if i % 3 == 0 then 0 else 0.18
				end
				local crust = kit:FindFirstChild("Crust__Slate")
				if crust then
					local b = crust:Clone()
					b.Size = Vector3.new(19, 2.2, 19)
					dead(b, g, foot * CFrame.new(0, 0.7, 0), C(84, 84, 78), M.Concrete)
				end
			elseif p:IsA("BasePart") and (p.Name == "ControlConsole" or p.Name == "GammaConsole") then
				-- пульт лицом к центру зала (+Z)
				p.Transparency = 1
				p.CastShadow = false
				local s = p.Size
				local c = CFrame.new(p.Position)
				local grey = C(104, 112, 104)
				bit(g, c * CFrame.new(0, -s.Y / 2 + 1.3, -0.2), s.X, 2.6, s.Z - 0.8, grey, M.CorrodedMetal, true)
				local slope = c * CFrame.new(0, -s.Y / 2 + 2.85, 0.5) * CFrame.Angles(0.32, 0, 0)
				bit(g, slope, s.X, 0.3, s.Z - 1.2, C(120, 124, 112), M.Metal, true)
				local COL = { C(150, 58, 44), C(170, 150, 90), C(90, 120, 84), C(180, 176, 160), C(40, 42, 42) }
				for i = 0, math.floor(s.X / 0.6) - 2 do
					for r = 0, 2 do
						if rng:NextNumber() < 0.6 then
							bit(g, slope * CFrame.new(-s.X / 2 + 0.7 + i * 0.6, 0.2, -0.7 + r * 0.6), 0.24, 0.14, 0.24, COL[rng:NextInteger(1, 5)], M.Plastic)
						end
					end
				end
				for i = 1, 5 do
					local x = -s.X / 2 + s.X * (i - 0.5) / 5
					local crt = c * CFrame.new(x, s.Y / 2 + 0.9, -0.8) * CFrame.Angles(0, rng:NextNumber(-0.07, 0.07), 0)
					bit(g, crt, 2.7, 2.2, 1.9, C(96, 100, 92), M.Metal, true)
					local on = i % 2 == 1
					bit(g, crt * CFrame.new(-0.2, 0.05, 0.93), 1.9, 1.6, 0.1, if on then C(34, 58, 42) else C(20, 26, 24), if on then M.Neon else M.Glass)
					for k = 0, 2 do rod(g, crt * CFrame.new(1.05, 0.5 - k * 0.45, 0.98) * CFrame.Angles(0, math.pi / 2, 0), 0.12, 0.22, DARK, M.Plastic) end
				end
				bit(g, c * CFrame.new(0, s.Y / 2 - 0.35, -0.9), s.X, 0.3, 2.2, grey, M.CorrodedMetal, true)
			elseif p:IsA("BasePart") and p.Name == "ConsoleScreen" then
				p.Transparency = 1
			end
		end
		task.wait()
	end
end
local map = W:FindFirstChild("TacticalMap", true) :: any
if map then map.Material = M.Cardboard end
return count .. " facade and lab parts"
