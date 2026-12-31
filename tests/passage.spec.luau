--!nocheck
-- Переходы: вид сцены и когда игрок возвращается в мир.
return function(H)
	local Passage = H.module("ServerStorage.ZoneServer.Core.Passage")
	local Config = H.module("ReplicatedStorage.Zone.Shared.Config")
	local describe, it, expect = H.describe, H.it, H.expect
	local DEEP = Config.Passage.Deep

	describe("Passage", function()
		it("a hatch is a ladder both ways", function()
			expect(Passage.kind("portal_factory_lab_entry", 19, -70, DEEP)).toBe("Ladder")
			expect(Passage.kind("portal_lab_factory_exit", -70, 19, DEEP)).toBe("Ladder")
			expect(Passage.down(19, -70)).toBe(true)
			expect(Passage.down(-70, 19)).toBe(false)
		end)

		it("the boat, the sarcophagus gate and the control room are told apart from ladders", function()
			expect(Passage.kind("portal_boat_pier", 10, 10, DEEP)).toBe("Boat")
			expect(Passage.kind("portal_boat_doctor", 10, 10, DEEP)).toBe("Boat")
			expect(Passage.kind("portal_central_reactor_entry", 20, -90, DEEP)).toBe("Gate")
			expect(Passage.kind("portal_reactor_control_entry", -90, -130, DEEP)).toBe("Door")
		end)

		it("anything on the same level is a door", function()
			expect(Passage.kind(nil, 10, 12, DEEP)).toBe("Door")
		end)

		it("the player comes back only after the move, by answer or by limit", function()
			expect(Passage.over(false, true, 0, 10)).toBe(false)
			expect(Passage.over(false, false, 99, 10)).toBe(false)
			expect(Passage.over(true, false, 5, 10)).toBe(false)
			expect(Passage.over(true, true, 5, 10)).toBe(true)
			expect(Passage.over(true, false, 10, 10)).toBe(true)
		end)

		it("every kind has a limit", function()
			for _, kind in { "Door", "Ladder", "Boat", "Gate" } do
				expect(type(Config.Passage.Limit[kind])).toBe("number")
			end
		end)
	end)
end
