extends Node

## Central simulation state & 24-hour Day/Night controller for Pasar Malam Simulator.

enum Phase {
	DAYTIME,
	TWILIGHT,
	NIGHTTIME,
	SUMMARY,
}

signal state_changed()
signal phase_changed(new_phase: int)
signal blackout_changed(active: bool)
signal weather_changed(raining: bool)
signal event_triggered(event_data: Dictionary)
signal toast_requested(message: String, color: Color)
signal ride_built(ride_record: Dictionary)
signal venue_upgraded(new_tier: int)
signal viral_moment_detected(context: Dictionary)
signal day_summary_ready(summary: Dictionary)
signal haggle_requested(npc_node: Node, base_price: int)

const DAY_START_HOUR := 8.0
const TWILIGHT_HOUR := 16.5
const NIGHT_START_HOUR := 17.0
const NIGHT_END_HOUR := 23.5

var is_game_active := false
var is_paused := false
var day_number := 1
var time_hours := DAY_START_HOUR
var current_phase: int = Phase.DAYTIME

# Progression & Economy
var money := 1250000
var reputation := 2.2
var viral_clout := 0
var night_hype := 35.0
var venue_tier := 1
var genset_tier := 1

# Resources & MC State
var active_tool: int = GameData.ToolType.WRENCH
var flashlight_on := false
var third_person_camera := false
var player_stamina := 100.0
var coffee_buff_timer := 0.0
var carried_fuel_liters := 0.0
var spare_fuses := 2
var ticket_rolls := 50

# Power Grid
var genset_fuel := 75.0
var genset_fuse_ok := true
var genset_on := false
var is_blackout := false
var current_watt_load := 0
var max_watt_capacity := 2000
var overload_timer := 0.0

# Daily Flags & Weather
var permit_days_left := 3
var preman_paid_today := false
var toa_promoted_today := false
var is_raining := false
var active_event_id := ""
var active_event_timer := 0.0

# Viral Photo State
var viral_window_timer := 0.0
var viral_context: Dictionary = {}

# Owned Entities
var built_rides: Array[Dictionary] = []
var hired_staff: Dictionary = {}
var mc_upgrades: Dictionary = {}

# Daily P&L Ledger
var daily_stats: Dictionary = {}

func _ready() -> void:
	reset_new_game(false)

func reset_new_game(activate: bool = true) -> void:
	day_number = 1
	time_hours = DAY_START_HOUR
	current_phase = Phase.DAYTIME
	money = 1250000
	reputation = 2.2
	viral_clout = 0
	night_hype = 35.0
	venue_tier = 1
	genset_tier = 1
	active_tool = GameData.ToolType.WRENCH
	flashlight_on = false
	third_person_camera = false
	player_stamina = 100.0
	coffee_buff_timer = 0.0
	carried_fuel_liters = 0.0
	spare_fuses = 2
	ticket_rolls = 60
	genset_fuel = 80.0
	genset_fuse_ok = true
	genset_on = false
	is_blackout = false
	current_watt_load = 0
	overload_timer = 0.0
	permit_days_left = 3
	preman_paid_today = false
	toa_promoted_today = false
	is_raining = false
	active_event_id = ""
	active_event_timer = 0.0
	viral_window_timer = 0.0
	viral_context = {}
	hired_staff = {}
	mc_upgrades = {}
	built_rides = [
		{
			"id": "odong_odong",
			"plot_index": 0,
			"durability": 92.0,
			"throttle": 0.65,
			"ticket_price": 5000,
		},
		{
			"id": "telur_gulung",
			"plot_index": 1,
			"durability": 96.0,
			"throttle": 0.7,
			"ticket_price": 5000,
		},
	]
	_reset_daily_stats()
	is_game_active = activate
	is_paused = false
	state_changed.emit()

func _reset_daily_stats() -> void:
	daily_stats = {
		"ticket_income": 0,
		"food_income": 0,
		"tip_income": 0,
		"viral_income": 0,
		"expenses": 0,
		"visitors_served": 0,
		"ragdolls": 0,
		"copet_caught": 0,
	}

func _process(delta: float) -> void:
	if not is_game_active or is_paused or current_phase == Phase.SUMMARY:
		return

	# Stamina & Coffee Buff
	if coffee_buff_timer > 0.0:
		coffee_buff_timer = maxf(0.0, coffee_buff_timer - delta)
	var regen := 14.0 if coffee_buff_timer > 0.0 else 7.5
	player_stamina = minf(100.0, player_stamina + regen * delta)

	# Viral Photo Window
	if viral_window_timer > 0.0:
		viral_window_timer = maxf(0.0, viral_window_timer - delta)

	# Active Event Timer
	if active_event_timer > 0.0:
		active_event_timer -= delta
		if active_event_timer <= 0.0:
			if active_event_id == "rain":
				set_raining(false)
			active_event_id = ""

	# Clock progression: Day ~4.5 real min, Night ~6 real min
	var hours_per_sec := 0.032 if current_phase == Phase.DAYTIME else 0.0185
	time_hours += delta * hours_per_sec

	if current_phase == Phase.DAYTIME and time_hours >= TWILIGHT_HOUR:
		_enter_phase(Phase.TWILIGHT)
	elif current_phase == Phase.TWILIGHT and time_hours >= NIGHT_START_HOUR:
		_enter_phase(Phase.NIGHTTIME)
	elif current_phase == Phase.NIGHTTIME and time_hours >= NIGHT_END_HOUR:
		_finish_night_shift()
		return

	# Power Grid & Fuel Simulation
	_update_power_grid(delta)

func _enter_phase(new_phase: int) -> void:
	current_phase = new_phase
	if new_phase == Phase.TWILIGHT:
		if not genset_on and genset_fuel > 0.0 and genset_fuse_ok:
			genset_on = true
			is_blackout = false
			SoundFX.play("power_on")
		show_toast("Magrib tiba! Genset dinyalakan, bersiap buka gerbang!", Color(1.0, 0.78, 0.3))
	elif new_phase == Phase.NIGHTTIME:
		SoundFX.play("jingle")
		show_toast("PASAR MALAM DIBUKA! Kelola wahana, Watt & warga!", Color(0.3, 0.95, 0.65))
	phase_changed.emit(new_phase)
	state_changed.emit()

func skip_to_night_opening() -> void:
	if current_phase == Phase.DAYTIME:
		time_hours = TWILIGHT_HOUR
		_enter_phase(Phase.TWILIGHT)

func _finish_night_shift() -> void:
	current_phase = Phase.SUMMARY
	# Deduct daily staff wages
	var total_wages := 0
	for staff_id in hired_staff.keys():
		if hired_staff[staff_id] and GameData.STAFF_CATALOG.has(staff_id):
			total_wages += int(GameData.STAFF_CATALOG[staff_id]["daily_wage"])
	if total_wages > 0:
		money -= total_wages
		daily_stats["expenses"] = int(daily_stats["expenses"]) + total_wages

	var summary := daily_stats.duplicate(true)
	summary["day"] = day_number
	summary["wages"] = total_wages
	summary["net_profit"] = (
		int(summary["ticket_income"])
		+ int(summary["food_income"])
		+ int(summary["tip_income"])
		+ int(summary["viral_income"])
		- int(summary["expenses"])
	)
	summary["ending_money"] = money
	summary["reputation"] = reputation
	summary["viral_clout"] = viral_clout
	SoundFX.play("jingle")
	phase_changed.emit(Phase.SUMMARY)
	day_summary_ready.emit(summary)
	state_changed.emit()

func start_next_day() -> void:
	day_number += 1
	time_hours = DAY_START_HOUR
	current_phase = Phase.DAYTIME
	preman_paid_today = false
	toa_promoted_today = false
	set_raining(false)
	active_event_id = ""
	active_event_timer = 0.0
	genset_on = false
	is_blackout = false
	overload_timer = 0.0
	permit_days_left = maxi(0, permit_days_left - 1)
	night_hype = clampf(25.0 + reputation * 10.0, 25.0, 80.0)
	_reset_daily_stats()
	SaveManager.save_game()
	phase_changed.emit(Phase.DAYTIME)
	state_changed.emit()
	show_toast("Hari %d dimulai! Isi solar, servis wahana & promosi TOA!" % day_number, Color(1.0, 0.88, 0.45))

func _update_power_grid(delta: float) -> void:
	var gen_info: Dictionary = get_generator_info()
	var max_w: int = int(gen_info["max_watt"])
	max_watt_capacity = max_w

	if not genset_on or not genset_fuse_ok or genset_fuel <= 0.0:
		if current_phase == Phase.NIGHTTIME or current_phase == Phase.TWILIGHT:
			if not is_blackout:
				trigger_blackout("Genset mati / kehabisan solar!")
		return

	# Fuel burn proportional to load ratio
	var load_ratio: float = clampf(float(current_watt_load) / float(max(1, max_w)), 0.15, 1.8)
	var burn: float = float(gen_info["fuel_burn"]) * (0.45 + load_ratio * 0.95) * delta
	genset_fuel = maxf(0.0, genset_fuel - burn)
	if genset_fuel <= 0.0:
		genset_on = false
		trigger_blackout("SOLAR HABIS! Isi jeriken di Pertamini!")
		return

	# Overload check
	if current_watt_load > max_w:
		overload_timer += delta
		if overload_timer >= 4.5:
			genset_fuse_ok = false
			overload_timer = 0.0
			trigger_blackout("KELEBIHAN WATT! Sekring Genset meledak!")
	else:
		overload_timer = maxf(0.0, overload_timer - delta * 1.5)

func trigger_blackout(reason: String) -> void:
	if is_blackout:
		return
	is_blackout = true
	SoundFX.play("blackout")
	blackout_changed.emit(true)
	show_toast("MATI LAMPU TOTAL! " + reason, Color(1.0, 0.28, 0.24))
	state_changed.emit()

func restore_power_if_ready() -> bool:
	if genset_fuel <= 0.5:
		show_toast("Tangki solar kosong! Ambil Jeriken Solar dulu!", Color(1.0, 0.55, 0.25))
		return false
	if not genset_fuse_ok:
		show_toast("Sekring putus! Pakai Kunci Inggris untuk ganti sekring!", Color(1.0, 0.55, 0.25))
		return false
	genset_on = true
	if is_blackout:
		is_blackout = false
		SoundFX.play("power_on")
		blackout_changed.emit(false)
		show_toast("LISTRIK MENYALA KEMBALI! Pasar Malam kembali terang!", Color(0.35, 1.0, 0.55))
	else:
		SoundFX.play("power_on")
	state_changed.emit()
	return true

func refuel_genset() -> bool:
	if carried_fuel_liters <= 0.0:
		show_toast("Jeriken kosong! Isi di Pertamini dekat gerbang!", Color(1.0, 0.65, 0.25))
		return false
	var needed := 100.0 - genset_fuel
	if needed <= 1.0:
		show_toast("Tangki Genset sudah penuh!", Color(0.65, 0.9, 1.0))
		return false
	var poured := minf(needed, carried_fuel_liters)
	genset_fuel = minf(100.0, genset_fuel + poured)
	carried_fuel_liters = maxf(0.0, carried_fuel_liters - poured)
	SoundFX.play("fuel")
	show_toast("Solar dituang (+%d%%)!" % int(poured), Color(0.45, 0.95, 0.55))
	if is_blackout and genset_fuse_ok:
		restore_power_if_ready()
	state_changed.emit()
	return true

func buy_fuel_at_pertamini() -> bool:
	var cap := 60.0 if has_upgrade("carry_boost") else 35.0
	if carried_fuel_liters >= cap - 1.0:
		show_toast("Jeriken sudah penuh (%dL)! Bawa ke Genset!" % int(carried_fuel_liters), Color(1.0, 0.85, 0.3))
		return false
	var cost := 15000
	if not spend_money(cost):
		show_toast("Uang tidak cukup (butuh Rp 15.000)!", Color(1.0, 0.35, 0.3))
		return false
	carried_fuel_liters = cap
	SoundFX.play("fuel")
	show_toast("Isi Jeriken Solar penuh (%d%% tangki)!" % int(cap), Color(1.0, 0.72, 0.25))
	state_changed.emit()
	return true

func repair_genset_fuse() -> bool:
	if genset_fuse_ok:
		return restore_power_if_ready()
	if spare_fuses <= 0:
		if spend_money(25000):
			spare_fuses += 1
		else:
			show_toast("Tidak ada Sekring cadangan! Beli di Tablet!", Color(1.0, 0.35, 0.3))
			return false
	spare_fuses -= 1
	genset_fuse_ok = true
	SoundFX.play("wrench")
	show_toast("Sekring Genset berhasil diganti!", Color(0.4, 1.0, 0.6))
	restore_power_if_ready()
	return true

func add_income(amount: int, category: String) -> void:
	if amount <= 0:
		return
	money += amount
	if daily_stats.has(category):
		daily_stats[category] = int(daily_stats[category]) + amount
	state_changed.emit()

func spend_money(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	daily_stats["expenses"] = int(daily_stats["expenses"]) + amount
	state_changed.emit()
	return true

func adjust_reputation(delta_rep: float) -> void:
	reputation = clampf(reputation + delta_rep, 1.0, 5.0)
	state_changed.emit()

func add_viral_clout(amount: int, context: Dictionary = {}) -> void:
	viral_clout += amount
	if not context.is_empty():
		viral_context = context
		viral_window_timer = 6.0
		viral_moment_detected.emit(context)
	state_changed.emit()

func set_raining(raining: bool) -> void:
	if is_raining == raining:
		return
	is_raining = raining
	weather_changed.emit(raining)
	state_changed.emit()

func trigger_chaotic_event(ev: Dictionary) -> void:
	active_event_id = String(ev.get("id", ""))
	active_event_timer = 32.0
	if active_event_id == "rain":
		set_raining(true)
	SoundFX.play("alert")
	event_triggered.emit(ev)
	state_changed.emit()

func show_toast(msg: String, color: Color = Color.WHITE) -> void:
	toast_requested.emit(msg, color)

func get_venue_info() -> Dictionary:
	return GameData.VENUE_TIERS[clampi(venue_tier - 1, 0, GameData.VENUE_TIERS.size() - 1)]

func get_generator_info() -> Dictionary:
	return GameData.GENERATOR_TIERS[clampi(genset_tier - 1, 0, GameData.GENERATOR_TIERS.size() - 1)]

func has_staff(staff_id: String) -> bool:
	return bool(hired_staff.get(staff_id, false))

func has_upgrade(upg_id: String) -> bool:
	return bool(mc_upgrades.get(upg_id, false))

func has_ride(ride_id: String) -> bool:
	for r in built_rides:
		if String(r.get("id", "")) == ride_id:
			return true
	return false

func get_next_free_plot_index() -> int:
	var max_p: int = int(get_venue_info()["max_plots"])
	var used := {}
	for r in built_rides:
		used[int(r.get("plot_index", -1))] = true
	for i in range(max_p):
		if not used.has(i):
			return i
	return -1

func buy_ride(ride_id: String) -> bool:
	if not GameData.RIDES_CATALOG.has(ride_id):
		return false
	if has_ride(ride_id):
		show_toast("Wahana ini sudah terpasang!", Color(1.0, 0.8, 0.3))
		return false
	var plot := get_next_free_plot_index()
	if plot < 0:
		show_toast("Lahan penuh! Perluas lokasi Pasar Malam dulu!", Color(1.0, 0.4, 0.3))
		return false
	var info: Dictionary = GameData.RIDES_CATALOG[ride_id]
	var cost: int = int(info["cost"])
	if not spend_money(cost):
		show_toast("Uang tidak cukup (%s)!" % GameData.format_rp(cost), Color(1.0, 0.35, 0.3))
		return false
	var rec := {
		"id": ride_id,
		"plot_index": plot,
		"durability": 100.0,
		"throttle": 0.72,
		"ticket_price": int(info["base_price"]),
	}
	built_rides.append(rec)
	SoundFX.play("buy")
	ride_built.emit(rec)
	show_toast("%s berhasil dibangun di Plot #%d!" % [String(info["name"]), plot + 1], Color(0.35, 1.0, 0.6))
	SaveManager.save_game()
	state_changed.emit()
	return true

func upgrade_generator() -> bool:
	if genset_tier >= GameData.GENERATOR_TIERS.size():
		show_toast("Genset sudah tier maksimal!", Color(0.6, 0.9, 1.0))
		return false
	var next_gen: Dictionary = GameData.GENERATOR_TIERS[genset_tier]
	var cost: int = int(next_gen["cost"])
	if not spend_money(cost):
		show_toast("Uang kurang (%s)!" % GameData.format_rp(cost), Color(1.0, 0.35, 0.3))
		return false
	genset_tier += 1
	genset_fuel = 100.0
	genset_fuse_ok = true
	SoundFX.play("buy")
	show_toast("Upgrade ke %s!" % String(next_gen["name"]), Color(0.35, 1.0, 0.65))
	SaveManager.save_game()
	state_changed.emit()
	return true

func upgrade_venue() -> bool:
	if venue_tier >= GameData.VENUE_TIERS.size():
		show_toast("Sudah di lokasi tertinggi (Alun-Alun Sekaten)!", Color(0.6, 0.9, 1.0))
		return false
	var next_v: Dictionary = GameData.VENUE_TIERS[venue_tier]
	var req_rep: float = float(next_v["unlock_rep"])
	var cost: int = int(next_v["unlock_cost"])
	if reputation < req_rep:
		show_toast("Butuh Reputasi %.1f Bintang!" % req_rep, Color(1.0, 0.65, 0.25))
		return false
	if not spend_money(cost):
		show_toast("Butuh dana %s!" % GameData.format_rp(cost), Color(1.0, 0.35, 0.3))
		return false
	venue_tier += 1
	SoundFX.play("jingle")
	venue_upgraded.emit(venue_tier)
	show_toast("PINDAH LOKASI: %s! Lahan makin luas!" % String(next_v["name"]), Color(0.4, 0.95, 1.0))
	SaveManager.save_game()
	state_changed.emit()
	return true

func hire_staff(staff_id: String) -> bool:
	if has_staff(staff_id) or not GameData.STAFF_CATALOG.has(staff_id):
		return false
	var info: Dictionary = GameData.STAFF_CATALOG[staff_id]
	var cost: int = int(info["hire_cost"])
	if not spend_money(cost):
		show_toast("Dana rekrut kurang (%s)!" % GameData.format_rp(cost), Color(1.0, 0.35, 0.3))
		return false
	hired_staff[staff_id] = true
	SoundFX.play("buy")
	show_toast("Berhasil merekrut %s!" % String(info["name"]), Color(0.35, 1.0, 0.6))
	SaveManager.save_game()
	state_changed.emit()
	return true

func buy_mc_upgrade(upg_id: String) -> bool:
	if has_upgrade(upg_id) or not GameData.MC_UPGRADES.has(upg_id):
		return false
	var info: Dictionary = GameData.MC_UPGRADES[upg_id]
	var cost: int = int(info["cost"])
	if not spend_money(cost):
		show_toast("Uang kurang (%s)!" % GameData.format_rp(cost), Color(1.0, 0.35, 0.3))
		return false
	mc_upgrades[upg_id] = true
	SoundFX.play("buy")
	show_toast("Upgrade aktif: %s!" % String(info["name"]), Color(0.4, 0.95, 1.0))
	SaveManager.save_game()
	state_changed.emit()
	return true

func do_toa_promotion() -> bool:
	if toa_promoted_today:
		show_toast("Sudah woro-woro keliling kampung hari ini!", Color(0.75, 0.9, 1.0))
		return false
	if current_phase != Phase.DAYTIME:
		show_toast("Promosi TOA hanya bisa dilakukan saat Siang!", Color(1.0, 0.65, 0.3))
		return false
	toa_promoted_today = true
	var boost := 35.0 if has_upgrade("toa_motor") else 22.0
	night_hype = minf(100.0, night_hype + boost)
	SoundFX.play("jingle")
	show_toast("TOA Woro-Woro sukses! Hype malam +%d%%!" % int(boost), Color(1.0, 0.85, 0.3))
	state_changed.emit()
	return true

func pay_pak_rt_permit() -> bool:
	var fee := 75000 * venue_tier
	if not spend_money(fee):
		show_toast("Butuh %s untuk Izin Keramaian Pak RT!" % GameData.format_rp(fee), Color(1.0, 0.35, 0.3))
		return false
	permit_days_left += 5
	adjust_reputation(0.15)
	SoundFX.play("coin")
	show_toast("Izin Pak RT diperpanjang +5 hari! Reputasi naik!", Color(0.4, 1.0, 0.6))
	return true

func pay_preman_security() -> bool:
	if preman_paid_today:
		show_toast("Uang keamanan Preman hari ini sudah beres!", Color(0.7, 0.95, 0.7))
		return false
	var base := 40000 * venue_tier
	var fee := int(base * 0.7) if current_phase == Phase.DAYTIME else base
	if not spend_money(fee):
		show_toast("Uang kurang (%s)!" % GameData.format_rp(fee), Color(1.0, 0.35, 0.3))
		return false
	preman_paid_today = true
	SoundFX.play("coin")
	show_toast("Preman Kampung aman terkendali hari ini (%s)." % GameData.format_rp(fee), Color(1.0, 0.82, 0.35))
	return true

func get_formatted_clock() -> String:
	var h := int(floor(time_hours)) % 24
	var m := int(floor((time_hours - floor(time_hours)) * 60.0))
	return "%02d:%02d" % [h, m]

func get_phase_label() -> String:
	match current_phase:
		Phase.DAYTIME:
			return "SIANG (PERSIAPAN)"
		Phase.TWILIGHT:
			return "MAGRIB (BUKA)"
		Phase.NIGHTTIME:
			return "MALAM (OPERASI)"
		_:
			return "LAPORAN HARIAN"
