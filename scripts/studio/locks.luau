-- Замки: какие ящики и проходы закрыты и каким ключом. Обратные проходы открыты всегда, чтобы никого не запереть.
-- Ключи лежат в ServerStorage.ZoneServer.Data.Keys, карту доступа и декодер дают задания.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")

local BOXES = {
	mil_armory_02 = { key = "key_mil_armory", loot = "locked_armory" },
	lab_safe_01 = { key = "key_lab_safe", loot = "locked_lab" },
	prip_store_01 = { key = "key_prip_store", loot = "locked_store" },
	prip_stadium_01 = { key = "key_prip_stadium", loot = "locked_stadium" },
	zaton_ship_01 = { key = "key_zaton_chest", loot = "locked_ship" },
}
local DOORS = {
	portal_factory_lab_entry = "key_lab_access",
	portal_reactor_control_entry = "key_decoder",
}

local left: { [string]: boolean } = {}
for id in BOXES do
	left[id] = true
end
for id in DOORS do
	left[id] = true
end
for _, inst in CollectionService:GetTagged("Zone_LootContainer") do
	local id = inst:GetAttribute("ContainerId")
	local box = inst:IsDescendantOf(workspace) and BOXES[id]
	if box then
		inst:SetAttribute("Locked", true)
		inst:SetAttribute("RequiredKeyId", box.key)
		inst:SetAttribute("LootTable", box.loot)
		left[id] = nil
	end
end
for _, inst in CollectionService:GetTagged("Zone_Portal") do
	local id = inst:GetAttribute("PortalId")
	if inst:IsDescendantOf(workspace) and DOORS[id] then
		inst:SetAttribute("RequiresKeyId", DOORS[id])
		left[id] = nil
	end
end
assert(next(left) == nil, "нет на карте " .. tostring((next(left))))
return "замки на месте"
