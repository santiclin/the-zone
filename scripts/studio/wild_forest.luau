-- ART:wild_forest
-- Лес на добавленных землях и краевой гряде, невидимая граница карты. Запуск: Edit, world_kit.luau впереди. Можно повторять.
local W = WORLD:FindFirstChild("Wilds")
if W then W:Destroy() end
local wilds = Instance.new("Folder")
wilds.Name = "Wilds"
wilds.Parent = WORLD
local rng = Random.new(2027)
-- прежняя обжитая карта: туда ничего не сажаем
local function known(x: number, z: number): boolean
	return (x > -600 and x < 600 and z > -920 and z < 130) or (x > -300 and x < 295 and z > -1590 and z < -900) or (x > 60 and x < 455 and z > -1260 and z < -870)
		or (x > -692 and x < -260 and z > -1385 and z < -935) or (x > 290 and x < 700 and z > -1580 and z < -1250)
		or (x > -650 and x < 256 and z < -1550) or (x > -650 and x < -230 and z < -1385) -- площадка ЧАЭС, горы за ней сажает npp_grounds
end
local GREEN = { C(66, 82, 56), C(76, 88, 58), C(58, 74, 54) }
local GOLD = { C(136, 104, 52), C(120, 112, 58), C(112, 78, 42) }
local batch = Instance.new("Folder")
local n, trees = 0, 0
for i = 1, 5200 do
	local x, z = rng:NextNumber(-790, 790), rng:NextNumber(-1790, 390)
	if not known(x, z) then
		local y, mat, up = ground(x, z)
		local grove = math.noise(x / 75, z / 75, 21)
		if up.Y > 0.6 and mat ~= M.Asphalt and mat ~= M.Air and grove > -0.22 + rng:NextNumber(-0.15, 0.15) then
			local r = rng:NextNumber()
			local parent = batch
			if r < 0.56 then
				plant(parent, "Pine" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.75, 1.35), rng, GREEN[rng:NextInteger(1, 3)]) trees += 1
			elseif r < 0.7 then
				plant(parent, "Birch" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.75, 1.2), rng, GOLD[rng:NextInteger(1, 3)]) trees += 1
			elseif r < 0.76 then
				plant(parent, "Dead" .. rng:NextInteger(1, 3), x, z, rng:NextNumber(0.7, 1.2), rng) trees += 1
			elseif r < 0.88 then
				plant(parent, "Bush" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.8, 1.4), rng, GOLD[rng:NextInteger(1, 3)])
			else
				plant(parent, "Tuft" .. rng:NextInteger(1, 2), x, z, rng:NextNumber(0.8, 1.4), rng, C(112, 108, 62))
			end
			n += 1
		end
	end
	if i % 150 == 0 then
		batch.Name = "Batch" .. i // 150
		batch.Parent = wilds
		batch = Instance.new("Folder")
		task.wait()
	end
end
batch.Name = "BatchLast"
batch.Parent = wilds
-- граница: за гребнем гряды
local B = Instance.new("Folder")
B.Name = "Border"
B.Parent = wilds
for _, q in { { 0, -1796, 1520, 4 }, { 0, 348, 1520, 4 }, { -748, -700, 4, 2100 }, { 748, -700, 4, 2100 } } do
	local p = part(B, CF(q[1], 150, q[2]), V3(q[3], 340, q[4]), M.Concrete, C(120, 120, 120), true)
	p.Transparency, p.CastShadow, p.Name = 1, false, "Border"
	p.CanQuery = false
end
return ("лес: %d растений, из них деревьев %d"):format(n, trees)
