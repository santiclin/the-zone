-- ART:bake_motion
-- Готовит движения людей для Client/Motion: вырезает из снятых клипов ровный цикл шага, замыкает его, выравнивает
-- левую и правую половины и пишет позы в долях длины ноги, чтобы они подошли к телу любого роста.
-- Запуск: Edit, execute_luau. Строки «MOTION …» печатаются в журнал Studio, их собирает scripts/studio/collect_motion.py.
local Provider = game:GetService("KeyframeSequenceProvider")
type Spec = { id: number, n: number, from: number?, to: number?, min: number?, max: number?, mirror: boolean?, whole: boolean?, once: boolean?, still: boolean?, level: { number }? }
local SPECS: { [string]: Spec } = {
	-- level: средний наклон таза, груди и головы в градусах (минус — вперёд), иначе снятые люди смотрят в небо
	-- min/max: где искать длину цикла, mirror: сделать шаги левой и правой одинаковыми
	idle = { id = 100365105299355, n = 32, min = 4, max = 8, still = true, level = { 1, -5, -4 } },
	calmWalk = { id = 133010557577226, n = 24, min = 0.9, max = 1.25, mirror = true, level = { -1, -6, -4 } },
	armedWalk = { id = 128215925837274, n = 24, min = 0.9, max = 1.3, mirror = true, level = { -1, -8, -4 } },
	combatWalk = { id = 93980813728756, n = 24, min = 0.8, max = 1.2, mirror = true, level = { -4, -14, -2 } },
	stance = { id = 106089463881685, n = 12, min = 0.9, max = 1.5, still = true, to = 2, level = { -4, -12, -2 } },
	run = { id = 107687426005568, n = 24, min = 0.4, max = 0.9, mirror = true, level = { -6, -15, -4 } },
	stockRun = { id = 507767714, n = 24, whole = true, mirror = true },
	shambleIdle = { id = 616158929, n = 24, whole = true, still = true, level = { 4, -10, -12 } },
	shambleWalk = { id = 616168032, n = 20, whole = true, level = { 0, -12, -8 } },
	shambleRun = { id = 616163682, n = 20, whole = true },
	hunterIdle = { id = 1083195517, n = 24, whole = true, still = true },
	hunterWalk = { id = 1083178339, n = 20, whole = true },
	hunterRun = { id = 1083216690, n = 20, whole = true },
	rest = { id = 100924597298211, n = 32, min = 4, max = 7.5, still = true },
	blowBloater = { id = 94904757804811, n = 24, once = true, from = 0.45, to = 1.95 },
	blowClaw = { id = 118203758907665, n = 24, once = true, from = 0, to = 1.4 },
	blowBehemoth = { id = 93614818801151, n = 28, once = true, from = 0.5, to = 2.8 },
	blowPuppeteer = { id = 91430592950317, n = 24, once = true, from = 0.5, to = 1.95 },
}
local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
type Joint = { part: string, parent: string, c0: CFrame, c1: CFrame }
local joints: { [string]: Joint } = {}
for _, d in rig:GetDescendants() do
	if d:IsA("Motor6D") and d.Part0 and d.Part1 then
		joints[d.Part1.Name] = { part = d.Part1.Name, parent = d.Part0.Name, c0 = d.C0, c1 = d.C1 }
	elseif d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
		local a, b = d.Attachment0, d.Attachment1
		joints[b.Parent.Name] = { part = b.Parent.Name, parent = a.Parent.Name, c0 = a.CFrame, c1 = b.CFrame }
	end
end
local ORDER = { "LowerTorso", "UpperTorso", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
local SIDES = { "Left", "Right" }
type Pose = { [string]: CFrame }
local function solve(pose: Pose): Pose
	local at: Pose = { HumanoidRootPart = CFrame.identity }
	for _, name in ORDER do
		local j = joints[name]
		at[name] = at[j.parent] * j.c0 * (pose[name] or CFrame.identity) * j.c1:Inverse()
	end
	return at
end
local function spot(at: Pose, part: string): Vector3 -- точка сустава, на котором держится part
	local j = joints[part]
	return (at[j.parent] * j.c0).Position
end
local rest = solve({})
local LEG = 0
for _, s in SIDES do
	LEG += ((spot(rest, s .. "UpperLeg") - spot(rest, s .. "LowerLeg")).Magnitude + (spot(rest, s .. "LowerLeg") - spot(rest, s .. "Foot")).Magnitude) / 2
end
local function sole(at: Pose, side: string): number
	local size, y = rig[side .. "Foot"].Size / 2, math.huge
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do
		y = math.min(y, (at[side .. "Foot"] * Vector3.new(size.X * x, -size.Y, size.Z * z)).Y)
	end end
	return y
end
local ANKLE = spot(rest, "LeftFoot").Y - sole(rest, "Left") -- высота голеностопа над полом

-- кадр: положения в studs, повороты
type Frame = { hip: Vector3, pelvis: CFrame, waist: CFrame, neck: CFrame, arm: { { CFrame } }, ankle: { Vector3 }, foot: { CFrame }, knee: { Vector3 }, low: number }
local function frame(pose: Pose, turn: CFrame): Frame
	local at = solve(pose)
	local f: any = { arm = {}, ankle = {}, foot = {}, knee = {}, low = math.min(sole(at, "Left"), sole(at, "Right")) }
	f.hip = turn * ((spot(at, "LeftUpperLeg") + spot(at, "RightUpperLeg")) / 2)
	f.pelvis = (turn * at.LowerTorso).Rotation
	f.waist = (pose.UpperTorso or CFrame.identity).Rotation
	f.neck = (pose.Head or CFrame.identity).Rotation
	for i, s in SIDES do
		f.arm[i] = { (pose[s .. "UpperArm"] or CFrame.identity).Rotation, (pose[s .. "LowerArm"] or CFrame.identity).Rotation, (pose[s .. "Hand"] or CFrame.identity).Rotation }
		local hip, knee, ankle = turn * spot(at, s .. "UpperLeg"), turn * spot(at, s .. "LowerLeg"), turn * spot(at, s .. "Foot")
		f.ankle[i] = ankle
		f.foot[i] = (turn * at[s .. "Foot"]).Rotation
		local axis = (ankle - hip).Unit
		local out = (knee - hip) - axis * (knee - hip):Dot(axis)
		f.knee[i] = if out.Magnitude > 0.08 then out.Unit else (f.pelvis * Vector3.new(0, 0, -1))
	end
	return f
end
local function flipR(c: CFrame): CFrame
	local _, _, _, a, b, cc, d, e, ff, g, h, i = c:GetComponents()
	return CFrame.new(0, 0, 0, a, -b, -cc, -d, e, ff, -g, h, i)
end
local function flipV(v: Vector3): Vector3
	return Vector3.new(-v.X, v.Y, v.Z)
end
local function mix(a: Frame, b: Frame, t: number): Frame
	local f: any = { hip = a.hip:Lerp(b.hip, t), pelvis = a.pelvis:Lerp(b.pelvis, t), waist = a.waist:Lerp(b.waist, t), neck = a.neck:Lerp(b.neck, t), arm = {}, ankle = {}, foot = {}, knee = {}, low = a.low + (b.low - a.low) * t }
	for i = 1, 2 do
		f.arm[i] = {}
		for k = 1, 3 do f.arm[i][k] = a.arm[i][k]:Lerp(b.arm[i][k], t) end
		f.ankle[i], f.foot[i], f.knee[i] = a.ankle[i]:Lerp(b.ankle[i], t), a.foot[i]:Lerp(b.foot[i], t), a.knee[i]:Lerp(b.knee[i], t)
	end
	return f
end
local function mirrored(a: Frame): Frame
	local f: any = { hip = flipV(a.hip), pelvis = flipR(a.pelvis), waist = flipR(a.waist), neck = flipR(a.neck), arm = {}, ankle = {}, foot = {}, knee = {}, low = a.low }
	for i = 1, 2 do
		local o = 3 - i
		f.arm[i] = { flipR(a.arm[o][1]), flipR(a.arm[o][2]), flipR(a.arm[o][3]) }
		f.ankle[i], f.foot[i], f.knee[i] = flipV(a.ankle[o]), flipR(a.foot[o]), flipV(a.knee[o])
	end
	return f
end
local function shift(f: Frame, d: Vector3)
	f.hip += d
	for i = 1, 2 do f.ankle[i] += d end
end
local function gap(a: Frame, b: Frame): number
	local function r(x: CFrame, y: CFrame): number
		local _, w = x:ToObjectSpace(y):ToAxisAngle()
		return w * w
	end
	local s = r(a.pelvis, b.pelvis) + r(a.waist, b.waist)
	for i = 1, 2 do
		s += r(a.arm[i][1], b.arm[i][1]) * 0.3 + ((a.ankle[i] - a.hip) - (b.ankle[i] - b.hip)).Magnitude ^ 2 * 2 + r(a.foot[i], b.foot[i]) * 0.5
	end
	return math.sqrt(s)
end
local HEX = "0123456789abcdef"
local function pack(v: number): string
	local q = math.clamp(math.round((v + 2) / 4 * 4095), 0, 4095)
	local a, b, c = q // 256, q // 16 % 16, q % 16
	return HEX:sub(a + 1, a + 1) .. HEX:sub(b + 1, b + 1) .. HEX:sub(c + 1, c + 1)
end
local function quat(c: CFrame): { number }
	local axis, w = c:ToAxisAngle()
	local s = math.sin(w / 2)
	return { axis.X * s, axis.Y * s, axis.Z * s, math.cos(w / 2) }
end
local report = {}
for name, spec in SPECS do
	local sequence = Provider:GetKeyframeSequenceAsync("rbxassetid://" .. spec.id)
	local keys = sequence:GetKeyframes()
	table.sort(keys, function(a, b) return a.Time < b.Time end)
	local times, raw = {}, {}
	for i, k in keys do
		local pose = {}
		for _, d in k:GetDescendants() do if d:IsA("Pose") then pose[d.Name] = d.CFrame end end
		times[i], raw[i] = k.Time, pose
	end
	local function build(turn: CFrame): { Frame }
		local list = {}
		for i, pose in raw do list[i] = frame(pose, turn) end
		return list
	end
	local frames = build(CFrame.identity)
	-- идти строго вперёд
	local way = (frames[#frames].hip - frames[1].hip) * Vector3.new(1, 0, 1)
	if way.Magnitude > 4 then frames = build(CFrame.Angles(0, -math.atan2(-way.X, -way.Z), 0)) end
	local function sample(t: number): Frame
		t = math.clamp(t, times[1], times[#times])
		local i = 1
		while i < #times - 1 and times[i + 1] < t do i += 1 end
		return mix(frames[i], frames[i + 1], math.clamp((t - times[i]) / (times[i + 1] - times[i]), 0, 1))
	end
	local from, length = spec.from or times[1], (spec.to or times[#times]) - (spec.from or times[1])
	local err = 0
	if not spec.whole and not spec.once then
		local best = math.huge
		local step = (times[#times] - times[1]) / (#times - 1)
		local last = spec.to or times[#times]
		local a = times[1] + (if spec.still then 0.2 else 0.8) -- первый шаг ещё разгон
		while a + (spec.min :: number) < last - 0.1 do
			local p = spec.min :: number
			while p <= (spec.max :: number) and a + p < last - 0.1 do
				local g = gap(sample(a), sample(a + p)) + gap(sample(a + p * 0.03), sample(a + p * 1.03 )) * 0.5
				if g < best then best, from, length = g, a, p end
				p += step * (if spec.still then 4 else 1)
			end
			a += step * (if spec.still then 4 else 1)
		end
		err = best
	end
	local N = spec.n
	local list: { Frame } = {}
	for k = 0, (if spec.once then N - 1 else N) do list[k + 1] = sample(from + length * k / (if spec.once then N - 1 else N)) end
	local travel = list[#list].hip - list[1].hip
	if not spec.once then
		-- убрать путь, затем раздать остаток ошибки по всему циклу
		for k = 0, N do shift(list[k + 1], -travel * (k / N)) end
		local a, b = list[1], list[N + 1]
		local function fix(p: CFrame, q: CFrame, x: CFrame, t: number): CFrame return x * CFrame.identity:Lerp(q:Inverse() * p, t) end
		local first, final = mix(a, a, 0), mix(b, b, 0)
		for k = 0, N do
			local f, t = list[k + 1], k / N
			f.pelvis, f.waist, f.neck = fix(first.pelvis, final.pelvis, f.pelvis, t), fix(first.waist, final.waist, f.waist, t), fix(first.neck, final.neck, f.neck, t)
			for i = 1, 2 do
				for j = 1, 3 do f.arm[i][j] = fix(first.arm[i][j], final.arm[i][j], f.arm[i][j], t) end
				f.ankle[i] += (first.ankle[i] - final.ankle[i]) * t
				f.foot[i] = fix(first.foot[i], final.foot[i], f.foot[i], t)
				f.knee[i] += (first.knee[i] - final.knee[i]) * t
			end
		end
		list[N + 1] = nil
	end
	local count = #list
	-- середина тела над точкой привязки
	local mid, low = Vector3.zero, math.huge
	for _, f in list do mid += f.hip / count low = math.min(low, f.low) end
	if spec.once then mid = list[1].hip end
	for _, f in list do shift(f, Vector3.new(-mid.X, -low, -mid.Z)) end
	if spec.mirror then
		local copy = {}
		for k = 1, count do copy[k] = mix(list[k], mirrored(list[(k - 1 + count // 2) % count + 1]), 0.5) end
		list = copy
	end
	local speed = 0
	if not spec.still and not spec.once then
		-- фаза 0: левая нога дальше всего впереди
		local lead, ahead = 1, math.huge
		for k, f in list do local z = f.ankle[1].Z - f.hip.Z if z < ahead then ahead, lead = z, k end end
		local turned = {}
		for k = 1, count do turned[k] = list[(k + lead - 2) % count + 1] end
		list = turned
		-- скорость опорной стопы: с такой скоростью шаг не скользит
		speed = -travel.Z / length
		if speed < 1 then -- клип снят на месте: смотрим, как быстро уходит назад опорная стопа
			local sum, n = 0, 0
			for i = 1, 2 do
				local floor = math.huge
				for _, f in list do floor = math.min(floor, f.ankle[i].Y) end
				for k = 1, count do
					local a, b = list[k], list[k % count + 1]
					local back = (b.ankle[i].Z - a.ankle[i].Z) / (length / count)
					if a.ankle[i].Y - floor < 0.25 and b.ankle[i].Y - floor < 0.25 and back > 0 then
						sum += back n += 1
					end
				end
			end
			speed = if n > 0 then sum / n else 0
		end
	end
	local level = spec.level
	if level then
		local sum = { 0, 0, 0, 0, 0 }
		for _, f in list do
			local chest = f.pelvis * f.waist
			local x, y, z = (chest * f.neck):ToOrientation()
			sum[1] += f.pelvis:ToOrientation() / count
			sum[2] += chest:ToOrientation() / count
			sum[3] += x / count sum[4] += y / count sum[5] += z / count
		end
		for _, f in list do
			local chest = f.pelvis * f.waist
			local x, y, z = (chest * f.neck):ToOrientation()
			local head = CFrame.fromOrientation(math.rad(level[3]) + (x - sum[3]) * 0.6, (y - sum[4]) * 0.6, (z - sum[5]) * 0.6)
			local function pitch(c: CFrame, by: number): CFrame return CFrame.Angles(by, 0, 0) * c end
			local pelvis = pitch(f.pelvis, math.rad(level[1]) - sum[1])
			chest = pitch(chest, math.rad(level[2]) - sum[2])
			f.pelvis, f.waist, f.neck = pelvis, pelvis:Inverse() * chest, chest:Inverse() * head
		end
	end
	local out = {}
	for _, f in list do
		local function v(p: Vector3, y: number) for _, q in { p.X / LEG, (p.Y - y) / LEG, p.Z / LEG } do table.insert(out, pack(q)) end end
		local function r(c: CFrame) for _, q in quat(c) do table.insert(out, pack(q)) end end
		v(f.hip, ANKLE) r(f.pelvis) r(f.waist) r(f.neck)
		for i = 1, 2 do for j = 1, 3 do r(f.arm[i][j]) end end
		for i = 1, 2 do v(f.ankle[i], ANKLE) r(f.foot[i]) for _, q in { f.knee[i].X, f.knee[i].Y, f.knee[i].Z } do table.insert(out, pack(q)) end end
	end
	local text = table.concat(out)
	local head = ("%s|%d|%.4f|%.3f"):format(name, count, length, speed / LEG)
	for i = 1, #text, 900 do print(("MOTION %s|%d|%s|END"):format(head, (i - 1) // 900 + 1, text:sub(i, i + 899))) end
	table.insert(report, ("%s: цикл %.2f с, с %.2f, ошибка %.3f, скорость %.2f studs/с, путь %.2f, таз %.2f"):format(name, length, from, err, speed, -travel.Z / length, list[1].hip.Y))
	task.wait()
end
rig:Destroy()
print("MOTION-DONE", LEG, ANKLE)
return table.concat(report, "\n") .. ("\nнога %.2f, голеностоп %.2f"):format(LEG, ANKLE)
