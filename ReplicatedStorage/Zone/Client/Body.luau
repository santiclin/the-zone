--!strict
--!native
-- Тело R15 по позе: ноги и руки сгибаются к заданным точкам (обратная кинематика), остальное берётся из позы.
-- Все расчёты в осях HumanoidRootPart. Результат пишется в Transform суставов, поэтому вызывать надо в PreSimulation.
local Motion = require(script.Parent.Motion)

type Joint = { c0: CFrame, c1: CFrame, constraint: AnimationConstraint?, motor: Motor6D? }
type Limb = {
	upper: Joint, -- тазобедренный или плечевой
	middle: Joint, -- колено или локоть
	lower: Joint, -- голеностоп или кисть
	long: number, -- бедро или плечо
	short: number,
	upperRest: CFrame, -- повороты костей в исходной позе
	middleRest: CFrame,
}
export type Rig = {
	root: BasePart,
	humanoid: Humanoid,
	pelvis: Joint,
	waist: Joint,
	neck: Joint,
	legs: { Limb },
	arms: { Limb },
	leg: number, -- длина ноги
	reach: number, -- самая короткая из двух ног
	ankle: { number }, -- высота голеностопа над полом
	hips: Vector3, -- середина между тазобедренными суставами в осях таза
	grips: { CFrame }, -- ладони в осях кистей
	hands: { CFrame }, -- повороты кистей в исходной позе
	knees: { Vector3 }, -- где колени в этом кадре, в осях корня
}
export type Hands = {
	target: { CFrame? }, -- куда привести ладони, в осях корня
	pole: { Vector3 }, -- точка, к которой смотрит локоть
	weight: { number },
}

local Body = {}

-- Ось Y вдоль up, перёд как можно ближе к forward.
local function frame(up: Vector3, forward: Vector3): CFrame
	local x = forward:Cross(up)
	if x.Magnitude < 1e-3 then
		x = Vector3.xAxis
	end
	x = x.Unit
	return CFrame.fromMatrix(Vector3.zero, x, up, x:Cross(up))
end

local FORWARD = -Vector3.zAxis

function Body.build(model: Model, root: BasePart, humanoid: Humanoid): Rig?
	-- точка крепления может быть вложена в кость пальца или плеча, нужны оси самой детали
	local function place(attachment: Attachment): CFrame
		local owner: Instance? = attachment.Parent
		while owner and not owner:IsA("BasePart") do
			owner = owner.Parent
		end
		return if owner and owner:IsA("BasePart") then owner.CFrame:ToObjectSpace(attachment.WorldCFrame) else attachment.CFrame
	end
	local function joint(part: string, name: string): Joint?
		local holder = model:FindFirstChild(part)
		local found = holder and holder:FindFirstChild(name)
		if found and found:IsA("AnimationConstraint") and found.Attachment0 and found.Attachment1 then
			return { c0 = place(found.Attachment0), c1 = place(found.Attachment1), constraint = found }
		elseif found and found:IsA("Motor6D") and found.Part0 then
			return { c0 = found.C0, c1 = found.C1, motor = found }
		end
		return nil
	end
	local function limb(side: string, a: string, an: string, b: string, bn: string, c: string, cn: string): Limb?
		local upper, middle, lower = joint(side .. a, side .. an), joint(side .. b, side .. bn), joint(side .. c, side .. cn)
		if not (upper and middle and lower) then
			return nil
		end
		local u, m = middle.c0.Position - upper.c1.Position, lower.c0.Position - middle.c1.Position
		return {
			upper = upper,
			middle = middle,
			lower = lower,
			long = u.Magnitude,
			short = m.Magnitude,
			upperRest = frame(-u.Unit, FORWARD):Inverse(),
			middleRest = frame(-m.Unit, FORWARD):Inverse(),
		}
	end
	local pelvis, waist, neck = joint("LowerTorso", "Root"), joint("UpperTorso", "Waist"), joint("Head", "Neck")
	local legs: { Limb }, arms: { Limb }, grips: { CFrame }, rest: { CFrame } = {}, {}, {}, {}
	for i, side in { "Left", "Right" } do
		local leg = limb(side, "UpperLeg", "Hip", "LowerLeg", "Knee", "Foot", "Ankle")
		local arm = limb(side, "UpperArm", "Shoulder", "LowerArm", "Elbow", "Hand", "Wrist")
		if not (leg and arm) then
			return nil
		end
		legs[i], arms[i] = leg, arm
		local hand = model:FindFirstChild(side .. "Hand")
		local grip = hand and hand:FindFirstChild(side .. "GripAttachment", true)
		grips[i] = if grip and grip:IsA("Attachment") then place(grip) else CFrame.new(0, -0.2, 0)
		local out = grips[i].Position - arm.lower.c1.Position
		rest[i] = if out.Magnitude > 0.05 then frame(-out.Unit, FORWARD):Inverse() else CFrame.identity
	end
	if not (pelvis and waist and neck) then
		return nil
	end
	local hips = (legs[1].upper.c0.Position + legs[2].upper.c0.Position) / 2
	-- голеностоп над полом в исходной позе
	local torso = pelvis.c0 * pelvis.c1:Inverse()
	local ankle: { number } = {}
	for i, leg in legs do
		local at = torso * leg.upper.c0 * leg.upper.c1:Inverse() * leg.middle.c0 * leg.middle.c1:Inverse() * leg.lower.c0
		local foot = model:FindFirstChild(if i == 1 then "LeftFoot" else "RightFoot") :: BasePart
		local sole = (at * leg.lower.c1:Inverse()).Position.Y - foot.Size.Y / 2
		ankle[i] = at.Position.Y - sole
	end
	local a, b = legs[1].long + legs[1].short, legs[2].long + legs[2].short
	return {
		root = root,
		humanoid = humanoid,
		pelvis = pelvis,
		waist = waist,
		neck = neck,
		legs = legs,
		arms = arms,
		leg = (a + b) / 2,
		reach = math.min(a, b),
		ankle = ankle,
		hips = hips,
		grips = grips,
		hands = rest,
		knees = { Vector3.zero, Vector3.zero },
	}
end

local function write(joint: Joint, parent: CFrame, child: CFrame)
	local transform = joint.c0:Inverse() * parent:Inverse() * child * joint.c1
	if joint.constraint then
		joint.constraint.Transform = transform
	elseif joint.motor then
		joint.motor.Transform = transform
	end
end

-- Согнуть конечность: from — верхний сустав, to — нижний, bend — куда смотрит колено или локоть.
-- Возвращает середину и повороты двух костей. facing: перёд кости относительно изгиба (колено +1, локоть −1).
local function fold(limb: Limb, from: Vector3, to: Vector3, bend: Vector3, facing: number): (CFrame, CFrame, Vector3)
	local line = to - from
	local long, short = limb.long, limb.short
	local d = math.clamp(line.Magnitude, math.abs(long - short) + 0.02, (long + short) * 0.9995)
	local dir = if line.Magnitude > 1e-3 then line.Unit else -Vector3.yAxis
	local side = bend - dir * bend:Dot(dir)
	side = if side.Magnitude > 1e-3 then side.Unit else (FORWARD - dir * FORWARD:Dot(dir)).Unit
	local a = (long * long - short * short + d * d) / (2 * d)
	local h = math.sqrt(math.max(0, long * long - a * a))
	local middle = from + dir * a + side * h
	local finish = from + dir * d
	local up1, up2 = (from - middle).Unit, (middle - finish).Unit
	local front = side * facing
	return CFrame.new(middle) * (frame(up1, front) * limb.upperRest), frame(up2, front) * limb.middleRest, finish
end

export type Options = {
	floor: number, -- высота пола в осях корня
	base: CFrame, -- поворот и наклон всего тела вокруг точки на полу
	chest: CFrame?, -- куда развернуть корпус (в осях корня) и насколько
	chestWeight: number,
	head: CFrame?,
	headWeight: number,
	push: CFrame, -- рывок от пули, в осях корня
	pushBody: number,
	pushHead: number,
	turn: number, -- поворот таза при ходьбе боком; корпус разворачивается обратно
	lift: { number }, -- неровность земли под каждой стопой
	slope: { CFrame }, -- её наклон
	hands: Hands?,
}

local function part(rotation: CFrame, amount: number): CFrame
	return CFrame.identity:Lerp(rotation, amount)
end

-- Корпус по позе. Возвращает таз, грудь и голову в осях корня.
function Body.trunk(rig: Rig, pose: Motion.Pose, o: Options): (CFrame, CFrame, CFrame)
	local leg = rig.leg
	local ground = o.floor + (rig.ankle[1] + rig.ankle[2]) / 2
	local height = pose.hip.Y * leg + math.min(o.lift[1], o.lift[2], 0)
	-- таз опускается настолько, чтобы опорная нога доставала до земли
	local hip = Vector3.new(pose.hip.X * leg, ground + height, pose.hip.Z * leg)
	for i = 1, 2 do
		local a = pose.ankle[i] * leg
		local away = Vector3.new(a.X - hip.X, 0, a.Z - hip.Z).Magnitude - math.abs(rig.legs[i].upper.c0.Position.X - rig.hips.X) * 0.5
		local tall = math.sqrt(math.max(0.2, rig.reach * rig.reach - away * away))
		local limit = o.floor + rig.ankle[i] + a.Y + o.lift[i] + tall
		if hip.Y > limit then
			hip = Vector3.new(hip.X, math.max(limit, hip.Y - 0.17 * leg), hip.Z)
		end
	end
	local base = CFrame.new(0, o.floor, 0) * o.base * CFrame.new(0, -o.floor, 0)
	local pelvisTurn = base.Rotation * CFrame.Angles(0, o.turn, 0) * pose.rot[1]
	pelvisTurn = part(o.push, o.pushBody * 0.4) * pelvisTurn
	local pelvis = CFrame.new(base * hip) * pelvisTurn * CFrame.new(-rig.hips)
	write(rig.pelvis, CFrame.identity, pelvis)
	local waist = pelvis * rig.waist.c0
	local chestTurn = waist.Rotation * pose.rot[2]
	if o.turn ~= 0 then
		chestTurn = base.Rotation * CFrame.Angles(0, -o.turn, 0) * base.Rotation:Inverse() * chestTurn
	end
	if o.chest and o.chestWeight > 0 then
		chestTurn = chestTurn:Lerp(base.Rotation * o.chest, o.chestWeight)
	end
	chestTurn = part(o.push, o.pushBody) * chestTurn
	local chest = CFrame.new(waist.Position) * chestTurn * rig.waist.c1:Inverse()
	write(rig.waist, pelvis, chest)
	local neck = chest * rig.neck.c0
	local headTurn = neck.Rotation * pose.rot[3]
	if o.head and o.headWeight > 0 then
		headTurn = headTurn:Lerp(base.Rotation * o.head, o.headWeight)
	end
	headTurn = part(o.push, o.pushHead) * headTurn
	local head = CFrame.new(neck.Position) * headTurn * rig.neck.c1:Inverse()
	write(rig.neck, chest, head)
	-- ноги: стопы стоят там, где им велит поза, а не там, куда их унёс таз
	local yaw = CFrame.Angles(0, o.turn, 0)
	for i, limb in rig.legs do
		local a = pose.ankle[i] * leg
		local to = base * (Vector3.new(a.X, o.floor + rig.ankle[i] + a.Y + o.lift[i], a.Z))
		local from = pelvis * limb.upper.c0.Position
		local bend = base.Rotation * yaw * pose.knee[i]
		local middle, shinTurn, finish = fold(limb, from, to, bend, 1)
		rig.knees[i] = middle.Position
		local thigh = CFrame.new(from) * middle.Rotation * CFrame.new(-limb.upper.c1.Position)
		local shin = CFrame.new(middle.Position) * shinTurn * CFrame.new(-limb.middle.c1.Position)
		local footTurn = base.Rotation * o.slope[i] * yaw * pose.rot[9 + i]
		local foot = CFrame.new(finish) * footTurn * CFrame.new(-limb.lower.c1.Position)
		write(limb.upper, pelvis, thigh)
		write(limb.middle, thigh, shin)
		write(limb.lower, shin, foot)
	end
	return pelvis, chest, head
end

-- Куда поставить кисть (точку хвата): запястье, направление пальцев и большого пальца в осях корня.
function Body.palm(rig: Rig, i: number, wrist: Vector3, fingers: Vector3, thumb: Vector3): CFrame
	local hand = CFrame.new(wrist) * (frame(-fingers.Unit, thumb) * rig.hands[i]) * CFrame.new(-rig.arms[i].lower.c1.Position)
	return hand * rig.grips[i]
end

function Body.arms(rig: Rig, pose: Motion.Pose, chest: CFrame, hands: Hands?)
	for i, limb in rig.arms do
		local k = 1 + i * 3 -- 4 или 7
		-- Руки моделей вылеплены разведёнными: поза задаёт направление костей, а не поворот деталей.
		local shoulder = chest * limb.upper.c0.Position
		local turn = chest.Rotation * pose.rot[k]
		local upper = CFrame.new(shoulder) * (turn * limb.upperRest) * CFrame.new(-limb.upper.c1.Position)
		turn *= pose.rot[k + 1]
		local lower = CFrame.new(upper * limb.middle.c0.Position) * (turn * limb.middleRest) * CFrame.new(-limb.middle.c1.Position)
		turn *= pose.rot[k + 2]
		local hand = CFrame.new(lower * limb.lower.c0.Position) * (turn * rig.hands[i]) * CFrame.new(-limb.lower.c1.Position)
		local target = if hands then hands.target[i] else nil
		local weight = if hands then hands.weight[i] else 0
		if target and hands and weight > 0.001 then
			local palm = hand * rig.grips[i]
			local goal = palm:Lerp(target, weight) * rig.grips[i]:Inverse()
			local from = shoulder
			local wrist = goal * limb.lower.c1.Position
			local natural = (upper * limb.middle.c0.Position) - from
			local bend = natural.Unit:Lerp((hands.pole[i] - from).Unit, weight)
			local middle, foreTurn, finish = fold(limb, from, wrist, bend, -1)
			-- кисть повёрнута: предплечье берёт на себя половину скручивания
			local axis = (middle.Position - finish).Unit
			local mine, theirs = foreTurn * FORWARD, goal.Rotation * FORWARD
			mine -= axis * mine:Dot(axis)
			theirs -= axis * theirs:Dot(axis)
			if mine.Magnitude > 0.15 and theirs.Magnitude > 0.15 then
				local twist = math.atan2(axis:Dot(mine:Cross(theirs)), mine:Dot(theirs))
				foreTurn = CFrame.fromAxisAngle(axis, math.clamp(twist, -2, 2) * 0.5) * foreTurn
			end
			upper = CFrame.new(from) * middle.Rotation * CFrame.new(-limb.upper.c1.Position)
			lower = CFrame.new(middle.Position) * foreTurn * CFrame.new(-limb.middle.c1.Position)
			hand = CFrame.new(finish) * goal.Rotation * CFrame.new(-limb.lower.c1.Position)
		end
		write(limb.upper, chest, upper)
		write(limb.middle, upper, lower)
		write(limb.lower, lower, hand)
	end
end

return Body
