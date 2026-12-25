--!strict
--!native
-- Походка четвероногих: каждая лапа отдельно стоит на земле и переносится, от шага к галопу переход плавный.
-- Кости размечены атрибутами Gait* (scripts/studio/install_characters.luau).
local Motion = require(script.Parent.Motion)

type Segment = { bone: Bone, axis: Vector3 }
type Leg = { front: boolean, segments: { Segment }, walk: number, run: number }
export type Beast = {
	root: BasePart,
	legs: { Leg },
	tail: { { bone: Bone, up: Vector3, side: Vector3, order: number } },
	neck: { bone: Bone, up: Vector3, side: Vector3 }?,
	spine: { bone: Bone, up: Vector3, side: Vector3, ahead: Vector3 }?,
	tall: number, -- длина лапы
	phase: number,
	speed: number,
	pull: number,
	turn: number,
	turnSpeed: number,
	yaw: number,
	clock: number,
}

local BeastGait = {}

function BeastGait.build(model: Model, root: BasePart): Beast?
	local legs: { Leg } = {}
	local beast: Beast = {
		root = root,
		legs = legs,
		tail = {},
		neck = nil,
		spine = nil,
		tall = root.Size.Y,
		phase = math.random(),
		speed = 0,
		pull = 0,
		turn = 0,
		turnSpeed = 0,
		yaw = select(2, root.CFrame:ToOrientation()),
		clock = math.random() * 20,
	}
	local function axes(bone: Bone): (Vector3, Vector3, Vector3)
		-- оси тела в осях кости (исходная поза)
		local at = root.CFrame:ToObjectSpace(bone.WorldCFrame).Rotation:Inverse()
		return at * Vector3.yAxis, at * Vector3.xAxis, at * -Vector3.zAxis
	end
	local function marked(bone: Instance?, role: string): boolean
		return bone ~= nil and bone:IsA("Bone") and bone:GetAttribute("GaitRole") == role
	end
	for _, d in model:GetDescendants() do
		if not d:IsA("Bone") then
			continue
		end
		local role = d:GetAttribute("GaitRole")
		local up, side, ahead = axes(d)
		if role == "Leg" and not marked(d.Parent, "Leg") then
			local place = root.CFrame:PointToObjectSpace(d.WorldPosition)
			local segments: { Segment } = {}
			local bone: Bone? = d
			while bone and #segments < 3 and marked(bone, "Leg") do
				local _, x = axes(bone)
				table.insert(segments, { bone = bone, axis = x })
				-- вниз по лапе: дальше тот отросток, который тоже размечен
				local nextBone: Bone? = nil
				for _, child in bone:GetChildren() do
					if child:IsA("Bone") and marked(child, "Leg") then
						nextBone = child
						local side1 = root.CFrame:PointToObjectSpace(child.WorldPosition).X
						place = Vector3.new(if math.abs(side1) > math.abs(place.X) then side1 else place.X, place.Y, place.Z)
						break
					end
				end
				bone = nextBone
			end
			local front, left = place.Z < 0, place.X < 0
			table.insert(legs, {
				front = front,
				segments = segments,
				-- шаг: левая задняя, левая передняя, правая задняя, правая передняя. Галоп: задние вместе, потом передние
				walk = (if left then 0 else 0.5) + (if front then 0.25 else 0),
				run = (if front then 0.45 else 0) + (if left then 0 else 0.12),
			})
		elseif role == "Tail" then
			table.insert(beast.tail, { bone = d, up = up, side = side, order = -(tonumber(d:GetAttribute("GaitPhase")) or 0) })
		elseif role == "Bite" then
			beast.neck = { bone = d, up = up, side = side }
		elseif d.Name == "RigRoot" then
			beast.spine = { bone = d, up = up, side = side, ahead = ahead }
		end
	end
	return if #legs > 0 then beast else nil
end

-- pull: бросок (−1 замах, +1 достал), flinch: рывок от пули и его направление в осях корня
function BeastGait.step(beast: Beast, dt: number, velocity: number, pull: number, flinch: number, away: Vector3)
	beast.clock += dt
	beast.speed += (velocity - beast.speed) * (1 - math.exp(-7 * dt))
	beast.pull += (pull - beast.pull) * (1 - math.exp(-30 * dt))
	pull = beast.pull
	local yaw = select(2, beast.root.CFrame:ToOrientation())
	local spin = ((yaw - beast.yaw + math.pi) % (2 * math.pi) - math.pi) / math.max(dt, 1e-3)
	beast.yaw = yaw
	beast.turn, beast.turnSpeed = Motion.damp(beast.turn, beast.turnSpeed, math.clamp(spin, -4, 4), 0.25, dt)

	local speed, tall = beast.speed, beast.tall
	local run = Motion.smooth(speed, 11, 17)
	local go = Motion.smooth(math.max(speed, math.abs(beast.turn) * 1.6), 0.4, 3)
	local rate = (1.5 + speed * 0.075) / math.sqrt(tall / 1.3)
	beast.phase = (beast.phase + dt * rate * (if go > 0.01 then 1 else 0)) % 1
	local stance = 0.62 - 0.24 * run
	local reach = math.clamp(math.atan(speed * stance / rate / (2 * tall)), 0, 0.78)
	for _, leg in beast.legs do
		local p = (beast.phase + leg.walk + (leg.run - leg.walk) * run) % 1
		local swing, flex = 0, 0
		if p < stance then
			swing = 1 - 2 * p / stance -- лапа стоит, тело проходит над ней
		else
			local u = (p - stance) / (1 - stance)
			swing = -math.cos(u * math.pi)
			flex = math.sin(u * math.pi) ^ 1.3
		end
		local lift = flex * (0.35 + reach * 1.1) * go
		local a = swing * reach * go
		local turns = if leg.front then { a + lift * 0.55, -lift * 1.15, -lift * 0.5 } else { a + lift * 0.7, -lift * 1.2, lift * 0.75 }
		-- бросок: передние лапы вперёд, задние толкают
		if leg.front then
			turns[1] += math.max(pull, 0) * 0.7 + math.min(pull, 0) * 0.25
			turns[2] -= math.min(pull, 0) * -0.35
		else
			turns[1] -= math.max(pull, 0) * 0.45
		end
		for i, segment in leg.segments do
			local extra = if flinch > 0 then math.sin(beast.clock * 31 + i + leg.walk * 9) * 0.18 * flinch else 0
			segment.bone.Transform = CFrame.fromAxisAngle(segment.axis, turns[i] + extra)
		end
	end
	local wave = beast.phase * 2 * math.pi
	local spine = beast.spine
	local breath = math.sin(beast.clock * 1.9)
	if spine then
		local bob = (math.sin(wave * 2) * 0.03 * (1 - run) + math.sin(wave) * 0.1 * run) * tall * go + breath * 0.012 * tall
		local pitch = math.sin(wave + 0.9) * 0.13 * run * go - pull * 0.13
		local roll = math.sin(wave) * 0.035 * (1 - run) * go - math.clamp(beast.turn * speed * 0.006, -0.22, 0.22)
		local ahead = if pull < 0 then pull * 0.35 else pull * 0.85
		local shift = spine.up * (bob - flinch * 0.22 * tall - math.max(-pull, 0) * 0.12) + spine.ahead * ahead
		shift += (spine.side * away.X - spine.ahead * away.Z) * flinch * 0.6
		spine.bone.Transform = CFrame.new(shift)
			* CFrame.fromAxisAngle(spine.side, pitch)
			* CFrame.fromAxisAngle(spine.ahead, roll + away.X * flinch * 0.45)
			* CFrame.fromAxisAngle(spine.up, math.clamp(beast.turn * 0.05, -0.2, 0.2))
	end
	local neck = beast.neck
	if neck then
		local still = 1 - go
		local look = math.noise(beast.clock * 0.35, 3.7) * 0.9 * still + math.clamp(beast.turn * 0.16, -0.5, 0.5)
		local nod = math.noise(beast.clock * 0.5, 9.1) * 0.35 * still - math.sin(wave + 0.9) * 0.1 * run * go + math.sin(wave * 2 + 0.6) * 0.05 * (1 - run) * go
		local bite = if pull < 0 then -0.35 * pull else -0.45 * pull
		neck.bone.Transform = CFrame.fromAxisAngle(neck.up, look) * CFrame.fromAxisAngle(neck.side, nod + bite + flinch * 0.7)
	end
	for _, t in beast.tail do
		local sway = math.sin(beast.clock * (2.2 + speed * 0.22) - t.order * 1.6) * (0.13 + 0.05 * go) - math.clamp(beast.turn * 0.07, -0.25, 0.25)
		local raise = math.sin(wave - t.order) * 0.1 * run * go + 0.12 * run
		t.bone.Transform = CFrame.fromAxisAngle(t.up, sway) * CFrame.fromAxisAngle(t.side, raise)
	end
end

return BeastGait
