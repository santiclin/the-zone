--!nocheck
return function(H)
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Models = H.module("ReplicatedStorage.Zone.Client.ViewModels")
	local describe, it, expect = H.describe, H.it, H.expect

	describe("View models", function()
		it("every weapon in the game has its own model", function()
			local seen = {}
			for id, def in Items.all() do
				if def.weapon then
					local spec = Models.specs[id]
					expect(spec).toBeTruthy()
					expect(seen[spec]).toBeFalsy()
					seen[spec] = true
					expect(spec.melee == true).toBe(def.weapon.kind == "Melee")
				end
			end
		end)

		it("every weapon mod is visible on every gun it fits", function()
			local anchor = { Muzzle = "muzzle", Sight = "rail", Magazine = "mag" }
			for id, def in Items.all() do
				if def.mod then
					local fitting = Models.fittings[id]
					expect(fitting).toBeTruthy()
					expect(fitting.slot).toBe(def.mod.slot)
					for _, gun in def.mod.fits do
						expect(Models.specs[gun][anchor[def.mod.slot]]).toBeTruthy()
					end
				end
			end
		end)

		it("nothing but the front sight stands on the sight line", function()
			for id, spec in Models.specs do
				if not spec.melee then
					for _, piece in spec.parts do
						-- По центру экрана не должно быть детали выше прицельной линии.
						if math.abs(piece.p.X) < 0.01 and not piece.tilt and not piece.tube then
							local top = piece.p.Y + piece.s.Y / 2
							if top > spec.sight + 0.001 then
								error(id .. ": деталь закрывает прицел, верх " .. top)
							end
						end
					end
				end
			end
		end)

		it("the magazine leaves the gun on reload", function()
			for id, def in Items.all() do
				if def.weapon and def.weapon.kind == "Firearm" then
					expect(Models.specs[id].magMove.Magnitude).toBeGreaterThan(0.4)
				end
			end
		end)
	end)
end
