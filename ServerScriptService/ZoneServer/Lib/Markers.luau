--!strict
-- Работа с маркерами карты: подписка на теги, атрибуты, геометрия объёмов, prompt'ы, лучи.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Sight = require(game:GetService("ReplicatedStorage").Zone.Shared.Sight)

local Markers = {}

-- Вызвать onAdded для всех текущих и будущих экземпляров с тегом (только внутри Workspace).
function Markers.each(tag: string, onAdded: (Instance) -> (), onRemoved: ((Instance) -> ())?)
	local function added(inst: Instance)
		if not inst:IsDescendantOf(Workspace) then
			return
		end
		local ok, err = (pcall :: any)(onAdded, inst)
		if not ok then
			warn(("[Zone] marker %s (%s) error: %s"):format(tag, inst:GetFullName(), tostring(err)))
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(added)
	if onRemoved then
		CollectionService:GetInstanceRemovedSignal(tag):Connect(onRemoved)
	end
	for _, inst in CollectionService:GetTagged(tag) do
		added(inst)
	end
end

function Markers.all(tag: string): { Instance }
	local out = {}
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:IsDescendantOf(Workspace) then
			table.insert(out, inst)
		end
	end
	return out
end

function Markers.hasTag(inst: Instance, tag: string): boolean
	return CollectionService:HasTag(inst, tag)
end

function Markers.part(inst: Instance): BasePart?
	if inst:IsA("BasePart") then
		return inst
	end
	if inst:IsA("Model") then
		local pp = inst.PrimaryPart
		if pp then
			return pp
		end
		local hrp = inst:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			return hrp
		end
		return inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

function Markers.position(inst: Instance): Vector3?
	if inst:IsA("BasePart") then
		return inst.Position
	end
	if inst:IsA("Model") then
		return inst:GetPivot().Position
	end
	return nil
end

-- ============================================================ атрибуты

function Markers.str(inst: Instance, name: string, default: string?): string?
	local v = inst:GetAttribute(name)
	if type(v) == "string" and v ~= "" then
		return v
	end
	return default
end

function Markers.num(inst: Instance, name: string, default: number): number
	local v = inst:GetAttribute(name)
	if type(v) == "number" and v == v then
		return v
	end
	return default
end

function Markers.bool(inst: Instance, name: string, default: boolean): boolean
	local v = inst:GetAttribute(name)
	if type(v) == "boolean" then
		return v
	end
	return default
end

-- ============================================================ геометрия объёмов

function Markers.contains(part: BasePart, point: Vector3): boolean
	local size = part.Size
	if part:IsA("Part") and part.Shape == Enum.PartType.Ball then
		return (point - part.Position).Magnitude <= size.X / 2
	end
	local p = part.CFrame:PointToObjectSpace(point)
	return math.abs(p.X) <= size.X / 2 and math.abs(p.Y) <= size.Y / 2 and math.abs(p.Z) <= size.Z / 2
end

-- Расстояние от точки до поверхности объёма (0, если внутри).
function Markers.distanceTo(part: BasePart, point: Vector3): number
	local size = part.Size
	if part:IsA("Part") and part.Shape == Enum.PartType.Ball then
		return math.max(0, (point - part.Position).Magnitude - size.X / 2)
	end
	local p = part.CFrame:PointToObjectSpace(point)
	local dx = math.max(0, math.abs(p.X) - size.X / 2)
	local dy = math.max(0, math.abs(p.Y) - size.Y / 2)
	local dz = math.max(0, math.abs(p.Z) - size.Z / 2)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function Markers.volume(part: BasePart): number
	return part.Size.X * part.Size.Y * part.Size.Z
end

-- ============================================================ prompt'ы

export type PromptOptions = {
	kind: string, -- значение атрибута ZonePrompt
	action: string,
	object: string?,
	holdDuration: number?,
	distance: number?,
}

-- Срабатывание подсказки. Движок верит клиенту, что тот рядом и держал кнопку, поэтому расстояние
-- проверяем сами. Запас — на задержку сети и размер модели, к которой подсказка прикреплена.
local PROMPT_SLACK = 10

function Markers.triggered(prompt: ProximityPrompt, handler: (Player) -> ())
	prompt.Triggered:Connect(function(player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local holder = prompt.Parent
		if root == nil or holder == nil or not root:IsA("BasePart") or not prompt.Enabled then
			return
		end
		local at = if holder:IsA("Attachment")
			then holder.WorldPosition
			elseif holder:IsA("PVInstance") then holder:GetPivot().Position
			else nil
		local reach = prompt.MaxActivationDistance + PROMPT_SLACK
		if holder:IsA("BasePart") then
			-- до поверхности, а не до середины: у ворот и столов она далеко
			local inside = holder.CFrame:PointToObjectSpace(root.Position)
			local half = holder.Size / 2
			at = holder.CFrame
				* Vector3.new(
					math.clamp(inside.X, -half.X, half.X),
					math.clamp(inside.Y, -half.Y, half.Y),
					math.clamp(inside.Z, -half.Z, half.Z)
				)
		elseif holder:IsA("Model") then
			reach += holder:GetExtentsSize().Magnitude / 2
		end
		-- и не сквозь стену: обыскать ящик или заговорить можно, только если путь свободен
		if at and (at - root.Position).Magnitude <= reach and Sight.clear(Sight.eyes(character :: Model), holder) then
			handler(player)
		end
	end)
end

function Markers.prompt(inst: Instance, opts: PromptOptions): ProximityPrompt?
	local part = Markers.part(inst)
	if part == nil then
		warn("[Zone] no part for prompt on " .. inst:GetFullName())
		return nil
	end
	local name = "ZonePrompt_" .. opts.kind
	local existing = part:FindFirstChild(name)
	if existing and existing:IsA("ProximityPrompt") then
		return existing
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = opts.action
	prompt.ObjectText = opts.object or ""
	prompt.HoldDuration = opts.holdDuration or 0
	prompt.MaxActivationDistance = opts.distance or 10
	prompt.RequiresLineOfSight = false -- стены проверяет Shared/Sight: на экране InteractionController, здесь triggered
	-- Те же клавиши, что у действия Use на клиенте. По умолчанию были бы E (наклон) и X (перезарядка).
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.DPadDown
	prompt:SetAttribute("ZonePrompt", opts.kind)
	prompt.Parent = part
	return prompt
end

-- ============================================================ лучи

-- Raycast, пропускающий невидимые объёмы-триггеры (CanCollide=false, Transparency≈1).
function Markers.raycast(origin: Vector3, direction: Vector3, exclude: { any }): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list: { any } = table.clone(exclude)
	params.FilterDescendantsInstances = list :: any
	params.IgnoreWater = true
	local from = origin
	local remaining = direction
	for _ = 1, 6 do
		local result = Workspace:Raycast(from, remaining, params)
		if result == nil then
			return nil
		end
		local part = result.Instance
		if part:IsA("BasePart") and not part.CanCollide and part.Transparency >= 0.95 then
			table.insert(list, part)
			params.FilterDescendantsInstances = list :: any
			local travelled = (result.Position - from).Magnitude
			local total = remaining.Magnitude
			if travelled >= total then
				return nil
			end
			remaining = remaining.Unit * (total - travelled)
			from = result.Position
		else
			return result
		end
	end
	return nil
end

-- Опора строго под точкой. Луч не поднимается выше неё, поэтому крышу найти не может.
function Markers.below(position: Vector3, exclude: { any }?): Vector3?
	local hit = Markers.raycast(position, Vector3.new(0, -64, 0), exclude or {})
	return if hit then hit.Position else nil
end

-- Пол для точки спавна: маркер может стоять вровень с полом, поэтому луч начинается чуть выше.
-- Если пола нет (точка ушла под склон), ищет поверхность сверху.
function Markers.floor(position: Vector3, exclude: { any }?): Vector3
	local hit = Markers.raycast(position + Vector3.new(0, 1.5, 0), Vector3.new(0, -64, 0), exclude or {})
	return if hit then hit.Position else Markers.ground(position, exclude)
end

-- Поверхность под открытым небом (луч сверху). В помещениях использовать Markers.floor.
function Markers.ground(position: Vector3, exclude: { any }?): Vector3
	local hit = Markers.raycast(position + Vector3.new(0, 50, 0), Vector3.new(0, -400, 0), exclude or {})
	if hit then
		return hit.Position
	end
	return position
end

-- Есть ли на этом полу место для тела: стены и мебель не пересекают его выше щиколотки.
function Markers.isClear(ground: Vector3, width: number, height: number, exclude: { any }?): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = (exclude or {}) :: any
	params.RespectCanCollide = true
	local size = Vector3.new(width, height - 1, width)
	for _, part in Workspace:GetPartBoundsInBox(CFrame.new(ground + Vector3.new(0, 1 + size.Y / 2, 0)), size, params) do
		if part ~= Workspace.Terrain then
			return false
		end
	end
	return true
end

-- Поверхность оказалась крышей: под ней пустое помещение.
function Markers.isRoof(surface: Vector3, exclude: { any }?): boolean
	local under = surface - Vector3.new(0, 2, 0)
	local floor = Markers.below(under, exclude)
	return floor ~= nil and under.Y - floor.Y > 4
end

-- Свободное место для появления у точки: сама точка, затем круги вокруг неё и вокруг anchor.
-- Без проверок NPC возникал внутри стены, и физика выталкивала его на крышу, или за стеной комнаты, где нет пола.
-- anchor — точка, от которой место должно быть видно; taken — занято ли место другим NPC.
function Markers.freeGround(
	position: Vector3,
	fromSky: boolean,
	width: number,
	height: number,
	exclude: { any }?,
	anchor: Vector3?,
	taken: ((Vector3) -> boolean)?
): Vector3
	local list = exclude or {}
	local up = Vector3.new(0, 2.5, 0)
	-- точка отсчёта тоже может стоять вровень с полом
	local eye = if anchor then (Markers.below(anchor + Vector3.new(0, 1.5, 0), list) or anchor) + up else nil
	local function surface(at: Vector3): Vector3?
		if fromSky then
			return Markers.ground(at, list)
		end
		return Markers.below(at + Vector3.new(0, 1.5, 0), list)
	end
	local first = surface(position)
	local level = if first then first.Y elseif eye then eye.Y - up.Y else position.Y
	local function fits(ground: Vector3): boolean
		if not Markers.isClear(ground, width, height, list) or (fromSky and Markers.isRoof(ground, list)) then
			return false
		end
		if eye and not fromSky and Markers.raycast(eye, ground + up - eye, list) then
			return false
		end
		return taken == nil or not taken(ground)
	end
	if first and fits(first) then
		return first
	end
	local centers = { position }
	if anchor then
		table.insert(centers, anchor)
	end
	for i, center in centers do
		if i > 1 then
			local ground = surface(center)
			if ground and fits(ground) then
				return ground
			end
		end
		for _, radius in { 3, 6, 10 } do
			for step = 0, 7 do
				local angle = step * math.pi / 4
				local ground = surface(center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius))
				-- другой этаж или дно обрыва не подходят
				if ground and (fromSky or math.abs(ground.Y - level) < 5) and fits(ground) then
					return ground
				end
			end
		end
	end
	return (if anchor then surface(anchor) else nil) or first or Markers.floor(position, list)
end

return Markers
