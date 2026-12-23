--!nocheck
-- DataService на имитации DataStore: сбои ответа, отмена входа, чужая сессия, порядок операций.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local task = H.task

	local db = {}
	local before, after -- перехватчики запроса: до и после записи

	local fakeStore = {}
	function fakeStore:GetAsync()
		return nil
	end
	function fakeStore:UpdateAsync(key, transform)
		if before then
			before(key)
		end
		local value = transform(db[key])
		if value ~= nil then
			db[key] = value
		end
		if after then
			after(key)
		end
	end
	H.fakeService("DataStoreService").GetDataStore = function()
		return fakeStore
	end

	local Data = H.module("ServerScriptService.ZoneServer.Services.DataService")
	Data.init()

	local function reset(record)
		db = { u_1 = record }
		before, after = nil, nil
		Data.onLeaseLost = nil
	end

	local function waitIdle()
		for _ = 1, 2000 do
			if not Data.busy() then
				return
			end
			task.wait(1)
		end
		error("DataService is still busy")
	end

	describe("DataService", function()
		it("load, save and release", function()
			reset({ data = "old" })
			local ok, data = Data.load(1)
			expect(ok).toBe(true)
			expect(data).toBe("old")
			expect(Data.save(1, "new", true)).toBe(true)
			expect(db.u_1.data).toBe("new")
			expect(db.u_1.lock).toBe(nil)
			expect(Data.save(1, "late", false)).toBe(false)
			expect(db.u_1.data).toBe("new")
		end)

		it("reports a lost lease and keeps the new owner's data", function()
			reset(nil)
			local lost = 0
			local lostToken
			Data.onLeaseLost = function(_, token)
				lost += 1
				lostToken = token
			end
			Data.load(1)
			local token = Data.token(1)
			db.u_1 = { data = "B", lock = { token = "B", time = os.time() } }
			expect(Data.save(1, "A", false)).toBe(false)
			expect(lost).toBe(1)
			expect(lostToken).toBe(token)
			expect(Data.token(1)).toBe(nil)
			expect(db.u_1.data).toBe("B")
		end)

		it("a cancelled load leaves no lease and does not block the next one", function()
			reset({ data = "keep" })
			local gone = false
			local delayed = true
			before = function()
				if delayed then
					delayed = false
					task.wait(50)
					gone = true
				end
			end
			local first, second
			task.spawn(function()
				first = { Data.load(1, function()
					return gone
				end) }
			end)
			task.spawn(function()
				second = { Data.load(1) }
			end)
			expect(Data.busy()).toBe(true)
			waitIdle()
			expect(first[1]).toBe(false)
			expect(first[2]).toBe("CANCELLED")
			expect(second[1]).toBe(true)
			expect(second[2]).toBe("keep")
			Data.release(1)
			expect(db.u_1.lock).toBe(nil)
		end)

		it("a lost acknowledgement does not leave a lease behind", function()
			reset({ data = "keep" })
			local calls = 0
			after = function()
				calls += 1
				if calls <= 5 then
					error("timeout")
				end
			end
			local ok, reason = Data.load(1)
			expect(ok).toBe(false)
			expect(reason).toBe("LOAD_FAILED")
			expect(db.u_1.lock).toBe(nil)
			expect(db.u_1.data).toBe("keep")
		end)

		it("a live foreign session is not taken over", function()
			reset({ data = "B", lock = { token = "B", time = os.time() } })
			local ok, reason = Data.load(1)
			expect(ok).toBe(false)
			expect(reason).toBe("LOCKED")
			expect(db.u_1.lock.token).toBe("B")
		end)

		it("a slow autosave does not overwrite the exit save", function()
			reset(nil)
			Data.load(1)
			local slow = true
			before = function()
				if slow then
					slow = false
					task.wait(50)
				end
			end
			task.spawn(Data.save, 1, "autosave", false)
			task.spawn(Data.save, 1, "exit", true)
			waitIdle()
			expect(db.u_1.data).toBe("exit")
			expect(db.u_1.lock).toBe(nil)
		end)
	end)
end
