-- Снимок формы головы для scripts/blender/headgear.py (Edit). Возвращает текст: 48 уровней по 64 луча,
-- радиус от оси головы в тысячных stud. Имена моделей в Workspace передаются аргументами.
local AssetService = game:GetService("AssetService")
return function(names: { string }): string
	local out = {}
	for _, name in names do
		local model = workspace:FindFirstChild(name) :: Model
		local head = model:FindFirstChild("Head") :: MeshPart
		local k = head.Size / head.MeshSize
		local mesh = AssetService:CreateEditableMeshAsync(head.MeshContent)
		local s = head.Size
		local rows = {}
		for j = 0, 47 do
			local y = -s.Y / 2 + (j + 0.5) / 48 * s.Y
			local row = {}
			for i = 0, 63 do
				local a = i / 64 * 2 * math.pi
				local d = Vector3.new(math.sin(a), 0, -math.cos(a))
				local from = Vector3.new(0, y, 0) + d * 2
				local face, hit = mesh:RaycastLocal(from / k, (-d * 2) / k)
				if face then
					local h = hit * k
					table.insert(row, math.floor(Vector3.new(h.X, 0, h.Z).Magnitude * 1000))
				else
					table.insert(row, 0)
				end
			end
			table.insert(rows, table.concat(row, ","))
		end
		mesh:Destroy()
		table.insert(out, `@{(name:gsub("S ", ""))} {string.format("%.4f %.4f %.4f", s.X, s.Y, s.Z)}\n{table.concat(rows, "\n")}`)
	end
	return table.concat(out, "\n")
end
