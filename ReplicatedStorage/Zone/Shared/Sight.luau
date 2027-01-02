--!strict
-- Есть ли между человеком и вещью стена. Одна проверка для подсказки на экране и для сервера,
-- чтобы они не расходились: клиент прячет подсказку, сервер не верит клиенту.

local Workspace = game:GetService("Workspace")

local Sight = {}

local HOPS = 8 -- столько помех луч минует, прежде чем сдаться
local FURNITURE = 10 -- крупнее этого уже не мебель, а стена или корпус машины

-- Живое или убитое существо стеной не считается.
local function creature(part: Instance): Model?
	local model = part:FindFirstAncestorWhichIsA("Model")
	while model do
		if model:FindFirstChildWhichIsA("Humanoid") or model:HasTag("Zone_Npc") then
			return model
		end
		model = model:FindFirstAncestorWhichIsA("Model")
	end
	return nil
end

-- Столкновения у мебели грубые: ящик под столом и планшет на бревне лежат внутри невидимой коробки.
-- Такая коробка вещь не заслоняет. Стены толще вещи не бывают, поэтому за стену это не пускает.
local function around(part: Instance, point: Vector3): boolean
	if not part:IsA("BasePart") or math.max(part.Size.X, part.Size.Y, part.Size.Z) > FURNITURE then
		return false
	end
	local inside, half = part.CFrame:PointToObjectSpace(point), part.Size / 2
	return math.abs(inside.X) <= half.X and math.abs(inside.Y) <= half.Y and math.abs(inside.Z) <= half.Z
end

-- Деталь не пускает тело, но не взгляд: окошко, через которое говорят с торговцем. Помечает её карта, потому что
-- остальные невидимые твёрдые детали повторяют настоящие стены и заслонять должны.
local function glass(part: Instance): boolean
	return part:GetAttribute("OpenSight") == true
end

-- То, что человек видит как одну вещь: модель вокруг детали с подсказкой, но не здание целиком.
function Sight.owner(holder: Instance): Instance
	local model = holder:FindFirstAncestorWhichIsA("Model")
	if model and model ~= Workspace and model:GetExtentsSize().Magnitude < 40 then
		return model
	end
	return holder
end

-- Точки вещи, которые проверяет взгляд: середина и верх.
function Sight.points(holder: Instance): { Vector3 }
	if holder:IsA("Attachment") then
		return { holder.WorldPosition }
	end
	local out: { Vector3 } = {}
	if holder:IsA("BasePart") then
		table.insert(out, holder.Position)
	end
	local owner = Sight.owner(holder)
	if owner:IsA("Model") then
		local cf, size = owner:GetBoundingBox()
		local high = math.abs(cf.UpVector.Y) * size.Y
			+ math.abs(cf.RightVector.Y) * size.X
			+ math.abs(cf.LookVector.Y) * size.Z
		table.insert(out, cf.Position)
		table.insert(out, cf.Position + Vector3.new(0, high * 0.45, 0))
	elseif owner:IsA("BasePart") then
		table.insert(out, owner.Position + Vector3.new(0, owner.Size.Y * 0.45, 0))
	end
	return out
end

-- Свободен ли путь. Не мешают сама вещь, люди и звери, трава и всё, сквозь что можно пройти.
function Sight.clear(from: { Vector3 }, holder: Instance): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	params.RespectCanCollide = true
	local owner = Sight.owner(holder)
	if owner:GetAttribute("OpenSight") == true then
		return true -- вещь спрятана внутри корпуса машины, достают её снаружи (scripts/studio/open_sight.luau)
	end
	local skip: { Instance } = { owner, holder }
	for _, target in Sight.points(holder) do
		for _, origin in from do
			local open = false
			for _ = 1, HOPS do
				params.FilterDescendantsInstances = skip
				local hit = Workspace:Raycast(origin, target - origin, params)
				if hit == nil then
					open = true
					break
				end
				local pass: Instance? = creature(hit.Instance)
					or (if glass(hit.Instance) or around(hit.Instance, target) then hit.Instance else nil)
				if pass == nil then
					break
				end
				table.insert(skip, pass)
			end
			if open then
				return true
			end
		end
	end
	return false
end

-- Откуда смотрит человек: глаза и грудь.
function Sight.eyes(character: Model): { Vector3 }
	local out: { Vector3 } = {}
	local head, root = character:FindFirstChild("Head"), character:FindFirstChild("HumanoidRootPart")
	if head and head:IsA("BasePart") then
		table.insert(out, head.Position)
	end
	if root and root:IsA("BasePart") then
		table.insert(out, root.Position)
	end
	return out
end

return Sight
