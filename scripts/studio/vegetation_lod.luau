-- ART:vegetation_lod
-- Растения рисуются упрощённой сеткой (вблизи разницы не видно, треугольников в несколько раз меньше),
-- у кустов и травы нет тени. Запуск: Edit, после скриптов, которые сажают лес. Можно повторять.
local n, shade = 0, 0
local function tune(m: Instance)
	local low = m.Name:match("^Bush") ~= nil or m.Name:match("^Tuft") ~= nil
	for _, p in m:GetChildren() do
		if p:IsA("MeshPart") then
			if p.RenderFidelity ~= Enum.RenderFidelity.Performance then p.RenderFidelity = Enum.RenderFidelity.Performance n += 1 end
			if low and p.CastShadow then p.CastShadow = false shade += 1 end
		end
	end
end
local seen = 0
for _, root in { game.ServerStorage.ZoneWorldAssets.Vegetation, workspace.ZoneWorld } do
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and (m.Name:match("^Pine%d$") or m.Name:match("^Birch%d$") or m.Name:match("^Dead%d$") or m.Name:match("^Bush%d$") or m.Name:match("^Tuft%d$") or m.Name:match("^Prop_%a+Tree$")) then
			tune(m)
			seen += 1
			if seen % 800 == 0 then task.wait() end
		end
	end
end
return ("растений %d, сеток упрощено %d, теней убрано %d"):format(seen, n, shade)
