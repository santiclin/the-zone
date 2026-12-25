-- ART:guard_posts — бандиты, которые достаются игроку, и костёр автопарка. Запуск в Edit, можно повторять.
-- GuardPost = "Gate": блокпост под мостом, пока он жив, отряды бродяг на север не ходят. "Post": просто пост игрока.
-- Чужие NPC такие посты не трогают, пока бандитов не уведут от дома (Config.AI.PostRange).
local Collection = game:GetService("CollectionService")
local POSTS = {
	rail_leader_01 = "Gate",
	rail_bandits_01 = "Gate",
	rail_north_01 = "Gate",
	vil_east_bandits = "Post",
}
local marked = 0
for _, marker in Collection:GetTagged("Zone_NpcSpawn") do
	local post = POSTS[marker:GetAttribute("SpawnId")]
	if post then
		marker:SetAttribute("GuardPost", post)
		marked += 1
	end
end
assert(marked == 4, "точек поста найдено " .. marked)
-- костёр стоял вплотную к кирпичному столбу
local FIRE = Vector3.new(163, 0, -101)
local fire: any = workspace:FindFirstChild("Campfire_BanditOutpost", true)
local at = fire:GetPivot()
local move = Vector3.new(FIRE.X - at.X, 0, FIRE.Z - at.Z)
fire:PivotTo(at + move)
print("посты: " .. marked .. ", костёр сдвинут на " .. tostring(move))
