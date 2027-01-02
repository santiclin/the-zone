--!nocheck
-- Проходимость заданий: логика проверки и состояние карты по заметкам от 23.12.2026.
return function(H)
	local Reachability = H.module("ServerStorage.ZoneServer.Core.Reachability")
	local Quests = H.module("ServerStorage.ZoneServer.Data.Quests")
	local Traders = H.module("ServerStorage.ZoneServer.Data.Traders")
	local describe, it, expect = H.describe, H.it, H.expect

	local function set(list)
		local out = {}
		for _, v in list do
			out[v] = true
		end
		return out
	end

	local function fullWorld()
		return {
			npcs = set({
				"trader_yakov",
				"trader_lab",
				"trader_garrison",
				"giver_medic",
				"giver_tower",
				"giver_tavern",
				"giver_mole",
				"giver_voronin",
				"giver_lukash",
				"giver_doctor",
				"giver_wolf",
				"giver_arena",
				"trader_skadovsk",
			}),
			regions = set({
				"research_institute",
				"institute_collector",
				"vault_beta",
				"vault_gamma",
				"silent_reactor_interior",
				"choir_control",
				"railway_station",
				"dead_forest",
				"underground_lab",
				"central_zone",
				"zaton",
				"radar",
				"dark_valley",
				"yantar",
				"agroprom_works",
				"works_archive",
				"lab_x18",
				"lab_x10",
			}),
			objectives = set({
				"start_yantar_pump",
				"take_psi_helmet",
				"open_well_drain",
				"read_well_log",
				"find_ghost_record",
				"test_decoder",
				"find_witness",
				"free_witness",
				"find_doctor_boat",
				"doctor_exam",
				"find_staff_truck",
				"take_convoy_recorder",
				"start_archive_power",
				"read_archive_card",
				"open_archive_vault",
				"take_strelok_file",
				"find_hotel_room",
				"take_strelok_decoder",
				"steal_institute_docs",
				"read_x18_note",
				"take_x18_code",
				"recover_x18_journal",
				"read_strelok_map",
				"open_col_sluice",
				"find_pioneer_flashdrive",
				"cut_x16_power",
				"open_x16_lock",
				"shutdown_beta_emitter",
				"cut_gamma_cables",
				"stop_gamma_field",
				"disable_gamma_array",
				"interact_reactor_core",
				"read_liquidator_log",
				"see_monolith_source",
				"find_eighth_capsule",
				"wake_console_line",
				"confront_control_core",
				"tower_relay",
				"take_captive_flash",
				"free_captive",
				"activate_eco_beacon",
				"find_decoder_parts",
				"find_dispatch_log",
				"find_forest_beacon",
				"find_lab_access",
				"find_scout_pda",
				"listen_bunker_radio",
				"reach_reactor_core",
				"read_scout_notes",
				"recover_btr_radio",
				"take_depth_badge",
				"take_depth_cipher",
				"start_depth_lift",
				"recover_depth_docs",
				"recover_mi8_box",
				"find_barge_manifest",
				"find_watch_pda",
				"find_group_recorder",
				"take_x10_pass",
				"cut_x10_diesel",
				"stop_radar_console",
				"cut_radar_feeder",
				"find_radar_roster",
				"find_hot_container",
				"find_valley_ledger",
				"read_yantar_east",
				"read_yantar_west",
				"read_yantar_south",
				"find_yantar_log",
				"call_works_radio",
				"light_works_boiler",
				"find_works_ledger",
			}),
			kills = set({
				"mut_bloater",
				"mut_crawler",
				"mut_puppeteer",
				"mut_behemoth",
				"mut_gnawer",
				"mut_tusker",
				"zombie",
				"deserter",
				"faction:Scavengers",
			}),
			items = set({ "loot_hide", "loot_tusk", "med_kit", "category:Artifact" }),
			shelter = true,
			arena = true,
			posts = set({ "motor_pool", "convoy_raid", "pripyat_echo", "doctor_house", "npp_gate", "hotel_raid" }),
			escorts = set({ "guest_witness" }),
			finale = set({ "Start", "Portal", "Rally", "Final", "Hall", "Capsule" }),
		}
	end

	local function blocked(world)
		local ids = {}
		for id in Reachability.check(Quests.all(), world) do
			table.insert(ids, id)
		end
		table.sort(ids)
		return table.concat(ids, ",")
	end

	-- всё, что идёт в сюжете после «Тихого сигнала»
	local AFTER_SIGNAL = "story_05_signal,story_06_dispatch_log,story_07_forest_beacon,story_08_decoder,story_09_depth,"
		.. "story_10_drifters,story_10_garrison,story_10_researchers,story_11_open_air,story_11_silence,story_11_tuned"

	-- «Радар» идёт после маяка в лесу, «Затон» после бури; рубильники стоят в алфавите между ними
	local RADAR = "side_radar_burner,side_radar_group,side_radar_puppeteer,side_radar_roster"
	local ZATON = "side_zaton_barge,side_zaton_parcel,side_zaton_shore,side_zaton_watch"
	local NEW = "main_convoy,main_doctor,main_lake,main_polissya,main_refusal,main_struck,main_witness," -- вставлены в основную линию позже, стоят раньше по алфавиту
	local LATE = "side_node_beta,side_node_gamma," .. RADAR .. ",side_reactor_heart"

	describe("Reachability", function()
		it("all quests pass on a complete map", function()
			expect(blocked(fullWorld())).toBe("")
		end)

		it("without the relay and two traders the signal, lab quests and the rest of the story are blocked", function()
			local w = fullWorld()
			w.objectives.tower_relay = nil
			w.npcs.trader_lab = nil
			w.npcs.trader_garrison = nil
			expect(blocked(w)).toBe(
				NEW
					.. "side_control_room,side_kolos_pioneer,"
					.. LATE
					.. ",side_valley_ledger,side_x18_journal,side_yantar_probes,side_yantar_zombies,"
					.. AFTER_SIGNAL
			)
		end)

		it("a blocked quest blocks everything after it", function()
			local w = fullWorld()
			w.regions.railway_station = nil
			expect(blocked(w)).toBe(
				"arena_1,arena_2,arena_3,arena_4,arena_5,arena_6,"
					.. NEW
					.. "side_behemoth_hunt,side_control_room,side_kolos_docs,side_kolos_pioneer,"
					.. LATE
					.. ",side_scrap_hot,side_valley_ledger,side_works_aid,side_works_boiler,side_x18_journal,side_yantar_probes,side_yantar_zombies,"
					.. ZATON
					.. ",story_02_depot,story_03_first_artifact,"
					.. AFTER_SIGNAL
			)
		end)

		it("branches that meet again need only one of them", function()
			local w = fullWorld()
			w.objectives.activate_eco_beacon = nil -- ветка Вельца
			expect(blocked(w):find("main_polissya", 1, true)).toBe(nil)
			w.objectives.reach_reactor_core = nil -- общий конец всех трёх
			expect(blocked(w)).toBe(
				"main_polissya,main_refusal,side_control_room,side_reactor_heart,story_10_researchers,story_11_open_air,story_11_silence,story_11_tuned"
			)
		end)

		it("a place to clear needs its garrison and its captive", function()
			local w = fullWorld()
			w.posts.motor_pool = nil
			expect(blocked(w):find("wolf_motor_pool", 1, true) ~= nil).toBe(true)
			w = fullWorld()
			w.objectives.free_captive = nil
			expect(blocked(w):find("wolf_motor_pool", 1, true) ~= nil).toBe(true)
			w = fullWorld()
			w.escorts.guest_witness = nil
			expect(blocked(w):find("main_witness", 1, true) ~= nil).toBe(true)
			expect(blocked(w):find("story_09_depth", 1, true) ~= nil).toBe(true)
		end)

		it("removing storm quest leaves progression unblocked without shelter", function()
			local w = fullWorld()
			w.shelter = false
			expect(blocked(w)).toBe("")
		end)

		it("keys come from quests and from boxes that can be opened", function()
			local inside = { crate = "key_lab_safe", safe = "key_mil_armory" }
			local open =
				Reachability.keys(Quests.all(), { { id = "safe", needs = "key_lab_safe" }, { id = "crate" } }, inside)
			expect(open.key_lab_access and open.key_decoder and open.key_lab_safe and open.key_mil_armory).toBeTruthy()
			-- ключ от ящика лежит в нём самом: взять его нельзя
			local stuck = Reachability.keys({}, { { id = "safe", needs = "key_mil_armory" } }, inside)
			expect(stuck.key_mil_armory).toBe(nil)
		end)
	end)

	describe("Trader markers", function()
		it("resolve by id, alias, then stock pool", function()
			expect(Traders.resolveMarker("trader_lab", nil)).toBe("trader_lab")
			expect(Traders.resolveMarker("trader_sidor", nil)).toBe("trader_yakov")
			expect(Traders.resolveMarker("trader_haron", "cordon_starter")).toBe("trader_yakov")
			expect(Traders.resolveMarker("someone", "research_lab")).toBe("trader_lab")
			expect(Traders.resolveMarker("someone", nil)).toBe("someone")
			expect(Traders.resolveMarker(nil, nil)).toBe("trader_yakov")
		end)
	end)
end
