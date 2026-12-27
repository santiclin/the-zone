-- ART:dense_trees
-- Густые кроны: сетка листвы у посаженных деревьев и у заготовок меняется на новую (scripts/blender/vegetation.py,
-- файл veg_crowns). Стволы, места и размеры деревьев прежние. Запуск: Edit. Можно повторять: готовые пропускаются.
local CROWNS = 123981147662981
-- прежняя крона -> дерево, сетка ствола, центр новой кроны от центра ствола. Импорт поворачивает сетки на 180°,
-- поэтому X и Z обратны числам из centers.py. Раньше это не учли, и кроны сосен и берёз стояли мимо своих веток.
local OLD = {
	["82198361763223"] = { "Pine1", "136202944219754", Vector3.new(0.029, 6.332, 0.095) },
	["70579783866938"] = { "Pine2", "90030272288174", Vector3.new(-0.247, 4.456, -0.531) },
	["135336107950752"] = { "Pine3", "103747268745229", Vector3.new(0.029, 8.671, 0.177) },
	["117177523978848"] = { "Birch1", "80148490900467", Vector3.new(-0.454, 4.558, 0.078) },
	["102318631984644"] = { "Birch2", "139024264738853", Vector3.new(-0.047, 3.096, -0.293) },
	["90318001267114"] = { "Birch3", "94570140512598", Vector3.new(-0.499, 5.238, -0.315) },
	["131751421790103"] = { "Poplar1", "73493684985388", Vector3.new(-0.431, 10.467, 0.415) },
	["122543423065585"] = { "Poplar2", "96645883805554", Vector3.new(0.219, 7.847, -0.408) },
}
local function trunkOf(leaf: MeshPart, id: string): MeshPart?
	for _, p in (leaf.Parent :: Instance):GetChildren() do
		if p:IsA("MeshPart") and p.MeshId:match("%d+$") == id then
			return p
		end
	end
	return nil
end
local DRY = false -- true: только посчитать
local pack = game:GetService("InsertService"):LoadAsset(CROWNS)
local fresh: { [string]: MeshPart } = {}
for _, p in pack:GetDescendants() do
	local name = p:IsA("MeshPart") and p.Name:match("^(%a+%d)_Leaf")
	if name then
		p.RenderFidelity = Enum.RenderFidelity.Performance
		p.CollisionFidelity = Enum.CollisionFidelity.Box
		fresh[name] = p
	end
end
local count: { [string]: number } = {}
local done, lost, far, where = 0, 0, 0, ""
for _, root in { game.ServerStorage.ZoneWorldAssets, workspace.ZoneWorld } do
	for i, p in root:GetDescendants() do
		if i % 40000 == 0 then
			task.wait()
		end
		local rule = p:IsA("MeshPart") and OLD[p.MeshId:match("%d+$") or ""]
		if not rule then
			continue
		end
		local crown = fresh[rule[1]]
		assert(crown, "нет кроны " .. rule[1])
		local trunk = trunkOf(p, rule[2])
		if not trunk then
			lost += 1
			where = p:GetFullName()
			continue
		end
		local scale = trunk.Size / trunk.MeshSize
		local at = trunk.CFrame * CFrame.new(rule[3] * scale)
		far = math.max(far, (at.Position - p.Position).Magnitude)
		if not DRY then
			p:ApplyMesh(crown)
			p.Size = crown.MeshSize * scale
			p.CFrame = at
		end
		count[rule[1]] = (count[rule[1]] or 0) + 1
		done += 1
		if done % 150 == 0 then
			task.wait()
		end
	end
end
pack:Destroy()
local out = { ("крон заменено %d, без ствола %d %s, наибольший сдвиг %.1f"):format(done, lost, where, far) }
for name, n in count do
	table.insert(out, name .. " " .. n)
end
return table.concat(out, ", ")
