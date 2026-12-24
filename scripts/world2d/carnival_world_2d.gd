class_name CarnivalWorld2D
extends Control

## Cozy 2D Side-Scrolling Indonesian Pasar Malam World (Warung Life visual style!)
## Features painterly Day->Magrib->Night->Blackout sky, parallax Indonesian kampung/alun-alun,
## glowing fairy light garlands, vibrating Genset, Pertamini, Pak RT, Motor TOA,
## all 12 illustrated animated 2D rides, 7 NPC archetypes with 2D ragdoll flights,
## slippery vomit puddles, rain, and a real 2D flashlight cone!

signal ride_panel_requested(ride: Ride2D)

const WORLD_W := 3480.0
const GATE_X := 155.0
const PAK_RT_X := 340.0
const PERTAMINI_X := 515.0
const TOA_X := 695.0
const GENSET_X := 895.0
const PLOT_XS := [
	1160.0, 1410.0, 1660.0, 1910.0, 2160.0, 2410.0,
	2660.0, 2910.0, 3160.0, 1285.0, 2035.0, 2785.0
]

# Protagonist (Juragan Pasar Malam)
var player_x := 460.0
var player_y_off := 0.0
var player_vy := 0.0
var player_facing := 1.0
var player_walk_phase := 0.0
var move_dir := 0.0 # -1, 0, +1 from mobile touch buttons / keyboard

# World Entities
var rides: Array[Ride2D] = []
var npcs: Array[Npc2D] = []
var hazards: Array[Dictionary] = [] # [{"x": float, "kind": "trash"|"vomit"}]

var _anim_t := 0.0
var _spawn_timer := 0.0
var _event_timer := 26.0
var _cleaner_timer := 0.0
var _slip_timer := 0.0
var _stars: Array[Vector2] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(42):
		_stars.append(Vector2(randf(), randf() * 0.42))
	_rebuild_owned_rides()
	GameManager.ride_built.connect(_on_ride_built)
	GameManager.phase_changed.connect(_on_phase_changed)

func _rebuild_owned_rides() -> void:
	rides.clear()
	for rec in GameManager.built_rides:
		_add_ride_from_record(rec)

func _add_ride_from_record(rec: Dictionary) -> void:
	var idx := clampi(int(rec.get("plot_index", 0)), 0, PLOT_XS.size() - 1)
	var r := Ride2D.new()
	r.setup(rec, PLOT_XS[idx])
	rides.append(r)

func _on_ride_built(rec: Dictionary) -> void:
	_add_ride_from_record(rec)

func _on_phase_changed(new_phase: int) -> void:
	if new_phase == GameManager.Phase.DAYTIME:
		npcs.clear()
		hazards.clear()
		hazards.append({"x": 780.0, "kind": "trash"})
		hazards.append({"x": 1240.0, "kind": "trash"})
	elif new_phase == GameManager.Phase.NIGHTTIME:
		_event_timer = randf_range(18.0, 28.0)

func jump_player() -> void:
	if player_y_off <= 1.0:
		player_vy = 430.0
		SoundFX.play("click")

func teleport_player(target_x: float) -> void:
	player_x = clampf(target_x, 90.0, WORLD_W - 100.0)
	SoundFX.play("click")

func _process(delta: float) -> void:
	if GameManager.is_paused or GameManager.current_phase == GameManager.Phase.SUMMARY:
		return
	_anim_t += delta

	# 1. Player 2D movement (Touch buttons + Keyboard fallback)
	var dir := move_dir
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir = -1.0
	elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir = 1.0
	if Input.is_key_pressed(KEY_SPACE):
		jump_player()

	var spd := 295.0
	if GameManager.has_upgrade("carry_boost"):
		spd *= 1.18
	if GameManager.carried_fuel_liters > 0.5 and not GameManager.has_upgrade("carry_boost"):
		spd *= 0.84
	if GameManager.is_raining:
		spd *= 0.86

	if absf(dir) > 0.05:
		player_facing = signf(dir)
		player_x = clampf(player_x + dir * spd * delta, 85.0, WORLD_W - 85.0)
		player_walk_phase += delta * 10.0

	if player_y_off > 0.0 or player_vy > 0.0:
		player_y_off += player_vy * delta
		player_vy -= 1180.0 * delta
		if player_y_off <= 0.0:
			player_y_off = 0.0
			player_vy = 0.0

	# 2. Step Rides & Sum Watt Load
	var total_w := 0
	if GameManager.genset_on and not GameManager.is_blackout:
		total_w += 120
	for r in rides:
		var ev := r.step(delta)
		if GameManager.genset_on and not GameManager.is_blackout:
			total_w += r.get_current_watt_draw()
		for ej in ev["ejects"]:
			var n := Npc2D.new()
			n.setup(String(ej["arch"]), float(ej["x"]), GATE_X)
			n.y_off = float(ej["y_off"])
			npcs.append(n)
			n.launch_ragdoll(float(ej["vx"]), float(ej["vy"]), "TERBANG WOYYYY!!")
		for ul in ev["unloads"]:
			if npcs.size() < 42:
				var n := Npc2D.new()
				n.setup(String(ul["arch"]), float(ul["x"]), GATE_X)
				npcs.append(n)
				if float(ul["nausea"]) > 0.55 or (GameManager.active_event_id == "vomit_epidemic" and randf() < 0.6):
					n.start_dizzy_vomit()
				else:
					n.state = Npc2D.State.EXITING
					n.target_x = GATE_X
					if n.archetype == "bucin":
						n.say("Romantis bgt ayang!", 2.4, Color(1.0, 0.55, 0.8))
	GameManager.current_watt_load = total_w

	# 3. Step NPCs & Flashlight Stun
	var max_flash := 360.0 if GameManager.has_upgrade("super_senter") else 240.0
	for n in npcs:
		if GameManager.flashlight_on and n.archetype == "copet":
			var dx := n.x - player_x
			if absf(dx) < max_flash and signf(dx) == player_facing:
				n.stun_by_flashlight()
		var haz := n.step(delta, WORLD_W)
		if haz == "vomit" and hazards.size() < 14:
			hazards.append({"x": n.x, "kind": "vomit"})
		elif haz == "trash" and hazards.size() < 12:
			hazards.append({"x": n.x, "kind": "trash"})
	npcs = npcs.filter(func(n): return n.alive)

	# 4. Staff OB Auto-Cleaner
	if GameManager.has_staff("cleaner") and hazards.size() > 0:
		_cleaner_timer += delta
		if _cleaner_timer >= 6.0:
			_cleaner_timer = 0.0
			hazards.remove_at(0)

	# 5. Nighttime Crowd Spawner, Events & Vomit Domino Slips
	if GameManager.current_phase == GameManager.Phase.NIGHTTIME:
		_step_night_spawner(delta)
		_step_random_events(delta)
		_step_vomit_slips(delta)

	queue_redraw()

func _step_night_spawner(delta: float) -> void:
	var max_crowd := int(GameManager.get_venue_info()["max_crowd"])
	if GameManager.active_event_id == "study_tour":
		max_crowd += 8
	if npcs.size() >= max_crowd:
		return
	var hype_m := 1.0 + (GameManager.night_hype / 100.0)
	_spawn_timer += delta * hype_m
	if _spawn_timer >= 2.0:
		_spawn_timer = 0.0
		_spawn_npc()

func _spawn_npc(forced: String = "") -> void:
	var arch := forced
	if arch.is_empty():
		var roll := randf()
		if roll < 0.46: arch = "warga"
		elif roll < 0.64: arch = "bocil"
		elif roll < 0.78: arch = "emak"
		elif roll < 0.91: arch = "bucin"
		elif roll < 0.96: arch = "copet"
		else: arch = "preman" if not GameManager.preman_paid_today else "warga"
	var n := Npc2D.new()
	n.setup(arch, GATE_X + randf_range(-20, 40), GATE_X)
	npcs.append(n)
	if arch in ["warga", "bocil", "emak", "bucin"]:
		var op := rides.filter(func(r): return r.can_board())
		if op.size() > 0:
			n.assign_ride(op[randi() % op.size()])

func _step_vomit_slips(delta: float) -> void:
	_slip_timer += delta
	if _slip_timer < 0.35:
		return
	_slip_timer = 0.0
	for h in hazards:
		if String(h["kind"]) != "vomit":
			continue
		var hx := float(h["x"])
		for n in npcs:
			if n.state == Npc2D.State.RAGDOLL or n.state == Npc2D.State.DIZZY_VOMIT:
				continue
			if absf(n.x - hx) < 34.0:
				n.launch_ragdoll(randf_range(-220, 220), 360.0, "AWAS LICIN!! UGH!")
				GameManager.add_viral_clout(20, {"reason": "TERPELESET MUNTAH DOMINO!"})
				break

func _step_random_events(delta: float) -> void:
	_event_timer -= delta
	if _event_timer > 0.0:
		return
	_event_timer = randf_range(36.0, 50.0)
	var ev: Dictionary = GameData.CHAOTIC_EVENTS[randi() % GameData.CHAOTIC_EVENTS.size()]
	GameManager.trigger_chaotic_event(ev)
	match String(ev["id"]):
		"bocil_raid":
			for i in range(3): _spawn_npc("bocil")
		"copet_wave":
			for i in range(2): _spawn_npc("copet")
		"preman_palak":
			if not GameManager.preman_paid_today: _spawn_npc("preman")
		"study_tour":
			for i in range(6): _spawn_npc("warga")
		"lost_kid":
			_spawn_npc("lost_kid")
		"pak_rt_audit":
			var ok := GameManager.permit_days_left > 0
			for r in rides:
				if r.durability < 50.0:
					ok = false
					break
			if ok:
				GameManager.add_income(120000, "tip_income")
				GameManager.adjust_reputation(0.25)
				GameManager.show_toast("LULUS INSPEKSI PAK RT! Bonus Rp 120.000!", Color(0.4, 1.0, 0.6))
			else:
				GameManager.spend_money(60000)
				GameManager.show_toast("Denda Inspeksi Pak RT -Rp 60.000! Rawat wahana & izin!", Color(1.0, 0.4, 0.3))
		"influencer":
			GameManager.add_viral_clout(60, {"reason": "TIKTOKER LIVESTREAM DI PASAR MALAM!"})
			GameManager.night_hype = minf(100.0, GameManager.night_hype + 20.0)
		"real_ghost":
			GameManager.night_hype = minf(100.0, GameManager.night_hype + 25.0)
			GameManager.add_income(80000, "tip_income")

func find_nearest_interactable() -> Dictionary:
	var best: Dictionary = {}
	var best_d := 115.0

	# 1. Interactive NPCs (Copet, Bocil, Preman, Lost Kid)
	for n in npcs:
		if n.can_player_interact():
			var d := absf(player_x - n.x)
			if d < 92.0 and d < best_d:
				best_d = d
				best = {"type": "npc", "obj": n, "prompt": n.get_interaction_prompt()}

	# 2. Ground Hazards (Vomit / Trash)
	for i in range(hazards.size()):
		var d := absf(player_x - float(hazards[i]["x"]))
		if d < 80.0 and d < best_d:
			best_d = d
			var is_v := String(hazards[i]["kind"]) == "vomit"
			best = {"type": "hazard", "idx": i, "prompt": "Pel Muntahan (Sapu)" if is_v else "Sapu Sampah"}

	# 3. Fixed Stations
	var dg := absf(player_x - GENSET_X)
	if dg < 100.0 and dg < best_d:
		best_d = dg
		var gp := "Nyalakan Genset"
		if not GameManager.genset_fuse_ok: gp = "Ganti Sekring Genset (Kunci)"
		elif GameManager.carried_fuel_liters > 0.5 and GameManager.genset_fuel < 98.0: gp = "Tuang Solar (+%d%%)" % int(GameManager.carried_fuel_liters)
		elif GameManager.genset_on: gp = "Cek Genset (%d%%)" % int(GameManager.genset_fuel)
		best = {"type": "genset", "prompt": gp}

	var dp := absf(player_x - PERTAMINI_X)
	if dp < 95.0 and dp < best_d:
		best_d = dp
		best = {"type": "pertamini", "prompt": "Isi Jeriken Solar (Rp 15.000)"}

	var drt := absf(player_x - PAK_RT_X)
	if drt < 95.0 and drt < best_d:
		best_d = drt
		best = {"type": "pak_rt", "prompt": "Perpanjang Izin Pak RT (%d hr)" % GameManager.permit_days_left}

	var dtoa := absf(player_x - TOA_X)
	if dtoa < 95.0 and dtoa < best_d:
		best_d = dtoa
		best = {"type": "toa", "prompt": "Promosi Motor TOA (+Hype)"}

	# 4. Rides / Stalls
	for r in rides:
		var dr := absf(player_x - r.world_x)
		if dr < 110.0 and dr < best_d:
			best_d = dr
			best = {"type": "ride", "obj": r, "prompt": r.get_interaction_prompt()}

	return best

func execute_interaction(target: Dictionary) -> void:
	if target.is_empty():
		return
	match String(target["type"]):
		"npc":
			var n: Npc2D = target["obj"]
			if n != null and n.alive:
				n.player_interact()
		"hazard":
			var idx := int(target["idx"])
			if idx >= 0 and idx < hazards.size():
				var is_v := String(hazards[idx]["kind"]) == "vomit"
				hazards.remove_at(idx)
				GameManager.active_tool = GameData.ToolType.BROOM
				SoundFX.play("clean")
				GameManager.adjust_reputation(0.03 if is_v else 0.015)
				GameManager.show_toast("Muntahan bersih!" if is_v else "Sampah disapu bersih!", Color(0.45, 1.0, 0.65))
		"genset":
			if not GameManager.genset_fuse_ok:
				GameManager.active_tool = GameData.ToolType.WRENCH
				GameManager.repair_genset_fuse()
			elif GameManager.carried_fuel_liters > 0.5 and GameManager.genset_fuel < 98.0:
				GameManager.active_tool = GameData.ToolType.FUEL_CAN
				GameManager.refuel_genset()
			elif not GameManager.genset_on:
				GameManager.restore_power_if_ready()
			else:
				GameManager.show_toast("Genset normal (%d%% Solar). Isi solar di Pertamini!" % int(GameManager.genset_fuel), Color(0.7, 0.95, 1.0))
		"pertamini":
			GameManager.active_tool = GameData.ToolType.FUEL_CAN
			GameManager.buy_fuel_at_pertamini()
		"pak_rt":
			GameManager.pay_pak_rt_permit()
		"toa":
			GameManager.do_toa_promotion()
		"ride":
			var r: Ride2D = target["obj"]
			if r != null:
				if GameManager.active_tool == GameData.ToolType.WRENCH and r.durability < 98.0:
					r.repair_ride()
				else:
					ride_panel_requested.emit(r)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 10.0 or h < 10.0:
		return

	var font := ThemeDB.fallback_font
	var cam_x := clampf(player_x - w * 0.5, 0.0, maxf(0.0, WORLD_W - w))
	var ground_y := h * 0.78

	# 1. Painterly Sky Gradient (Day -> Golden Magrib -> Starry Night -> Blackout)
	var hr := GameManager.time_hours
	var night_tint := 0.0
	var top_sky := Color(0.32, 0.68, 0.96)
	var bot_sky := Color(0.75, 0.92, 1.0)
	if hr >= 15.2 and hr < 17.2:
		var t := (hr - 15.2) / 2.0
		night_tint = t * 0.45
		top_sky = Color(0.32, 0.68, 0.96).lerp(Color(0.24, 0.14, 0.42), t)
		bot_sky = Color(0.75, 0.92, 1.0).lerp(Color(0.98, 0.52, 0.28), t)
	elif hr >= 17.2:
		night_tint = 0.85
		top_sky = Color(0.06, 0.05, 0.16)
		bot_sky = Color(0.18, 0.11, 0.3)

	if GameManager.is_raining:
		top_sky = top_sky.darkened(0.32)
		bot_sky = bot_sky.darkened(0.28)
	if GameManager.is_blackout and hr >= 16.5:
		top_sky = Color(0.02, 0.02, 0.06)
		bot_sky = Color(0.04, 0.04, 0.1)

	ArtHelpers.draw_vertical_gradient(self, Rect2(0, 0, w, ground_y), top_sky, bot_sky, 14)

	# Twinkling Stars & Moon/Sun
	if night_tint > 0.35:
		for i in range(_stars.size()):
			var sp := Vector2(_stars[i].x * w, _stars[i].y * h)
			var a := (0.45 + 0.55 * sin(_anim_t * 3.0 + float(i))) * night_tint
			draw_circle(sp, 2.0, Color(1.0, 0.98, 0.82, a))
		draw_circle(Vector2(w * 0.84, h * 0.16), 24.0, Color(1.0, 0.96, 0.78))
	else:
		var su := clampf((hr - 8.0) / 9.0, 0.0, 1.0)
		draw_circle(Vector2(lerpf(w * 0.14, w * 0.86, su), h * 0.2 - sin(su * PI) * 40.0), 28.0, Color(1.0, 0.93, 0.48))

	# 2. Parallax Indonesian Hills, Village Houses & Alun-Alun Mosque Silhouette
	var hill_c := Color(0.25, 0.52, 0.28).darkened(night_tint * 0.62)
	for i in range(8):
		var hx := float(i) * 340.0 - cam_x * 0.22
		draw_circle(Vector2(hx + 160.0, ground_y + 18.0), 200.0, hill_c)

	var win_lit := (night_tint > 0.45) and not GameManager.is_blackout
	for i in range(9):
		var bx := float(i) * 320.0 - cam_x * 0.45 + 80.0
		if bx > -160.0 and bx < w + 160.0:
			if GameManager.venue_tier == 3 and i % 3 == 1:
				# Iconic Alun-Alun Sekaten Mosque Dome Silhouette
				var mc := Color(0.18, 0.46, 0.34).darkened(night_tint * 0.55)
				draw_rect(Rect2(bx - 65, ground_y - 95, 130, 95), Color(0.86, 0.88, 0.85).darkened(night_tint * 0.55))
				draw_circle(Vector2(bx, ground_y - 95), 46.0, mc)
			else:
				ArtHelpers.draw_village_house(self, Vector2(bx, ground_y - 16), 92, 62, Color(0.92, 0.86, 0.74), Color(0.74, 0.28, 0.18), win_lit, night_tint)
			ArtHelpers.draw_palm_tree(self, Vector2(bx + 92.0, ground_y - 14), 0.9, sin(_anim_t * 1.4 + float(i)), night_tint)

	# 3. Carnival Ground (Tier 1 Muddy Grass -> Tier 2 Paved Gravel -> Tier 3 City Square)
	var v_info := GameManager.get_venue_info()
	var gcol: Color = v_info["ground_color"]
	draw_rect(Rect2(0, ground_y - 26.0, w, 30.0), gcol.darkened(night_tint * 0.48))
	draw_rect(Rect2(0, ground_y, w, h - ground_y), Color(0.36, 0.27, 0.2).darkened(night_tint * 0.52))
	draw_line(Vector2(0, ground_y), Vector2(w, ground_y), ArtHelpers.INK, 2.5)

	# Determine if Carnival Fairy Lights are lit (and flicker if Watt > 90%!)
	var lights_on := (GameManager.current_phase == GameManager.Phase.NIGHTTIME or GameManager.current_phase == GameManager.Phase.TWILIGHT) and GameManager.genset_on and not GameManager.is_blackout
	if lights_on and GameManager.current_watt_load > int(GameManager.get_generator_info()["max_watt"]) * 0.9:
		if int(Time.get_ticks_msec() / 90) % 2 == 0:
			lights_on = false

	# 4. Festive Overhead Bulb Garlands & Wooden Poles
	for i in range(11):
		var px0 := 155.0 + float(i) * 310.0 - cam_x
		var px1 := px0 + 310.0
		if px1 < -40.0 or px0 > w + 40.0:
			continue
		draw_line(Vector2(px0, ground_y), Vector2(px0, ground_y - 210.0), Color(0.42, 0.28, 0.16), 6.0)
		ArtHelpers.draw_garland(self, Vector2(px0, ground_y - 204.0), Vector2(px1, ground_y - 204.0), 34.0, lights_on, _anim_t + float(i), 8)

	# 5. Fixed Interactive Stations (Gapura, Pak RT, Pertamini, Motor TOA, Genset)
	_draw_gapura(GATE_X - cam_x, ground_y, lights_on, font)
	_draw_pak_rt(PAK_RT_X - cam_x, ground_y, lights_on, night_tint, font)
	_draw_pertamini(PERTAMINI_X - cam_x, ground_y, lights_on, night_tint, font)
	_draw_motor_toa(TOA_X - cam_x, ground_y, lights_on, font)
	_draw_genset(GENSET_X - cam_x, ground_y, lights_on, font)

	# 6. All Owned Illustrated 2D Rides & Stalls
	for r in rides:
		var rx := r.world_x - cam_x
		if rx > -220.0 and rx < w + 220.0:
			r.draw_2d(self, rx, ground_y - 4.0, lights_on, night_tint, font)

	# 7. Ground Hazards (Trash & Bubbling Glowing Green Vomit Puddles!)
	for hz in hazards:
		var hx := float(hz["x"]) - cam_x
		if hx < -60.0 or hx > w + 60.0:
			continue
		if String(hz["kind"]) == "vomit":
			var pulse := 1.0 + sin(_anim_t * 4.0) * 0.08
			draw_circle(Vector2(hx, ground_y + 8.0), 22.0 * pulse, Color(0.45, 0.95, 0.22, 0.85))
			draw_circle(Vector2(hx - 12, ground_y + 10.0), 12.0 * pulse, Color(0.38, 0.88, 0.18, 0.85))
			draw_string(font, Vector2(hx - 40, ground_y - 8), "MUNTAH!", HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color(0.65, 1.0, 0.35))
		else:
			ArtHelpers.draw_outlined_rect(self, Rect2(hx - 14, ground_y - 10, 28, 16), Color(0.9, 0.86, 0.74), 2.0)

	# 8. NPCs & Juragan MC
	for n in npcs:
		var nx := n.x - cam_x
		if nx > -120.0 and nx < w + 120.0:
			n.draw_2d(self, nx, ground_y + 14.0, font)

	var p_screen_x := player_x - cam_x
	var p_foot := Vector2(p_screen_x, ground_y + 16.0 - player_y_off)
	ArtHelpers.draw_character(
		self,
		p_foot,
		"juragan",
		Color(0.95, 0.56, 0.16),
		Color(0.18, 0.24, 0.38),
		player_facing,
		player_walk_phase,
		1.06,
		false,
		0.0,
		GameManager.active_tool
	)

	# 9. Blackout Darkness + Real 2D Volumetric Flashlight Cone (Senter LED!)
	if GameManager.is_blackout and GameManager.time_hours >= 16.5:
		draw_rect(Rect2(0, 0, w, h), Color(0.01, 0.01, 0.04, 0.76))

	if GameManager.flashlight_on:
		var origin := p_foot + Vector2(player_facing * 18.0, -32.0)
		var reach := 360.0 if GameManager.has_upgrade("super_senter") else 250.0
		var cone := PackedVector2Array([
			origin,
			origin + Vector2(player_facing * reach, -85.0),
			origin + Vector2(player_facing * reach, 65.0),
		])
		draw_colored_polygon(cone, Color(1.0, 0.96, 0.68, 0.28))

	# 10. Rain Streaks Overlay
	if GameManager.is_raining:
		for i in range(42):
			var rx := fmod(float(i * 47) + _anim_t * 170.0, w)
			var ry := fmod(float(i * 33) + _anim_t * 520.0, h)
			draw_line(Vector2(rx, ry), Vector2(rx - 9.0, ry + 26.0), Color(0.75, 0.9, 1.0, 0.55), 2.0)

func _draw_gapura(x: float, gy: float, lit: bool, font: Font) -> void:
	if x < -160 or x > size.x + 160: return
	ArtHelpers.draw_outlined_rect(self, Rect2(x - 86, gy - 172, 22, 172), Color(0.92, 0.28, 0.2), 2.5)
	ArtHelpers.draw_outlined_rect(self, Rect2(x + 64, gy - 172, 22, 172), Color(0.92, 0.28, 0.2), 2.5)
	ArtHelpers.draw_outlined_rect(self, Rect2(x - 102, gy - 208, 204, 42), Color(0.98, 0.76, 0.16), 2.8)
	var vname := String(GameManager.get_venue_info()["name"]).to_upper()
	draw_string(font, Vector2(x - 96, gy - 182), vname, HORIZONTAL_ALIGNMENT_CENTER, 192, 14, ArtHelpers.INK)
	for i in range(6):
		ArtHelpers.draw_glow_bulb(self, Vector2(x - 84 + i * 33, gy - 210), Color(1, 0.3, 0.55) if i % 2 == 0 else Color(0.2, 0.92, 1), 5.0, lit)

func _draw_pak_rt(x: float, gy: float, lit: bool, nt: float, font: Font) -> void:
	if x < -140 or x > size.x + 140: return
	ArtHelpers.draw_village_house(self, Vector2(x, gy - 4), 108, 78, Color(0.84, 0.94, 0.82), Color(0.2, 0.56, 0.34), lit, nt * 0.5)
	ArtHelpers.draw_outlined_rect(self, Rect2(x - 54, gy - 122, 108, 24), Color(0.14, 0.42, 0.24), 2.0)
	draw_string(font, Vector2(x - 52, gy - 105), "POS PAK RT (%dhr)" % GameManager.permit_days_left, HORIZONTAL_ALIGNMENT_CENTER, 104, 11, Color(0.92, 1.0, 0.85))

func _draw_pertamini(x: float, gy: float, lit: bool, nt: float, font: Font) -> void:
	if x < -120 or x > size.x + 120: return
	ArtHelpers.draw_outlined_rect(self, Rect2(x - 36, gy - 98, 72, 94), Color(0.92, 0.2, 0.16).darkened(nt * 0.25), 2.5)
	ArtHelpers.draw_outlined_rect(self, Rect2(x - 26, gy - 84, 52, 28), Color(0.18, 0.22, 0.26), 2.0)
	ArtHelpers.draw_outlined_rect(self, Rect2(x - 48, gy - 124, 96, 26), Color(0.16, 0.48, 0.92), 2.2)
	draw_string(font, Vector2(x - 46, gy - 106), "PERTAMINI", HORIZONTAL_ALIGNMENT_CENTER, 92, 12, Color.WHITE)
	ArtHelpers.draw_glow_bulb(self, Vector2(x, gy - 128), Color(1, 0.88, 0.3), 5.0, lit)

func _draw_motor_toa(x: float, gy: float, lit: bool, font: Font) -> void:
	if x < -120 or x > size.x + 120: return
	draw_circle(Vector2(x - 24, gy - 14), 14.0, Color(0.14, 0.14, 0.18))
	draw_circle(Vector2(x + 24, gy - 14), 14.0, Color(0.14, 0.14, 0.18))
	ArtHelpers.draw_outlined_rect(self, Rect2(x - 28, gy - 42, 56, 22), Color(0.16, 0.66, 0.95), 2.2)
	# White TOA megaphone horn
	var horn := PackedVector2Array([Vector2(x + 4, gy - 54), Vector2(x + 30, gy - 68), Vector2(x + 30, gy - 42)])
	draw_colored_polygon(horn, Color(0.96, 0.96, 0.98))
	draw_polyline(PackedVector2Array([horn[0], horn[1], horn[2], horn[0]]), ArtHelpers.INK, 2.0)
	draw_string(font, Vector2(x - 54, gy - 76), "MOTOR TOA", HORIZONTAL_ALIGNMENT_CENTER, 108, 12, Color(0.65, 0.95, 1.0))
	if lit:
		ArtHelpers.draw_glow_bulb(self, Vector2(x + 28, gy - 32), Color(1, 0.95, 0.6), 4.0, true)

func _draw_genset(x: float, gy: float, _lit: bool, font: Font) -> void:
	if x < -140 or x > size.x + 140: return
	var running := GameManager.genset_on and GameManager.genset_fuse_ok and GameManager.genset_fuel > 0.0
	var vib := sin(_anim_t * 45.0) * 2.5 if running else 0.0
	var gcol := Color(0.86, 0.24, 0.16)
	if GameManager.genset_tier == 2: gcol = Color(0.95, 0.68, 0.14)
	elif GameManager.genset_tier == 3: gcol = Color(0.16, 0.62, 0.88)

	ArtHelpers.draw_outlined_rect(self, Rect2(x - 56 + vib, gy - 74, 112, 68), gcol, 2.6)
	# Exhaust pipe + puff
	ArtHelpers.draw_outlined_rect(self, Rect2(x + 34 + vib, gy - 102, 12, 28), Color(0.25, 0.25, 0.28), 2.0)
	if running:
		var puff_y := gy - 112.0 - fmod(_anim_t * 38.0, 34.0)
		draw_circle(Vector2(x + 40, puff_y), 9.0, Color(0.85, 0.85, 0.9, 0.45))

	# Live Visual Fuel Column
	var f_frac := clampf(GameManager.genset_fuel / 100.0, 0.04, 1.0)
	ArtHelpers.draw_outlined_rect(self, Rect2(x - 42 + vib, gy - 62, 16, 46), Color(0.16, 0.16, 0.2), 1.8)
	draw_rect(Rect2(x - 40 + vib, gy - 18 - 42.0 * f_frac, 12, 42.0 * f_frac), Color(1.0, 0.72, 0.14))

	# Status LED
	var led_c := Color(0.25, 1.0, 0.45) if running else Color(1.0, 0.2, 0.18)
	ArtHelpers.draw_glow_bulb(self, Vector2(x + 28 + vib, gy - 58), led_c, 6.0, true)

	var st_txt := "GENSET %d%%" % int(GameManager.genset_fuel)
	if not GameManager.genset_fuse_ok: st_txt = "SEKRING PUTUS!"
	elif GameManager.genset_fuel <= 0.5: st_txt = "SOLAR HABIS!"
	ArtHelpers.draw_outlined_rect(self, Rect2(x - 66, gy - 134, 132, 26), Color(0.14, 0.1, 0.08, 0.9), 2.0, Color(1, 0.82, 0.3))
	draw_string(font, Vector2(x - 62, gy - 116), st_txt, HORIZONTAL_ALIGNMENT_CENTER, 124, 12, Color(1.0, 0.4, 0.35) if not running else Color(0.55, 1.0, 0.65))
