--!strict
-- Пальцы персонажа на оружии: указательный лежит на спуске, остальные держат рукоять и цевьё.
-- Поза одна на всё время, пока оружие в руках: ставится один раз и кадров не тратит.
local HandPose = {}

export type Holding = {
	right: CFrame, -- точка хвата правой кисти в осях оружия
	trigger: Vector3,
	palm: boolean, -- левая ладонь лежит под цевьём
}

local FOLD = { "Middle", "Ring", "Pinky" }
local GRIP = { -8, -34, -26 } -- правые пальцы вокруг рукояти, градусы по суставам
local CRADLE = { 10, 26, 22 } -- левые вокруг цевья

local function bone(hand: Instance, side: string, finger: string, i: number): Bone?
	local found = hand:FindFirstChild(side .. "Hand" .. finger .. i, true)
	return if found and found:IsA("Bone") then found else nil
end

local function chain(hand: Instance, side: string, finger: string): { Bone }?
	local list = {}
	for i = 1, 3 do
		local found = bone(hand, side, finger, i)
		if not found then
			return nil
		end
		found.Transform = CFrame.identity
		list[i] = found
	end
	return list
end

-- Согнуть палец вокруг линии костяшек.
local function fold(hand: Instance, side: string, finger: string, angles: { number })
	local index, pinky = bone(hand, side, "Index", 1), bone(hand, side, "Pinky", 1)
	local list = chain(hand, side, finger)
	if not (index and pinky and list) then
		return
	end
	local across = pinky.WorldPosition - index.WorldPosition
	if across.Magnitude < 1e-4 then
		return
	end
	for i, piece in list do
		piece.Transform = CFrame.fromAxisAngle(piece.WorldCFrame:VectorToObjectSpace(across.Unit), math.rad(angles[i]))
	end
end

-- Повернуть кость так, чтобы её палец смотрел на точку.
local function turn(piece: Bone, tip: Vector3, goal: Vector3)
	local at = piece.TransformedWorldCFrame
	local from, to = at:PointToObjectSpace(tip), at:PointToObjectSpace(goal)
	if from.Magnitude < 1e-4 or to.Magnitude < 1e-4 then
		return
	end
	local axis = from:Cross(to)
	if axis.Magnitude > 1e-6 then
		piece.Transform *= CFrame.fromAxisAngle(axis.Unit, from:Angle(to))
	end
end

local function point(hand: BasePart, goal: Vector3)
	local list = chain(hand, "Right", "Index")
	if not list then
		return
	end
	local a, b, c = list[1], list[2], list[3]
	local last = (c.WorldPosition - b.WorldPosition).Magnitude * 0.8
	-- сгиб второго сустава сдвигает кончик, первый это поправляет
	for _ = 1, 3 do
		local tip = c.TransformedWorldCFrame.Position + (c.TransformedWorldCFrame.Position - b.TransformedWorldCFrame.Position).Unit * last
		turn(b, tip, goal)
		tip = c.TransformedWorldCFrame.Position + (c.TransformedWorldCFrame.Position - b.TransformedWorldCFrame.Position).Unit * last
		turn(a, tip, goal)
	end
end

-- grips: ладони в осях кистей, левая и правая (Body.Rig).
function HandPose.hold(model: Model, grips: { CFrame }, holding: Holding)
	local right, left = model:FindFirstChild("RightHand"), model:FindFirstChild("LeftHand")
	if right and right:IsA("BasePart") then
		for _, finger in FOLD do
			fold(right, "Right", finger, GRIP)
		end
		point(right, right.CFrame * (grips[2] * holding.right:PointToObjectSpace(holding.trigger)))
	end
	if left and holding.palm then
		fold(left, "Left", "Index", CRADLE)
		for _, finger in FOLD do
			fold(left, "Left", finger, CRADLE)
		end
	end
end

-- Кулак вокруг перекладины или весла: все четыре пальца, amount 0..1.
local FIST = { 52, 74, 40 }
function HandPose.fist(model: Model, amount: number)
	for _, side in { "Right", "Left" } do
		local hand = model:FindFirstChild(side .. "Hand")
		local way = if side == "Left" then amount else -amount
		if hand then
			for _, finger in { "Index", "Middle", "Ring", "Pinky" } do
				fold(hand, side, finger, { FIST[1] * way, FIST[2] * way, FIST[3] * way })
			end
		end
	end
end

function HandPose.free(model: Model)
	for _, side in { "Right", "Left" } do
		local hand = model:FindFirstChild(side .. "Hand")
		if hand then
			chain(hand, side, "Index")
			for _, finger in FOLD do
				chain(hand, side, finger)
			end
		end
	end
end

return HandPose
