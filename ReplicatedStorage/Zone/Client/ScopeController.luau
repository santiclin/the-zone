--!strict
-- Вид через оптический прицел: чёрный тубус, круглое окно и сетка со шкалой поправок.
-- Своя ScreenGui под худом: худ с патронами остаётся виден.
local Players = game:GetService("Players")

export type Scope = { update: (amount: number) -> () }

local INK = Color3.fromRGB(8, 9, 8)
local FROM = 0.86 -- с этой доли прицеливания глаз уже у окуляра

local function new(): Scope
	local gui = Instance.new("ScreenGui")
	gui.Name = "ZoneScope"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = -5
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- окно: квадрат по меньшей стороне экрана, скруглённый до круга
	local window = Instance.new("Frame")
	window.Name = "Window"
	window.AnchorPoint = Vector2.one / 2
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromScale(0.94, 0.94)
	window.SizeConstraint = Enum.SizeConstraint.RelativeYY
	window.BackgroundTransparency = 1
	window.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = window
	local tube = Instance.new("UIStroke")
	tube.Color = Color3.new()
	tube.Thickness = 2400
	tube.Parent = window

	-- мягкая тень по краю окна
	for i = 1, 7 do
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.one / 2
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.fromScale(1 - i * 0.012, 1 - i * 0.012)
		ring.BackgroundTransparency = 1
		ring.Parent = window
		local round = corner:Clone()
		round.Parent = ring
		local edge = Instance.new("UIStroke")
		edge.Color = Color3.new()
		edge.Thickness = 6
		edge.Transparency = 0.3 + i * 0.09
		edge.Parent = ring
	end

	local function line(x: number, y: number, w: number, h: number, wide: number, high: number)
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.one / 2
		bar.Position = UDim2.fromScale(0.5 + x, 0.5 + y)
		bar.Size = UDim2.new(w, wide, h, high)
		bar.BackgroundColor3 = INK
		bar.BorderSizePixel = 0
		bar.Parent = window
	end
	-- толстые пеньки снизу и по бокам, тонкие нити до центра
	line(-0.33, 0, 0.3, 0, 0, 5)
	line(0.33, 0, 0.3, 0, 0, 5)
	line(0, 0.35, 0, 0.26, 5, 0)
	line(-0.1, 0, 0.16, 0, 0, 1)
	line(0.1, 0, 0.16, 0, 0, 1)
	line(0, 0.12, 0, 0.2, 1, 0)
	line(0, -0.08, 0, 0.12, 1, 0)
	line(0, 0, 0, 0, 3, 3)
	for i = 1, 4 do
		line(0, i * 0.045, 0.034 - i * 0.005, 0, 0, 1)
		line(i * 0.035, 0, 0, 0.012, 1, 0)
		line(-i * 0.035, 0, 0, 0.012, 1, 0)
	end

	return {
		update = function(amount: number)
			gui.Enabled = amount > FROM
		end,
	}
end

return { new = new, FROM = FROM }
