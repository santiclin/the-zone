--!strict
-- Первый кадр игры: тёмный экран с названием, пока грузятся модули интерфейса. Убирает его Boot.client.luau,
-- когда готова страница «Loading» (PanelController): вид и место надписей у них одинаковые.
local First = game:GetService("ReplicatedFirst")
local player = game:GetService("Players").LocalPlayer
local GRUNGE = "rbxassetid://99448988985436" -- тот же снимок, что Art.grunge: сам Art ещё не загружен
local GIVE_UP = 60

local screen = Instance.new("ScreenGui")
screen.Name = "ZoneCurtain"
screen.DisplayOrder = 40
screen.ResetOnSpawn = false
screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

local veil = Instance.new("Frame")
veil.Position = UDim2.fromOffset(-100, -100)
veil.Size = UDim2.new(1, 200, 1, 200)
veil.BackgroundColor3 = Color3.fromRGB(17, 20, 17)
veil.BorderSizePixel = 0
veil.Parent = screen

local dirt = Instance.new("ImageLabel")
dirt.Size = UDim2.fromScale(1, 1)
dirt.BackgroundTransparency = 1
dirt.Image = GRUNGE
dirt.ImageTransparency = 0.1
dirt.Parent = veil

local panel = Instance.new("Frame")
panel.BackgroundTransparency = 1
panel.Parent = screen
local scale = Instance.new("UIScale")
scale.Parent = panel

local function label(text: string, height: number, px: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.Oswald
	l.Text = text
	l.TextSize = px
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Size = UDim2.fromOffset(420, height)
	l.Parent = panel
	return l
end
local name = label("THE ZONE", 80, 72, Color3.fromRGB(220, 190, 130))
local sub = label("ТИХИЙ СИГНАЛ", 24, 18, Color3.fromRGB(148, 146, 124))

local function place()
	local view = screen.AbsoluteSize
	if view.X < 1 or view.Y < 1 then
		return
	end
	scale.Scale = math.clamp(math.min(view.X / 760, view.Y / 520), 0.62, 1.5)
	local size = view / scale.Scale
	panel.Size = UDim2.fromOffset(size.X, size.Y)
	local left = math.max(24, size.X * 0.08)
	name.Position = UDim2.fromOffset(left, size.Y * 0.5 - 90)
	sub.Position = UDim2.fromOffset(left + 4, size.Y * 0.5 - 14)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
screen.Parent = player:WaitForChild("PlayerGui")
place()
First:RemoveDefaultLoadingScreen()

-- Если интерфейс так и не запустился, экран не должен закрывать игру навсегда.
task.delay(GIVE_UP, function()
	screen:Destroy()
end)
