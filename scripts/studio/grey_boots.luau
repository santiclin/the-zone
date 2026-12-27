-- Обувь серого бродяги (Edit): вместо слитых со штаниной ступней — коричневые ботинки плащевика,
-- а повязка на подбородке снята: издали она читалась как приклеенная борода. Можно запускать повторно.
-- Меняет заготовку Drifter_Grey и всех таких же людей, уже стоящих на карте.
local lib = game:GetService("ServerStorage").ZoneWorldAssets.NPCModels
local GREY = "rbxassetid://135456767440730" -- по куртке узнаём этого бродягу, как бы его ни назвали на карте
local donor = lib.Drifter_Raincoat
local done = 0

local function swap(model: Model, name: string)
	local old = model:FindFirstChild(name) :: MeshPart
	local new = donor[name]:Clone() :: MeshPart
	for _, d in new:GetDescendants() do
		if d:IsA("Constraint") or d:IsA("NoCollisionConstraint") or d:IsA("JointInstance") then d:Destroy() end
	end
	new.Anchored, new.CollisionGroup, new.CanCollide = old.Anchored, old.CollisionGroup, old.CanCollide
	local rig = name:gsub("Foot", "") .. "AnkleRigAttachment"
	local at = old:FindFirstChild(rig) :: Attachment
	local mine = new:FindFirstChild(rig) :: Attachment
	new.Size *= model:GetScale() / donor:GetScale()
	new.CFrame = CFrame.new(at.WorldPosition) * old.CFrame.Rotation * CFrame.new(-mine.Position)
	-- суставы переезжают на новую деталь
	for _, d in model:GetDescendants() do
		if d:IsA("NoCollisionConstraint") then
			if d.Part0 == old then d.Part0 = new end
			if d.Part1 == old then d.Part1 = new end
		elseif d:IsA("Constraint") then
			for _, key in { "Attachment0", "Attachment1" } do
				local a = (d :: any)[key]
				if a and a:IsDescendantOf(old) then
					(d :: any)[key] = new:FindFirstChild(a.Name, true)
				end
			end
		end
	end
	for _, d in old:GetChildren() do
		if d:IsA("Constraint") or d:IsA("NoCollisionConstraint") then d.Parent = new end
	end
	for k, v in old:GetAttributes() do new:SetAttribute(k, v) end
	new.Parent = model
	old:Destroy()
	done += 1
end

for _, root in { lib, workspace } do
	for _, d in root:GetDescendants() do
		if d:IsA("MeshPart") and d.Name == "UpperTorso" and d.MeshId == GREY then
			local model = d.Parent :: Model
			for _, name in { "LeftFoot", "RightFoot" } do
				if (model:FindFirstChild(name) :: MeshPart).MeshId ~= donor[name].MeshId then swap(model, name) end
			end
			local scarf = model:FindFirstChild("scarf_canvas", true)
			if scarf then scarf:Destroy() end
		end
	end
end
return `заменено ступней: {done}`
