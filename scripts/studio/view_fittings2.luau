-- Вторая партия обвесов (scripts/blender/attachments2.py): ПСО-1, SUSAT, ГП-25, M203, компенсаторы.
-- Добавляет сетки в ReplicatedStorage.Zone.WorldAssets.ViewWeapons.Fittings и не трогает остальные.
-- view_fittings.luau пересобирает папку целиком: после него этот скрипт нужно запустить снова.
-- Запускать в Edit, можно повторно; потом сохранить место.
local ID = 93626408545072 -- art/out/attachments2.glb, загружено 2026-12-29
assert(ID ~= 0, "сначала загрузите модель и впишите её id")
local CENTERS = { -- art/out/attachments2_centers.txt
	PSO1 = { Vector3.new(-0.0332,0.0464,-0.0220), Vector3.new(0.3238,0.5347,1.0420) },
	SUSAT = { Vector3.new(-0.0039,0.1450,0.0485), Vector3.new(0.1949,0.3220,0.6290) },
	CompSoviet = { Vector3.new(0.0000,-0.0021,-0.1085), Vector3.new(0.1336,0.1378,0.3270) },
	CompNATO = { Vector3.new(0.0000,0.0000,-0.0980), Vector3.new(0.1184,0.1184,0.2960) },
	GP25 = { Vector3.new(-0.0168,-0.1313,-0.0455), Vector3.new(0.2165,0.5546,0.8050) },
	M203 = { Vector3.new(-0.0020,-0.0767,-0.0965), Vector3.new(0.2060,0.4993,0.8630) },
}
local folder = game:GetService("ReplicatedStorage").Zone.WorldAssets.ViewWeapons.Fittings
-- Модель лежит не на аккаунте владельца места, поэтому LoadAsset её не отдаст: сначала вставьте её по id
-- (Toolbox или insert_asset) в ServerStorage под именем Fittings2_Import, скрипт сам её уберёт.
local model = game:GetService("ServerStorage"):FindFirstChild("Fittings2_Import")
	or game:GetService("InsertService"):LoadAsset(ID)
local log = {}
for name, at in CENTERS do
	local group = model:FindFirstChild(name, true)
	local source = group and (if group:IsA("MeshPart") then group else group:FindFirstChildWhichIsA("MeshPart", true))
	assert(source, name .. ": нет сетки")
	assert((source.Size - at[2]).Magnitude < 0.02, name .. ": другой размер " .. tostring(source.Size))
	local part = source:Clone()
	part.Name = name
	for _, child in part:GetChildren() do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.CollisionFidelity = Enum.CollisionFidelity.Box
	part.RenderFidelity = Enum.RenderFidelity.Precise
	part.CFrame = CFrame.new(at[1]) * CFrame.Angles(0, math.pi, 0) -- сетки из GLB приходят развёрнутыми
	local old = folder:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	part.Parent = folder
	table.insert(log, name .. " " .. tostring(part.Size) .. (if part:FindFirstChildOfClass("SurfaceAppearance") then " SA" else " без текстуры"))
end
model:Destroy()
return table.concat(log, "\n")
