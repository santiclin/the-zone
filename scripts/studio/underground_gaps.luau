-- Подземелья: стены там, где широкая комната примыкает к узкой. Раньше рядом с проходом зияла пустота,
-- и через неё из комнаты выпадали и NPC, и игрок. Запускать в Edit, можно повторно.
-- Комната собрана из деталей <имя>_Floor, _Ceil, _WN (−Z), _WS (+Z), _WW (−X), _WE (+X).
local THICK = 1.2
local HALF_WALL = 0.7 -- половина толщины готовых стен: они стоят по краю пола

type Room = { name: string, x0: number, x1: number, z0: number, z1: number, y0: number, y1: number }

local made = 0
local function fix(complex: Instance)
	local rooms: { Room } = {}
	local sample: BasePart? = nil
	for _, child in complex:GetChildren() do
		if child.Name:match("_Gap%d+$") then
			child:Destroy()
		end
	end
	for _, floor in complex:GetChildren() do
		local name = floor.Name:match("^(.+)_Floor$")
		local ceil = name and complex:FindFirstChild(name .. "_Ceil")
		if name and floor:IsA("BasePart") and ceil and ceil:IsA("BasePart") then
			local p, s = floor.Position, floor.Size
			table.insert(rooms, {
				name = name,
				x0 = p.X - s.X / 2,
				x1 = p.X + s.X / 2,
				z0 = p.Z - s.Z / 2,
				z1 = p.Z + s.Z / 2,
				y0 = p.Y + s.Y / 2,
				y1 = ceil.Position.Y - ceil.Size.Y / 2,
			})
			for _, side in { "_WW", "_WE", "_WN", "_WS" } do
				local wall = complex:FindFirstChild(name .. side)
				if sample == nil and wall and wall:IsA("BasePart") then
					sample = wall
				end
			end
		end
	end
	for _, r in rooms do
		if complex:FindFirstChild(r.name .. "_End1") then
			continue -- уже закрыта lab_walls.luau
		end
		local n = 0
		for _, side in { "_WN", "_WS", "_WW", "_WE" } do
			if complex:FindFirstChild(r.name .. side) then
				continue
			end
			local alongX = side == "_WN" or side == "_WS"
			local low = side == "_WN" or side == "_WW"
			local edge = if alongX then (if low then r.z0 else r.z1) else (if low then r.x0 else r.x1)
			local a0, a1 = if alongX then r.x0 else r.z0, if alongX then r.x1 else r.z1
			-- проход в соседнюю комнату
			local gate: { a0: number, a1: number, top: number }? = nil
			for _, q in rooms do
				local other = if alongX then (if low then q.z1 else q.z0) else (if low then q.x1 else q.x0)
				local b0, b1 = if alongX then q.x0 else q.z0, if alongX then q.x1 else q.z1
				if q ~= r and math.abs(other - edge) < 1 and b1 > a0 + 1 and b0 < a1 - 1 then
					gate = { a0 = b0 + HALF_WALL, a1 = b1 - HALF_WALL, top = q.y1 }
				end
			end
			local center = edge + (if low then THICK / 2 else -THICK / 2)
			local function put(from: number, to: number, y0: number, y1: number)
				if to - from < 0.3 or y1 - y0 < 0.3 then
					return
				end
				local wall = (sample :: BasePart):Clone()
				wall:ClearAllChildren()
				n += 1
				made += 1
				wall.Name = r.name .. "_Gap" .. n
				wall.Size = if alongX then Vector3.new(to - from, y1 - y0, THICK) else Vector3.new(THICK, y1 - y0, to - from)
				wall.CFrame = if alongX
					then CFrame.new((from + to) / 2, (y0 + y1) / 2, center)
					else CFrame.new(center, (y0 + y1) / 2, (from + to) / 2)
				wall.Parent = complex
			end
			-- до готовой боковой стены, а где её нет, то до самого края пола
			local before, after = if alongX then "_WW" else "_WN", if alongX then "_WE" else "_WS"
			local left = a0 + (if complex:FindFirstChild(r.name .. before) then HALF_WALL else 0)
			local right = a1 - (if complex:FindFirstChild(r.name .. after) then HALF_WALL else 0)
			if gate then
				put(left, gate.a0, r.y0, r.y1)
				put(gate.a1, right, r.y0, r.y1)
				put(math.max(left, gate.a0), math.min(right, gate.a1), gate.top, r.y1)
			else
				put(left, right, r.y0, r.y1)
			end
		end
	end
end

for _, id in { "SilentReactorInterior", "UndergroundLab", "VaultGamma", "VaultBeta", "InstituteCollector", "ChoirControl" } do
	local region = workspace.ZoneWorld.Regions[id]
	for _, complex in region.Architecture:GetChildren() do
		if complex:IsA("Model") or complex:IsA("Folder") then
			fix(complex)
		end
	end
end
return made .. " стен"
