--!strict
-- Как выглядят вещи на земле: сброс это армейский ящик, вещи погибшего лежат в рюкзаке,
-- выброшенный предмет лежит своей моделью. Если модели нет, остаётся небольшой свёрток.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Items = require(ReplicatedStorage.Zone.Shared.Items)

local StashLook = {}

local SINK = 0.03 -- чуть утоплено, чтобы не висело над неровной землёй

type Look = { path: { string }, scale: number?, flat: boolean? }

local CRATE: Look = { path = { "PropMeshes", "ArmyCrate" } }
local PACK: Look = { path = { "PropMeshes", "Backpack" } }
local BUNDLE: Look = { path = { "PropMeshes", "Backpack" }, scale = 0.55, flat = true }

local BY_ID: { [string]: Look } = {
	helmet_gasmask = { path = { "Equipment", "Equip_GasMask" } },
	food_canned = { path = { "Equipment", "Equip_CannedFood" } },
	med_bandage = { path = { "Equipment", "Equip_Bandage" } },
	med_kit = { path = { "Equipment", "Equip_Medkit" } },
	med_kit_army = { path = { "Equipment", "Equip_Medkit" }, scale = 1.3 },
	med_antirad = { path = { "Equipment", "Equip_AntiRad" } },
	tool_detector = { path = { "Equipment", "Equip_GeigerDetector" }, flat = true },
	tool_bolt = { path = { "Weapons", "Bolt_Throw" } },
	grenade_burr = { path = { "Weapons", "Grenade_F1" }, scale = 0.55 },
}
local AMMO: Look = { path = { "PropMeshes", "ArmyCrate" }, scale = 0.24 }

local function lookFor(kind: string, id: string?): Look
	if kind == "Supply" then
		return CRATE
	elseif kind == "Death" or id == nil then
		return PACK
	end
	local def = Items.get(id)
	if BY_ID[id] then
		return BY_ID[id]
	elseif def and def.category == "Weapon" then
		return { path = { "ViewWeapons", id }, scale = 0.92, flat = true } -- размер как в руках NPC
	elseif def and def.category == "Artifact" then
		return { path = { "Artifacts", id } }
	elseif def and def.category == "Ammo" then
		return AMMO
	elseif def and def.category == "Armor" then
		return PACK
	end
	return BUNDLE
end

local function template(path: { string }): Instance?
	for _, root in
		{ ReplicatedStorage.Zone:FindFirstChild("WorldAssets"), ServerStorage:FindFirstChild("ZoneWorldAssets") }
	do
		local at: Instance? = root
		for _, name in path do
			at = at and at:FindFirstChild(name)
		end
		if at then
			return at
		end
	end
	return nil
end

-- Низ модели в мире: по углам деталей, потому что модель уже повёрнута.
local function bottom(parts: { BasePart }): number
	local low = math.huge
	for _, p in parts do
		if p.Transparency < 1 then
			local half = p.Size / 2
			local cf = p.CFrame
			local reach = math.abs(cf.RightVector.Y) * half.X
				+ math.abs(cf.UpVector.Y) * half.Y
				+ math.abs(cf.LookVector.Y) * half.Z
			low = math.min(low, cf.Position.Y - reach)
		end
	end
	return low
end

-- Поставить вещь на землю в точке ground. Возвращает невидимую деталь-держатель, в которой лежит модель.
function StashLook.build(kind: string, id: string?, ground: Vector3, yaw: number, parent: Instance): BasePart
	local holder = Instance.new("Part")
	holder.Name = "Stash_" .. kind
	holder.Size = Vector3.new(1.6, 0.8, 1.2)
	holder.Color = Color3.fromRGB(110, 90, 60)
	holder.Material = Enum.Material.Fabric
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CFrame = CFrame.new(ground + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, yaw, 0)

	local look = lookFor(kind, id)
	local source = template(look.path)
	if source then
		local model = Instance.new("Model")
		model.Name = "Look"
		if source:IsA("Folder") then -- сетки оружия из рук лежат россыпью
			for _, piece in source:GetChildren() do
				piece:Clone().Parent = model
			end
		else
			source:Clone().Parent = model
		end
		local parts: { BasePart } = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = kind == "Supply"
				d.CanQuery = false
				d.CanTouch = false
				table.insert(parts, d)
			elseif d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then
				d:Destroy()
			end
		end
		if #parts > 0 then
			if look.scale then
				model:ScaleTo(look.scale)
			end
			local lying = if look.flat then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity
			model:PivotTo(CFrame.new(ground) * CFrame.Angles(0, yaw, 0) * lying)
			local centre = model:GetBoundingBox().Position
			model:PivotTo(
				model:GetPivot()
					+ Vector3.new(ground.X - centre.X, ground.Y - SINK - bottom(parts), ground.Z - centre.Z)
			)
			model.Parent = holder
			holder.Transparency = 1
		end
	end
	holder.Parent = parent
	return holder
end

return StashLook
