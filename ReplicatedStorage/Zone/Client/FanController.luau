--!strict
-- Настольные вентиляторы (тег Zone_Fan, CONTRACTS §4): лопасти крутятся, рядом слышен тихий гул.
local Collection = game:GetService("CollectionService")
local Run = game:GetService("RunService")
local Clips = require(script.Parent.Clips)

local HUM = "83550959739356" -- scripts/audio/fan.py, петля 12 с
local VOLUME = 0.22
local EARSHOT = 26
local SEEN = 60
local TURNS = 7.3 -- оборотов в секунду

type Fan = { blades: BasePart, rest: CFrame, axle: CFrame, angle: number, hum: Clips.Voice?, loud: boolean }

local function start(options: { sound: boolean })
	local fans: { [Instance]: Fan } = {}
	local function add(instance: Instance)
		if not instance:IsA("BasePart") or not instance:IsDescendantOf(workspace) then
			return
		end
		local axle = instance:WaitForChild("Axle", 10)
		if axle and axle:IsA("Attachment") and instance:IsDescendantOf(workspace) and not fans[instance] then
			fans[instance] = { blades = instance, rest = instance.CFrame, axle = axle.CFrame, angle = 0, hum = nil, loud = false }
		end
	end
	Collection:GetInstanceAddedSignal("Zone_Fan"):Connect(add)
	Collection:GetInstanceRemovedSignal("Zone_Fan"):Connect(function(instance)
		fans[instance] = nil
	end)
	for _, instance in Collection:GetTagged("Zone_Fan") do
		task.spawn(add, instance)
	end
	Run.PreRender:Connect(function(dt: number)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		for _, fan in fans do
			local distance = (fan.rest.Position - camera.CFrame.Position).Magnitude
			if distance > SEEN then
				continue
			end
			-- мотор старый: обороты чуть плавают
			fan.angle = (fan.angle + dt * TURNS * 2 * math.pi * (1 + math.noise(os.clock() * 0.3, 7) * 0.12)) % (2 * math.pi)
			fan.blades.CFrame = fan.rest * fan.axle * CFrame.Angles(0, 0, fan.angle) * fan.axle:Inverse()
			local loud = options.sound and distance < EARSHOT
			if loud ~= fan.loud then
				fan.loud = loud
				local hum = fan.hum
				if loud and not hum then
					hum = Clips.on(fan.blades, EARSHOT)
					fan.hum = hum
				end
				if hum then
					if loud then
						hum.play(HUM, Clips.WHOLE, VOLUME, 1, true)
					else
						hum.stop()
					end
				end
			end
		end
	end)
end

return { start = start }
