-- Свет ламп и аномалий: приглушённые, «грязные» цвета вместо чистых неоновых.
-- Исходные значения хранятся в атрибутах, поэтому скрипт можно запускать повторно.
local W = workspace.ZoneWorld
local A = game.ReplicatedStorage.Zone.WorldAssets
local lamps, neon = 0, 0

local function calm(c: Color3, cap: number, value: number): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.min(s, cap), v * value)
end
local function original(i: Instance, prop: string): any
	local key = "Zone0_" .. prop
	if i:GetAttribute(key) == nil then i:SetAttribute(key, (i :: any)[prop]) end
	return i:GetAttribute(key)
end
local function pass(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("Light") then
			local parent = d.Parent :: Instance
			local color, bright = original(d, "Color"), original(d, "Brightness")
			local h, s = color:ToHSV()
			local warm = h > 0.05 and h < 0.17
			if parent.Name == "Core" then
				d.Color, d.Brightness = calm(color, 0.5, 1), bright * 0.55
			elseif parent.Name == "CoreBreachGlow" then
				d.Color, d.Brightness = calm(color, 0.3, 0.9), bright * 0.4
			elseif parent.Name ~= "Embers" then
				-- красный и тёплый оставляем насыщеннее: аварийный свет и лампы накаливания
				d.Color = calm(color, if warm then 0.5 elseif h < 0.05 or h > 0.95 then 0.55 else 0.2, 1)
				d.Brightness = bright * (if s > 0.3 and not warm then 0.7 else 0.85)
			end
			lamps += 1
		elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Transparency < 1 then
			d.Color = calm(original(d, "Color"), 0.42, 0.85)
			neon += 1
		end
	end
end
pass(W)
pass(A.Anomalies)

-- пролом в реакторе: тёмный проём, из которого тянет слабым светом, а не светящаяся стена
local breach = W:FindFirstChild("CoreBreachGlow", true) :: any
if breach then
	breach.Material, breach.Color, breach.Transparency = Enum.Material.Slate, Color3.fromRGB(14, 19, 21), 0
end
return ("%d lamps, %d neon parts"):format(lamps, neon)
