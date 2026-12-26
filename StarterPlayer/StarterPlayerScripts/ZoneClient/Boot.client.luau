--!strict
local player=game:GetService("Players").LocalPlayer
local gui=player:WaitForChild("PlayerGui"):WaitForChild("ZoneUI")
local modules=game:GetService("ReplicatedStorage"):WaitForChild("Zone"):WaitForChild("Client")
assert(gui:IsA("ScreenGui"))
modules:WaitForChild("ClientController")
require(game:GetService("ReplicatedStorage").Zone.Client.ClientController).start(gui)
-- Занавес из ReplicatedFirst: страница загрузки уже нарисована под ним.
task.wait()
local curtain=player.PlayerGui:FindFirstChild("ZoneCurtain")
if curtain then curtain:Destroy() end
