-- Входы хижин на болоте: пол на 3,8 studs выше дна, забраться из воды удавалось через раз.
-- 1) Сходни из болота ко входу всех трёх хижин. 2) Мостки от настила ко входу разрушенного дока
-- (маяк учёных, activate_eco_beacon): настил подходил к глухой задней стене.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local regions = workspace.ZoneWorld.Regions
local boardwalk = regions:FindFirstChild("SwampBoardwalk", true)
assert(boardwalk, "SwampBoardwalk не найден")
local planks = boardwalk.Planks

local THICKNESS = 0.4
local RAMP_LENGTH = 10

local function add(model: Model, class: string, name: string, size: Vector3, cframe: CFrame)
	local p = Instance.new(class) :: BasePart
	p.Name = name
	p.Anchored = true
	p.Material = planks.Material
	p.Color = planks.Color
	p.Size = size
	p.CFrame = cframe
	p.Parent = model
end

-- координаты от центра пола: вход по +Z; front — где кончается помост перед входом
for name, front in { SwampHut_MainCamp = 9, SwampHut_Fisherman = 9, SwampHut_RuinedDock = 13 } do
	local hut = regions:FindFirstChild(name, true)
	assert(hut, name .. " не найден")
	for _, old in { "DockWalkway", "Walkway" } do
		local found = hut:FindFirstChild(old)
		if found then
			found:Destroy()
		end
	end
	local model = Instance.new("Model")
	model.Name = "Walkway"
	local deck = hut.Deck
	local top = deck.Size.Y / 2

	if name == "SwampHut_RuinedDock" then
		add(model, "Part", "SidePlanks", Vector3.new(4.5, THICKNESS, 28), deck.CFrame * CFrame.new(-13.25, top - THICKNESS / 2, -1))
		add(model, "Part", "FrontPlanks", Vector3.new(15, THICKNESS, 4), deck.CFrame * CFrame.new(-3.5, top - THICKNESS / 2, 11))
		for _, at in { { -15, -14 }, { -15, 0 }, { -15, 12.5 }, { -4, 12.5 }, { 3.5, 12.5 } } do
			add(model, "Part", "Post", Vector3.new(0.7, 7, 0.7), deck.CFrame * CFrame.new(at[1], top - THICKNESS - 3.5, at[2]))
		end
	end

	-- клин уходит в дно на 0,3, чтобы внизу не было порога
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = true
	local foot = (deck.CFrame * CFrame.new(0, 2, front + RAMP_LENGTH)).Position
	local ground = workspace:Raycast(foot, Vector3.new(0, -20, 0), params)
	assert(ground, "нет дна у " .. name)
	local height = deck.Position.Y + top - ground.Position.Y + 0.3
	add(model, "WedgePart", "Ramp", Vector3.new(5, height, RAMP_LENGTH), deck.CFrame * CFrame.new(0, top - height / 2, front + RAMP_LENGTH / 2) * CFrame.Angles(0, math.pi, 0))
	model.Parent = hut
end
