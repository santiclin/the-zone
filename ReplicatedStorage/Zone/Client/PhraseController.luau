--!strict
-- Фраза обычного человека: текст над головой, пока он говорит. Окна разговора у прохожих нет.
local Tween = game:GetService("TweenService")

local RANGE = 40 -- дальше текст не показывается
local LETTER = 0.055 -- секунд чтения на букву

local PAPER = Color3.fromRGB(226, 216, 188)
local INK = Color3.fromRGB(12, 13, 11)
local FONT = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Medium)

local shown: { [Instance]: BillboardGui } = setmetatable({}, { __mode = "k" }) :: any

local Phrases = {}

function Phrases.seconds(text: string): number
	return math.clamp(1.6 + (utf8.len(text) or #text) * LETTER, 2.5, 8)
end

function Phrases.show(who: Instance, text: string, seconds: number)
	local head = who:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return
	end
	local old = shown[who]
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "ZonePhrase"
	gui.Adornee = head
	gui.Size = UDim2.fromOffset(300, 120)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
	gui.SizeOffset = Vector2.new(0, 0.5) -- низ надписи над головой
	gui.MaxDistance = RANGE
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false -- с true надпись в игре не рисуется (проверено 28.12.2026)
	gui.ResetOnSpawn = false

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.fromScale(0.5, 1)
	-- ширину считаем сами: автоматическая сжимает длинную фразу в узкий столбик
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Size = UDim2.fromOffset(math.clamp((utf8.len(text) or #text) * 9 + 26, 80, 290), 0)
	label.BackgroundColor3 = INK
	label.BackgroundTransparency = 0.35
	label.BorderSizePixel = 0
	label.FontFace = FONT
	label.TextSize = 18
	label.TextColor3 = PAPER
	label.TextWrapped = true
	label.Text = text
	label.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(300, 120)
	limit.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 5), UDim.new(0, 6)
	pad.Parent = label

	gui.Parent = head
	shown[who] = gui
	task.delay(seconds, function()
		if gui.Parent == nil then
			return
		end
		Tween:Create(label, TweenInfo.new(0.35), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		task.wait(0.4)
		gui:Destroy()
	end)
end

return Phrases
