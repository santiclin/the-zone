-- Испытательная площадка для анимаций, только для Play. На время проверки положить копию в
-- ServerStorage/ZoneServer/TmpA.luau и вызвать на сервере require(game.ServerStorage.ZoneServer.TmpA)().
-- Копии живых персонажей ходят строем туда-обратно на пустой плите. Управление — атрибуты папки Workspace.TmpDummies:
-- Fall — уложить всех (true) пулей в грудь, Head — в голову. Speed — скорость (0 стоять), State — значение ZoneState для всех, Side — идти боком, глядя вперёд.
return function(): string
	local Players = game:GetService("Players")
	local Rig = require((game:GetService("ServerScriptService") :: any).ZoneServer.Lib.Rig)
	local floor = Instance.new("Part")
	floor.Name = "TmpFloor"
	floor.Size = Vector3.new(180, 2, 80)
	floor.Position = Vector3.new(0, 119, -60)
	floor.Anchored = true
	floor.Material = Enum.Material.Concrete
	floor.Color = Color3.fromRGB(110, 110, 105)
	floor.Parent = workspace
	local me = Players:GetPlayers()[1].Character :: Model
	me:PivotTo(CFrame.new(0, 20, -30))
	task.wait(4)
	local folder = Instance.new("Folder")
	folder.Name = "TmpDummies"
	folder.Parent = workspace
	local seen = {}
	for _, npc in (workspace :: any).ZoneNpcs:GetChildren() do
		local kind = npc:GetAttribute("Archetype")
		if kind and not seen[kind] and npc:GetAttribute("ZoneState") ~= "Dead" then
			seen[kind] = true
			local copy = npc:Clone()
			for _, d in copy:GetDescendants() do
				if d:IsA("AlignOrientation") then
					d:Destroy()
				end
			end
			copy.Name = kind
			copy:SetAttribute("ZoneState", "Patrol")
			copy.HumanoidRootPart.Anchored = false
			copy.Parent = folder
		end
	end
	local list = folder:GetChildren()
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	local names = {}
	for i, copy: any in list do
		copy:SetAttribute("Row", -60 + i * 10)
		copy:PivotTo(CFrame.new(-60 + i * 10, 124, -60))
		copy.HumanoidRootPart:SetNetworkOwner(nil)
		table.insert(names, (-60 + i * 10) .. "=" .. copy.Name)
	end
	me:PivotTo(CFrame.new(0, 124, -30))
	folder:SetAttribute("Speed", 0)
	task.spawn(function()
		while folder.Parent do
			task.wait(0.15)
			local speed, state = folder:GetAttribute("Speed") :: number, folder:GetAttribute("State")
			for _, copy: any in folder:GetChildren() do
				local root, humanoid = copy.HumanoidRootPart, copy.Humanoid
				if state and copy:GetAttribute("ZoneState") ~= state then
					copy:SetAttribute("ZoneState", state)
				end
				if copy:HasTag("Zone_Corpse") then
				continue
			end
			if folder:GetAttribute("Fall") then
				local direction = Vector3.new(0.35, 0, 1).Unit
				copy:SetAttribute("ZoneState", "Dead")
				copy:SetAttribute("ZoneFall", direction)
				copy:SetAttribute("ZoneFallAt", root.Position + Vector3.new(0.3, root.Size.Y * 0.25, 0))
				copy:SetAttribute("ZoneFallHead", folder:GetAttribute("Head") == true)
				copy:RemoveTag("Zone_Npc")
				Rig.lay(copy, humanoid, root, Vector3.new(root.Position.X, 120, root.Position.Z))
				copy:AddTag("Zone_Corpse")
				continue
			end
			local side = folder:GetAttribute("Side") == true
				humanoid.AutoRotate = not side
				if side then
					root.CFrame = CFrame.new(root.Position)
				end
				humanoid.WalkSpeed = speed
				if speed > 0 then
					local row = copy:GetAttribute("Row")
					local at = copy:GetAttribute("Goal") or 1
					local goal = if side then Vector3.new(row + at * 4, root.Position.Y, -60) else Vector3.new(row, root.Position.Y, -60 + at * 24)
					if ((goal - root.Position) * Vector3.new(1, 0, 1)).Magnitude < 1.5 then
						copy:SetAttribute("Goal", -at)
					end
					humanoid:MoveTo(goal)
				end
			end
		end
	end)
	return table.concat(names, " ")
end
