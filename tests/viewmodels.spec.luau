--!nocheck
return function(H)
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Models = H.module("ReplicatedStorage.Zone.Client.ViewModels")
	local Clips = H.module("ReplicatedStorage.Zone.Client.ViewClips")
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

		it("every gun has a full reload with the hand on the magazine", function()
			for id, def in Items.all() do
				if def.weapon and def.weapon.kind == "Firearm" then
					local set = Clips.reload[id]
					expect(set).toBeTruthy()
					for _, clip in set do
						local gone = 0
						for _, key in clip.mag do
							gone = math.max(gone, math.abs(key[3]))
						end
						expect(gone).toBeGreaterThan(1)
						expect(clip.left[#clip.left].at).toBe("grip")
						local held = false
						for i, stop in clip.left do
							held = held or stop.at == "mag"
							expect(stop.at == "pouch" or Models.specs[id].hands[stop.at] ~= nil).toBe(true)
							if i > 1 then
								expect(stop.t).toBeGreaterThan(clip.left[i - 1].t)
							end
						end
						expect(held).toBe(true)
					end
				end
			end
		end)

		it("clip keys go forward in time and end at rest", function()
			local all = { Clips.draw, Clips.holster, Clips.inspect, Clips.toss, Clips.slashes[1], Clips.slashes[2] }
			for _, set in Clips.reload do
				table.insert(all, set[1])
				table.insert(all, set[2])
			end
			for _, clip in all do
				for _, name in { "gun", "mag", "bolt", "barrel" } do
					local keys = clip[name]
					for i = 2, if keys then #keys else 1 do
						expect(keys[i][1]).toBeGreaterThan(keys[i - 1][1])
						expect(#keys[i]).toBe(#keys[1])
					end
				end
				if clip ~= Clips.holster then
					local last = clip.gun[#clip.gun]
					expect(last[1]).toBe(1)
					for i = 2, 7 do
						expect(last[i]).toBe(0)
					end
				end
			end
		end)

		it("clip curves pass through their keys without overshoot", function()
			local keys = { { 0, 0 }, { 0.2, 1 }, { 0.5, 1 }, { 1, 0 } }
			for i = 0, 100 do
				local value = Clips.sample(keys, i / 100, {})[1]
				expect(value >= -1e-6 and value <= 1 + 1e-6).toBe(true)
			end
			expect(Clips.sample(keys, 0.35, {})[1]).toBe(1)
		end)

		it("every grip has angles for all fingers", function()
			for _, spec in Models.specs do
				for _, grip in spec.hands do
					expect(#grip.c).toBe(17)
				end
			end
		end)
	end)
end
