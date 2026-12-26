--!strict
-- Снаряды гранатомётов на экране. Сервер ведёт настоящий снаряд и считает взрыв, но его движение доходит
-- до клиента с задержкой, и у дула снаряд висит. Поэтому видимую копию клиент ведёт сам по той же дуге.
local Run = game:GetService("RunService")
local Debris = game:GetService("Debris")

local LINGER = 2.5 -- столько живёт дым после попадания

local function hide(root: BasePart)
	root.Transparency = 1
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			item.Transparency = 1
		elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Light") then
			(item :: any).Enabled = false
		elseif item:IsA("Sound") then
			item:Stop()
		end
	end
end

local function fly(real: BasePart)
	local speed = real:GetAttribute("Speed")
	local gravity = real:GetAttribute("Gravity")
	if typeof(speed) ~= "number" or typeof(gravity) ~= "number" then
		return
	end
	local copy = real:Clone()
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
		elseif item:IsA("VectorForce") or item:IsA("WeldConstraint") then
			item:Destroy()
		end
	end
	copy.Anchored = true
	local start = copy.CFrame
	local looks: { { part: BasePart, offset: CFrame } } = {}
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(looks, { part = item, offset = start:ToObjectSpace(item.CFrame) })
		end
	end
	copy.Parent = workspace.CurrentCamera
	hide(real)
	local velocity = start.LookVector * speed
	local position = start.Position
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = { workspace.CurrentCamera :: Instance, real.Parent :: Instance }
	local age = 0
	local link: RBXScriptConnection
	link = Run.PreRender:Connect(function(dt)
		age += dt
		velocity -= Vector3.yAxis * workspace.Gravity * gravity * dt
		local step = velocity * dt
		local hit = workspace:Raycast(position, step, params)
		if hit or age > 8 or real.Parent == nil and age > 0.5 then
			link:Disconnect()
			hide(copy)
			Debris:AddItem(copy, LINGER)
			return
		end
		position += step
		local frame = CFrame.lookAt(position, position + velocity)
		copy.CFrame = frame
		for _, look in looks do
			look.part.CFrame = frame * look.offset
		end
	end)
end

local function start()
	task.spawn(function()
		local folder = workspace:WaitForChild("ZoneThrown", 60)
		if folder then
			folder.ChildAdded:Connect(function(item: Instance)
				if item:IsA("BasePart") and item.Name:sub(1, 6) == "Shell_" then
					fly(item)
				end
			end)
		end
	end)
end

return { start = start }
