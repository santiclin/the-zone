--!strict
-- Прибор ночного видения: зелёная картинка с зерном и полосами, слабая инфракрасная подсветка только для игрока.
-- Цвет и яркость мира меняет LightController (Light.goggles), здесь накладка поверх экрана и свет.
local Players = game:GetService("Players")
local Light = require(script.Parent.LightController)

local GREEN = Color3.fromRGB(150, 255, 160)
local GRAINS = 70
local TURN = 7 -- как быстро прибор разгорается и гаснет

export type NightVision = { update: (camera: Camera, dt: number, on: boolean, lamp: boolean, shown: boolean) -> () }

local function new(): NightVision
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "ZoneNightVision"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = -6 -- под прицелом и худом
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local function bar(size: UDim2, position: UDim2, color: Color3, transparency: number): Frame
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color
		f.BackgroundTransparency = transparency
		f.Size, f.Position = size, position
		f.Parent = gui
		return f
	end
	-- тень по краям окуляра
	for i, side in { { 0, 0, 0.22, 1, 0 }, { 0.78, 0, 0.22, 1, 180 }, { 0, 0, 1, 0.24, 90 }, { 0, 0.76, 1, 0.24, -90 } } do
		local shade =
			bar(UDim2.fromScale(side[3], side[4]), UDim2.fromScale(side[1], side[2]), Color3.new(0, 0.03, 0), 0)
		shade.Name = "Shade" .. tostring(i)
		local fade = Instance.new("UIGradient")
		fade.Rotation = side[5]
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.12),
			NumberSequenceKeypoint.new(0.45, 0.7),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = shade
	end
	-- строки развёртки
	for i = 0, 89 do
		bar(UDim2.new(1, 0, 0, 1), UDim2.fromScale(0, i / 90), Color3.new(0, 0.08, 0), 0.82)
	end
	local sweep = bar(UDim2.fromScale(1, 0.05), UDim2.new(), GREEN, 0.95)
	local grains: { Frame } = {}
	for i = 1, GRAINS do
		grains[i] = bar(UDim2.fromOffset(2, 2), UDim2.new(), GREEN, 0.6)
	end
	local flash = bar(UDim2.fromScale(1, 1), UDim2.new(), GREEN, 1)

	local charge = Instance.new("TextLabel")
	charge.BackgroundTransparency = 1
	charge.AnchorPoint = Vector2.new(0.5, 0)
	charge.Position = UDim2.new(0.5, 0, 0, 74)
	charge.Size = UDim2.fromOffset(240, 20)
	charge.Font = Enum.Font.RobotoMono
	charge.TextSize = 15
	charge.TextColor3 = GREEN
	charge.Parent = gui

	local lamp = Instance.new("Part")
	lamp.Name = "ZoneInfrared"
	lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch, lamp.CastShadow = true, false, false, false, false
	lamp.Transparency = 1
	lamp.Size = Vector3.one * 0.1
	local beam = Instance.new("SpotLight")
	beam.Face, beam.Angle, beam.Range, beam.Brightness = Enum.NormalId.Front, 110, 60, 0
	beam.Shadows = false
	beam.Parent = lamp
	local near = Instance.new("PointLight")
	near.Range, near.Brightness, near.Shadows = 26, 0, false
	near.Parent = lamp

	local glow = 0
	local sweepAt = 0
	return {
		update = function(camera, dt, on, torch, shown)
			local before = glow
			glow += ((if on then 1 else 0) - glow) * (1 - math.exp(-TURN * dt))
			if glow < 0.02 and not on then
				glow = 0
			end
			if glow == 0 and before == 0 then
				return
			end
			Light.goggles = glow
			Light.torch = torch -- свой фонарь слепит прибор
			gui.Enabled = glow > 0 and shown
			if glow == 0 then
				lamp.Parent = nil
				return
			end
			if lamp.Parent ~= workspace then
				lamp.Parent = workspace
			end
			lamp.CFrame = camera.CFrame
			beam.Brightness, near.Brightness = 1.5 * glow, 0.2 * glow
			flash.BackgroundTransparency = if on and glow < 0.9 then 0.35 + glow * 0.65 else 1
			for _, g in grains do
				g.Position = UDim2.fromScale(math.random(), math.random())
				g.BackgroundTransparency = 0.45 + math.random() * 0.45
			end
			sweepAt = (sweepAt + dt * 0.16) % 1.1
			sweep.Position = UDim2.fromScale(0, sweepAt - 0.05)
			local left = tonumber(player:GetAttribute("ZoneNvgCharge")) or 1
			charge.Text = ("ПНВ  %d%%"):format(math.round(left * 100))
			charge.TextTransparency = if left < 0.15 and os.clock() % 1 < 0.4 then 1 else 0.15
		end,
	}
end

return { new = new }
