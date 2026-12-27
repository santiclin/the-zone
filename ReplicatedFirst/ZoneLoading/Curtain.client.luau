--!strict
-- Первый кадр игры: ночная дорога и название, пока грузятся модули интерфейса. Убирает его Boot.client.luau,
-- когда готова страница «Loading» (PanelController): картинка и место названия у них одинаковые (TitleScreen.place).
local First = game:GetService("ReplicatedFirst")
local Tween = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
-- те же картинки, что Art.road и Art.logo: сам Art ещё не загружен
local ROAD = "rbxassetid://88102196232557"
local LOGO = "rbxassetid://75532940234588"
local GIVE_UP = 60

local screen = Instance.new("ScreenGui")
screen.Name = "ZoneCurtain"
screen.DisplayOrder = 40
screen.ResetOnSpawn = false
screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

local veil = Instance.new("Frame")
veil.Position = UDim2.fromOffset(-100, -100)
veil.Size = UDim2.new(1, 200, 1, 200)
veil.BackgroundColor3 = Color3.fromRGB(10, 12, 15)
veil.BorderSizePixel = 0
veil.Parent = screen

local function picture(parent: Instance, image: string): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = image
	i.Parent = parent
	return i
end
local road = picture(veil, ROAD)
road.Size = UDim2.fromScale(1, 1)
road.ScaleType = Enum.ScaleType.Crop
local shade = Instance.new("Frame")
shade.Position = UDim2.fromOffset(-100, -100)
shade.Size = UDim2.new(0.62, 100, 1, 200)
shade.BackgroundColor3 = Color3.new()
shade.BorderSizePixel = 0
shade.Parent = screen
local gradient = Instance.new("UIGradient")
gradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.18),
	NumberSequenceKeypoint.new(0.45, 0.5),
	NumberSequenceKeypoint.new(1, 1),
})
gradient.Parent = shade
local logo = picture(screen, LOGO)

local function place()
	local view = screen.AbsoluteSize
	if view.X < 1 or view.Y < 1 then
		return
	end
	local height = math.clamp(math.min(view.Y * 0.27, view.X * 0.8 / 2.56), 70, 420)
	logo.Position = UDim2.fromOffset(math.floor(math.max(12, view.X * 0.045)), math.floor(view.Y * 0.07))
	logo.Size = UDim2.fromOffset(math.floor(height * 2.56), math.floor(height))
end
-- проступает из темноты, а не вспыхивает
for _, image in { road, logo } do
	image.ImageTransparency = 1
	Tween:Create(image, TweenInfo.new(0.7), { ImageTransparency = 0 }):Play()
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
screen.Parent = player:WaitForChild("PlayerGui")
place()
First:RemoveDefaultLoadingScreen()

-- Если интерфейс так и не запустился, экран не должен закрывать игру навсегда.
task.delay(GIVE_UP, function()
	screen:Destroy()
end)
