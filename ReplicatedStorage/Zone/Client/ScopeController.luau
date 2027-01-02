--!strict
-- Вид через оптический прицел: чёрный тубус, круглое окно и сетка со шкалой поправок.
-- Своя ScreenGui под худом: худ с патронами остаётся виден.
local Players = game:GetService("Players")

export type Scope = { update: (amount: number, style: string?, note: string?) -> () }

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

	local function layer(name: string): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundTransparency = 1
		f.Parent = window
		return f
	end
	local function line(
		parent: Frame,
		x: number,
		y: number,
		w: number,
		h: number,
		wide: number,
		high: number,
		rot: number?,
		color: Color3?
	)
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.one / 2
		bar.Position = UDim2.fromScale(0.5 + x, 0.5 + y)
		bar.Size = UDim2.new(w, wide, h, high)
		bar.BackgroundColor3 = color or INK
		bar.BorderSizePixel = 0
		if rot then
			bar.Rotation = rot
		end
		bar.Parent = parent
	end

	-- Обычная сетка (Винтарь, Копьё, Гаусс)
	local baseLayer = layer("Default")
	line(baseLayer, -0.33, 0, 0.3, 0, 0, 5)
	line(baseLayer, 0.33, 0, 0.3, 0, 0, 5)
	line(baseLayer, 0, 0.35, 0, 0.26, 5, 0)
	line(baseLayer, -0.1, 0, 0.16, 0, 0, 1)
	line(baseLayer, 0.1, 0, 0.16, 0, 0, 1)
	line(baseLayer, 0, 0.12, 0, 0.2, 1, 0)
	line(baseLayer, 0, -0.08, 0, 0.12, 1, 0)
	line(baseLayer, 0, 0, 0, 0, 3, 3)
	for i = 1, 4 do
		line(baseLayer, 0, i * 0.045, 0.034 - i * 0.005, 0, 0, 1)
		line(baseLayer, i * 0.035, 0, 0, 0.012, 1, 0)
		line(baseLayer, -i * 0.035, 0, 0, 0.012, 1, 0)
	end

	-- ПСО-1: прицельные угольники и дальномерная шкала слева внизу
	local psoLayer = layer("PSO1")
	psoLayer.Visible = false
	line(psoLayer, -0.28, 0, 0.38, 0, 0, 3)
	line(psoLayer, 0.28, 0, 0.38, 0, 0, 3)
	line(psoLayer, 0, 0.34, 0, 0.28, 3, 0)
	for i = 1, 4 do
		line(psoLayer, i * 0.036, 0, 0, 0.016, 1, 0)
		line(psoLayer, -i * 0.036, 0, 0, 0.016, 1, 0)
	end
	for i = 0, 3 do
		local y = i * 0.042
		line(psoLayer, -0.01, y + 0.01, 0.028, 0, 0, 2, -45)
		line(psoLayer, 0.01, y + 0.01, 0.028, 0, 0, 2, 45)
	end
	-- дальномерная дуга (рост 1.7 м)
	line(psoLayer, -0.17, 0.19, 0.16, 0, 0, 1)
	for i = 0, 4 do
		line(psoLayer, -0.24 + i * 0.035, 0.175 - i * 0.012, 0.032, 0, 0, 1, -18)
	end

	-- SUSAT: толстый нижний обелиск с красной вершинкой и боковые нити
	local susatLayer = layer("SUSAT")
	susatLayer.Visible = false
	line(susatLayer, -0.26, 0, 0.4, 0, 0, 3)
	line(susatLayer, 0.26, 0, 0.4, 0, 0, 3)
	line(susatLayer, 0, 0.28, 0, 0.42, 7, 0)
	line(susatLayer, 0, 0.045, 0, 0.06, 4, 0)
	line(susatLayer, 0, 0.008, 0, 0, 4, 10, nil, Color3.fromRGB(220, 48, 36))

	-- Бинокль: окно шире, по кресту деления, внизу дальность и кратность
	local glassLayer = layer("Binoculars")
	glassLayer.Visible = false
	local AMBER = Color3.fromRGB(196, 124, 44)
	line(glassLayer, 0, 0, 0.16, 0, 0, 1, nil, AMBER)
	line(glassLayer, 0, 0, 0, 0.2, 1, 0, nil, AMBER)
	for i = 1, 5 do
		local tall = if i % 2 == 0 then 0.03 else 0.018
		line(glassLayer, i * 0.05, 0, 0, tall, 2, 0, nil, AMBER)
		line(glassLayer, -i * 0.05, 0, 0, tall, 2, 0, nil, AMBER)
		line(glassLayer, 0, i * 0.05, tall * 0.6, 0, 0, 2, nil, AMBER)
	end
	local readout = Instance.new("TextLabel")
	readout.BackgroundTransparency = 1
	readout.AnchorPoint = Vector2.new(0.5, 0.5)
	readout.Position = UDim2.fromScale(0.5, 0.84)
	readout.Size = UDim2.fromOffset(320, 26)
	readout.Font = Enum.Font.RobotoMono
	readout.TextSize = 20
	readout.TextColor3 = Color3.fromRGB(255, 196, 92)
	readout.TextStrokeTransparency = 0.5
	readout.Parent = glassLayer

	local current = "default"
	return {
		update = function(amount: number, style: string?, note: string?)
			local active = amount > FROM
			gui.Enabled = active
			if active then
				readout.Text = note or ""
				local want = style or "default"
				if want ~= current then
					current = want
					baseLayer.Visible = want == "default"
					psoLayer.Visible = want == "pso1"
					susatLayer.Visible = want == "susat"
					glassLayer.Visible = want == "binoculars"
					window.Size = if want == "binoculars"
						then UDim2.fromScale(1.5, 0.84)
						else UDim2.fromScale(0.94, 0.94)
				end
			end
		end,
	}
end

return { new = new, FROM = FROM }
