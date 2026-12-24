-- ART:signs
-- Вывески и указатели: ржавый щит, выгоревшая краска, текст целиком помещается и освещается миром.
local M, C = Enum.Material, Color3.fromRGB
local n = 0
for _, g in workspace.ZoneWorld:GetDescendants() do
	if g:IsA("SurfaceGui") and g.Parent and g.Parent:IsA("BasePart") then
		local board = g.Parent :: BasePart
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 60
		g.LightInfluence = 1
		g.Brightness = 1
		local label = g:FindFirstChildWhichIsA("TextLabel", true)
		if label then
			local plate = board.Name == "Plate"
			label.Font = Enum.Font.Oswald
			label.TextScaled = true
			label.TextWrapped = true
			label.BackgroundTransparency = 1
			label.TextTransparency = 0.12
			label.TextStrokeTransparency = 1
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Position = UDim2.fromScale(0.5, 0.5)
			label.Size = UDim2.fromScale(0.9, if plate then 0.78 else 0.74)
			if not plate then label.TextColor3 = C(196, 186, 158) end
			label.Rotation = 0
		end
		if board.Name ~= "Plate" then
			board.Material = if board.Name:match("^SignBoard") then M.WoodPlanks else M.CorrodedMetal
			board.Color = if board.Name:match("^SignBoard") then C(78, 66, 54) else C(72, 82, 80)
		end
		n += 1
	end
end
-- указатель у северного выезда: щиты перед столбом; на обороте стрелки врали бы, текста там нет
local gate = workspace.ZoneWorld.Regions.DriftersCamp.Architecture.NorthernCheckpointGate
local post = gate:FindFirstChild("SignPost", true)
for _, board in gate:GetDescendants() do
	if post and board:IsA("BasePart") and board.Name:match("^SignBoard") then
		for _, g in board:GetChildren() do
			if g:IsA("SurfaceGui") and g.Face == Enum.NormalId.Front then g:Destroy() end
		end
		board.Position = Vector3.new(board.Position.X, board.Position.Y, post.Position.Z + 0.4)
	end
end
return n .. " signs"
