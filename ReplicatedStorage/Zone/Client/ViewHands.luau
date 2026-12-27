--!strict
-- Руки от первого лица: сетка со скелетом (WorldAssets.ViewWeapons.Arms, scripts/blender/hands.py).
-- Кисть ставится ладонью в хват, пальцы сгибаются по углам хвата, предплечье смотрит на локоть.

-- p: точка ладони в осях оружия, f: куда смотрят пальцы, n: куда смотрит ладонь.
-- e: локоть относительно камеры, если у хвата он свой.
-- c: сгибы в градусах: указательный, средний, безымянный, мизинец, большой по три; затем большой вбок и поворот.
export type Grip = { p: Vector3, f: Vector3, n: Vector3, c: { number }, e: Vector3? }
export type Hand = {
	pose: (palm: CFrame, elbow: Vector3, curl: { number }) -> (),
	show: (boolean) -> (),
	destroy: () -> (),
}

local BEND = math.rad(32) -- дальше запястье гнётся неохотно: предплечье само доворачивает за кистью
local FINGERS = { "Index", "Middle", "Ring", "Pinky", "Thumb" }
local ViewHands = {}

-- Оси ладони: пальцы -Z, большой палец +Y, ладонь -X у правой руки и +X у левой.
function ViewHands.palm(grip: Grip, side: string): CFrame
	local f = grip.f.Unit
	local n = (grip.n - f * grip.n:Dot(f)).Unit
	local x = if side == "R" then -n else n
	return CFrame.fromMatrix(grip.p, x, (-f):Cross(x), -f)
end

function ViewHands.mix(a: { number }, b: { number }, k: number, open: number): { number }
	local out = table.create(17, 0)
	for i = 1, 17 do
		local v = a[i] + (b[i] - a[i]) * k
		out[i] = if i <= 12 then v * (1 - open) + 12 * open else v
	end
	return out
end

function ViewHands.new(side: string, parent: Instance): Hand?
	local zone = script.Parent and script.Parent.Parent
	local assets = zone and zone:FindFirstChild("WorldAssets")
	local weapons = assets and assets:FindFirstChild("ViewWeapons")
	local folder = weapons and weapons:FindFirstChild("Arms")
	local source = folder and folder:FindFirstChild("Arm" .. side)
	local palmAt = source and source:GetAttribute("Palm")
	if not (source and source:IsA("MeshPart") and typeof(palmAt) == "CFrame") then
		return nil
	end
	local mesh = source:Clone()
	local bones: { Bone }, rests: { CFrame } = {}, {}
	for f, finger in FINGERS do
		for joint = 1, 3 do
			local bone = mesh:FindFirstChild(finger .. joint, true)
			if not (bone and bone:IsA("Bone")) then
				return nil
			end
			bones[(f - 1) * 3 + joint] = bone
			rests[(f - 1) * 3 + joint] = bone.CFrame
		end
	end
	local arm, hand = mesh:FindFirstChild("Arm", true), mesh:FindFirstChild("Hand")
	if not (arm and arm:IsA("Bone") and hand and hand:IsA("Bone")) then
		return nil
	end
	local offset = palmAt:Inverse()
	local wrist = offset * hand.CFrame -- кисть относительно ладони
	local forearm = arm.CFrame
	local shown: { number } = table.create(17, -999)
	mesh.Parent = parent
	return {
		pose = function(palm, elbow, curl)
			mesh.CFrame = palm * offset
			local base = palm * wrist
			local straight = base * forearm
			-- кратчайший поворот от прямой кисти к локтю
			local along, want = straight.YVector, (elbow - base.Position).Unit
			local axis = along:Cross(want)
			local angle = math.acos(math.clamp(along:Dot(want), -1, 1))
			if angle > BEND then
				angle = BEND + (angle - BEND) * 0.35
			end
			local turn = if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, angle) else CFrame.identity
			arm.CFrame = base.Rotation:ToObjectSpace(turn * straight.Rotation) + forearm.Position
			for i, bone in bones do
				local thumb = i == 13
				local a = curl[i] or 0
				local moved = math.abs(a - shown[i]) > 0.05
				if thumb and (math.abs(curl[16] - shown[16]) > 0.05 or math.abs(curl[17] - shown[17]) > 0.05) then
					moved = true
				end
				if moved then
					shown[i] = a
					local bend = CFrame.Angles(-math.rad(a), 0, 0)
					if thumb then
						shown[16], shown[17] = curl[16], curl[17]
						bend = CFrame.Angles(0, 0, math.rad(curl[16])) * CFrame.Angles(0, math.rad(curl[17]), 0) * bend
					end
					bone.CFrame = rests[i] * bend
				end
			end
		end,
		show = function(visible)
			mesh.LocalTransparencyModifier = if visible then 0 else 1
		end,
		destroy = function()
			mesh:Destroy()
		end,
	}
end

return ViewHands
