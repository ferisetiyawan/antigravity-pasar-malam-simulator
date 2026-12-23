extends Node

## Lightweight JSON Save/Load manager persisted in user://savegame.json on Android & Desktop.

const SAVE_PATH := "user://savegame.json"

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game() -> void:
	var payload := {
		"day_number": GameManager.day_number,
		"money": GameManager.money,
		"reputation": GameManager.reputation,
		"viral_clout": GameManager.viral_clout,
		"venue_tier": GameManager.venue_tier,
		"genset_tier": GameManager.genset_tier,
		"genset_fuel": GameManager.genset_fuel,
		"spare_fuses": GameManager.spare_fuses,
		"ticket_rolls": GameManager.ticket_rolls,
		"permit_days_left": GameManager.permit_days_left,
		"built_rides": GameManager.built_rides,
		"hired_staff": GameManager.hired_staff,
		"mc_upgrades": GameManager.mc_upgrades,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()

func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var raw := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	GameManager.reset_new_game(false)
	GameManager.day_number = int(d.get("day_number", 1))
	GameManager.money = int(d.get("money", 1250000))
	GameManager.reputation = float(d.get("reputation", 2.2))
	GameManager.viral_clout = int(d.get("viral_clout", 0))
	GameManager.venue_tier = clampi(int(d.get("venue_tier", 1)), 1, 3)
	GameManager.genset_tier = clampi(int(d.get("genset_tier", 1)), 1, 3)
	GameManager.genset_fuel = clampf(float(d.get("genset_fuel", 80.0)), 15.0, 100.0)
	GameManager.spare_fuses = int(d.get("spare_fuses", 2))
	GameManager.ticket_rolls = int(d.get("ticket_rolls", 50))
	GameManager.permit_days_left = int(d.get("permit_days_left", 3))
	GameManager.hired_staff = d.get("hired_staff", {}) if typeof(d.get("hired_staff")) == TYPE_DICTIONARY else {}
	GameManager.mc_upgrades = d.get("mc_upgrades", {}) if typeof(d.get("mc_upgrades")) == TYPE_DICTIONARY else {}
	var rides_arr: Array[Dictionary] = []
	var loaded_rides = d.get("built_rides", [])
	if typeof(loaded_rides) == TYPE_ARRAY and loaded_rides.size() > 0:
		for r in loaded_rides:
			if typeof(r) == TYPE_DICTIONARY:
				rides_arr.append(r)
		GameManager.built_rides = rides_arr
	GameManager.is_game_active = true
	GameManager.state_changed.emit()
	return true

func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
