-- Урон полей с постоянным действием. Damage на метке Psi и Acid — это урон В СЕКУНДУ, а на карте
-- стояли числа как у разовых ударов (22–55): лесной маяк и реактор, цели сюжета, лежат внутри
-- пси-полей, и игрок умирал за 2–4 секунды. Теперь поле даёт время зайти, сделать дело и выйти.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. Повторный запуск безопасен. После запуска сохранить место.
local CollectionService = game:GetService("CollectionService")

local DAMAGE = {
	Anomaly_for_psi_01 = 10,
	Anomaly_prip_psi_01 = 12,
	Anomaly_lab_psi_01 = 12,
	Anomaly_cen_psi_01 = 15,
	Anomaly_vil_acid_01 = 8,
	Anomaly_vil_acid_02 = 8,
	Anomaly_swamp_acid_01 = 10,
	Anomaly_swamp_acid_02 = 10,
	Anomaly_swamp_acid_03 = 10,
	Anomaly_inst_acid_01 = 14,
}

local left = table.clone(DAMAGE)
for _, inst in CollectionService:GetTagged("Zone_Anomaly") do
	local value = DAMAGE[inst.Name]
	if value then
		inst:SetAttribute("Damage", value)
		left[inst.Name] = nil
	end
end
assert(next(left) == nil, "нет метки " .. tostring(next(left)))

-- Западные ворота завода: круги двух «Дуг» смыкались в проёме, и обойти их было нельзя.
-- С радиусом 7 (штатный для «Дуги») между ними остаётся проход в 8 studs.
local RADIUS = { Anomaly_fac_electro_01 = 7, Anomaly_fac_electro_02 = 7 }
for _, inst in CollectionService:GetTagged("Zone_Anomaly") do
	local value = RADIUS[inst.Name]
	if value then
		inst:SetAttribute("Radius", value)
	end
end

-- Коридор «Глубины»: «Дуга» закрывала единственный путь от стены до стены. Теперь она у западной
-- стены, у восточной остаётся около 8 studs.
for _, inst in CollectionService:GetTagged("Zone_Anomaly") do
	if inst.Name == "Anomaly_lab_electro_01" then
		local at = inst:GetPivot()
		inst:PivotTo(CFrame.new(435, at.Y, at.Z) * at.Rotation)
		inst:SetAttribute("Radius", 6)
	end
end
