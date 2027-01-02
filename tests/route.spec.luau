--!nocheck
return function(H)
	local Route = H.module("ServerStorage.ZoneServer.Core.Route")
	local describe, it, expect = H.describe, H.it, H.expect
	local function p(x, z)
		return { x = x, z = z, jump = false }
	end

	describe("Route", function()
		it("прыжок по высоте препятствия", function()
			expect(Route.leap(-10)).toBe(Route.Leap.Drop)
			expect(Route.leap(0)).toBe(Route.Leap.Low)
			expect(Route.leap(nil)).toBe(Route.Leap.Low)
			expect(Route.leap(4.5)).toBe(6)
			expect(Route.leap(20)).toBe(Route.Leap.Full)
			expect(Route.leap(0, true)).toBe(Route.Leap.Full)
		end)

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

		-- пройти из a в b шагами по studs, как это делает NPC; вернуть конец и самое близкое расстояние до кругов
		local function walk(ax, az, bx, bz, circles)
			local x, z, closest = ax, az, math.huge
			local side = nil
			for _ = 1, 400 do
				local tx, tz
				tx, tz, side = Route.skirt(x, z, bx, bz, circles, side)
				tx, tz = tx or bx, tz or bz
				local d = math.sqrt((tx - x) ^ 2 + (tz - z) ^ 2)
				if d < 0.3 then
					break
				end
				local step = math.min(1.5, d)
				x, z = x + (tx - x) / d * step, z + (tz - z) / d * step
				for _, c in circles do
					closest = math.min(closest, math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2) - c.radius)
				end
			end
			return x, z, closest
		end

		it("goes straight when no anomaly is in the way", function()
			local x = Route.skirt(0, 0, 40, 0, { { x = 20, z = 30, radius = 10 } })
			expect(x).toBe(nil)
		end)

		it("walks around one anomaly and around a pair of them", function()
			for _, circles in
				{
					{ { x = 20, z = 0, radius = 10 } },
					{ { x = 20, z = 3, radius = 10 } },
					{ { x = 20, z = -4, radius = 10 }, { x = 45, z = 5, radius = 8 } },
					{ { x = 20, z = -7, radius = 9 }, { x = 20, z = 8, radius = 9 } },
				}
			do
				local x, z, closest = walk(0, 0, 70, 0, circles)
				expect(math.abs(x - 70) < 1 and math.abs(z) < 1).toBe(true)
				expect(closest > -0.6).toBe(true)
			end
		end)

		it("stops at the edge when the goal is inside", function()
			local x, _, closest = walk(0, 0, 30, 0, { { x = 30, z = 0, radius = 10 } })
			expect(x > 15 and x < 20.5).toBe(true)
			expect(closest >= 0).toBe(true)
		end)

		it("leaves an anomaly the short way", function()
			local x, z = Route.skirt(4, 0, -50, 0, { { x = 0, z = 0, radius = 10 } })
			expect(x > 10).toBe(true)
			expect(z).toBe(0)
		end)
	end)
end
