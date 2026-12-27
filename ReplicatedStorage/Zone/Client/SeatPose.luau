--!strict
-- Посадка у костра: где персонаж сидит, как стоят ноги и чем заняты руки. Всё в осях корня, пол — отдельным числом.
local Body = require(script.Parent.Body)
local Motion = require(script.Parent.Motion)

-- at.Y — высота сиденья над полом
export type Seat = { log: boolean, at: Vector3 }

local C = {
	HipOverLog = 0.4, -- от сиденья до тазобедренного сустава
	HipOverGround = 0.42,
	FootLog = 1.05, -- насколько стопы впереди таза
	FootGround = 1.3,
	Apart = 0.42,
	Lean = 0.5,
	LapY = 0.3,
	LapZ = 0.42,
	LapX = 0.35,
	LapYaw = 1.35,
	LapRoll = -0.9,
	LapPitch = 0,
	Belly = 0.95, -- от позвоночника до автомата
	RestY = 0.34, -- запястье над стволом
	RestZ = 0.2,
}

local SeatPose = {}

-- Бревно позади: середина сиденья на нём. Слишком высокое или низкое не годится, тогда садится на землю.
local around = OverlapParams.new()
function SeatPose.find(root: BasePart, floor: number): Seat
	local best: Vector3? = nil
	local box = CFrame.new(root.Position.X, floor + 1, root.Position.Z) * root.CFrame.Rotation * CFrame.new(0, 0, 1.4)
	for _, part in workspace:GetPartBoundsInBox(box, Vector3.new(1.4, 3, 2.8), around) do
		local trunk = part.Parent ~= nil and part.Parent.Name == "Log" and part.Name == "Solid"
		if not (trunk or string.find(part.Name, "^CampLog")) then
			continue
		end
		local size = part.Size
		local axis = if size.X >= size.Z then Vector3.xAxis * size.X / 2 else Vector3.zAxis * size.Z / 2
		local middle = root.CFrame:PointToObjectSpace(part.Position)
		local along = root.CFrame:VectorToObjectSpace(part.CFrame:VectorToWorldSpace(axis))
		-- точка на оси бревна прямо за спиной
		local t = if math.abs(along.X) > 0.3 then math.clamp(-middle.X / along.X, -0.8, 0.8) else 0
		local at = middle + along * t
		-- у поваленного ствола коробка выше самого ствола: в неё входят сучья
		local top = part.Position.Y + (along * t).Y + size.Y * (if trunk then 0.3 else 0.5) - floor
		if top > 0.45 and top < 1.95 and math.abs(at.X) < 0.8 and at.Z > 0.3 and (not best or at.Z < best.Z) then
			best = Vector3.new(at.X, top, at.Z)
		end
	end
	if best then
		return { log = true, at = best }
	end
	return { log = false, at = Vector3.new(0, 0, 0.55) }
end

-- Ноги и корпус. style 0..2 разводит соседей по позам.
function SeatPose.apply(pose: Motion.Pose, rig: Body.Rig, seat: Seat, style: number, clock: number, weight: number)
	local leg = rig.leg
	local sole = (rig.ankle[1] + rig.ankle[2]) / 2
	local hip = seat.at.Y + (if seat.log then C.HipOverLog else C.HipOverGround)
	pose.hip = pose.hip:Lerp(Vector3.new(seat.at.X, hip - sole, seat.at.Z) / leg, weight)
	-- низкое сиденье: стопы дальше, чтобы колени не упирались в грудь
	local ahead = if seat.log then C.FootLog + math.max(0, 1.1 - seat.at.Y) * 0.5 else C.FootGround
	for i = 1, 2 do
		local side = if i == 1 then -1 else 1
		local far = if style == i then 0.32 else 0 -- одна нога чуть вытянута
		pose.ankle[i] = pose.ankle[i]:Lerp(Vector3.new(seat.at.X + side * (C.Apart + far * 0.2), 0, seat.at.Z - ahead - far) / leg, weight)
		pose.knee[i] = pose.knee[i]:Lerp(Vector3.new(side * 0.22, 0.6, -1).Unit, weight)
		pose.rot[9 + i] = pose.rot[9 + i]:Lerp(CFrame.Angles(0, -side * 0.22, 0), weight)
	end
	local sway = math.noise(clock * 0.13, style * 3.7)
	local lean = C.Lean + (style - 1) * 0.07 + sway * 0.12
	pose.rot[1] = pose.rot[1]:Lerp(CFrame.Angles(-lean * 0.3, 0, 0), weight)
	pose.rot[2] = pose.rot[2]:Lerp(CFrame.Angles(-lean * 0.7, sway * 0.16, 0), weight)
	pose.rot[3] = pose.rot[3]:Lerp(CFrame.Angles(lean * 0.45 + math.noise(clock * 0.17, 8) * 0.15, math.noise(clock * 0.2, style * 5 + 2) * 0.7, 0), weight)
end

-- Автомат лежит поперёк колен перед животом: в живот не входит, даже если колени подтянуты к груди.
function SeatPose.lap(rig: Body.Rig, chest: CFrame): CFrame
	local knee = (rig.knees[1] + rig.knees[2]) / 2
	local belly = (chest * Vector3.new(0, -0.8, -C.Belly)).Z
	local at = Vector3.new(knee.X + C.LapX, knee.Y + C.LapY, math.min(knee.Z + C.LapZ, belly))
	return CFrame.new(at) * CFrame.Angles(0, C.LapYaw, 0) * CFrame.Angles(C.LapPitch, 0, 0) * CFrame.Angles(0, 0, C.LapRoll)
end

-- Кисти лежат на автомате сверху: правая у рукояти, левая на цевье.
function SeatPose.rest(rig: Body.Rig, handle: CFrame, left: Vector3, right: Vector3): (CFrame, CFrame)
	local out = {}
	for i, grip in { left, right } do
		local side = if i == 1 then -1 else 1
		local at = handle * Vector3.new(0, 0, grip.Z)
		local wrist = at + Vector3.new(side * 0.1, C.RestY, C.RestZ)
		out[i] = Body.palm(rig, i, wrist, Vector3.new(-side * 0.35, -0.6, -0.75), Vector3.new(-side, 0.1, -0.3))
	end
	return out[1], out[2]
end

-- Свободные руки: предплечья на коленях, кисти сведены; время от времени ладони тянутся к огню.
function SeatPose.hands(rig: Body.Rig, style: number, clock: number): (CFrame, CFrame)
	local warm = math.clamp(math.noise(clock * 0.09, style * 2.3 + 0.5) * 5 + (if style == 2 then 0.6 else -0.4), 0, 1)
	warm = warm * warm * (3 - 2 * warm)
	local out = {}
	local middle = (rig.knees[1].X + rig.knees[2].X) / 2
	for i = 1, 2 do
		local side = if i == 1 then -1 else 1
		local knee = rig.knees[i]
		local rub = math.sin(clock * 5 + i * math.pi) * 0.05 * warm * math.clamp(math.noise(clock * 0.3, 4) * 3, 0, 1)
		local calm = Vector3.new(middle + side * 0.2, knee.Y + 0.16 + i * 0.03, knee.Z - 0.28 - i * 0.05)
		local fire = Vector3.new(middle + side * 0.3, knee.Y + 0.42, knee.Z - 0.55 + rub)
		local fingers = Vector3.new(-side * 0.55, -0.75, -0.6):Lerp(Vector3.new(-side * 0.1, 0.25, -1), warm)
		local thumb = Vector3.new(-side * 0.35, 0.7, -0.5):Lerp(Vector3.new(-side, 0.1, 0), warm)
		out[i] = Body.palm(rig, i, calm:Lerp(fire, warm), fingers, thumb)
	end
	return out[1], out[2]
end

return SeatPose
