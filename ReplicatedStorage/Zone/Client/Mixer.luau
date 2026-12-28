--!strict
-- Общая громкость: музыка отдельно, всё остальное (звуки, голоса, звуки мира) отдельно.
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local buses: { [string]: AudioFader } = {}

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance = from
	w.TargetInstance = to
	w.Parent = from
end

-- Куда подключать плоские звуки: "music" или "sound".
local function bus(name: string): AudioFader
	local found = buses[name]
	if found then
		return found
	end
	local fader = Instance.new("AudioFader")
	fader.Name = "ZoneBus_" .. name
	local output = Instance.new("AudioDeviceOutput")
	output.Player = Players.LocalPlayer
	output.Parent = fader
	wire(fader, output)
	fader.Parent = SoundService
	buses[name] = fader
	return fader
end

local Mixer = { bus = bus }

-- Звуки из точек мира слышит слушатель на камере. Стандартный играет мимо регулятора:
-- он выключен в месте (SoundService.DefaultListenerLocation = None, из скрипта не меняется), свой ставим здесь.
function Mixer.start()
	local group = Instance.new("SoundGroup") -- старые Sound карты
	group.Name = "ZoneWorldSounds"
	group.Parent = SoundService
	local fader = bus("sound")
	local function volume()
		group.Volume = fader.Volume
	end
	fader:GetPropertyChangedSignal("Volume"):Connect(volume)
	volume()
	local function adopt(d: Instance)
		if d:IsA("Sound") and d.SoundGroup == nil then
			d.SoundGroup = group
		end
	end
	for _, d in workspace:GetDescendants() do
		adopt(d)
	end
	workspace.DescendantAdded:Connect(adopt)
	local listener: AudioListener? = nil
	local function hear()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		if not (listener and listener.Parent) then
			local new = Instance.new("AudioListener")
			new.Name = "ZoneListener"
			wire(new, fader)
			listener = new
		end
		(listener :: AudioListener).Parent = camera
	end
	hear()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hear)
end

function Mixer.set(name: string, volume: number)
	bus(name).Volume = volume
end

return Mixer
