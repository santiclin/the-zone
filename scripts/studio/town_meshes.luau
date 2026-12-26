-- Обновляет сетки зданий на месте: библиотеку ServerStorage.ZoneWorldAssets.Town и всё, что из неё уже расставлено.
-- Нужен после правки scripts/blender/town.py, если размеры и центры не изменились (сверить art/out/town_centers.txt).
-- Материал, цвет, положение и столкновения не трогает. Запуск: Edit, можно повторять.
local ASSETS = { 116297751354631, 86913863361852, 96172412114988, 101511392417836 } -- city, npp, park, wild
local ONLY = { "Slab9A", "Slab9B", "Tower16", "Palace", "Hotel", "Store", "School", "Bus", "Unit3", "Turbohall", "Sarc", "Ship" } -- дома со стенами Wall
local town = game:GetService("ServerStorage").ZoneWorldAssets.Town
local fresh: { [string]: MeshPart } = {}
for _, id in ASSETS do
	local model = game:GetService("InsertService"):LoadAsset(id)
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			fresh[d.Name] = d
		end
	end
end
local library: { [string]: MeshPart } = {}
local note = {}
for _, old in town:GetChildren() do
	local new = fresh[old.Name]
	if old:IsA("MeshPart") and table.find(ONLY, old.Name:match("^(.-)__") or "") then
		if not new then
			table.insert(note, "нет в файле " .. old.Name)
		elseif (new.Size - old.Size).Magnitude > 0.05 then
			table.insert(note, "другой размер " .. old.Name)
		elseif new.MeshId ~= old.MeshId then
			library[old.MeshId] = new
		end
	end
end
local count = 0
for _, root in { workspace, town } do
	for _, d in root:GetDescendants() do
		local new = d:IsA("MeshPart") and library[d.MeshId]
		if new then
			local size, frame = d.Size, d.CFrame
			local copy = new:Clone()
			copy.CollisionFidelity = d.CollisionFidelity
			copy.RenderFidelity = d.RenderFidelity
			d:ApplyMesh(copy)
			d.Size, d.CFrame = size, frame
			count += 1
			if count % 20 == 0 then
				task.wait()
			end
		end
	end
end
return "заменено " .. count .. "\n" .. table.concat(note, "\n")
