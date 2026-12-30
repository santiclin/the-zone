-- NEXT-05: личный ящик в доме-общежитии лагеря бродяг, под окном.
-- Запуск: Edit, после motor_pool.luau (оттуда модель армейского ящика). Помощники не нужны, можно повторять.
-- Содержимое у каждого игрока своё: Core/Chest, поле profile.chest.
local R = workspace.ZoneWorld.Regions
local hooks = R.DriftersCamp.GameplayHooks
local old = hooks:FindFirstChild("Chest_Drifters")
if old then
	old:Destroy()
end
local box = R.MotorPool:FindFirstChild("ArmyCrate", true):Clone()
box.Name = "Chest_Drifters"
box:SetAttribute("DisplayName", "Личный ящик")
box:AddTag("Zone_Chest")
box.Anchored = true
box.CFrame = CFrame.new(-39.7, 14.6 + box.Size.Y / 2, -15.6) * CFrame.Angles(0, math.rad(94), 0)
box.Parent = hooks
return "личный ящик: " .. tostring(box.Position)
