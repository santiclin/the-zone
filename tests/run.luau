--!nocheck
-- Запуск: .tools/lune.exe run tests/run.luau  (из корня репозитория, после rojo sourcemap)
-- Часть тестов: .tools/lune.exe run tests/run.luau -- story core life
local fs = require("@lune/fs")
local process = require("@lune/process")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local H = require("./harness")

local specs = {}
for _, name in fs.readDir("tests") do
	local short = name:match("^(.+)%.spec%.luau$")
	if short and (#process.args == 0 or table.find(process.args, short)) then
		table.insert(specs, name)
	end
end
table.sort(specs)

for _, name in specs do
	local path = "tests/" .. name
	local chunk = luau.load(fs.readFile(path), {
		debugName = path,
		environment = { Vector3 = roblox.Vector3, CFrame = roblox.CFrame },
	})
	local ok, err = pcall(function()
		chunk()(H)
	end)
	if not ok then
		local r = H.results()
		r.failed += 1
		table.insert(r.failures, name .. " (load error)\n    " .. tostring(err))
	end
end

local r = H.results()
for _, f in r.failures do
	print("FAIL " .. f)
end
print(("tests: %d passed, %d failed"):format(r.passed, r.failed))
if r.failed > 0 then
	process.exit(1)
end
