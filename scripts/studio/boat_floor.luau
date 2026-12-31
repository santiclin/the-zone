-- Настил в лодках у причала и у дома Доктора: дно ниже воды, и озеро было видно сквозь него.
-- Запуск в Edit, можно повторять. Настил лежит внутри модели лодки, поэтому плывёт и в сцене переправы.
local house=workspace.ZoneWorld.Regions.Zaton.Architecture.DoctorHouse
local WATER=8
local count=0
for _,boat in house:GetChildren() do
	if boat.Name~="Boat" then continue end
	local old=boat:FindFirstChild("Deck")
	if old then old:Destroy() end
	local at=boat:GetPivot()
	local FLOOR=math.max(-.38,WATER+.14-at.Y) -- верх настила в осях лодки, всегда над водой
	local deck=Instance.new("Model")
	deck.Name="Deck"
	for z=-4.6,5.8,.5 do -- к носу сужается
		local half=1.92-.34*math.max(0,-z-1.3)^1.5-.09*math.max(0,z-3)
		if half>.25 then
			local p=Instance.new("Part")
			p.Name="Board"
			p.Size=Vector3.new(2*half,.08,.5)
			p.CFrame=at*CFrame.new(0,FLOOR-.05-.012*(count%2),z)
			p.Material=Enum.Material.WoodPlanks
			p.Color=Color3.fromRGB(112,90,68):Lerp(Color3.fromRGB(84,68,52),math.clamp(math.noise(z*3.1,4)+.4,0,1))
			p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
			p.CastShadow=false
			p.Parent=deck
			count+=1
		end
	end
	deck.Parent=boat
	boat.WorldPivot=at
	-- бумаги, что висели над дном, кладём на настил
	for _,d in house:GetChildren() do
		if d.Name=="Papers" then
			local spot=at:PointToObjectSpace(d:GetBoundingBox().Position)
			if math.abs(spot.X)<2 and math.abs(spot.Z)<5 and spot.Y<1.5 and spot.Y>-1 then
				local _,size=d:GetBoundingBox()
				d:PivotTo(d:GetPivot()+Vector3.new(0,FLOOR+size.Y/2-spot.Y,0))
			end
		end
	end
end
return "досок "..count
