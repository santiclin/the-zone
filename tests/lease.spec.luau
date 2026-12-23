--!nocheck
-- Две сессии на одном профиле не затирают друг друга.
return function(H)
	local Lease = H.module("ServerStorage.ZoneServer.Core.Lease")
	local describe, it, expect = H.describe, H.it, H.expect
	local TTL = 360

	describe("Profile lease", function()
		it("a live foreign lease is never taken, an expired one is", function()
			local a = Lease.acquire(nil, "A", "job1", 1000, TTL)
			expect(Lease.acquire(a, "B", "job2", 1000 + TTL - 1, TTL)).toBe(nil)
			expect(Lease.acquire(a, "B", "job1", 1001, TTL)).toBe(nil)
			expect(Lease.acquire(a, "B", "job2", 1000 + TTL, TTL).lock.token).toBe("B")
		end)

		it("late write of a finished session is rejected", function()
			local r = Lease.acquire(nil, "A", "job1", 0, TTL)
			r = Lease.write(r, "A", "job1", "progress A", 10, true)
			expect(r.lock).toBe(nil)
			expect(Lease.write(r, "A", "job1", "stale", 11, false)).toBe(nil)
			r = Lease.acquire(r, "B", "job2", 12, TTL)
			expect(r.data).toBe("progress A")
			expect(Lease.write(r, "A", "job1", "stale", 13, true)).toBe(nil)
			r = Lease.write(r, "B", "job2", "progress B", 14, true)
			expect(r.data).toBe("progress B")
		end)

		it("release keeps the data and only works for the owner", function()
			local r = Lease.write(Lease.acquire(nil, "A", "j", 0, TTL), "A", "j", "data", 1, false)
			expect(Lease.release(r, "B")).toBe(nil)
			r = Lease.release(r, "A")
			expect(r.data).toBe("data")
			expect(r.lock).toBe(nil)
		end)

		it("a lock from the previous format is respected until it expires", function()
			local old = { data = 1, lock = { jobId = "x", time = 100 } }
			expect(Lease.acquire(old, "A", "x", 200, TTL)).toBe(nil)
			expect(Lease.acquire(old, "A", "x", 100 + TTL, TTL).data).toBe(1)
		end)
	end)
end
