-- Зоны-объёмы не должны быть твёрдыми (CONTRACTS.md, «Convention for Volumes»).
-- Shelter_EastAutoDepot был твёрдым и невидимым: в автобазу не могли войти ни игрок, ни NPC.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")

local fixed = {}
for _, tag in { "Zone_SafeZone", "Zone_BlowoutShelter", "Zone_RadiationZone", "Zone_RegionVolume" } do
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsA("BasePart") and part:IsDescendantOf(workspace) and (part.CanCollide or part.CanTouch) then
			table.insert(fixed, `{part.Name} (CanCollide={part.CanCollide}, CanTouch={part.CanTouch})`)
			part.CanCollide = false
			part.CanTouch = false
		end
	end
end
return if #fixed > 0 then "исправлено: " .. table.concat(fixed, ", ") else "все объёмы в порядке"
