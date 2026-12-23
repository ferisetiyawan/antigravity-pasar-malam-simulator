class_name RideEntity
extends Node3D

## Stylized procedural 3D Indonesian Pasar Malam Ride / Stall
## Supports all 12 Tier 1-3 attractions, live Throttle (0-150% Overclock), Watt draw,
## Wear & Tear, Neon lighting, Blackout deflation, and Ragdoll Ejection comedy!

signal rider_ejected(ride: RideEntity, launch_pos: Vector3, launch_vel: Vector3, rider_archetype: String)
signal rider_finished(ride: RideEntity, exit_pos: Vector3, nausea_level: float, rider_archetype: String)

var ride_id := "odong_odong"
var plot_index := 0
var record_ref: Dictionary = {}
var info: Dictionary = {}

var durability := 100.0
var throttle := 0.70 # 0.0 (Off) .. 1.0 (Max Safe/Thrill) .. 1.5 (OVERCLOCK!)
var ticket_price := 5000

var riders_onboard: Array[String] = []
var cycle_progress := 0.0
var _anim_phase := 0.0
var _eject_check_timer := 0.0
var _saweran_timer := 0.0
var _spark_timer := 0.0

var _moving_pivot: Node3D
var _secondary_pivots: Array[Node3D] = []
var _balloon_root: Node3D
var _neon_mats: Array[StandardMaterial3D] = []
var _spark_mesh: MeshInstance3D
var _label_3d: Label3D

func setup(rec: Dictionary, world_pos: Vector3) -> void:
	record_ref = rec
	ride_id = String(rec.get("id", "odong_odong"))
	plot_index = int(rec.get("plot_index", 0))
	info = GameData.RIDES_CATALOG.get(ride_id, GameData.RIDES_CATALOG["odong_odong"])
	durability = float(rec.get("durability", 100.0))
	throttle = float(rec.get("throttle", 0.7))
	ticket_price = int(rec.get("ticket_price", int(info["base_price"])))
	global_position = world_pos
	_build_attraction_mesh()
	_build_common_ui_and_collision()

func _sync_record() -> void:
	record_ref["durability"] = durability
	record_ref["throttle"] = throttle
	record_ref["ticket_price"] = ticket_price

func _make_mat(col: Color, emissive: bool = false, emit_energy: float = 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.55
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_energy
		_neon_mats.append(m)
	return m

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, col: Color, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = _make_mat(col, emissive)
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, col: Color, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 12
	mi.mesh = cm
	mi.position = pos
	mi.material_override = _make_mat(col, emissive)
	parent.add_child(mi)
	return mi

func _build_attraction_mesh() -> void:
	var accent: Color = info["color"]
	# Ground pad
	_add_box(self, Vector3(5.4, 0.16, 5.4), Vector3(0, 0.08, 0), Color(0.24, 0.22, 0.28))

	match ride_id:
		"bianglala":
			# Twin A-frame legs
			var leg_l := _add_box(self, Vector3(0.32, 6.2, 0.32), Vector3(-1.4, 3.0, 0), Color(0.95, 0.78, 0.25))
			leg_l.rotation_degrees.z = -12
			var leg_r := _add_box(self, Vector3(0.32, 6.2, 0.32), Vector3(1.4, 3.0, 0), Color(0.95, 0.78, 0.25))
			leg_r.rotation_degrees.z = 12
			_moving_pivot = Node3D.new()
			_moving_pivot.position = Vector3(0, 5.2, 0)
			add_child(_moving_pivot)
			# Wheel spokes & neon ring
			for i in range(6):
				var ang := i * TAU / 6.0
				var spoke := _add_box(_moving_pivot, Vector3(0.14, 6.8, 0.14), Vector3.ZERO, Color(1.0, 0.85, 0.3), true)
				spoke.rotation.z = ang
				var g_pivot := Node3D.new()
				g_pivot.position = Vector3(cos(ang) * 3.3, sin(ang) * 3.3, 0)
				_moving_pivot.add_child(g_pivot)
				var g_col := Color.from_hsv(float(i) / 6.0, 0.85, 0.95)
				_add_box(g_pivot, Vector3(0.85, 0.75, 0.9), Vector3(0, -0.35, 0), g_col, true)
				_secondary_pivots.append(g_pivot)
			_add_cyl(_moving_pivot, 0.45, 0.45, 0.9, Vector3.ZERO, accent, true).rotation_degrees.x = 90

		"kora_kora":
			# Heavy A-frame gantry
			_add_box(self, Vector3(0.38, 6.2, 0.38), Vector3(-1.6, 3.0, -1.3), Color(0.85, 0.65, 0.2))
			_add_box(self, Vector3(0.38, 6.2, 0.38), Vector3(1.6, 3.0, -1.3), Color(0.85, 0.65, 0.2))
			_add_box(self, Vector3(0.38, 6.2, 0.38), Vector3(-1.6, 3.0, 1.3), Color(0.85, 0.65, 0.2))
			_add_box(self, Vector3(0.38, 6.2, 0.38), Vector3(1.6, 3.0, 1.3), Color(0.85, 0.65, 0.2))
			_add_box(self, Vector3(3.8, 0.35, 3.0), Vector3(0, 5.9, 0), accent, true)
			_moving_pivot = Node3D.new()
			_moving_pivot.position = Vector3(0, 5.7, 0)
			add_child(_moving_pivot)
			# Pendulum arms + Pirate ship hull
			_add_box(_moving_pivot, Vector3(0.22, 4.3, 0.22), Vector3(-1.0, -2.15, 0), Color(0.9, 0.85, 0.7))
			_add_box(_moving_pivot, Vector3(0.22, 4.3, 0.22), Vector3(1.0, -2.15, 0), Color(0.9, 0.85, 0.7))
			_add_box(_moving_pivot, Vector3(4.6, 0.95, 1.45), Vector3(0, -4.1, 0), Color(0.55, 0.2, 0.12))
			_add_box(_moving_pivot, Vector3(4.8, 0.22, 1.55), Vector3(0, -3.6, 0), Color(1.0, 0.85, 0.2), true)
			# Dragon prow & stern
			var prow := _add_box(_moving_pivot, Vector3(0.75, 1.2, 0.8), Vector3(2.4, -3.4, 0), accent, true)
			prow.rotation_degrees.z = -28
			var stern := _add_box(_moving_pivot, Vector3(0.75, 1.2, 0.8), Vector3(-2.4, -3.4, 0), accent, true)
			stern.rotation_degrees.z = 28

		"tong_setan":
			# Giant slatted wooden Wall of Death barrel
			for i in range(16):
				var ang := i * TAU / 16.0
				var slat := _add_box(self, Vector3(0.95, 3.3, 0.16), Vector3(cos(ang) * 2.35, 1.75, sin(ang) * 2.35), Color(0.58, 0.36, 0.18))
				slat.rotation.y = -ang + PI * 0.5
			# Neon Rim Banner
			_add_cyl(self, 2.55, 2.55, 0.35, Vector3(0, 3.5, 0), accent, true)
			# Circling Joki Stunt Motorbike inside barrel
			_moving_pivot = Node3D.new()
			_moving_pivot.position = Vector3(0, 2.1, 0)
			add_child(_moving_pivot)
			var bike := Node3D.new()
			bike.position = Vector3(1.85, 0, 0)
			bike.rotation_degrees.z = 72
			_moving_pivot.add_child(bike)
			_add_box(bike, Vector3(0.42, 0.55, 1.25), Vector3.ZERO, Color(0.98, 0.2, 0.16), true)
			_add_box(bike, Vector3(0.4, 0.7, 0.4), Vector3(0, 0.65, 0), Color(1.0, 0.9, 0.25))

		"komedi_putar":
			_add_cyl(self, 0.45, 0.55, 3.4, Vector3(0, 1.8, 0), Color(1.0, 0.85, 0.25), true)
			_add_cyl(self, 0.15, 2.7, 1.35, Vector3(0, 3.8, 0), accent, true)
			_moving_pivot = Node3D.new()
			_moving_pivot.position = Vector3(0, 0.25, 0)
			add_child(_moving_pivot)
			_add_cyl(_moving_pivot, 2.35, 2.4, 0.22, Vector3.ZERO, Color(0.92, 0.32, 0.58))
			for i in range(6):
				var ang := i * TAU / 6.0
				var hp := Node3D.new()
				hp.position = Vector3(cos(ang) * 1.75, 0.8, sin(ang) * 1.75)
				_moving_pivot.add_child(hp)
				_add_cyl(hp, 0.06, 0.06, 2.5, Vector3(0, 0.5, 0), Color(1.0, 0.9, 0.4))
				var h_col := Color.from_hsv(float(i) / 6.0, 0.75, 0.98)
				_add_box(hp, Vector3(0.45, 0.55, 0.95), Vector3.ZERO, h_col)
				_secondary_pivots.append(hp)

		"rumah_hantu":
			_add_box(self, Vector3(4.6, 3.2, 4.2), Vector3(0, 1.7, 0), Color(0.16, 0.09, 0.24))
			_add_box(self, Vector3(4.8, 0.35, 4.4), Vector3(0, 3.4, 0), accent, true)
			# Spooky door arch
			_add_box(self, Vector3(1.6, 2.2, 0.25), Vector3(0, 1.15, 2.1), Color(0.05, 0.03, 0.08))
			# Bobbing Pocong mascot outside entrance
			_moving_pivot = Node3D.new()
			_moving_pivot.position = Vector3(1.35, 0.95, 2.35)
			add_child(_moving_pivot)
			_add_cyl(_moving_pivot, 0.22, 0.28, 1.45, Vector3.ZERO, Color(0.92, 0.98, 0.92), true)
			_add_box(_moving_pivot, Vector3(0.32, 0.28, 0.32), Vector3(0, 0.92, 0), Color(0.3, 1.0, 0.4), true)

		"istana_balon":
			_balloon_root = Node3D.new()
			add_child(_balloon_root)
			_add_box(_balloon_root, Vector3(4.2, 0.7, 4.2), Vector3(0, 0.45, 0), Color(1.0, 0.82, 0.16))
			_add_box(_balloon_root, Vector3(0.85, 2.8, 0.85), Vector3(-1.7, 1.5, -1.7), Color(1.0, 0.24, 0.45), true)
			_add_box(_balloon_root, Vector3(0.85, 2.8, 0.85), Vector3(1.7, 1.5, -1.7), Color(0.18, 0.78, 1.0), true)
			_add_box(_balloon_root, Vector3(0.85, 2.8, 0.85), Vector3(-1.7, 1.5, 1.7), Color(0.28, 0.92, 0.42), true)
			_add_box(_balloon_root, Vector3(0.85, 2.8, 0.85), Vector3(1.7, 1.5, 1.7), Color(0.92, 0.35, 1.0), true)

		"ombak_banyu":
			_add_cyl(self, 0.6, 0.8, 1.2, Vector3(0, 0.7, 0), Color(0.88, 0.72, 0.22))
			_moving_pivot = Node3D.new()
			_moving_pivot.position = Vector3(0, 1.35, 0)
			add_child(_moving_pivot)
			_add_cyl(_moving_pivot, 2.5, 2.5, 0.25, Vector3.ZERO, accent, true)
			for i in range(6):
				var ang := i * TAU / 6.0
				_add_box(_moving_pivot, Vector3(0.75, 0.6, 0.75), Vector3(cos(ang) * 1.9, 0.45, sin(ang) * 1.9), Color.from_hsv(float(i) / 6.0, 0.85, 0.95))

		"pancing_bebek":
			_add_cyl(self, 2.1, 2.2, 0.85, Vector3(0, 0.5, 0), Color(0.12, 0.58, 0.92), true)
			_moving_pivot = Node3D.new()
			_moving_pivot.position = Vector3(0, 0.96, 0)
			add_child(_moving_pivot)
			for i in range(6):
				var ang := i * TAU / 6.0
				_add_box(_moving_pivot, Vector3(0.32, 0.26, 0.42), Vector3(cos(ang) * 1.35, 0, sin(ang) * 1.35), Color(1.0, 0.9, 0.14), true)

		"odong_odong":
			_add_cyl(self, 0.3, 0.4, 2.5, Vector3(0, 1.35, 0), Color(1.0, 0.82, 0.2))
			_add_cyl(self, 0.15, 2.2, 0.85, Vector3(0, 2.8, 0), accent, true)
			_moving_pivot = Node3D.new()
			_moving_pivot.position = Vector3(0, 0.55, 0)
			add_child(_moving_pivot)
			for i in range(4):
				var ang := i * TAU / 4.0
				var c_col := Color.from_hsv(float(i) / 4.0, 0.85, 0.98)
				_add_box(_moving_pivot, Vector3(0.7, 0.5, 1.0), Vector3(cos(ang) * 1.65, 0, sin(ang) * 1.65), c_col, true)

		_:
			# Indonesian Gerobak / Booth (Lempar Gelang, Telur Gulung, Arumanis)
			_add_box(self, Vector3(3.2, 1.25, 1.8), Vector3(0, 0.72, 0), Color(0.62, 0.38, 0.18))
			_add_box(self, Vector3(3.4, 0.25, 2.0), Vector3(0, 1.4, 0), accent, true)
			_add_box(self, Vector3(0.14, 1.5, 0.14), Vector3(-1.5, 2.15, -0.8), Color(0.85, 0.85, 0.9))
			_add_box(self, Vector3(0.14, 1.5, 0.14), Vector3(1.5, 2.15, -0.8), Color(0.85, 0.85, 0.9))
			_add_box(self, Vector3(0.14, 1.5, 0.14), Vector3(-1.5, 2.15, 0.8), Color(0.85, 0.85, 0.9))
			_add_box(self, Vector3(0.14, 1.5, 0.14), Vector3(1.5, 2.15, 0.8), Color(0.85, 0.85, 0.9))
			_add_box(self, Vector3(3.8, 0.28, 2.5), Vector3(0, 2.95, 0), accent, true)

func _build_common_ui_and_collision() -> void:
	# Overclock spark flash sphere
	_spark_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.55
	_spark_mesh.mesh = sm
	_spark_mesh.position = Vector3(0, 2.3, 0)
	var spmat := StandardMaterial3D.new()
	spmat.albedo_color = Color(1.0, 0.45, 0.1)
	spmat.emission_enabled = true
	spmat.emission = Color(1.0, 0.65, 0.15)
	spmat.emission_energy_multiplier = 4.0
	_spark_mesh.material_override = spmat
	_spark_mesh.visible = false
	add_child(_spark_mesh)

	# Simple cylinder collision
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 2.3
	cyl.height = 3.2
	cs.shape = cyl
	cs.position.y = 1.6
	sb.add_child(cs)
	add_child(sb)

	# Floating 3D Sign
	_label_3d = Label3D.new()
	_label_3d.position = Vector3(0, 4.4 if ride_id in ["bianglala", "kora_kora"] else 3.85, 0)
	_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_3d.font_size = 40
	_label_3d.outline_size = 8
	_label_3d.pixel_size = 0.0085
	add_child(_label_3d)

func is_operational() -> bool:
	if durability <= 2.0:
		return false
	if GameManager.is_blackout or not GameManager.genset_on:
		return false
	if ride_id == "tong_setan" and not GameManager.has_staff("joki"):
		return false
	return throttle > 0.05

func get_current_watt_draw() -> int:
	if durability <= 2.0 or throttle <= 0.05:
		return 0
	if GameManager.current_phase == GameManager.Phase.DAYTIME and not GameManager.genset_on:
		return 0
	var base_w: float = float(info["watt"])
	var mult := 1.0 + maxf(0.0, throttle - 1.0) * 0.85
	return int(base_w * mult)

func get_queue_position() -> Vector3:
	return global_position + Vector3(0, 0, 3.6)

func can_board() -> bool:
	if not is_operational():
		return false
	return riders_onboard.size() < int(info["capacity"])

func board_rider(archetype: String, custom_paid_price: int = -1) -> int:
	var paid := custom_paid_price if custom_paid_price >= 0 else ticket_price
	if GameManager.ticket_rolls > 0:
		GameManager.ticket_rolls -= 1
	riders_onboard.append(archetype)
	var cat := "food_income" if String(info["category"]) == "food" else "ticket_income"
	GameManager.add_income(paid, cat)
	GameManager.daily_stats["visitors_served"] = int(GameManager.daily_stats["visitors_served"]) + 1
	# Pasangan Bucin romantic bonus on Bianglala / Arumanis / Rumah Hantu
	if archetype == "bucin" and ride_id in ["bianglala", "arumanis", "rumah_hantu"]:
		GameManager.add_income(15000, "tip_income")
	SoundFX.play("coin", 0.08, -9.0)
	return paid

func set_throttle(new_val: float) -> void:
	throttle = clampf(new_val, 0.0, 1.5)
	_sync_record()

func set_ticket_price(new_price: int) -> void:
	ticket_price = clampi(new_price, 2000, 100000)
	_sync_record()

func repair_ride() -> void:
	var amount := 55.0 if GameManager.has_upgrade("impact_wrench") else 28.0
	durability = minf(100.0, durability + amount)
	_sync_record()
	SoundFX.play("wrench")
	GameManager.active_tool = GameData.ToolType.WRENCH
	GameManager.show_toast("%s diservis! Kondisi: %d%%" % [String(info["name"]), int(durability)], Color(0.4, 1.0, 0.6))

func sabotage_overclock() -> void:
	if not bool(info.get("has_throttle", false)):
		return
	throttle = 1.5
	_sync_record()
	SoundFX.play("alert")
	GameManager.show_toast("BOCIL SABOTASE! %s di-OVERCLOCK 150%%!" % String(info["name"]), Color(1.0, 0.22, 0.22))

func _process(delta: float) -> void:
	if GameManager.is_paused:
		return

	# Lighting state (Off in Blackout, Dim in Day, Glowing at Night)
	var lights_on := (GameManager.current_phase == GameManager.Phase.NIGHTTIME or GameManager.current_phase == GameManager.Phase.TWILIGHT) and not GameManager.is_blackout and GameManager.genset_on
	var flicker := 1.0
	if lights_on and GameManager.current_watt_load > int(GameManager.get_generator_info()["max_watt"]) * 0.9:
		flicker = 0.35 if int(Time.get_ticks_msec() / 90) % 2 == 0 else 1.25
	var energy := (1.85 * flicker) if lights_on else 0.08
	for nm in _neon_mats:
		nm.emission_energy_multiplier = energy

	# Istana Balon deflates comically during Blackout!
	if _balloon_root:
		var target_y := 1.0 if is_operational() else 0.16
		_balloon_root.scale.y = lerpf(_balloon_root.scale.y, target_y, delta * 2.5)

	# Passive Technician auto-repair
	if GameManager.has_staff("technician") and durability < 95.0:
		durability = minf(100.0, durability + delta * 1.4)

	# Active ride motion & simulation
	var running := is_operational()
	if running:
		var speed_factor := throttle * (1.8 if throttle > 1.0 else 1.0)
		_anim_phase += delta * (2.2 * speed_factor)
		_animate_parts(delta, speed_factor)

		# Wear & tear during Nighttime or active load
		var base_wear: float = float(info["wear_rate"])
		var oc_mult := 1.0 + 4.5 * pow(maxf(0.0, throttle - 1.0), 2.0)
		if GameManager.current_phase == GameManager.Phase.NIGHTTIME:
			durability = maxf(0.0, durability - base_wear * oc_mult * delta * 0.65)
			if durability <= 1.0:
				SoundFX.play("blackout", 0.1, -6.0)
				GameManager.show_toast("%s MOGOK! Perbaiki dengan Kunci Inggris!" % String(info["name"]), Color(1.0, 0.3, 0.25))

		# Sparks when Overclocked or Low Durability
		if throttle > 1.12 or durability < 25.0:
			_spark_timer += delta
			_spark_mesh.visible = fmod(_spark_timer, 0.24) < 0.12
		else:
			_spark_mesh.visible = false

		# Tong Setan Saweran cash shower when running with Joki!
		if ride_id == "tong_setan" and riders_onboard.size() > 0:
			_saweran_timer += delta
			if _saweran_timer >= 4.5:
				_saweran_timer = 0.0
				var sawer := int(randi_range(15000, 45000) * throttle)
				GameManager.add_income(sawer, "tip_income")
				SoundFX.play("coin", 0.12, -8.0)

		# Ride Cycle & Ejection Checks
		if riders_onboard.size() > 0:
			var cycle_t: float = float(info["cycle_time"]) / maxf(0.45, throttle)
			cycle_progress += delta
			# Overclock / Low Durability Ragdoll Ejection!
			if bool(info.get("has_throttle", false)) and (throttle > 1.15 or durability < 22.0):
				_eject_check_timer += delta
				if _eject_check_timer >= 2.2:
					_eject_check_timer = 0.0
					var chance := 0.32 + maxf(0.0, throttle - 1.15) * 1.15
					if randf() < chance and riders_onboard.size() > 0:
						var victim: String = str(riders_onboard.pop_back())
						var ang := randf() * TAU
						var launch_vel := Vector3(cos(ang) * 11.5, randf_range(8.5, 13.0), sin(ang) * 11.5)
						rider_ejected.emit(self, global_position + Vector3(0, 3.2, 0), launch_vel, victim)
						GameManager.adjust_reputation(-0.08)
						GameManager.add_viral_clout(45, {
							"ride": String(info["name"]),
							"victim": victim,
							"reason": "TERLEMPAR DARI %s (TUAS %d%%)!" % [String(info["name"]).to_upper(), int(throttle * 100)],
						})

			if cycle_progress >= cycle_t:
				cycle_progress = 0.0
				_unload_riders()
	else:
		_spark_mesh.visible = false

	_update_label()
	_sync_record()

func _animate_parts(delta: float, speed_factor: float) -> void:
	if not _moving_pivot:
		return
	match ride_id:
		"bianglala":
			_moving_pivot.rotation.z += delta * 0.95 * speed_factor
			for gp in _secondary_pivots:
				if throttle > 1.15:
					gp.rotation.z += delta * 6.5
				else:
					gp.rotation.z = -_moving_pivot.rotation.z
		"kora_kora":
			var swing_amp := deg_to_rad(clampf(42.0 * throttle * (1.35 if throttle > 1.0 else 1.0), 15.0, 128.0))
			_moving_pivot.rotation.z = sin(_anim_phase * 1.15) * swing_amp
		"tong_setan":
			_moving_pivot.rotation.y += delta * 4.8 * speed_factor
		"komedi_putar":
			_moving_pivot.rotation.y += delta * 1.45 * speed_factor
			for i in range(_secondary_pivots.size()):
				_secondary_pivots[i].position.y = 0.8 + sin(_anim_phase * 2.0 + float(i)) * 0.25
		"ombak_banyu":
			_moving_pivot.rotation.y += delta * 1.8 * speed_factor
			_moving_pivot.rotation.x = sin(_anim_phase * 1.5) * 0.25 * throttle
		"rumah_hantu":
			_moving_pivot.position.y = 0.95 + absf(sin(_anim_phase * 2.0)) * 0.45
		_:
			_moving_pivot.rotation.y += delta * 1.6 * speed_factor

func _unload_riders() -> void:
	var nausea_base: float = float(info["nausea"])
	var nausea_out := clampf(nausea_base * pow(maxf(0.4, throttle), 1.8), 0.0, 1.5)
	for arch in riders_onboard:
		var exit_pos := global_position + Vector3(randf_range(-2.2, 2.2), 0.1, 3.5)
		rider_finished.emit(self, exit_pos, nausea_out, arch)
	riders_onboard.clear()

func _update_label() -> void:
	var state_txt := ""
	if ride_id == "tong_setan" and not GameManager.has_staff("joki"):
		state_txt = "BUTUH JOKI!"
	elif durability <= 2.0:
		state_txt = "RUSAK! SERVIS!"
	elif GameManager.is_blackout or not GameManager.genset_on:
		state_txt = "MATI LISTRIK"
	elif throttle > 1.05:
		state_txt = "OVERCLOCK %d%%!!" % int(throttle * 100)
	elif throttle <= 0.05:
		state_txt = "OFF"
	else:
		state_txt = "ON %d%% | Naik: %d/%d" % [int(throttle * 100), riders_onboard.size(), int(info["capacity"])]

	_label_3d.text = "%s\n%s | Kondisi %d%% | %s" % [
		String(info["name"]),
		state_txt,
		int(durability),
		GameData.format_rp(ticket_price),
	]
	if durability < 30.0 or throttle > 1.1:
		_label_3d.modulate = Color(1.0, 0.3, 0.25)
	elif not is_operational():
		_label_3d.modulate = Color(0.75, 0.75, 0.8)
	else:
		_label_3d.modulate = Color(1.0, 0.96, 0.82)

func get_interaction_prompt() -> String:
	if GameManager.active_tool == GameData.ToolType.WRENCH and durability < 98.0:
		return "Servis %s (%d%%)" % [String(info["name"]), int(durability)]
	return "Atur %s (Tuas %d%%)" % [String(info["name"]), int(throttle * 100)]
