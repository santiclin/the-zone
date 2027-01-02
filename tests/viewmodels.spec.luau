--!nocheck
return function(H)
	local Items = H.module("ReplicatedStorage.Zone.Shared.Items")
	local Models = H.module("ReplicatedStorage.Zone.Client.ViewModels")
	local Clips = H.module("ReplicatedStorage.Zone.Client.ViewClips")
	local describe, it, expect = H.describe, H.it, H.expect

	describe("Rounds", function()
		it("an empty magazine never fires, even before the server answers", function()
			local r = H.module("ReplicatedStorage.Zone.Client.Rounds").new()
			local fired = 0
			for i = 1, 10 do
				if r.left("gun", 3, i * 0.05) > 0 then
					fired += 1
					r.spend(i * 0.05)
				end
			end
			expect(fired).toBe(3)
			expect(r.left("gun", 1, 0.6)).toBe(0) -- сервер учёл два выстрела, третий ещё в пути
			expect(r.left("gun", 0, 0.7)).toBe(0)
			expect(r.left("gun", 30, 0.8)).toBe(30) -- перезарядка
		end)
		it("lost shots and another gun do not eat ammo", function()
			local r = H.module("ReplicatedStorage.Zone.Client.Rounds").new()
			r.left("a", 5, 0)
			r.spend(0)
			expect(r.left("a", 5, 0.1)).toBe(4)
			expect(r.left("b", 5, 0.2)).toBe(5)
			r.spend(0.2)
			expect(r.left("b", 5, 2)).toBe(5)
		end)
	end)

	describe("Brass", function()
		local Brass = H.module("ReplicatedStorage.Zone.Client.Brass")
		it("every gun with a cartridge throws a case, the rest are named here", function()
			local without = { shotgun_hound = true, rifle_gauss = true, launcher_rg6 = true, launcher_rpg7 = true }
			for id, def in Items.all() do
				if def.weapon and def.weapon.kind ~= "Melee" then
					local base = Items.base(id)
					expect((Brass.looks[base] ~= nil) ~= (without[base] == true)).toBe(true)
				end
			end
		end)
		it("a bullet glances off only at a shallow angle", function()
			local up = Vector3.new(0, 1, 0)
			local away = Brass.glance(Vector3.new(1, -0.1, 0), up, 0.5)
			expect(away ~= nil and away.Y > 0 and away.X > 0.9).toBe(true)
			expect(Brass.glance(Vector3.new(1, -1, 0), up, 0)).toBe(nil) -- сорок пять градусов: вошла
			expect(Brass.glance(Vector3.new(1, 0.1, 0), up, 0)).toBe(nil) -- летит от стены
			expect(Brass.glance(Vector3.new(1, -0.5, 0), up, 0.9)).toBe(nil) -- не повезло
			local M = require("@lune/roblox").Enum.Material
			expect(Brass.hard(M.Concrete) and not Brass.hard(M.Grass)).toBe(true)
		end)
		it("a case loses speed with every bounce", function()
			local v = Brass.hop(Vector3.new(4, -10, 0), Vector3.new(0, 1, 0))
			expect(v.Y > 0 and v.Magnitude < 5).toBe(true)
		end)
	end)

	describe("Recoil", function()
		local Recoil = H.module("ReplicatedStorage.Zone.Client.Recoil")
		local function half()
			return 0.5
		end
		-- count выстрелов через gap секунд, потом rest секунд покоя: наибольший подъём и итог
		local function burst(id, count, gap, rest, pull)
			local gun = Recoil.new(half)
			local pitch, top, clock, fired = 0, 0, 0, 0
			while clock < count * gap + rest do
				if fired < count and clock >= fired * gap then
					gun.kick(id, 0, false)
					fired += 1
				end
				local up = gun.step(1 / 60, pull or 0)
				pitch += up - (pull or 0)
				top = math.max(top, pitch)
				clock += 1 / 60
			end
			return top, pitch
		end
		it("every firearm kicks up and settles back only partly", function()
			for id, def in Items.all() do
				if def.weapon and def.weapon.kind ~= "Melee" then
					local top, last = burst(id, 1, 0.1, 2)
					expect(top > 0.3 and top < 6).toBe(true)
					expect(last > 0 and last < top * 0.6).toBe(true)
				end
			end
		end)
		it("every shot jolts the view up and lets it settle", function()
			local gun = Recoil.new(half)
			gun.kick("rifle_kvr", 0, false)
			local top, low, last = 0, 0, 0
			for _ = 1, 60 do
				local _, _, _, jolt = gun.step(1 / 60, 0)
				top, low, last = math.max(top, jolt), math.min(low, jolt), jolt
			end
			expect(top > 0.3 and top < 2).toBe(true)
			expect(low > -0.3 and math.abs(last) < 0.02).toBe(true)
			expect(gun.bloom() < 0.5).toBe(true)
		end)
		it("a burst climbs and a player who pulls down is not dragged below the target", function()
			local top = burst("rifle_kvr", 8, 0.1, 1)
			expect(top > 4 and top < 14).toBe(true)
			expect(burst("rifle_kvr", 30, 0.1, 1) < 18).toBe(true)
			local gun = Recoil.new(half)
			gun.kick("rifle_kvr", 0, false)
			local pitch = 0
			for _ = 1, 5 do
				pitch += gun.step(1 / 60, 0)
			end
			local pulled = pitch
			pitch += gun.step(1 / 60, pulled) - pulled
			for _ = 1, 120 do
				pitch += gun.step(1 / 60, 0)
			end
			expect(math.abs(pitch) < 0.1).toBe(true)
		end)
	end)

	describe("Sound clips", function()
		it("suppressed and distant shots exist for every weapon that needs them", function()
			local Arsenal = H.module("ReplicatedStorage.Zone.Client.ArsenalSounds")
			local Battle = H.module("ReplicatedStorage.Zone.Client.BattleSounds")
			local Gunfire = H.module("ReplicatedStorage.Zone.Client.Gunfire")
			for id, def in Items.all() do
				if def.weapon and def.weapon.kind ~= "Melee" then
					local gun = Items.base(id)
					expect(Gunfire.looks[gun]).toBeTruthy()
					expect(#Battle[Gunfire.looks[gun]] > 0 and #Arsenal.shots[gun] > 0).toBe(true)
				end
			end
			for _, gun in Items.get("mod_damper").mod.fits do
				expect(Arsenal.soft[Models.specs[gun].muffled]).toBeTruthy()
			end
		end)

		it("every sound cue of a weapon animation has a clip", function()
			local Arsenal = H.module("ReplicatedStorage.Zone.Client.ArsenalSounds")
			local Clips = H.module("ReplicatedStorage.Zone.Client.ViewClips")
			local common = Arsenal.hands.common
			for id, pair in Clips.reload do
				for _, clip in pair do
					for _, cue in clip.sounds do
						expect(Arsenal.hands[id][cue.at] or common[cue.at]).toBeTruthy()
					end
				end
				expect(Arsenal.hands[id].ready).toBeTruthy()
			end
			for _, clip in
				{ Clips.draw, Clips.holster, Clips.toss, Clips.slashes[1], Clips.slashes[2], Clips.heavySlash }
			do
				for _, cue in clip.sounds do
					expect(cue.at == "ready" or common[cue.at] ~= nil).toBe(true)
				end
			end
		end)

		it("every damage type sounds like something, and a scratch is quieter than a wound", function()
			local Arsenal = H.module("ReplicatedStorage.Zone.Client.ArsenalSounds")
			local Pain = H.module("ReplicatedStorage.Zone.Client.Pain")
			for _, look in Pain.looks do
				expect(look.set == nil or #Arsenal.hurt[look.set] > 0).toBe(true)
			end
			for _, kind in
				{
					"Bullet",
					"Melee",
					"Claw",
					"Fire",
					"Electric",
					"Chemical",
					"Gravity",
					"Psi",
					"Fall",
					"Bleeding",
					"Emission",
				}
			do
				expect(Pain.looks[kind].set).toBeTruthy()
			end
			expect(Pain.volume(2) < Pain.volume(25)).toBe(true)
			expect(Pain.volume(500) <= 0.8).toBe(true)
		end)

		it("a shot turns from a crack into a late rumble with distance", function()
			local Gunfire = H.module("ReplicatedStorage.Zone.Client.Gunfire")
			local hush, echo = Gunfire.levels(10, true)
			expect(hush > 0 and hush < Gunfire.levels(10) and echo == 0).toBe(true)
			expect((Gunfire.levels(150, true))).toBe(0)
			local near, far, delay = Gunfire.levels(10)
			expect(near > 0.4 and far == 0 and delay == 0).toBe(true)
			near, far, delay = Gunfire.levels(320)
			expect(near == 0 and far > 0.2 and delay > 0.2).toBe(true)
			near, far = Gunfire.levels(Gunfire.RANGE)
			expect(near + far).toBe(0)
		end)

		it("only a bullet that passes by whistles", function()
			local Gunfire = H.module("ReplicatedStorage.Zone.Client.Gunfire")
			local V = require("@lune/roblox").Vector3.new
			expect(Gunfire.passing(V(0, 0, 0), V(100, 0, 0), V(60, 3, 0))).toBeTruthy()
			expect(Gunfire.passing(V(0, 0, 0), V(100, 0, 0), V(60, 30, 0))).toBeFalsy()
			expect(Gunfire.passing(V(0, 0, 0), V(60, 0, 0), V(60, 0.5, 0))).toBeFalsy() -- попала
			expect(Gunfire.passing(V(50, 0, 0), V(100, 0, 0), V(60, 3, 0))).toBeFalsy() -- стреляют в упор
		end)
	end)

	describe("View models", function()
		it("every weapon in the game has its own model", function()
			local seen = {}
			for id, def in Items.all() do
				if def.weapon and def.base then
					expect(Models.find(id)).toBeTruthy() -- именной ствол держат как обычный
				elseif def.weapon then
					local spec = Models.specs[id]
					expect(spec).toBeTruthy()
					expect(seen[spec]).toBeFalsy()
					seen[spec] = true
					expect(spec.melee == true).toBe(def.weapon.kind == "Melee")
				end
			end
		end)

		it("every weapon mod is visible on every gun it fits", function()
			local anchor = { Muzzle = "muzzle", Sight = "rail", Magazine = "mag", Underbarrel = "underbarrel" }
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
					local set = Clips.reload[Items.base(id)]
					local hands = Models.find(id).hands
					expect(set).toBeTruthy()
					for _, clip in set do
						local gone = 0
						for _, key in clip.mag do
							gone = math.max(gone, math.abs(key[3]))
						end
						expect(gone).toBeGreaterThan(1)
						expect(clip.left[#clip.left].at).toBe(if hands.grip then "grip" else "pouch")
						local held = false
						for i, stop in clip.left do
							held = held or stop.at == "mag"
							expect(stop.at == "pouch" or hands[stop.at] ~= nil).toBe(true)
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
			local all = {
				Clips.draw,
				Clips.holster,
				Clips.inspect,
				Clips.toss,
				Clips.slashes[1],
				Clips.slashes[2],
				Clips.heavySlash,
			}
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

		it("the base pistol is held with both hands", function()
			local hands = Models.specs.pistol_vektor.hands
			expect(hands.grip ~= nil).toBe(true)
			expect(hands.mag ~= nil).toBe(true)
			-- левая ладонь поддерживает снизу, а не висит в стороне
			expect((hands.grip.p - hands.right.p).Magnitude < 0.5).toBe(true)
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
