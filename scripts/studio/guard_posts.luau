-- ART:guard_posts — бандиты, которые достаются игроку. Запуск в Edit, можно повторять.
-- GuardPost = "Gate": блокпост под мостом, пока он жив, отряды бродяг на север не ходят. "Post": просто пост игрока.
-- Автопарк со своими постами ставит motor_pool.luau.
-- Чужие NPC такие посты не трогают, пока бандитов не уведут от дома (Config.AI.PostRange).
local Collection = game:GetService("CollectionService")
local POSTS = {
	rail_leader_01 = "Gate",
	rail_bandits_01 = "Gate",
	rail_north_01 = "Gate",
}
local marked = 0
for _, marker in Collection:GetTagged("Zone_NpcSpawn") do
	local post = POSTS[marker:GetAttribute("SpawnId")]
	if post then
		marker:SetAttribute("GuardPost", post)
		marked += 1
	end
end
assert(marked == 3, "точек поста найдено " .. marked)
print("посты: " .. marked)
