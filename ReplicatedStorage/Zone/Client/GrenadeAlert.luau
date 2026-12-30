--!strict
-- Граната врага: надпись над тем, кто бросает, и значок у прицела, который показывает, где она лежит.
-- Опасную гранату узнаёт по атрибуту Hostile на теле в Workspace.ZoneThrown.
local Config = require(script.Parent.Parent.Shared.Config)
local W = require(script.Parent.Widgets)

local C = Config.EnemyGrenade
local RING = 140 -- пикселей от прицела до значка
local SHOUT = 1.7

local GrenadeAlert = {}

export type Alert = { update: (camera: Camera, shown: boolean) -> (), shout: (model: Model?) -> () }

local function mark(hud: Frame): (Frame, ImageLabel, ImageLabel)
	local pivot = W.box(hud, "Grenade", UDim2.new(), UDim2.fromOffset(RING * 2, RING * 2))
	pivot.AnchorPoint = Vector2.new(0.5, 0.5)
	pivot.Visible = false
	local icon = W.glyph(pivot, "grenade", UDim2.new(), 42, W.red)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	local arrow = W.glyph(pivot, "arrow", UDim2.new(), 22, W.red)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	return pivot, icon, arrow
end

function GrenadeAlert.new(hud: Frame): Alert
	local pivot, icon, arrow = mark(hud)
	-- Крик держится над головой того, кто бросает.
	local cry = W.label(hud, "Граната!", UDim2.new(), UDim2.fromOffset(180, 30), 24, W.red, W.head)
	cry.Name = "Shout"
	cry.AnchorPoint = Vector2.new(0.5, 1)
	cry.TextXAlignment = Enum.TextXAlignment.Center
	cry.TextStrokeTransparency = 0.2
	cry.Visible = false
	local crier: BasePart? = nil
	local cryUntil = 0
	return {
		update = function(camera, shown)
			local at, seen = Vector3.zero, false
			if crier and crier.Parent and shown and os.clock() < cryUntil then
				at, seen = camera:WorldToViewportPoint(crier.Position + Vector3.new(0, 1.4, 0))
			end
			cry.Visible = seen
			if seen then
				local place = Vector2.new(at.X, at.Y) - W.gui:GetGuiInset() - hud.AbsolutePosition
				cry.Position = UDim2.fromOffset(place.X, place.Y)
			end
			local folder = workspace:FindFirstChild("ZoneThrown")
			local near: BasePart? = nil
			local best = C.Notice
			if folder and shown then
				for _, part in folder:GetChildren() do
					if part:IsA("BasePart") and part:GetAttribute("Hostile") then
						local far = (part.Position - camera.CFrame.Position).Magnitude
						if far < best then
							near, best = part, far
						end
					end
				end
			end
			pivot.Visible = near ~= nil
			local focus = hud:FindFirstChild("Focus")
			if near == nil or focus == nil then
				return
			end
			pivot.Position = (focus :: Frame).Position
			local offset = camera.CFrame:PointToObjectSpace(near.Position)
			local angle = math.atan2(offset.X, -offset.Z)
			local way = Vector2.new(math.sin(angle), -math.cos(angle))
			icon.Position = UDim2.new(0.5, way.X * (RING - 32), 0.5, way.Y * (RING - 32))
			arrow.Position = UDim2.new(0.5, way.X * RING, 0.5, way.Y * RING)
			arrow.Rotation = math.deg(angle)
			-- в зоне взрыва мигает, дальше горит ровно
			local danger = best < C.Radius
			local pulse = if danger then 0.5 + 0.5 * math.sin(os.clock() * 16) else 1
			local color = if danger then W.red else W.brass
			icon.ImageColor3, arrow.ImageColor3 = color, color
			icon.ImageTransparency = 0.45 * (1 - pulse)
			arrow.ImageTransparency = icon.ImageTransparency
		end,
		shout = function(model)
			local head = model and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart"))
			if not head or not head:IsA("BasePart") then
				return
			end
			crier = head
			cryUntil = os.clock() + SHOUT
		end,
	}
end

return GrenadeAlert
