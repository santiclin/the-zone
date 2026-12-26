-- УСТАРЕЛ 26.12.2026: бункер перенесён в холм (bunker_hill.luau). Не запускать: координаты прежние.
-- Лестница бункера Якова: просвет под навесом не меньше 7 studs. Повторный запуск безопасен.
-- Запуск: Studio, режим Edit, Command Bar или execute_luau. После запуска сохранить место.
local HOOD_BOTTOM = 17

local bunker = workspace.ZoneWorld.Regions.DriftersCamp.Architecture.TraderBunker_Yakov
local roof = bunker.StairHoodRoof
local sign = bunker.BunkerSign

local function setY(part: BasePart, y: number)
	part.CFrame = CFrame.new(part.Position.X, y, part.Position.Z) * part.CFrame.Rotation
end

setY(roof, HOOD_BOTTOM + roof.Size.Y / 2)
setY(sign, HOOD_BOTTOM + sign.Size.Y / 2)

local left = roof.Position.X - roof.Size.X / 2

local function fill(name: string, source: BasePart, position: Vector3, size: Vector3)
	local old = bunker:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Material = source.Material
	part.Color = source.Color
	part.Size = size
	part.Position = position
	part.Parent = bunker
end

-- Стены выше старых доходят до навеса, задний проём закрыт до крыши бункера.
for _, side in { "N", "S" } do
	local wall = bunker["StairWall" .. side]
	local bottom = wall.Position.Y + wall.Size.Y / 2
	fill(
		"StairHoodWall" .. side,
		wall,
		Vector3.new(roof.Position.X, (bottom + HOOD_BOTTOM) / 2, wall.Position.Z),
		Vector3.new(roof.Size.X, HOOD_BOTTOM - bottom, wall.Size.Z)
	)
end
local width = bunker.StairWallS.Position.Z - bunker.StairWallN.Position.Z - bunker.StairWallN.Size.Z
local top = bunker.WallE_Top
local bottom = top.Position.Y + top.Size.Y / 2
fill(
	"StairHoodBack",
	top,
	Vector3.new(left + 0.5, (bottom + HOOD_BOTTOM) / 2, roof.Position.Z),
	Vector3.new(1, HOOD_BOTTOM - bottom, width)
)
