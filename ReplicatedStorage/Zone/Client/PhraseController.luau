--!strict
-- Фраза обычного человека: голос и субтитр внизу экрана. Над головами ничего не рисуется.
local Tween = game:GetService("TweenService")

local LETTER = 0.055 -- секунд чтения на букву
local PAPER = Color3.fromRGB(226, 216, 188)
local FAR = Color3.fromRGB(190, 190, 176) -- чужой разговор тише и бледнее
local BRASS = "#c9a45c"
local ASIDE = "#9aa886"
local INK = Color3.fromRGB(12, 13, 11)
local FONT = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Medium)

export type Phrases = {
	show: (name: string, text: string, seconds: number) -> (),
	overhear: (name: string, text: string, seconds: number) -> boolean, -- чужой разговор: слова, сказанные игроку, он не перебивает и тогда не показан
	hide: () -> (),
}

local Phrases = {}

function Phrases.seconds(text: string): number
	return math.clamp(1.6 + (utf8.len(text) or #text) * LETTER, 2.5, 8)
end

-- Имя без группировки в скобках.
function Phrases.name(who: Instance): string
	local shown = who:GetAttribute("DisplayName")
	return if type(shown) == "string" and shown ~= "" then (shown:gsub("%s*%(.-%)$", "")) else "Бродяга"
end

local function plain(text: string): string
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function Phrases.new(root: Frame): Phrases
	local label = Instance.new("TextLabel")
	label.Name = "Subtitle"
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.fromScale(0.5, 0.86) -- выше полосы быстрого доступа
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.new()
	label.BackgroundColor3 = INK
	label.BorderSizePixel = 0
	label.FontFace = FONT
	label.TextSize = 23
	label.TextColor3 = PAPER
	label.TextWrapped = true
	label.RichText = true
	label.Visible = false
	label.ZIndex = 6
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(820, 140)
	limit.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 7)
	pad.Parent = label
	label.Parent = root

	local turn = 0 -- новая фраза отменяет гашение прежней
	local fading: Tween? = nil
	local spokenUntil = 0 -- до этого времени на экране слова, обращённые к игроку
	local function hide()
		turn += 1
		label.Visible = false
	end
	local function show(name: string, text: string, seconds: number, aside: boolean)
		turn += 1
		local mine = turn
		if fading then
			fading:Cancel()
			fading = nil
		end
		label.Text = `<font color="{if aside then ASIDE else BRASS}">{plain(name)}:</font> {plain(text)}`
		label.TextSize = if aside then 20 else 23
		label.TextColor3 = if aside then FAR else PAPER
		label.TextTransparency, label.BackgroundTransparency = 0, 0.35
		label.Visible = true
		task.delay(seconds, function()
			if turn ~= mine then
				return
			end
			local t = Tween:Create(label, TweenInfo.new(0.35), { TextTransparency = 1, BackgroundTransparency = 1 })
			fading = t
			t:Play()
			t.Completed:Wait()
			if turn == mine then
				hide()
			end
		end)
	end
	return {
		hide = hide,
		show = function(name, text, seconds)
			spokenUntil = os.clock() + seconds
			show(name, text, seconds, false)
		end,
		overhear = function(name, text, seconds)
			if os.clock() < spokenUntil then
				return false
			end
			show(name, text, seconds, true)
			return true
		end,
	}
end

return Phrases
