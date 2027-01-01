--!strict
-- Осколки вокруг Исполнителя желаний медленно кружат и покачиваются. Расставляет их scripts/studio/monolith_hall.luau:
-- Orbit = (угол в градусах, радиус, высота над полом), Pace = градусов в секунду.
-- Сам камень дышит: свет в гранях разгорается и гаснет, волна уходит от него по трещинам. Вблизи дышит чаще.
local Tags = game:GetService("CollectionService")
local Run = game:GetService("RunService")

local TAG = "Zone_MonolithShard"
local HEART = Vector3.new(0, -94.2, -1462)
local NEAR = 150 -- дальше осколки стоят: их не видно

type Shard = { angle: number, radius: number, up: number, pace: number, turn: CFrame, seed: number }

local STEP = 1 / 20 -- цвет меняем 20 раз в секунду: плавно для глаза и дёшево

type Glow = { part: BasePart, rest: Color3, away: number, up: number, seed: number, crack: boolean }

-- Дыхание камня. Пока идёт сцена желания (Monolith.Scene), камнем управляет она.
local function breath(): (dt: number, near: number) -> ()
	local glows: { Glow } = {}
	local mono: Instance? = nil
	local lamp: Light? = nil
	local power = 0
	local phase, wait, calm = 0, 0, true
	local function find()
		local world = workspace:FindFirstChild("ZoneWorld") :: any
		local region = world and world:FindFirstChild("Regions") and world.Regions:FindFirstChild("SilentReactorInterior")
		local art = region and region:FindFirstChild("Architecture")
		local stone = art and art:FindFirstChild("Monolith")
		if not stone or not stone:FindFirstChild("Neon_m") then
			return
		end
		mono = stone
		table.clear(glows)
		for _, d in stone:GetDescendants() do
			if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
				local rest = d:GetAttribute("Rest") or d.Color
				d:SetAttribute("Rest", rest)
				local at = d.Position - HEART
				table.insert(glows, {
					part = d,
					rest = rest :: Color3,
					away = Vector2.new(at.X, at.Z).Magnitude,
					up = at.Y,
					seed = at.X * 1.7 + at.Z * 2.3,
					crack = d.Name == "Crack",
				})
			end
		end
		for _, d in art:GetChildren() do
			local light = d:FindFirstChildOfClass("PointLight")
			if light and d:IsA("BasePart") and (d.Position - HEART - Vector3.new(0, 14, 5)).Magnitude < 4 then
				lamp, power = light, light.Brightness
			end
		end
	end
	return function(dt, near)
		if not mono or not mono.Parent then
			lamp = nil
			find()
			return
		end
		if (mono :: Instance):GetAttribute("Scene") then
			if not calm and lamp then
				lamp.Brightness = power
			end
			calm = true
			return
		end
		calm = false
		phase += dt * (0.9 + 1.1 * near)
		wait -= dt
		if wait > 0 then
			return
		end
		wait = STEP
		for _, g in glows do
			local k: number
			if g.crack then
				-- волна по полу: бежит от камня, за ней темнеет
				local wave = math.max(0, math.sin(phase - g.away * 0.24))
				k = 0.45 + 1.05 * wave * wave
			else
				-- свет поднимается снизу вверх, у каждой грани свой сбой
				local wave = 0.5 + 0.5 * math.sin(phase - g.up * 0.07)
				k = 0.62 + 0.46 * wave + 0.1 * math.noise(phase * 0.8, g.seed)
			end
			local c = g.rest
			g.part.Color = Color3.new(math.min(c.R * k, 0.9), math.min(c.G * k, 0.9), math.min(c.B * k, 0.9))
		end
		if lamp then
			lamp.Brightness = power * (0.8 + 0.3 * math.sin(phase - 0.9))
		end
	end
end

local function start()
	local breathe = breath()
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
		if not camera then
			return
		end
		local far = (camera.CFrame.Position - HEART).Magnitude
		if far > NEAR then
			return
		end
		breathe(dt, math.clamp(1 - (far - 14) / 40, 0, 1))
		if next(shards) == nil then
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
