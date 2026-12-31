-- ART:velts_house
-- Дом доктора Вельца на болоте: сруб на сваях вместо дощатой коробки SwampHut_MainCamp. Жилая комната с печью, лаборатория,
-- веранда и обходной мостик, лодка, антенна, метеобудка. Старый дом, его мебель и сходни лежат в ZoneWorldAssets.VeltsHutBefore,
-- повторный запуск их не трогает. Оси дома: +Z к костру, пол на 9,0; плита Deck прежнего размера, по ней считают другие скрипты.
-- Запуск: Edit, world_kit + lab_kit + home_kit + этот скрипт. После homes_and_posts.luau повторить.
local S = WORLD.Regions.Swamps
local A, H = S.Architecture, S.GameplayHooks
local STORE = game.ServerStorage.ZoneWorldAssets
local o = CF(-365, 9, -75) * yaw(25)
local before = STORE:FindFirstChild("VeltsHutBefore")
if not before then
	before = Instance.new("Folder")
	before.Name = "VeltsHutBefore"
	before.Parent = STORE
	A.SwampHut_MainCamp.Parent = before
	A.MainCampInterior.Parent = before
	for _, d in A.Mostki:GetChildren() do
		if d.Name == "Ramp" and (d:GetPivot().Position - V3(-359.1, 7, -62.3)).Magnitude < 3 then d.Parent = before end
	end
end
for _, n in { "SwampHut_MainCamp", "MainCampInterior" } do
	local was = A:FindFirstChild(n)
	if was then was:Destroy() end
end
local G = Instance.new("Model")
G.Name = "SwampHut_MainCamp"
G.Parent = A
local function at(x: number, y: number, z: number, turn: number?): CFrame return o * CF(x, y, z) * yaw(turn or 0) end
local function pos(x: number, y: number, z: number): Vector3 return (o * CF(x, y, z)).Position end
local function box(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, mat: Enum.Material, color: Color3, solid: boolean?): Part
	return part(G, o * CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V3(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)), mat, color, solid)
end
local LOG, PLANK, FLOOR, PAINT, BRICKS, TIN, IRON = C(104, 82, 60), C(134, 108, 78), C(112, 88, 64), C(92, 128, 120), C(128, 70, 52), C(116, 106, 92), C(74, 72, 68)
local rng = Random.new(1512)

-- 1. Настил и сваи
local deck = box(-11, 11, -0.6, 0, -9, 9, M.WoodPlanks, FLOOR)
deck.Name = "Deck"
for _, q in { { -19, -11, -12, 13 }, { -11, 14, 9, 13 }, { -11, 14, -12, -9 }, { 11, 14, -9, 9 } } do box(q[1], q[2], -0.6, 0, q[3], q[4], M.WoodPlanks, FLOOR) end
for _, z in { -11.9, 12.9 } do box(-19.2, 14.2, -1.1, 0.06, z - 0.2, z + 0.2, M.Wood, LOG, false) end
for _, x in { -18.9, 13.9 } do box(x - 0.2, x + 0.2, -1.1, 0.06, -12, 13, M.Wood, LOG, false) end
for _, z in { -10.8, -3.4, 4.6, 11.9 } do
	rod(G, pos(-19, -1, z), pos(14, -1, z), 0.8, M.Wood, LOG)
	for _, x in { -17.8, -10, -2, 5.6, 12.8 } do
		local p = pos(x, 0, z)
		rod(G, p - V3(0, 0.7, 0), V3(p.X, math.min(ground(p.X, p.Z), p.Y - 2) - 1.6, p.Z), 1, M.Wood, C(84, 68, 52), true)
	end
end
for _, x in { -17.8, 12.8 } do rod(G, pos(x, -1.2, -10.8), pos(x, -6, -3.4), 0.4, M.Wood, LOG) rod(G, pos(x, -1.2, 11.9), pos(x, -6, 4.6), 0.4, M.Wood, LOG) end
do -- сходни к костру
	local foot = pos(2, 0, 20)
	HOME.flight(G, V3(foot.X, ground(foot.X, foot.Z) + 0.05, foot.Z), pos(2, 0, 13), 4.4, 9, FLOOR, M.WoodPlanks)
	for _, x in { -0.3, 4.3 } do
		local f = pos(x, 0, 20)
		HOME.rail(G, V3(f.X, ground(f.X, f.Z), f.Z), pos(x, 0, 13), 3.2, 4)
	end
end
for _, q in { { -18.8, 12.8, -0.4, 12.8, 9 }, { 4.4, 12.8, 13.8, 12.8, 5 }, { 13.8, 12.8, 13.8, 11.4, 1 }, { 13.8, 5, 13.8, -8.4, 7 }, { 7.6, -11.8, -3.2, -11.8, 6 }, { -10.8, -11.8, -18.8, -11.8, 4 }, { -18.8, -11.8, -18.8, -1.4, 5 }, { -18.8, 2, -18.8, 12.8, 5 } } do
	HOME.rail(G, pos(q[1], 0, q[2]), pos(q[3], 0, q[4]), 3.3, q[5])
end
task.wait()

-- 2. Сруб: внутри доски, снаружи брёвна с перевязкой в углах
local TALL = 9.5
local function logs(cf: CFrame, w: number, holes: { { number } }, out: number, shift: number)
	for i = 0, 9 do
		local y = (i + 0.5) * 0.95
		local cuts = { { -10, -0.9 }, { w + 0.9, w + 10 } }
		for _, q in holes do
			if y > q[2] - 0.2 and y < q[2] + q[4] + 0.2 then table.insert(cuts, { q[1] - q[3] / 2 - 0.2, q[1] + q[3] / 2 + 0.2 }) end
		end
		table.sort(cuts, function(a, b) return a[1] < b[1] end)
		for k = 1, #cuts - 1 do
			local a, b = cuts[k][2], cuts[k + 1][1]
			if b - a > 0.3 then
				local tint = LOG:Lerp(if (i + k) % 3 == 0 then C(126, 104, 80) else C(78, 62, 48), rng:NextNumber(0, 0.5))
				rod(G, (cf * CF(a, y + shift, out * 0.62)).Position, (cf * CF(b, y + shift, out * 0.62)).Position, 1, M.Wood, tint)
			end
		end
	end
end
local WALLS = {
	{ at(-16, 0, 6), 27, { { 13, 0, 4, 8 }, { 5, 3.2, 3.6, 3.8 }, { 22, 3.2, 5, 3.8 } }, 1, 0 },
	{ at(-16, 0, -9), 27, { { 9.6, 0, 3.4, 7.8 } }, -1, 0 },
	{ at(-16, 0, -9, -90), 15, { { 11, 3.2, 3.6, 3.8 } }, 1, 0.47 },
	{ at(11, 0, -9, -90), 15, { { 12.2, 3.4, 3.4, 3.6 } }, -1, 0.47 },
}
for _, q in WALLS do
	wall(G, q[1] :: CFrame, q[2] :: number, TALL, q[3] :: any, PLANK, M.WoodPlanks, 0.6)
	logs(q[1] :: CFrame, q[2] :: number, q[3] :: any, q[4] :: number, q[5] :: number)
end
wall(G, at(1, 0, -9, -90), 15, TALL, { { 11.8, 0, 4.6, 8 } }, PLANK:Lerp(C(150, 140, 116), 0.4), M.WoodPlanks, 0.5)
task.wait()
-- окна: рама, стекло, ставни, подоконник; turn: куда смотрит наружу
local function window(x: number, y: number, z: number, turn: number, w: number, h: number, cloth: Color3?)
	local c = at(x, y, z, turn)
	local function bit(px, py, pz, sx, sy, sz, mat, color) local p = part(G, c * CF(px, py, pz), V3(sx, sy, sz), mat, color, false) p.CastShadow = false return p end
	bit(0, h / 2, 0, w, h, 0.08, M.Glass, C(120, 132, 124)).Transparency = 0.62
	part(G, c * CF(0, h / 2, 0), V3(w, h, 0.2), M.Glass, C(0, 0, 0), true).Transparency = 1 -- пуля и рука не проходят
	for _, s in { -1, 1 } do
		bit(s * (w / 2 + 0.1), h / 2, 0.4, 0.4, h + 0.9, 1.7, M.Wood, PAINT)
		-- ставня на петлях
		local d = c * CF(s * (w / 2 + 0.35), h / 2, 1.3) * yaw(s * -14)
		part(G, d * CF(s * w / 4, 0, 0), V3(w / 2, h + 0.5, 0.18), M.WoodPlanks, PAINT, false)
		for _, y2 in { -h * 0.32, h * 0.32 } do part(G, d * CF(s * w / 4, y2, 0.14), V3(w / 2 - 0.1, 0.4, 0.14), M.Wood, PAINT:Lerp(Color3.new(1, 1, 1), 0.18), false) end
	end
	bit(0, h + 0.2, 0.4, w + 0.9, 0.5, 1.8, M.Wood, PAINT) bit(0, -0.15, 0.5, w + 0.9, 0.3, 2.1, M.Wood, PAINT)
	bit(0, h * 0.62, 0, w, 0.16, 0.26, M.Wood, PAINT) bit(0, h / 2, 0, 0.16, h, 0.26, M.Wood, PAINT)
	if cloth then
		for _, s in { -1, 1 } do HOME.curtain(G, c * CF(s * w * 0.4, h + 0.5, -0.5) * yaw(180), w * 0.42, h + 0.8, cloth) end
		rod(G, (c * CF(-w / 2 - 0.6, h + 0.5, -0.55)).Position, (c * CF(w / 2 + 0.6, h + 0.5, -0.55)).Position, 0.1, M.Metal, IRON)
	end
end
window(-11, 3.2, 6, 0, 3.6, 3.8, C(150, 128, 96)) window(6, 3.2, 6, 0, 5, 3.8) window(-16, 3.2, 2, -90, 3.6, 3.8, C(150, 128, 96)) window(11, 3.4, 3.2, 90, 3.4, 3.6)
HOME.door(G, at(-3, 0, 6), 4, 8, -108, C(96, 72, 50)) HOME.door(G, at(-6.4, 0, -9), 3.4, 7.8, 64, C(96, 72, 50))

-- 3. Крыша: стропила, доски, ржавые листы; над верандой навес
local SHEET = ASSETS.PropMeshes.Sheet
local function slope(top: { number }, low: { number }, x0: number, x1: number, n: number)
	local a, b = pos((x0 + x1) / 2, top[1], top[2]), pos((x0 + x1) / 2, low[1], low[2])
	local len = (b - a).Magnitude
	local f = CFrame.lookAt((a + b) / 2, b, o.UpVector)
	part(G, f, V3(x1 - x0, 0.24, len), M.WoodPlanks, C(98, 78, 58))
	local w = (x1 - x0) / n
	for i = 1, n do
		local s = SHEET:Clone() :: MeshPart
		s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch = true, false, false, false
		s.Size = V3(w + 0.3, 0.3, len + rng:NextNumber(0.1, 0.5))
		s.CFrame = f * CF((i - (n + 1) / 2) * w, 0.24 + (i % 2) * 0.05, 0) * CFrame.Angles(0, rng:NextNumber(-0.012, 0.012), rng:NextNumber(-0.01, 0.01))
		local tone = C(138, 106, 84):Lerp(C(104, 108, 98), rng:NextNumber(0, 1))
		s.Color = tone
		local skin = s:FindFirstChildOfClass("SurfaceAppearance")
		if skin then skin.Color = tone end
		s.Parent = G
	end
end
slope({ 15, -1.5 }, { 9.3, 7.3 }, -17.4, 12.4, 10)
slope({ 15, -1.5 }, { 9.3, -10.3 }, -17.4, 12.4, 10)
slope({ 9.9, 6.6 }, { 8.2, 13.8 }, -17.4, 12.4, 10)
box(-17.6, 12.6, 14.85, 15.35, -1.9, -1.1, M.Metal, C(92, 70, 54), false)
for _, x in { -16, 11 } do
	for _, s in { -1, 1 } do
		local w = part(G, o * CF(x, TALL + 2.6, -1.5 + s * 3.75) * yaw(if s > 0 then 180 else 0), V3(0.6, 5.2, 7.5), M.WoodPlanks, LOG, true)
		w.Shape = Enum.PartType.Wedge
	end
	local out = if x < 0 then -1 else 1
	box(x + out * 0.3, x + out * 0.45, 10.6, 12.2, -2.4, -0.6, M.Wood, PAINT, false)
	for k = 0, 3 do box(x + out * 0.4, x + out * 0.55, 10.8 + k * 0.36, 10.95 + k * 0.36, -2.2, -0.8, M.Wood, C(60, 80, 76), false) end
end
for _, x in { -13, -9, -5, -1.4, 3.4, 7.4 } do
	box(x - 0.25, x + 0.25, 9.1, 9.7, -9, 6, M.Wood, LOG, false)
	for _, s in { -1, 1 } do rod(G, pos(x, 14.6, -1.5), pos(x, 9.6, -1.5 + s * 7.6), 0.4, M.Wood, LOG) end
end
for _, x in { -18.2, -12.4, -6.6, -1.2, 5.2, 11 } do box(x - 0.3, x + 0.3, 0, 8.4, 12.1, 12.7, M.Wood, LOG) end
box(-18.6, 12.4, 7.9, 8.4, 12.1, 12.7, M.Wood, LOG, false)
task.wait()

-- 4. Печь у перегородки греет обе комнаты
do
	box(-3.4, 0.7, 0, 0.5, -8.6, -4.2, M.Slate, C(74, 70, 64)) box(-3.1, 0.7, 0.5, 4, -8.6, -4.6, M.Brick, BRICKS) box(-3.3, 0.7, 4, 4.25, -8.6, -4.4, M.Metal, IRON)
	box(-1.4, 0.7, 4.25, 8.4, -8.6, -6.2, M.Brick, BRICKS:Lerp(C(190, 180, 160), 0.5)) box(-1, 0.6, 8.4, 17.2, -8.2, -6.6, M.Brick, BRICKS) box(-1.3, 0.9, 17.2, 17.6, -8.5, -6.3, M.Slate, C(70, 66, 60))
	box(-2.9, -1.3, 1.4, 3, -4.62, -4.44, M.Metal, IRON, false)
	for k = 0, 3 do box(-2.7 + k * 0.34, -2.52 + k * 0.34, 1.7, 2.3, -4.5, -4.38, M.Neon, C(226, 108, 38), false) end
	local fire = part(G, at(-2.1, 2, -3.9), V3(0.2, 0.2, 0.2), M.Neon, ORANGE, false)
	fire.Transparency, fire.CastShadow = 1, false
	light(fire, ORANGE, 1.5, 20)
	for _, q in { { -2.3, -5.6, 0.62 }, { -2.2, -7.4, 0.5 } } do -- чайник и кастрюля
		local x, z, r = q[1], q[2], q[3]
		rod(G, pos(x, 4.25, z), pos(x, 4.25 + r * 1.7, z), r * 2, M.Metal, if r > 0.6 then C(110, 60, 48) else C(120, 116, 104))
		rod(G, pos(x, 4.25 + r * 1.7, z), pos(x, 4.4 + r * 1.7, z), r * 1.5, M.Metal, IRON)
		if r > 0.6 then rod(G, pos(x - 0.5, 4.7, z), pos(x - 1.1, 5.2, z), 0.16, M.Metal, C(110, 60, 48)) rod(G, pos(x, 5.6, z - 0.5), pos(x, 5.6, z + 0.5), 0.1, M.Metal, IRON) end
	end
	for i = 0, 8 do rod(G, pos(-4.7 + (i % 3) * 0.52, 0.3 + math.floor(i / 3) * 0.46, -3.6), pos(-4.7 + (i % 3) * 0.52, 0.3 + math.floor(i / 3) * 0.46, -1.8), 0.46, M.Wood, C(116, 92, 66)) end
	rod(G, pos(-3.5, 0.1, -4.2), pos(-3.3, 3.4, -4.6), 0.1, M.Metal, IRON)
end

-- 5. Жилая комната
HOME.carpet(G, at(-8.6, 0.06, 0.4) * CFrame.Angles(-math.pi / 2, 0, 0), 8, 5.4)
furn(G, "Bed", at(-14, 0, -3.2)) furn(G, "Mattress", at(-14, 1.1, -3.2), { solid = false })
part(G, at(-14, 2.1, -1.6), V3(3.1, 0.3, 3.8), M.Fabric, C(92, 104, 84), false) part(G, at(-14, 1.9, 0.3) * CFrame.Angles(0.2, 0, 0), V3(3.2, 1, 0.2), M.Fabric, C(92, 104, 84), false)
HOME.carpet(G, at(-15.62, 6.4, -3.2, 90), 6, 3.6, C(96, 40, 38))
HOME.stool(G, at(-11.4, 0, -6)) furn(G, "Lantern", at(-11.4, 1.85, -6), { solid = false, scale = 0.9 })
put(G, "Bookcase", at(-10.8, 0, -7.9)) den(G, "BookPile", at(-12, 0, 1.2, 30))
HOME.table(G, at(-12, 0, 4), 5.4, 2.9, C(122, 92, 62)) put(G, "Chair", at(-12.4, 0, 1.4, 168)) put(G, "Chair", at(-8.6, 0, 3.8, -100))
do -- самовар, чай, тетради
	local x, z = -13.4, 4.4
	rod(G, pos(x, 2.75, z), pos(x, 2.95, z), 0.9, M.Metal, C(120, 96, 52)) rod(G, pos(x, 2.95, z), pos(x, 4.2, z), 1.1, M.Metal, C(168, 134, 70)) rod(G, pos(x, 4.2, z), pos(x, 4.4, z), 0.8, M.Metal, C(120, 96, 52)) rod(G, pos(x, 4.4, z), pos(x, 4.9, z), 0.5, M.Metal, C(168, 134, 70))
	for _, s in { -1, 1 } do rod(G, pos(x + s * 0.5, 3.9, z), pos(x + s * 0.85, 3.6, z), 0.12, M.Metal, IRON) end
	rod(G, pos(x, 3.15, z - 0.5), pos(x, 3.1, z - 0.95), 0.14, M.Metal, C(168, 134, 70))
	den(G, "Mug", at(-12.2, 2.75, 3.4)) den(G, "Mug", at(-10.6, 2.75, 4.4, 70)) furn(G, "Papers", at(-11.2, 2.75, 3.6, 12), { solid = false }) furn(G, "Can", at(-10, 2.75, 3.2), { solid = false }) den(G, "Ashtray", at(-12.4, 2.75, 4.9))
end
HOME.lampshade(G, pos(-11, 0, 2.6).X, o.Y + 9, pos(-11, 0, 2.6).Z, 1.6, C(176, 124, 66), { 1.5, 22 })
HOME.shelf(G, at(-15.65, 7.6, 2, 90), 3.8, false, 5) HOME.shelf(G, at(-15.65, 8.6, 2, 90), 3.8, true, 6)
furn(G, "Guitar", at(-15, 0.1, 0.2, 60) * CFrame.Angles(-0.16, 0, 0), { solid = false, scale = 0.9 })
-- у двери: крючки, плащ, противогаз, сапоги
box(-0.9, 0.7, 6, 6.3, 5.5, 5.7, M.Wood, LOG, false)
for k, q in { { -0.6, C(72, 84, 60), 4.2 }, { 0.15, C(120, 110, 76), 3.6 } } do box(q[1] - 0.34, q[1] + 0.34, 6 - q[3], 5.9, 4.8 + k * 0.04, 5.45, M.Fabric, q[2] :: Color3, false) end
prop(G, "GasMask", at(-7.4, 5.7, 5.4, 180), nil, false) prop(G, "Backpack", at(-6.4, 0, 5, 160), nil, false)
for _, x in { -0.7, -0.15, 0.4 } do box(x - 0.17, x + 0.17, 0, 1.3, 4.6, 4.95, M.Leather, C(44, 42, 38), false) box(x - 0.17, x + 0.17, 0, 0.34, 4, 4.95, M.Leather, C(44, 42, 38), false) end
-- доска с формулами на перегородке, карта болот
put(G, "Blackboard", at(0.6, 3.4, -1.7, -90), { scale = 0.72 })
local function map(cf: CFrame)
	local function bit(x, y, w, h, color, turn, d) local p = part(G, cf * CF(x, y, d or 0.06) * CFrame.Angles(0, 0, turn or 0), V3(w, h, 0.06), M.Fabric, color, false) p.CastShadow = false return p end
	part(G, cf, V3(5.2, 3.6, 0.1), M.Wood, C(96, 70, 48), false) bit(0, 0, 4.9, 3.3, C(190, 178, 140))
	for _, q in { { -1.6, 0.6, 1.2, 0.8, 0.3 }, { -0.7, -0.4, 1.5, 0.6, -0.2 }, { 0.5, 0.5, 0.9, 1, 0.5 }, { 1.4, -0.7, 1.3, 0.5, 0.1 } } do bit(q[1], q[2], q[3], q[4], C(118, 142, 140), q[5], 0.08) end
	for _, q in { { -0.4, 0.1, 4.2, 0.1, 0.2 }, { 0.9, 0.2, 0.08, 2.8, 0.3 } } do bit(q[1], q[2], q[3], q[4], C(120, 84, 56), q[5], 0.1) end
	local pins = { { -1.7, 0.9 }, { -0.5, -0.6 }, { 0.6, 0.9 }, { 1.7, -0.3 }, { 0.2, 0.1 } }
	for i, p in pins do
		bit(p[1], p[2], 0.14, 0.14, C(170, 40, 34), 0, 0.16)
		if i < #pins then rod(G, (cf * CF(p[1], p[2], 0.2)).Position, (cf * CF(pins[5][1], pins[5][2], 0.2)).Position, 0.03, M.Fabric, C(150, 40, 34)) end
	end
	bit(2, 1.2, 0.8, 0.6, C(222, 214, 184), 0.1, 0.12) bit(-2, -1.2, 0.9, 0.5, C(222, 214, 184), -0.14, 0.12)
end
map(at(6, 7.9, -8.64))
-- верёвка с пробами и травой
rod(G, pos(-15.6, 8.4, -0.8), pos(0.7, 8.4, -0.8), 0.06, M.Fabric, C(160, 144, 108))
for i = 0, 10 do
	local x = -14.6 + i * 1.4
	if i % 3 == 2 then
		box(x - 0.3, x + 0.3, 7.2, 8, -0.86, -0.74, M.Fabric, C(196, 186, 156), false) box(x - 0.22, x + 0.22, 7.3, 7.6, -0.72, -0.7, M.Fabric, C(110, 96, 60), false)
	else
		for k = -1, 1 do rod(G, pos(x, 8.35, -0.8), pos(x + k * 0.26, 7.1 - (i % 2) * 0.3, -0.8 + k * 0.1), 0.18, M.Grass, if i % 2 == 0 then C(96, 106, 60) else C(128, 104, 64)) end
	end
end
-- миска и подстилка у печи: к Вельцу кто-то приходит с болота
part(G, at(-6.2, 0.1, -5.6, 16), V3(2.6, 0.2, 2), M.Fabric, C(98, 82, 66), false) rod(G, pos(-7.2, 0, -3.4), pos(-7.2, 0.3, -3.4), 0.9, M.Metal, C(120, 116, 104))
task.wait()

-- 6. Лаборатория
put(G, "LabBench", at(6, 0, -7.1)) put(G, "FumeHood", at(9.2, 0, -2.4, -90)) put(G, "Shelving", at(2.4, 0, -2.4, 90)) put(G, "Office", at(9.5, 0, 3.4, -90), { scale = 0.78 }) put(G, "Chair", at(7, 0, 5.1, -150))
put(G, "Microscope", at(4.4, 3.1, -6.3, 20)) furn(G, "Pills", at(5.6, 3.1, -6.2), { solid = false }) furn(G, "Radio", at(8.6, 3.1, -6.4, -20), { solid = false })
furn(G, "Case", at(1.9, 0, 5, 90), { solid = false }) 
plate(G, "ФОН В НОРМЕ НЕ БЫВАЕТ.\nМЕРИТЬ КАЖДЫЙ ЧАС", at(2.3, 7.4, 5.64, 180), 2, 1.3, C(206, 196, 164), C(110, 34, 28))
-- колбы: зверёк в растворе и два образца, что светятся сами
local function jar(x: number, y: number, z: number, r: number, h: number, glow: Color3, fill: (CFrame) -> ())
	local function tub(y0, y1, d, mat, color, see) local p = rod(G, pos(x, y + y0, z), pos(x, y + y1, z), d, mat, color) p.Transparency, p.CastShadow = see or 0, false return p end
	tub(0, 0.18, r * 2.16, M.Metal, IRON) tub(0.18, h, r * 2, M.Glass, glow, 0.68) tub(h, h + 0.24, r * 2.16, M.Metal, IRON)
	local p = part(G, at(x, y + h * 0.5, z), V3(0.2, 0.2, 0.2), M.Neon, glow, false)
	p.Transparency, p.CastShadow = 1, false
	light(p, glow, 0.9, 9 + r * 6)
	fill(at(x, y + 0.24, z))
end
box(1.4, 3.6, 0, 2.4, 4.4, 5.6, M.WoodPlanks, LOG) -- тумба у окна
jar(2.5, 2.4, 5, 0.42, 1.2, ORANGE, function(c) local k = part(G, c * CF(0, 0.4, 0) * CFrame.Angles(0.5, 0.4, 0), V3(0.36, 0.36, 0.36), M.Neon, C(255, 150, 70), false) k.CastShadow = false end)
box(3.7, 6, 0, 0.9, 4.4, 5.6, M.Metal, IRON)
jar(4.8, 0.9, 5, 0.52, 2, ACID, function(c) body(G, "MutantModels", "Gnawer", c * CF(0, 0.75, 0) * CFrame.Angles(1.2, 0.5, 0), 0.16, C(150, 170, 120)) end)
bulb(G, pos(6.2, 0, -3).X, o.Y + 9.2, pos(6.2, 0, -3).Z, 2.2, COLD, 1.2, 22) bulb(G, pos(6.4, 0, 3).X, o.Y + 9.2, pos(6.4, 0, 3).Z, 2.4, WARM, 0.8, 18)
for i = 0, 2 do put(G, "PaperSpill", at(6.2 - i * 0.8, 0.02, -2.6 + i * 2.4, i * 80), { scale = 0.55 }) end

-- 7. Веранда и мостик вокруг
plate(G, "ПОЛЕВАЯ ЛАБОРАТОРИЯ\nд-р ВЕЛЬЦ", at(-3, 8.55, 6.95), 5.6, 1.2, C(196, 190, 164), C(40, 60, 52))
plate(G, "ОБРАЗЦЫ СДАВАТЬ\nВ ПЕРЧАТКАХ", at(0.7, 5.4, 7), 2, 1.3, C(176, 146, 52), C(36, 32, 26))
place(G, "Bench", at(-9.4, 0, 7.8)) prop(G, "Barrel", at(-16.8, 0, 6.8, 40)) prop(G, "WoodCrate", at(-17, 0, 1, 12)) prop(G, "ArmyCrate", at(9.4, 0, 7.9, 4))
furn(G, "Lantern", at(-0.4, 0, 7.6), { solid = false }) furn(G, "Can", at(-7.8, 1.6, 7.8), { solid = false })
for _, x in { -3, 7.6 } do
	rod(G, pos(x, 8.2, 10), pos(x, 7, 10), 0.06, M.Metal, IRON)
	local l = furn(G, "Lantern", at(x, 5.9, 10), { solid = false })
	light(part(l, at(x, 6.5, 10), V3(0.3, 0.4, 0.3), M.Neon, WARM, false), WARM, 1.6, 26)
end
for i, q in { { -14.4, 0.5 }, { -13.7, 0.2 }, { -13, 0.7 } } do rod(G, pos(q[1], 0, 6.9 + q[2]), pos(q[1] + 0.5, 9 - i * 0.4, 6.95), 0.12, M.Wood, C(128, 104, 66)) end -- удочки
for i = 0, 5 do -- колбы с водой на полке у стены
	rod(G, pos(3.5 + i * 0.9, 1.62, 7.5), pos(3.5 + i * 0.9, 2.5, 7.5), 0.5, M.Glass, ({ C(120, 140, 90), C(150, 140, 80), C(96, 120, 110) })[i % 3 + 1]).Transparency = 0.35
	rod(G, pos(3.5 + i * 0.9, 2.5, 7.5), pos(3.5 + i * 0.9, 2.66, 7.5), 0.3, M.Rubber, C(40, 40, 40))
end
box(3, 8.6, 1.4, 1.6, 7, 8, M.Wood, LOG) for _, x in { 3.2, 8.4 } do box(x - 0.12, x + 0.12, 0, 1.4, 7.1, 7.9, M.Wood, LOG, false) end
put(G, "Generator", at(-17, 0, -7.4, 90), { scale = 0.44 }) prop(G, "Barrel", at(-17.6, 0, -10.8)) rod(G, pos(-16.8, 2.2, -5.4), pos(-16.4, 8.8, -3), 0.12, M.Rubber, C(30, 30, 30))
do -- антенна на углу
	rod(G, pos(-18, 0, -3.6), pos(-18, 21, -3.6), 0.34, M.Metal, IRON, true)
	for k = 0, 3 do rod(G, pos(-18 - 1.8 + k * 0.3, 20.4 - k * 1.1, -3.6), pos(-18 + 1.8 - k * 0.3, 20.4 - k * 1.1, -3.6), 0.12, M.Metal, C(120, 116, 106)) end
	for _, q in { { -16, 9.4, 4 }, { -16, 9.4, -9 } } do rod(G, pos(-18, 17, -3.6), pos(q[1], q[2], q[3]), 0.05, M.Metal, IRON) end
end
do -- метеобудка и вертушка
	for _, q in { { 12, -7.4 }, { 13.2, -7.4 }, { 12, -6.2 }, { 13.2, -6.2 } } do box(q[1] - 0.08, q[1] + 0.08, 0, 3, q[2] - 0.08, q[2] + 0.08, M.Wood, C(196, 192, 180), false) end
	box(11.8, 13.4, 3, 4.9, -7.6, -6, M.Wood, C(196, 192, 180)) box(11.6, 13.6, 4.9, 5.1, -7.8, -5.8, M.Metal, C(160, 158, 148), false)
	for k = 0, 5 do box(11.74, 13.46, 3.14 + k * 0.3, 3.2 + k * 0.3, -7.66, -5.94, M.Wood, C(120, 118, 110), false) end
	rod(G, pos(13.2, 0, -4.6), pos(13.2, 9.6, -4.6), 0.18, M.Metal, IRON)
	for k = 0, 2 do local a = k * math.pi * 2 / 3 rod(G, pos(13.2, 9.5, -4.6), pos(13.2 + math.cos(a), 9.5, -4.6 + math.sin(a)), 0.08, M.Metal, IRON) local q = part(G, at(13.2 + math.cos(a), 9.5, -4.6 + math.sin(a)), V3(0.42, 0.42, 0.42), M.Metal, C(150, 60, 46), false) q.Shape = Enum.PartType.Ball end
end
do -- лодка у левого борта и трап к воде
	local wet = RaycastParams.new()
	wet.FilterType, wet.FilterDescendantsInstances, wet.IgnoreWater = Enum.RaycastFilterType.Include, { workspace.Terrain }, false
	local p = pos(-22, 0, 0)
	local hit = workspace:Raycast(V3(p.X, 8.6, p.Z), V3(0, -14, 0), wet)
	local level = (if hit then hit.Position.Y else 4) - o.Y
	furn(G, "Boat", o * CF(-22.2, level - 0.5, 0.6) * yaw(3), { scale = 0.9 }) furn(G, "Rack", at(-17.4, 0, 4, 90), { scale = 0.6 })
	for _, z in { -0.6, 1.2 } do rod(G, pos(-19.1, 3, z), pos(-19.6, level - 1, z), 0.24, M.Wood, LOG) end
	for k = 0, 7 do local y = 0.2 - k * 0.8 if y > level - 1 then rod(G, pos(-19.2 + y * 0.09, y, -0.6), pos(-19.2 + y * 0.09, y, 1.2), 0.2, M.Wood, LOG) end end
	rod(G, pos(-19, -0.4, 4.4), pos(-21.4, level + 0.9, 4.6), 0.12, M.Fabric, C(150, 132, 96))
end

-- 8. Метки: укрытие по новому дому, безопасная зона с запасом, тайник, места Вельца
local shelter = H.Shelter_SwampHut_MainCamp :: Part
shelter.Size, shelter.CFrame = V3(27, 12, 15), at(-2.5, 5.6, -1.5)
local safe = H.SafeZone_SwampLab :: Part
safe.Size, safe.CFrame = V3(60, 30, 60), CF(-361, 14, -70)
H.Loot_swamp_hut_01:PivotTo(at(-9.2, 0, -5.2, 8))
local posts = S:FindFirstChild("Posts_Trader_Lab")
for i, q in { { 6, -4.4, 0 }, { 5.8, 3.2, 180 }, { 6.6, -1.8, -90 }, { 6.9, 2.4, -90 } } do
	(posts:FindFirstChild("Trader_Lab_" .. i) :: Part).CFrame = at(q[1], 0.1, q[2], q[3])
end
local man = S.Trader_Lab :: Model
local up = man:GetPivot().Position.Y - o.Y
man:PivotTo(at(6, up, -4.4))
return ("Дом Вельца: деталей %d"):format(#G:GetDescendants())
