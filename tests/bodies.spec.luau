--!nocheck
-- Тела: кто их видит, кого они не удивляют, как тянутся за игроком.
return function(H)
	local Bodies = H.module("ServerStorage.ZoneServer.Core.Bodies")
	local describe, it, expect = H.describe, H.it, H.expect
	local V = Vector3.new

	describe("Bodies", function()
		it("sees ahead only and not too far", function()
			expect(Bodies.inView(V(0, 0, -1), V(0, 0, -20), 110, 45)).toBe(true)
			expect(Bodies.inView(V(0, 0, -1), V(0, 0, 20), 110, 45)).toBe(false)
			expect(Bodies.inView(V(0, 0, -1), V(0, 0, -50), 110, 45)).toBe(false)
		end)

		it("does not surprise those who fought there", function()
			expect(Bodies.expected(100, 99)).toBe(true)
			expect(Bodies.expected(100, 50)).toBe(false)
		end)

		it("follows the holder at the rope's length", function()
			expect(Bodies.trail(V(3, 0, 0), V(0, 3, 0), 3.4)).toBe(nil)
			expect(Bodies.trail(V(0, 0, 0), V(0, 3, 0), 3.4)).toBe(nil)
			local goal = Bodies.trail(V(10, 0, 0), V(0, 3, 0), 3.4)
			expect(math.abs(goal.X - 3.4) < 0.01).toBe(true)
			expect(goal.Y).toBe(3)
		end)
	end)
end
