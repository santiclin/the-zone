--!strict
-- Чем задание помогло людям: столько оно прибавляет к общей репутации (Core/Karma).
-- Одной основной линии до «отлично» (500) не хватает: нужно помогать и по дороге.

local deeds: { [string]: number } = {
	-- основная линия
	wolf_motor_pool = 40,
	story_02_depot = 20,
	story_05_signal = 10,
	main_convoy = 10,
	main_struck = 20,
	main_witness = 40,
	main_doctor = 30,
	side_radar_burner = 60,
	-- поручения
	wolf_flash_drive = 10,
	side_scout_pda = 30,
	side_scout_notes = 40,
	side_bunker_radio = 10,
	side_tusker_hunt = 40,
	side_behemoth_hunt = 50,
	side_kolos_docs = 10,
	side_works_aid = 80,
	side_works_boiler = 40,
	side_valley_ledger = 50,
	side_x18_journal = 10,
	side_yantar_probes = 10,
	side_yantar_zombies = 30,
	side_node_beta = 10,
	side_node_gamma = 20,
	side_zaton_parcel = 20,
	side_zaton_shore = 40,
	side_zaton_barge = 10,
	side_zaton_watch = 40,
	side_radar_group = 40,
	side_radar_puppeteer = 50,
	side_radar_roster = 30,
}

return deeds
