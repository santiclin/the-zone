-- Логово бегемота на западном краю промзоны, в стороне от дороги сюжета. Запускать в Edit, можно повторно.
local CollectionService = game:GetService("CollectionService")

local AT = Vector3.new(-200, 0, -592)
local sample: BasePart? = nil
local den: BasePart? = nil
for _, inst in CollectionService:GetTagged("Zone_MutantSpawn") do
	if inst:IsA("BasePart") then
		if inst:GetAttribute("SpawnId") == "ind_behemoth_01" then
			den = inst
		elseif inst.Name == "MutantSpawn_InstGnawers" then
			sample = inst
		end
	end
end
if den == nil then
	den = (sample :: BasePart):Clone() -- теги и вид маркера копируются
end
local marker = den :: BasePart
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain } -- иначе луч упирается в невидимый объём региона
local ground = workspace:Raycast(AT + Vector3.new(0, 120, 0), Vector3.new(0, -200, 0), params)
assert(ground, "нет земли под логовом")
marker.Parent = workspace.ZoneWorld.Regions.IndustrialCorridor.GameplayHooks
marker.Name = "MutantSpawn_IndBehemoth"
marker.Position = ground.Position + Vector3.new(0, 1, 0)
for name, value in
	{
		SpawnId = "ind_behemoth_01",
		MutantType = "Behemoth",
		Count = 1,
		TerritoryRadius = 26,
		RegionId = "industrial_corridor",
		DangerTier = 4,
		RespawnSeconds = 900,
	} :: { [string]: any }
do
	marker:SetAttribute(name, value)
end
return `{marker:GetFullName()} {marker.Position} {ground.Instance.Name}`
