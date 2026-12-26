--!strict
-- Свои картинки частиц и сенсорных кнопок (scripts/fx/sky.py particles). Рисунков Roblox в игре нет.
local Fx = {
	SPARK = "rbxassetid://91020856530711", -- уголёк с коротким хвостом
	GLOW = "rbxassetid://95185583421280", -- мягкое пятно света
	PUFF = "rbxassetid://92007036909249", -- клуб дыма
	FLASH = "rbxassetid://130758610459516", -- вспышка
	CLOD = "rbxassetid://118933708480968", -- комья земли
	STICK = "rbxassetid://111112552001580",
	KNOB = "rbxassetid://137487964618505",
	JUMP = "rbxassetid://98382946450744",
}

-- На телефоне стандартный джойстик и кнопка прыжка получают вид прибора из того же набора.
local TOUCH: { [string]: string } = {
	ThumbstickStart = Fx.STICK,
	ThumbstickEnd = Fx.KNOB,
	ThumbstickMiddle = Fx.GLOW,
	OuterImage = Fx.STICK,
	StickImage = Fx.KNOB,
	JumpButton = Fx.JUMP,
}
function Fx.touch(gui: Instance)
	local function dress(d: Instance)
		local image = TOUCH[d.Name]
		if image and (d:IsA("ImageLabel") or d:IsA("ImageButton")) then
			local target = d :: any
			target.Image, target.ImageRectSize = image, Vector2.zero
			if d:IsA("ImageButton") then
				(d :: any).PressedImage = ""
			end
		end
	end
	local function frame(d: Instance)
		if d.Name ~= "TouchGui" then
			return
		end
		for _, k in d:GetDescendants() do
			dress(k)
		end
		d.DescendantAdded:Connect(function(k)
			task.defer(dress, k)
		end)
	end
	for _, d in gui:GetChildren() do
		frame(d)
	end
	gui.ChildAdded:Connect(frame)
end

return Fx
