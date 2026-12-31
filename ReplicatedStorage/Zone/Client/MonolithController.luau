--!strict
-- Осколки вокруг Исполнителя желаний медленно кружат и покачиваются. Расставляет их scripts/studio/monolith_hall.luau:
-- Orbit = (угол в градусах, радиус, высота над полом), Pace = градусов в секунду.
local Tags = game:GetService("CollectionService")
local Run = game:GetService("RunService")

local TAG = "Zone_MonolithShard"
local HEART = Vector3.new(0, -94.2, -1462)
local NEAR = 150 -- дальше осколки стоят: их не видно

type Shard = { angle: number, radius: number, up: number, pace: number, turn: CFrame, seed: number }

local function start()
	local shards: { [BasePart]: Shard } = {}
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local clock = 0
	local function add(part: Instance)
		local orbit = part:GetAttribute("Orbit")
		if not part:IsA("BasePart") or typeof(orbit) ~= "Vector3" then
			return
		end
		shards[part] = {
			angle = orbit.X,
			radius = orbit.Y,
			up = orbit.Z,
			pace = tonumber(part:GetAttribute("Pace")) or 3,
			turn = part.CFrame.Rotation,
			seed = orbit.X * 0.37 + orbit.Z,
		}
	end
	for _, part in Tags:GetTagged(TAG) do
		add(part)
	end
	Tags:GetInstanceAddedSignal(TAG):Connect(add)
	Tags:GetInstanceRemovedSignal(TAG):Connect(function(part)
		shards[part :: BasePart] = nil
	end)
	Run.PreRender:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera or next(shards) == nil or (camera.CFrame.Position - HEART).Magnitude > NEAR then
			return
		end
		clock += dt
		table.clear(parts)
		table.clear(frames)
		for part, s in shards do
			local angle = math.rad(s.angle + clock * s.pace)
			local radius = s.radius + 0.5 * math.sin(clock * 0.31 + s.seed)
			local up = s.up + 0.7 * math.sin(clock * 0.43 + s.seed * 1.7)
			table.insert(parts, part)
			table.insert(
				frames,
				CFrame.new(HEART + Vector3.new(math.sin(angle) * radius, up, math.cos(angle) * radius))
					* CFrame.Angles(clock * 0.11 + s.seed, clock * 0.17, 0)
					* s.turn
			)
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return { start = start }
