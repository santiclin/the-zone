-- Стенд хвата: ставит оружие с руками в небо над картой и подбирает пальцы. Запускать в Edit.
-- local S = loadstring(исходник этого файла)()
-- S.multi({ { "rifle_kvr" }, { "pistol_vektor" } }, 2, 2.9, 1.5): посмотреть нынешние хваты.
-- S.solve(cfg, 6000, seed): подобрать. solids: бруски, сквозь которые нельзя; wrap: рукоять или цевьё;
-- tips: куда лечь суставам ("Index4": кончик указательного). S.line(side, best) печатает строку для ViewModels.
-- S.clear() в конце обязательно: стенд не должен попасть в сохранение карты.
local S = {}
local RSt = game:GetService("ReplicatedStorage")
local Client = RSt.Zone.Client
local G = CFrame.new(0, 600, 0)
S.G = G
function S.clear() local f = workspace:FindFirstChild("GripStand") if f then f:Destroy() end end
function S.build(id, opts)
	S.clear()
	opts = opts or {}
	local f = Instance.new("Folder") f.Name = "GripStand" f.Parent = workspace
	for _, p in RSt.Zone.WorldAssets.ViewWeapons[id]:GetChildren() do
		if p:IsA("BasePart") and not (opts.skip and opts.skip[p.Name]) then
			local c = p:Clone() c.Anchored = true c.CFrame = G * p.CFrame c.Parent = f
		end
	end
	return f
end
-- Hands требует script.Parent.Parent.WorldAssets, поэтому берём настоящий модуль
function S.hand(f, side, grip, elbow)
	local Hands = require(Client.ViewHands)
	local h = Hands.new(side, f)
	h.pose(G * Hands.palm(grip, side), G * elbow, grip.c)
	for _, p in f:GetChildren() do if p.Name:sub(1, 3) == "Arm" then p.Anchored = true end end
	return h
end
function S.dot(f, p, color, size)
	local b = Instance.new("Part") b.Shape = Enum.PartType.Ball b.Size = Vector3.one * (size or 0.02) b.Material = Enum.Material.Neon b.Color = color b.Anchored = true b.CanCollide = false b.CastShadow = false b.CFrame = G * CFrame.new(p) b.Parent = f
end
-- ---------- расчёт хвата
local FING = { "Index", "Middle", "Ring", "Pinky", "Thumb" }
function S.rig(side)
	local arm = RSt.Zone.WorldAssets.ViewWeapons.Arms["Arm" .. side]
	local palm = arm:GetAttribute("Palm")
	local hand = arm:FindFirstChild("Hand")
	local r = { base = palm:Inverse() * hand.CFrame, rest = {}, wrist = palm:Inverse() * hand.CFrame }
	for f, n in FING do for j = 1, 3 do r.rest[(f - 1) * 3 + j] = arm:FindFirstChild(n .. j, true).CFrame end end
	return r
end
-- суставы: out[f] = {j1,j2,j3,tip}
function S.fk(r, palm, c)
	local out = {}
	local base = palm * r.base
	for f = 1, 5 do
		local at = base local t = {}
		for j = 1, 3 do
			local i = (f - 1) * 3 + j
			local bend = CFrame.Angles(-math.rad(c[i]), 0, 0)
			if i == 13 then bend = CFrame.Angles(0, 0, math.rad(c[16])) * CFrame.Angles(0, math.rad(c[17]), 0) * bend end
			at = at * r.rest[i] * bend
			t[j] = at.Position
		end
		t[4] = (at * CFrame.new(0, if f == 5 then 0.11 else 0.085, 0)).Position
		out[f] = t
	end
	return out
end
-- расстояние до скруглённого бруска (минус: внутри)
local function sdBox(p, b)
	local q = b.cf:PointToObjectSpace(p)
	local h = b.half - Vector3.one * b.r
	local d = Vector3.new(math.abs(q.X) - h.X, math.abs(q.Y) - h.Y, math.abs(q.Z) - h.Z)
	local o = Vector3.new(math.max(d.X, 0), math.max(d.Y, 0), math.max(d.Z, 0)).Magnitude
	return o + math.min(math.max(d.X, d.Y, d.Z), 0) - b.r
end
S.sd = sdBox
function S.box(x, y, z, hx, hy, hz, tilt, r) return { cf = CFrame.new(x, y, z) * CFrame.Angles(math.rad(tilt or 0), 0, 0), half = Vector3.new(hx, hy, hz), r = r or 0 } end
local R = { 0.034, 0.034, 0.033, 0.028, 0.036 } -- толщина пальцев
S.LO = { -5, 5, 5, 0, 5, 5, 0, 5, 5, 0, 5, 5, -10, 0, 0, -40, -45 }
S.HI = { 85, 100, 65, 90, 100, 65, 90, 100, 65, 90, 100, 65, 45, 55, 65, 55, 45 }
-- cfg: side, p, f, n, c, solids = {бруски}, touch = {["Middle3"]=брусок}, tips = {["Index4"]={точка, вес}}
function S.cost(cfg, r, x)
	local palm = x.palm
	local J = S.fk(r, palm, x.c)
	local pen, con, tip, reg = 0, 0, 0, 0
	for f = 1, 5 do
		for j = 1, 3 do
			for k = 0, 3 do
				local q = J[f][j]:Lerp(J[f][j + 1], k / 3)
				local rad = R[f] * (if j == 1 and k == 0 then 1.25 else 1)
				for _, b in cfg.solids do
					local d = sdBox(q, b) - rad
					if d < -0.004 then pen += (d + 0.004) ^ 2 * 900 end
				end
			end
		end
		-- касание: подушечки у рукояти
		if (f ~= 1 or cfg.side == "L") and cfg.wrap then
			for j = 2, 4 do con += math.abs(sdBox((J[f][j] + J[f][math.max(j - 1, 1)]) / 2, cfg.wrap) - R[f]) * (if f == 5 then 2 else 4) end
		end
	end
	for name, t in cfg.tips or {} do
		local f = table.find(FING, name:sub(1, -2)) local j = tonumber(name:sub(-1))
		tip += (J[f][j] - t[1]).Magnitude * t[2]
	end
	for i = 1, 17 do
		local lo, hi = S.LO[i], S.HI[i]
		reg += (math.max(0, lo - x.c[i]) ^ 2 + math.max(0, x.c[i] - hi) ^ 2) * 0.02
		reg += ((x.c[i] - cfg.c[i]) / 60) ^ 2 * 0.12
	end
	for k = 2, 3 do for j = 1, 3 do reg += ((x.c[(k - 1) * 3 + j] - x.c[k * 3 + j]) / 25) ^ 2 * 0.25 end end
	for k = 1, 4 do reg += ((x.c[k * 3] - 0.6 * x.c[k * 3 - 1]) / 30) ^ 2 * 0.15 end
	-- ладонь прижата
	if cfg.wrap then reg += math.abs(sdBox(palm.Position, cfg.wrap) - (cfg.air or 0.004)) * 12 end
	local move = cfg.start:ToObjectSpace(palm)
	local _, a = move:ToAxisAngle()
	reg += (move.Position.Magnitude / 0.12) ^ 2 * 0.25 + (a / 0.45) ^ 2 * 0.35
	return pen + con + tip + reg, pen, con, tip, reg, J
end
function S.solve(cfg, steps, seed)
	local Hands = require(Client.ViewHands)
	local r = S.rig(cfg.side)
	cfg.start = Hands.palm(cfg, cfg.side)
	local rng = Random.new(seed or 1)
	local best = { palm = cfg.start, c = table.clone(cfg.c) }
	local bc = S.cost(cfg, r, best)
	local t0 = os.clock()
	for i = 1, steps do
		local heat = (1 - i / steps) ^ 1.5 + 0.03
		local x = { palm = best.palm, c = table.clone(best.c) }
		if rng:NextNumber() < 0.45 then
			local function g(k) return (rng:NextNumber() + rng:NextNumber() - 1) * k * heat end
			x.palm = best.palm * CFrame.new(g(0.05), g(0.05), g(0.05)) * CFrame.Angles(g(0.3), g(0.3), g(0.3))
		end
		for _ = 1, rng:NextInteger(1, 4) do
			local k = rng:NextInteger(1, 17)
			x.c[k] += (rng:NextNumber() + rng:NextNumber() - 1) * 40 * heat
		end
		local c = S.cost(cfg, r, x)
		if c < bc then best, bc = x, c end
		if os.clock() - t0 > 0.5 then task.wait() t0 = os.clock() end
	end
	return best, { S.cost(cfg, r, best) }
end
-- строка для ViewModels
function S.line(side, x)
	local p, f = x.palm.Position, x.palm.LookVector
	local n = if side == "R" then -x.palm.RightVector else x.palm.RightVector
	local function v(a) return ("v(%.3f, %.3f, %.3f)"):format(a.X, a.Y, a.Z) end
	local c = {} for i, k in x.c do c[i] = tostring(math.round(k)) end
	return ("{ p = %s, f = %s, n = %s, c = { %s } }"):format(v(p), v(f), v(n), table.concat(c, ", "))
end
-- несколько стволов на стенде: list = {{id, right, left}}, right/left: {palm, c} или Grip
function S.multi(list, cols, dx, dy)
	S.clear()
	local Hands = require(Client.ViewHands)
	local VM = require(Client.ViewModels)
	local root = Instance.new("Folder") root.Name = "GripStand" root.Parent = workspace
	for i, one in list do
		local at = G * CFrame.new(0, -math.floor((i - 1) / cols) * dy, ((i - 1) % cols) * dx)
		local f = Instance.new("Folder") f.Name = one[1] f.Parent = root
		for _, p in RSt.Zone.WorldAssets.ViewWeapons[one[1]]:GetChildren() do
			if p:IsA("BasePart") and p.Name ~= "stock" then local c = p:Clone() c.Anchored = true c.CFrame = at * p.CFrame c.Parent = f end
		end
		for k, side in { "R", "L" } do
			local g = one[k + 1]
			if g == nil then local h = VM.specs[one[1]].hands g = if side == "R" then h.right else h.grip end
			if g then
				local palm = g.palm or Hands.palm(g, side)
				Hands.new(side, f).pose(at * palm, at * (if side == "R" then Vector3.new(0.35, -0.9, 1.4) else Vector3.new(-0.6, -1.0, 0.2)), g.c)
			end
		end
	end
end
return S
