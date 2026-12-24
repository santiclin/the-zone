--!nocheck
return function(H)
	local Route = H.module("ServerStorage.ZoneServer.Core.Route")
	local describe, it, expect = H.describe, H.it, H.expect
	local function p(x, z) return { x = x, z = z, jump = false } end

	describe("Route", function()
		local corner = { p(0, 0), p(10, 0), p(10, 10) }

		it("skips the starting point and keeps the corner", function()
			expect(Route.advance(corner, 1, 0, 0, 3)).toBe(2)
			expect(Route.advance(corner, 2, 5, 0, 3)).toBe(2)
		end)

		it("moves on near a point and ends after the last one", function()
			expect(Route.advance(corner, 2, 8, 0, 3)).toBe(3)
			expect(Route.advance(corner, 3, 10, 9, 3)).toBe(nil)
		end)

		it("does not turn back to a point it has already passed", function()
			expect(Route.advance({ p(0, 0), p(10, 0) }, 1, 5, 0, 3)).toBe(2)
			-- far away the shortcut is not allowed: a wall may be in between
			expect(Route.advance(corner, 2, 10, 8, 3)).toBe(2)
		end)

		it("expires when the goal moves away", function()
			expect(Route.valid(0, 0, 3, 4, 6)).toBe(true)
			expect(Route.valid(0, 0, 6, 8, 6)).toBe(false)
		end)

		it("walks around a campfire", function()
			expect(Route.avoids(-10, 0, 10, 0, 0, 1, 3)).toBe(false)
			expect(Route.avoids(-10, 0, 10, 0, 0, 5, 3)).toBe(true)
			expect(Route.avoids(-10, 0, 1, 0, 0, 0, 3)).toBe(false)
			-- the fire is behind the starting point
			expect(Route.avoids(5, 0, 10, 0, 0, 0, 3)).toBe(true)
			-- already standing in it: any way out is fine
			expect(Route.avoids(1, 0, 10, 0, 0, 0, 3)).toBe(true)
		end)
	end)
end
