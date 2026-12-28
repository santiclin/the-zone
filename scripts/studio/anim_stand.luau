--!nocheck
-- Стенд движений: две куклы (автомат и пистолет) ходят по ровному полу над лагерем, стопы меряются числами.
-- Скопировать в ReplicatedStorage/Zone/Shared/TmpStand.luau, начать Play, затем
--   Server: require(TmpStand).serve(); потом require(TmpStand).tour()
--   Client: require(TmpStand).view("rifle", Vector3.new(-5,1.2,-6)); return require(TmpStand).measure()
-- После проверки удалить TmpStand.luau.
local CS = game:GetService("CollectionService")
local RS = game:GetService("RunService")
local Stand = {}
local F, L, R, B = Vector3.new(0, 0, -1), Vector3.new(-1, 0, 0), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1)
Stand.steps = {
	{ "стоит", "Patrol", Vector3.zero, 0 },
	{ "шаг 3", "Patrol", F, 3 },
	{ "шаг 5.4", "Patrol", F, 5.4 },
	{ "бег 9.5", "Chase", F, 9.5 },
	{ "прицел вперёд 5", "Attack", F, 5 },
	{ "прицел бегом 9.5", "Attack", F, 9.5 },
	{ "влево 9.5", "Attack", L, 9.5 },
	{ "вправо 9.5", "Attack", R, 9.5 },
	{ "влево 4", "Attack", L, 4 },
	{ "спиной 5", "Attack", B, 5 },
	{ "наискось 9.5", "Attack", Vector3.new(-0.7, 0, -0.7), 9.5 },
}
local pup = {}
function Stand.serve()
	local floor = Instance.new("Part")
	floor.Anchored, floor.Size, floor.Position = true, Vector3.new(300, 2, 300), Vector3.new(14, 120, 20)
	floor.Material, floor.Color, floor.Parent = Enum.Material.Concrete, Color3.fromRGB(150, 150, 145), workspace
	local src = {}
	for _, h in workspace:GetDescendants() do
		local m = h.Parent
		if h:IsA("Humanoid") and h.Health > 0 and m:GetAttribute("NpcId") and m:FindFirstChild("Weapon") and m.Weapon:FindFirstChild("Handle") then
			local key = if m.Weapon.Handle:GetAttribute("Single") then "pistol" else "rifle"
			src[key] = src[key] or m
		end
	end
	for name, m in src do
		for _, d in m:GetDescendants() do
			d.Archivable = true
		end
		m.Archivable = true
		local c = m:Clone()
		for _, t in CS:GetTags(c) do
			CS:RemoveTag(c, t)
		end
		for _, d in c:GetDescendants() do
			if d:IsA("ProximityPrompt") or d:IsA("BaseScript") then
				d:Destroy()
			end
		end
		c.Name = name
		c:SetAttribute("NpcId", "pup_" .. name)
		c:SetAttribute("ZoneState", "Patrol")
		local home = CFrame.new(if name == "rifle" then 0 else 20, 125, 20)
		c:PivotTo(home)
		c.Parent = workspace
		local root, h = c.PrimaryPart, c:FindFirstChildOfClass("Humanoid")
		root.Anchored = false
		root:SetNetworkOwner(nil)
		h.AutoRotate = false
		local align = Instance.new("AlignOrientation")
		align.Mode, align.RigidityEnabled, align.CFrame = Enum.OrientationAlignmentMode.OneAttachment, true, CFrame.identity
		align.Attachment0 = Instance.new("Attachment", root)
		align.Parent = root
		CS:AddTag(c, "Zone_Npc")
		pup[name] = { m = c, h = h, root = root, home = home }
	end
	RS.Heartbeat:Connect(function()
		for _, p in pup do
			p.h.WalkSpeed = p.m:GetAttribute("Speed") or 0
			p.h:Move(p.m:GetAttribute("Dir") or Vector3.zero)
			if (p.root.Position - p.home.Position).Magnitude > 90 then
				p.m:PivotTo(p.home)
			end
		end
	end)
	return next(pup) ~= nil
end
function Stand.set(i)
	local s = Stand.steps[i]
	for _, p in pup do
		p.m:PivotTo(p.home)
		p.m:SetAttribute("ZoneState", s[2])
		p.m:SetAttribute("Dir", s[3])
		p.m:SetAttribute("Speed", s[4])
	end
	workspace:SetAttribute("StandStep", i)
end
function Stand.tour()
	task.spawn(function()
		for i in Stand.steps do
			Stand.set(i)
			task.wait(4)
		end
		workspace:SetAttribute("StandStep", 99)
	end)
end
local cam
function Stand.view(name, off)
	if cam then
		cam:Disconnect()
	end
	for _, g in game.Players.LocalPlayer.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and name then
			g.Enabled = false
		end
	end
	cam = if name
		then RS.PreRender:Connect(function()
			local m = workspace:FindFirstChild(name)
			if m and m.PrimaryPart then
				local at = m.PrimaryPart.Position
				workspace.CurrentCamera.CFrame = CFrame.lookAt(at + off, at + Vector3.new(0, -0.3, 0))
			end
		end)
		else nil
end
-- Точка подошвы у пола: как быстро она едет и насколько уходит в пол.
local function sample(sec)
	local out, t0 = {}, os.clock()
	local data = { rifle = { v = {}, low = {}, last = {} }, pistol = { v = {}, low = {}, last = {} } }
	while os.clock() - t0 < sec do
		local dt = RS.PostSimulation:Wait()
		for n, d in data do
			local m = workspace:FindFirstChild(n)
			if m then
				local best, key, cur = Vector3.new(0, 1e9, 0), "", {}
				for _, s in { "LeftFoot", "RightFoot" } do
					local f = m:FindFirstChild(s)
					for x = -1, 1, 2 do
						for z = -1, 1, 2 do
							local p = f.CFrame * Vector3.new(x * f.Size.X * 0.3, -f.Size.Y / 2, z * f.Size.Z * 0.4)
							local k = s .. x .. z
							cur[k] = p
							if p.Y < best.Y then
								best, key = p, k
							end
						end
					end
				end
				table.insert(d.low, best.Y - 121)
				if d.last[key] then
					table.insert(d.v, ((best - d.last[key]) * Vector3.new(1, 0, 1)).Magnitude / dt)
				end
				d.last = cur
			end
		end
	end
	for n, d in data do
		table.sort(d.v)
		table.sort(d.low)
		if #d.v > 0 then
			table.insert(out, ("%s едет %.1f / 80%% %.1f, низ %.2f..%.2f"):format(n, d.v[math.ceil(#d.v / 2)], d.v[math.ceil(#d.v * 0.8)], d.low[1], d.low[#d.low]))
		end
	end
	return table.concat(out, "; ")
end
function Stand.measure()
	local out, seen = {}, 0
	while seen < #Stand.steps do
		local i = workspace:GetAttribute("StandStep") or 0
		if i == 99 then
			break
		elseif i ~= seen and i > 0 then
			seen = i
			task.wait(1.4)
			table.insert(out, Stand.steps[i][1] .. " → " .. sample(2))
		end
		task.wait(0.05)
	end
	return table.concat(out, "\n")
end
return Stand
