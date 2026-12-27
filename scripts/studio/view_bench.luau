-- Стенд оружия от первого лица в Edit: ставит оружие в нужную позу перед камерой.
-- Скопировать в Client/TmpBench.luau (перед коммитом удалить) и вызвать:
--   loadstring(game.ReplicatedStorage.Zone.Client.TmpBench.Source)({ id = "rifle_kvr", aim = 1, mods = { Sight = "mod_sight" } })
-- Ещё: sprint, travel, phase, ammo, clip = "reload"|"draw"|"holster"|"inspect"|"toss"|"slashes", n, t = 0..1, fire = кадров после выстрела.
-- Снимать screen_capture с camera_position [-176,82,-34], look_at_position [-168,81.2,-54]. { clean = true } убирает стенд.
local A = ...
local Zone = game:GetService("ReplicatedStorage").Zone
local NAMES = { "ViewModels", "ViewHands", "ViewClips", "Fx", "ScopeController", "WeaponController" }
local stage = workspace:FindFirstChild("ArtStaging")
if A.clean then
	if stage then
		stage:Destroy()
	end
	if Zone:FindFirstChild("ClientBench") then
		Zone.ClientBench:Destroy()
	end
	shared.Bench = nil
	workspace.CurrentCamera.FieldOfView = 70
	return "clean"
end
if not stage then
	stage = Instance.new("Folder")
	stage.Name = "ArtStaging"
	stage.Parent = workspace
end
local cam = stage:FindFirstChild("BenchCam")
if not cam then
	cam = Instance.new("Camera")
	cam.Name = "BenchCam"
	cam.Parent = stage
end
local source = ""
for _, name in NAMES do
	source ..= Zone.Client[name].Source
end
local bench = shared.Bench
if not bench or bench.source ~= source or bench.cam ~= cam then
	cam:ClearAllChildren()
	local old = Zone:FindFirstChild("ClientBench")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "ClientBench"
	for _, name in NAMES do
		Zone.Client[name]:Clone().Parent = folder
	end
	folder.WeaponController.Source = folder.WeaponController.Source:gsub("task%.spawn%(warm%)", "")
	folder.Parent = Zone
	bench = { gun = require(folder.WeaponController).new(), clips = require(folder.ViewClips), source = source, cam = cam }
	shared.Bench = bench
end
local mods = A.mods or {}
workspace.CurrentCamera.FieldOfView = if (A.aim or 0) > 0.5 then 51 else 75
cam.CFrame = CFrame.lookAt(Vector3.new(-176, 82, -34), Vector3.new(-168, 81.2, -54))
local view = { active = true, aim = A.aim or 0, phase = A.phase or 0, travel = A.travel or 0, sprint = A.sprint or false, crouch = false, reduced = false, ammo = A.ammo or 5 }
local gun = bench.gun
for _ = 1, 90 do -- убрать прежнее оружие и достать новое
	gun.update(cam, 1 / 30, view, A.id, mods)
end
for _ = 1, 41 do
	gun.freeze(nil, 0)
	gun.update(cam, 1 / 60, view, A.id, mods)
end
gun.freeze(nil, 0)
gun.update(cam, 1 / 60, view, A.id, mods)
if A.clip then
	local clip = bench.clips[A.clip]
	if A.clip == "reload" then
		clip = clip[A.id][A.n or 2]
	elseif A.clip == "slashes" then
		clip = clip[A.n or 1]
	end
	gun.freeze(clip, A.t - 0.001)
	gun.update(cam, 0.001, view, A.id, mods)
end
if A.fire then
	gun.fire(false)
	gun.freeze(nil, 0)
	for _ = 1, A.fire do
		gun.update(cam, 1 / 120, view, A.id, mods)
	end
end
return "ok"
