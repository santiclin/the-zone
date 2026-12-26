-- Капюшоны, повязки, балаклавы, противогазы и очки сталкеров (Edit). Сетки построены в scripts/blender/headgear.py
-- по форме каждой головы, поэтому каждая подходит только своей модели. Можно запускать повторно.
-- Возвращает функцию: dress(model, имя головы).
local InsertService = game:GetService("InsertService")
type Piece = { mesh: string, at: Vector3, tint: Color3, asset: number? }
type Set = { asset: number, head: number, pieces: { Piece } }
local V3, RGB = Vector3.new, Color3.fromRGB
local HOODS = 86881935156157 -- все капюшоны одним файлом

-- head: высота детали Head, по которой снималась форма; at: центр сетки в осях головы
local SETS: { [string]: Set } = {
	Green = { asset = 105041566360724, head = 1.1252, pieces = {
		{ mesh = "Gear_Green_hood_canvas", at = V3(-0.0014, 0.1343, 0.1812), tint = RGB(104, 104, 92), asset = HOODS },
		{ mesh = "Gear_Green_mask_canvas", at = V3(-0.0016, -0.1092, -0.2507), tint = RGB(74, 72, 70) },
	} },
	Leather = { asset = 105041566360724, head = 1.1050, pieces = {
		{ mesh = "Gear_Leather_mask_canvas", at = V3(-0.0003, -0.1432, -0.2796), tint = RGB(88, 80, 74) },
	} },
	Balaclava = { asset = 121509057029463, head = 1.0925, pieces = {
		{ mesh = "Gear_Balaclava_hood_canvas", at = V3(0.0006, 0.1075, 0.1547), tint = RGB(112, 112, 100), asset = HOODS },
		{ mesh = "Gear_Balaclava_balaclava_knit", at = V3(0.0009, 0.0561, -0.0034), tint = RGB(190, 188, 184) },
	} },
	Raincoat = { asset = 121509057029463, head = 1.0388, pieces = {
		{ mesh = "Gear_Raincoat_hood_canvas", at = V3(0.0058, 0.0638, 0.1986), tint = RGB(148, 132, 100), asset = HOODS },
	} },
	Gasmask = { asset = 87428581372292, head = 0.9639, pieces = {
		{ mesh = "Gear_Gasmask_hood_canvas", at = V3(-0.0015, 0.0574, 0.2048), tint = RGB(112, 110, 84), asset = HOODS },
		{ mesh = "Gear_Gasmask_gasmask_rubber", at = V3(0, 0.0002, -0.2220), tint = RGB(225, 222, 212) },
		{ mesh = "Gear_Gasmask_gasmask_steel", at = V3(0, 0.0157, -0.3055), tint = RGB(230, 230, 225) },
		{ mesh = "Gear_Gasmask_gasmask_lens", at = V3(0.0001, 0.1461, -0.3118), tint = RGB(255, 255, 255) },
	} },
	Grey = { asset = 95879881388122, head = 1.1055, pieces = {
		{ mesh = "Gear_Grey_hood_canvas", at = V3(0.0004, 0.0929, 0.1911), tint = RGB(214, 208, 196), asset = HOODS },
		{ mesh = "Gear_Grey_scarf_canvas", at = V3(-0.0012, -0.2879, -0.2070), tint = RGB(118, 114, 108) },
	} },
	Armor = { asset = 78678768091306, head = 1.1013, pieces = {
		{ mesh = "Gear_Armor_hood_canvas", at = V3(-0.0015, 0.1040, 0.1855), tint = RGB(66, 60, 58), asset = HOODS },
	} },
	Glasses = { asset = 121872846772519, head = 1.0850, pieces = {
		{ mesh = "Gear_Glasses_glasses_steel", at = V3(0.0315, 0.1632, -0.1377), tint = RGB(150, 146, 138) },
		{ mesh = "Gear_Glasses_glasses_lens", at = V3(0, 0.1632, -0.3296), tint = RGB(255, 255, 255) },
	} },
	Vest = { asset = 90884000361753, head = 1.0160, pieces = {
		{ mesh = "Gear_Vest_hood_canvas", at = V3(0.0004, 0.0455, 0.1930), tint = RGB(120, 122, 108), asset = HOODS },
	} },
}

return function(model: Model, name: string): string
	local set = SETS[name]
	if not set then return `{name}: без снаряжения` end
	local head = model:FindFirstChild("Head") :: BasePart
	local sources: { [number]: Model } = {}
	local scale = head.Size.Y / set.head
	local old = model:FindFirstChild("Headgear")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Headgear"
	for _, piece in set.pieces do
		local id = piece.asset or set.asset
		local source = sources[id] or InsertService:LoadAsset(id) :: Model
		sources[id] = source
		local mesh: MeshPart? = nil
		for _, d in source:GetDescendants() do
			if d:IsA("MeshPart") and (d.Name == piece.mesh or (d.Parent :: Instance).Name == piece.mesh) then mesh = d end
		end
		assert(mesh, `нет сетки {piece.mesh}`)
		local part = mesh:Clone()
		part.Name = piece.mesh:match("_(%a+_%a+)$") :: string
		part.Size *= scale
		part.CFrame = head.CFrame * CFrame.new(piece.at * scale)
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = head.Anchored, false, false, false, true
		part.DoubleSided = true
		for _, c in part:GetChildren() do
			if c:IsA("SurfaceAppearance") then c.Color = piece.tint elseif not c:IsA("SurfaceAppearance") then c:Destroy() end
		end
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = head, part
		weld.Parent = part
		part.Parent = folder
	end
	folder.Parent = model
	for _, source in sources do source:Destroy() end
	return `{name}: {#set.pieces}`
end
