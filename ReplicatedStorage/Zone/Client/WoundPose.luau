--!strict
-- Поза раненого: полулежит, опираясь на левую руку, оружие рядом на земле. Правая то зажимает рану,
-- то тянется к игроку. Всё в осях корня, пол — отдельным числом.
local Body = require(script.Parent.Body)
local Motion = require(script.Parent.Motion)

local WoundPose = {}

local HIP = 0.42 -- от земли до тазобедренного сустава
local BACK = 0.35 -- насколько таз позади корня

-- 0 зажимает рану, 1 тянется к игроку
local function begging(clock: number, near: number): number
	local k = math.clamp(math.noise(clock * 0.22, 3.1) * 4 + 0.6, 0, 1)
	return k * k * (3 - 2 * k) * near
end

function WoundPose.apply(pose: Motion.Pose, rig: Body.Rig, clock: number, weight: number)
	local leg = rig.leg
	local sole = (rig.ankle[1] + rig.ankle[2]) / 2
	pose.hip = pose.hip:Lerp(Vector3.new(0, HIP - sole, BACK) / leg, weight)
	-- левая нога вытянута, правая согнута и изредка скребёт пяткой
	local scrape = math.max(0, math.noise(clock * 0.35, 6.4)) * 0.45
	pose.ankle[1] = pose.ankle[1]:Lerp(Vector3.new(-0.55, 0, BACK - rig.reach * 0.97) / leg, weight)
	pose.ankle[2] = pose.ankle[2]:Lerp(Vector3.new(0.6, 0, BACK - rig.reach * 0.62 - scrape) / leg, weight)
	pose.knee[1] = pose.knee[1]:Lerp(Vector3.new(-0.35, 1, -0.2).Unit, weight)
	pose.knee[2] = pose.knee[2]:Lerp(Vector3.new(0.3, 1, -0.4).Unit, weight)
	pose.rot[10] = pose.rot[10]:Lerp(CFrame.Angles(0, 0.45, 0) * CFrame.Angles(0.95, 0, 0), weight)
	pose.rot[11] = pose.rot[11]:Lerp(CFrame.Angles(0, -0.25, 0), weight)
	-- дышит тяжело и неровно
	local breath = math.sin(clock * 3.1) * 0.035 + math.noise(clock * 0.6, 2) * 0.05
	pose.rot[1] = pose.rot[1]:Lerp(CFrame.Angles(0.5, 0, 0.05), weight)
	pose.rot[2] = pose.rot[2]:Lerp(CFrame.Angles(0.22 + breath, -0.12, 0.1), weight)
	pose.rot[3] = pose.rot[3]:Lerp(CFrame.Angles(-0.45 + breath, math.noise(clock * 0.2, 9) * 0.5, 0.12), weight)
end

-- Куда поставить кисти. floor: пол в осях корня, near: 0..1, близко ли игрок.
function WoundPose.hands(rig: Body.Rig, chest: CFrame, floor: number, clock: number, near: number): (CFrame, CFrame)
	local prop = chest * Vector3.new(-1.15, 0, 0.6)
	local left = Body.palm(rig, 1, Vector3.new(prop.X, floor + 0.2, prop.Z + 0.35), Vector3.new(-0.5, -0.1, 0.85), Vector3.new(1, 0, 0.3))
	local reach = begging(clock, near)
	local shake = Vector3.new(math.sin(clock * 9) * 0.02, math.sin(clock * 11 + 1) * 0.02, 0) * reach
	local held = Body.palm(rig, 2, chest * Vector3.new(0.15, -0.95, -0.85), chest.Rotation * Vector3.new(-1, -0.25, -0.1), chest.Rotation * Vector3.new(0, 1, -0.2))
	local asking = Body.palm(rig, 2, chest * Vector3.new(0.75, 0.2, -1.55) + shake, Vector3.new(-0.1, 0.35, -1), Vector3.new(1, 0.4, 0))
	return left, held:Lerp(asking, reach)
end

-- Выпавшее оружие лежит на боку справа.
function WoundPose.gun(floor: number): CFrame
	return CFrame.new(1.75, floor + 0.16, -0.1) * CFrame.Angles(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(88))
end

return WoundPose
