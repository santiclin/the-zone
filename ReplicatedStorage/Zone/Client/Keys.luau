--!strict
-- Раскладка: какая клавиша у действия сейчас и как она подписана. Меняется на странице «Управление».
local UIS = game:GetService("UserInputService")
local Prefs = require(script.Parent.Parent.Shared.Prefs)

local NAMES: { [string]: string } = {
	MouseLeftButton = "ЛКМ",
	MouseRightButton = "ПКМ",
	MouseMiddleButton = "СКМ",
	MouseBackButton = "Мышь 4",
	Space = "Пробел",
	LeftShift = "Shift",
	RightShift = "Пр. Shift",
	LeftControl = "Ctrl",
	RightControl = "Пр. Ctrl",
	LeftAlt = "Alt",
	RightAlt = "Пр. Alt",
	Return = "Enter",
	Zero = "0",
	One = "1",
	Two = "2",
	Three = "3",
	Four = "4",
	Five = "5",
	Six = "6",
	Seven = "7",
	Eight = "8",
	Nine = "9",
	Up = "↑",
	Down = "↓",
	Left = "←",
	Right = "→",
	Minus = "-",
	Equals = "=",
	Comma = ",",
	Period = ".",
	Slash = "/",
	Semicolon = ";",
	Quote = "'",
	LeftBracket = "[",
	RightBracket = "]",
	BackSlash = "\\",
	Backquote = "~",
}

local Keys = { map = Prefs.keys(), changed = {} :: { () -> () } }

function Keys.code(id: string): Enum.KeyCode
	local ok, code = pcall(function()
		return (Enum.KeyCode :: any)[Keys.map[id]]
	end)
	return if ok then code else Enum.KeyCode.None
end

function Keys.name(key: string): string
	return NAMES[key] or key
end

-- Подпись клавиши действия на клавиатуре: «F», «Shift».
function Keys.text(id: string): string
	return Keys.name(Keys.map[id] or "")
end

function Keys.apply(map: { [string]: string })
	Keys.map = map
	for _, fn in Keys.changed do
		fn()
	end
end

-- Что нажали, именем KeyCode. Кнопки мыши приходят без KeyCode.
function Keys.pressed(input: InputObject): string?
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		return "MouseLeftButton"
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		return "MouseRightButton"
	elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
		return "MouseMiddleButton"
	elseif input.UserInputType == Enum.UserInputType.Keyboard then
		return input.KeyCode.Name
	end
	return nil
end

-- Ходьбой по умолчанию управляет сам Roblox; если её переназначили, это делает ClientController.
function Keys.walkCustom(): boolean
	for _, a in { { "Forward", "W" }, { "Back", "S" }, { "StepLeft", "A" }, { "StepRight", "D" } } do
		if Keys.map[a[1]] ~= a[2] then
			return true
		end
	end
	return false
end

function Keys.keyboard(): boolean
	return UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
end

return Keys
