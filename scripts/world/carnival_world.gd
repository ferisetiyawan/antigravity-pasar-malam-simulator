class_name CarnivalWorld
extends Node3D

## Master 3D Pasar Malam Environment, Plot Grid, Lighting Director,
## Interactive Stations (Pertamini, Pak RT, Motor TOA), NPC Spawner & Event Engine.

signal ride_panel_requested(ride: RideEntity)

const PLOT_POSITIONS := [
	Vector3(-9.0, 0, 5.0),
	Vector3(9.0, 0, 5.0),
	Vector3(-9.0, 0, -4.0),
	Vector3(9.0, 0, -4.0),
	Vector3(0.0, 0, -12.0),
	Vector3(-15.0, 0, -11.0),
	Vector3(15.0, 0, -11.0),
	Vector3(-16.0, 0, 1.0),
	Vector3(16.0, 0, 1.0),
	Vector3(-14.0, 0, -18.0),
	Vector3(14.0, 0, -18.0),
	Vector3(0.0, 0, -19.0),
]

const GATE_POS := Vector3(0.0, 0.0, 21.0)
const PERTAMINI_POS := Vector3(11.5, 0.0, 16.0)
const PAK_RT_POS := Vector3(-12.5, 0.0, 16.5)
const TOA_MOTOR_POS := Vector3(5.5, 0.0, 16.5)

var player: PlayerController
var generator: GeneratorUnit
var rides: Array[RideEntity] = []
var npcs: Array[NpcAgent] = []
var hazards: Array[HazardProp] = []

var _world_env: WorldEnvironment
var _env: Environment
var _sun_light: DirectionalLight3D
var _ground_mat: StandardMaterial3D
var _bulb_mats: Array[StandardMaterial3D] = []
var _gapura_label: Label3D
var _rain_nodes: Array[MeshInstance3D] = []
var _rain_container: Node3D

var _spawn_timer := 0.0
var _event_timer := 26.0
var _cleaner_timer := 0.0
var _slip_check_timer := 0.0

func _ready() -> void:
	_setup_environment_and_lights()
	_build_ground_and_scenery()
	_build_interactive_stations()

	player = PlayerController.new()
	player.position = Vector3(0, 0.2, 14.0)
	add_child(player)

	generator = GeneratorUnit.new()
	generator.position = Vector3(-9.0, 0, 14.5)
	add_child(generator)

	_spawn_all_owned_rides()
	_build_rain_visuals()

	GameManager.ride_built.connect(_on_ride_built)
	GameManager.venue_upgraded.connect(_on_venue_upgraded)
	GameManager.phase_changed.connect(_on_phase_changed)
	GameManager.weather_changed.connect(_on_weather_changed)
	GameManager.blackout_changed.connect(_on_blackout_changed)
	_apply_venue_style()

func _setup_environment_and_lights() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.45, 0.72, 0.96)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.75, 0.82, 0.92)
	_env.ambient_light_energy = 0.85
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.55, 0.72, 0.88)
	_env.fog_density = 0.008

	_world_env = WorldEnvironment.new()
	_world_env.environment = _env
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-52, -32, 0)
	_sun_light.light_energy = 1.25
	_sun_light.shadow_enabled = true
	add_child(_sun_light)

func _build_ground_and_scenery() -> void:
	# Main walkable floor with static collider
	var ground := StaticBody3D.new()
	var gm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(56, 56)
	gm.mesh = pm
	_ground_mat = StandardMaterial3D.new()
	_ground_mat.albedo_color = Color(0.24, 0.31, 0.17)
	_ground_mat.roughness = 0.95
	gm.material_override = _ground_mat
	ground.add_child(gm)

	var gc := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(56, 1.0, 56)
	gc.shape = box
	gc.position.y = -0.5
	ground.add_child(gc)
	add_child(ground)

	# Central walkway carpet / dirt path
	var path_mi := MeshInstance3D.new()
	var path_box := BoxMesh.new()
	path_box.size = Vector3(5.2, 0.04, 38.0)
	path_mi.mesh = path_box
	path_mi.position = Vector3(0, 0.02, 2.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.36, 0.28, 0.2)
	path_mi.material_override = pmat
	add_child(path_mi)

	# Entrance Gapura Arch ("PASAR MALAM")
	var g_root := Node3D.new()
	g_root.position = GATE_POS
	add_child(g_root)
	_make_pillar(g_root, Vector3(-3.6, 2.4, 0), Vector3(0.55, 4.8, 0.55), Color(0.95, 0.3, 0.2))
	_make_pillar(g_root, Vector3(3.6, 2.4, 0), Vector3(0.55, 4.8, 0.55), Color(0.95, 0.3, 0.2))
	var top_bar := _make_pillar(g_root, Vector3(0, 4.6, 0), Vector3(8.2, 0.9, 0.65), Color(1.0, 0.78, 0.18), true)
	top_bar.name = "GapuraBanner"

	_gapura_label = Label3D.new()
	_gapura_label.position = Vector3(0, 5.5, 0)
	_gapura_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_gapura_label.text = "PASAR MALAM DESA"
	_gapura_label.font_size = 56
	_gapura_label.outline_size = 10
	_gapura_label.pixel_size = 0.011
	_gapura_label.modulate = Color(1.0, 0.92, 0.35)
	g_root.add_child(_gapura_label)

	# Perimeter Poles & Festive Overhead Fairy Light Strings (Lampu Hias Warna-Warni)
	var pole_coords := [
		Vector3(-19, 0, 18), Vector3(19, 0, 18),
		Vector3(-19, 0, 2), Vector3(19, 0, 2),
		Vector3(-19, 0, -14), Vector3(19, 0, -14),
		Vector3(-6, 0, 18), Vector3(6, 0, 18),
		Vector3(-6, 0, -14), Vector3(6, 0, -14),
	]
	for pc in pole_coords:
		_make_pillar(self, pc + Vector3(0, 2.5, 0), Vector3(0.2, 5.0, 0.2), Color(0.45, 0.32, 0.18))

	# Cross-plaza glowing bulb rows
	var bulb_colors := [
		Color(1.0, 0.2, 0.45),
		Color(1.0, 0.85, 0.15),
		Color(0.15, 0.9, 1.0),
		Color(0.35, 1.0, 0.45),
		Color(1.0, 0.45, 0.12),
	]
	for z_row in [-12.0, -3.0, 6.0, 15.0]:
		for i in range(9):
			var x_pos := lerpf(-16.0, 16.0, float(i) / 8.0)
			var sag := -sin((float(i) / 8.0) * PI) * 0.75
			var b := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.22
			sp.radial_segments = 8
			sp.rings = 4
			b.mesh = sp
			b.position = Vector3(x_pos, 5.1 + sag, z_row)
			var bm := StandardMaterial3D.new()
			var col: Color = bulb_colors[(i + int(absf(z_row))) % bulb_colors.size()]
			bm.albedo_color = col
			bm.emission_enabled = true
			bm.emission = col
			bm.emission_energy_multiplier = 2.4
			b.material_override = bm
			_bulb_mats.append(bm)
			add_child(b)

	# Stylized Village Trees around perimeter
	for ang_i in range(14):
		var a := float(ang_i) * TAU / 14.0
		var r := 24.5
		var tp := Vector3(cos(a) * r, 0, sin(a) * r)
		if tp.z > 18.0 and absf(tp.x) < 7.0:
			continue
		_make_pillar(self, tp + Vector3(0, 1.6, 0), Vector3(0.55, 3.2, 0.55), Color(0.36, 0.22, 0.12))
		_make_pillar(self, tp + Vector3(0, 3.9, 0), Vector3(2.8, 2.3, 2.8), Color(0.14, 0.42, 0.18))

func _make_pillar(parent: Node3D, pos: Vector3, sz: Vector3, col: Color, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.6
		_bulb_mats.append(m)
	mi.material_override = m
	parent.add_child(mi)
	return mi

func _build_interactive_stations() -> void:
	# 1. Pertamini Fuel Depot
	var p_root := Node3D.new()
	p_root.position = PERTAMINI_POS
	add_child(p_root)
	_make_pillar(p_root, Vector3(0, 1.1, 0), Vector3(1.5, 2.2, 1.2), Color(0.92, 0.18, 0.14), true)
	_make_pillar(p_root, Vector3(0, 2.5, 0), Vector3(2.4, 0.35, 1.8), Color(0.14, 0.48, 0.92))
	_add_station_label(p_root, Vector3(0, 3.3, 0), "PERTAMINI SOLAR\n(Rp 15.000 / Jeriken)", Color(1.0, 0.72, 0.25))

	# 2. Pos Pak RT (Permits)
	var rt_root := Node3D.new()
	rt_root.position = PAK_RT_POS
	add_child(rt_root)
	_make_pillar(rt_root, Vector3(0, 1.0, 0), Vector3(2.2, 2.0, 1.6), Color(0.24, 0.56, 0.34))
	_make_pillar(rt_root, Vector3(0, 2.35, 0), Vector3(2.7, 0.4, 2.1), Color(0.68, 0.26, 0.16))
	_add_station_label(rt_root, Vector3(0, 3.15, 0), "POS PAK RT\n(Perpanjang Izin)", Color(0.55, 1.0, 0.65))

	# 3. Motor TOA Woro-Woro
	var toa_root := Node3D.new()
	toa_root.position = TOA_MOTOR_POS
	add_child(toa_root)
	_make_pillar(toa_root, Vector3(0, 0.65, 0), Vector3(0.65, 0.75, 1.8), Color(0.18, 0.68, 0.96))
	_make_pillar(toa_root, Vector3(0, 1.45, -0.3), Vector3(0.45, 0.45, 0.6), Color(0.96, 0.96, 0.98), true)
	_add_station_label(toa_root, Vector3(0, 2.4, 0), "MOTOR TOA PROMO\n(Siang: +Hype Malam)", Color(0.45, 0.92, 1.0))

func _add_station_label(parent: Node3D, pos: Vector3, txt: String, col: Color) -> void:
	var lbl := Label3D.new()
	lbl.position = pos
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.text = txt
	lbl.font_size = 38
	lbl.outline_size = 8
	lbl.pixel_size = 0.008
	lbl.modulate = col
	parent.add_child(lbl)

func _build_rain_visuals() -> void:
	_rain_container = Node3D.new()
	_rain_container.visible = false
	add_child(_rain_container)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.7, 0.85, 1.0, 0.65)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(40):
		var drop := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.04, 1.2, 0.04)
		drop.mesh = bm
		drop.material_override = rm
		drop.position = Vector3(randf_range(-16, 16), randf_range(2, 14), randf_range(-16, 16))
		_rain_container.add_child(drop)
		_rain_nodes.append(drop)

func _spawn_all_owned_rides() -> void:
	for r in rides:
		if is_instance_valid(r):
			r.queue_free()
	rides.clear()
	for rec in GameManager.built_rides:
		_spawn_ride_from_record(rec)

func _spawn_ride_from_record(rec: Dictionary) -> void:
	var idx := clampi(int(rec.get("plot_index", 0)), 0, PLOT_POSITIONS.size() - 1)
	var ride := RideEntity.new()
	add_child(ride)
	ride.setup(rec, PLOT_POSITIONS[idx])
	ride.rider_ejected.connect(_on_rider_ejected)
	ride.rider_finished.connect(_on_rider_finished)
	rides.append(ride)

func _on_ride_built(rec: Dictionary) -> void:
	_spawn_ride_from_record(rec)

func _on_venue_upgraded(_new_tier: int) -> void:
	_apply_venue_style()

func _apply_venue_style() -> void:
	var v_info := GameManager.get_venue_info()
	_ground_mat.albedo_color = v_info["ground_color"]
	_gapura_label.text = String(v_info["name"]).to_upper()
	_gapura_label.modulate = v_info["accent_color"]

func _on_phase_changed(new_phase: int) -> void:
	if new_phase == GameManager.Phase.DAYTIME:
		# Clear leftover NPCs from previous night
		for n in npcs:
			if is_instance_valid(n):
				n.queue_free()
		npcs.clear()
		# Spawn 2 morning trash props for groundskeeping feel
		for i in range(2):
			_spawn_hazard(HazardProp.Kind.TRASH, Vector3(randf_range(-10, 10), 0, randf_range(-6, 12)))
	elif new_phase == GameManager.Phase.NIGHTTIME:
		_event_timer = randf_range(20.0, 32.0)

func _on_weather_changed(raining: bool) -> void:
	_rain_container.visible = raining

func _on_blackout_changed(_active: bool) -> void:
	pass

func _process(delta: float) -> void:
	if GameManager.is_paused:
		return

	_update_day_night_lighting(delta)
	_update_watt_load()
	_update_rain(delta)
	_update_flashlight_copet_stun()

	# Clean up freed references
	npcs = npcs.filter(func(x): return is_instance_valid(x))
	hazards = hazards.filter(func(x): return is_instance_valid(x))

	# Staff OB auto-cleaning
	if GameManager.has_staff("cleaner") and hazards.size() > 0:
		_cleaner_timer += delta
		if _cleaner_timer >= 6.0:
			_cleaner_timer = 0.0
			var h: HazardProp = hazards[0]
			if is_instance_valid(h):
				h.clean_up()

	# Nighttime NPC Spawning, Events & Vomit Slip Physics
	if GameManager.current_phase == GameManager.Phase.NIGHTTIME:
		_update_npc_spawning(delta)
		_update_random_events(delta)
		_check_vomit_slips(delta)

func _update_day_night_lighting(delta: float) -> void:
	var h := GameManager.time_hours
	var bg_col := Color(0.45, 0.72, 0.96)
	var amb_col := Color(0.75, 0.82, 0.92)
	var amb_e := 0.9
	var sun_e := 1.25
	var sun_col := Color(1.0, 0.96, 0.86)
	var bulbs_on := false

	if GameManager.is_blackout and (GameManager.current_phase == GameManager.Phase.NIGHTTIME or GameManager.current_phase == GameManager.Phase.TWILIGHT):
		bg_col = Color(0.02, 0.02, 0.05)
		amb_col = Color(0.06, 0.06, 0.14)
		amb_e = 0.22
		sun_e = 0.08
		bulbs_on = false
	elif h < 15.5:
		# Daytime bright
		bg_col = Color(0.45, 0.74, 0.96)
		amb_col = Color(0.82, 0.86, 0.92)
		amb_e = 0.95
		sun_e = 1.25
		bulbs_on = false
	elif h < 17.2:
		# Warm Indonesian Magrib Twilight
		var t := clampf((h - 15.5) / 1.7, 0.0, 1.0)
		bg_col = Color(0.45, 0.74, 0.96).lerp(Color(0.32, 0.15, 0.34), t)
		amb_col = Color(0.82, 0.86, 0.92).lerp(Color(0.95, 0.52, 0.32), t)
		sun_col = Color(1.0, 0.96, 0.86).lerp(Color(1.0, 0.45, 0.2), t)
		amb_e = lerpf(0.95, 0.55, t)
		sun_e = lerpf(1.25, 0.55, t)
		bulbs_on = t > 0.45 and GameManager.genset_on
	else:
		# Vibrant Neon Pasar Malam Night
		bg_col = Color(0.06, 0.05, 0.15)
		amb_col = Color(0.35, 0.26, 0.52)
		sun_col = Color(0.55, 0.65, 1.0)
		amb_e = 0.52
		sun_e = 0.35
		bulbs_on = GameManager.genset_on and not GameManager.is_blackout

	if GameManager.is_raining:
		bg_col = bg_col.darkened(0.35)
		amb_e *= 0.8

	_env.background_color = _env.background_color.lerp(bg_col, delta * 3.0)
	_env.fog_light_color = _env.background_color
	_env.ambient_light_color = _env.ambient_light_color.lerp(amb_col, delta * 3.0)
	_env.ambient_light_energy = lerpf(_env.ambient_light_energy, amb_e, delta * 3.0)
	_sun_light.light_color = _sun_light.light_color.lerp(sun_col, delta * 3.0)
	_sun_light.light_energy = lerpf(_sun_light.light_energy, sun_e, delta * 3.0)

	var bulb_energy := 2.4 if bulbs_on else 0.05
	if bulbs_on and GameManager.current_watt_load > int(GameManager.get_generator_info()["max_watt"]) * 0.9:
		bulb_energy = 0.4 if int(Time.get_ticks_msec() / 85) % 2 == 0 else 2.6
	for bm in _bulb_mats:
		bm.emission_energy_multiplier = bulb_energy

func _update_watt_load() -> void:
	var total := 0
	if GameManager.genset_on and not GameManager.is_blackout:
		total += 120 # Venue fairy lights base draw
		for r in rides:
			if is_instance_valid(r):
				total += r.get_current_watt_draw()
	GameManager.current_watt_load = total

func _update_rain(delta: float) -> void:
	if not _rain_container.visible:
		return
	_rain_container.global_position = Vector3(player.global_position.x, 0, player.global_position.z)
	for drop in _rain_nodes:
		drop.position.y -= delta * 24.0
		if drop.position.y < 0.4:
			drop.position.y = randf_range(10.0, 15.0)

func _update_flashlight_copet_stun() -> void:
	if not GameManager.flashlight_on:
		return
	var fwd := player.get_look_forward()
	var max_r := 18.0 if GameManager.has_upgrade("super_senter") else 12.0
	for n in npcs:
		if is_instance_valid(n) and n.archetype == "copet":
			var to_n := n.global_position - player.global_position
			var dist := to_n.length()
			if dist < max_r and fwd.dot(to_n.normalized()) > 0.78:
				n.stun_by_flashlight()

func _update_npc_spawning(delta: float) -> void:
	var max_crowd: int = int(GameManager.get_venue_info()["max_crowd"])
	if GameManager.active_event_id == "study_tour":
		max_crowd += 8
	if npcs.size() >= max_crowd:
		return
	var hype_mult := 1.0 + (GameManager.night_hype / 100.0)
	_spawn_timer += delta * hype_mult
	if _spawn_timer >= 2.2:
		_spawn_timer = 0.0
		_spawn_random_npc()

func _spawn_random_npc(forced_arch: String = "") -> NpcAgent:
	var arch := forced_arch
	if arch.is_empty():
		var roll := randf()
		if roll < 0.46:
			arch = "warga"
		elif roll < 0.64:
			arch = "bocil"
		elif roll < 0.78:
			arch = "emak"
		elif roll < 0.91:
			arch = "bucin"
		elif roll < 0.96:
			arch = "copet"
		else:
			arch = "preman" if not GameManager.preman_paid_today else "warga"

	var npc := NpcAgent.new()
	add_child(npc)
	var sp := GATE_POS + Vector3(randf_range(-2.6, 2.6), 0, -0.5)
	npc.setup(arch, sp, GATE_POS)
	npc.vomit_spawned.connect(func(p: Vector3): _spawn_hazard(HazardProp.Kind.VOMIT, p))
	npc.trash_spawned.connect(func(p: Vector3):
		if hazards.size() < 12:
			_spawn_hazard(HazardProp.Kind.TRASH, p)
	)
	npcs.append(npc)

	# Assign operational ride target
	if arch in ["warga", "bocil", "emak", "bucin"]:
		var op_rides := rides.filter(func(r): return is_instance_valid(r) and r.can_board())
		if op_rides.size() > 0:
			npc.assign_ride(op_rides[randi() % op_rides.size()])
	return npc

func _on_rider_ejected(_ride: RideEntity, launch_pos: Vector3, launch_vel: Vector3, rider_arch: String) -> void:
	var npc := NpcAgent.new()
	add_child(npc)
	npc.setup(rider_arch, launch_pos, GATE_POS)
	npc.vomit_spawned.connect(func(p: Vector3): _spawn_hazard(HazardProp.Kind.VOMIT, p))
	npcs.append(npc)
	npc.launch_ragdoll(launch_vel, "TERBANG WOYYYY!!")

func _on_rider_finished(_ride: RideEntity, exit_pos: Vector3, nausea_level: float, rider_arch: String) -> void:
	if npcs.size() >= 48:
		return
	var npc := NpcAgent.new()
	add_child(npc)
	npc.setup(rider_arch, exit_pos, GATE_POS)
	npc.vomit_spawned.connect(func(p: Vector3): _spawn_hazard(HazardProp.Kind.VOMIT, p))
	npcs.append(npc)
	if nausea_level > 0.55 or (GameManager.active_event_id == "vomit_epidemic" and randf() < 0.65):
		npc.start_dizzy_vomit()
	else:
		npc.state = NpcAgent.State.EXITING
		npc.target_pos = GATE_POS
		if rider_arch == "bucin":
			npc.say("Romantis bgt ayang!", 2.2, Color(1.0, 0.55, 0.8))

func _spawn_hazard(kind: int, pos: Vector3) -> void:
	if hazards.size() >= 14:
		return
	var h := HazardProp.new()
	add_child(h)
	h.setup(kind, Vector3(pos.x, 0.0, pos.z))
	hazards.append(h)

func _check_vomit_slips(delta: float) -> void:
	_slip_check_timer += delta
	if _slip_check_timer < 0.35:
		return
	_slip_check_timer = 0.0
	for h in hazards:
		if not is_instance_valid(h) or h.kind != HazardProp.Kind.VOMIT:
			continue
		for n in npcs:
			if not is_instance_valid(n) or n.state == NpcAgent.State.RAGDOLL or n.state == NpcAgent.State.DIZZY_VOMIT:
				continue
			if n.global_position.distance_to(h.global_position) < 0.95:
				var slide := Vector3(randf_range(-4.5, 4.5), 4.8, randf_range(-4.5, 4.5))
				n.launch_ragdoll(slide, "AWAS LICIN!! UGH!")
				GameManager.add_viral_clout(20, {"reason": "TERPELESET MUNTAH DOMINO!"})
				break

func _update_random_events(delta: float) -> void:
	_event_timer -= delta
	if _event_timer > 0.0:
		return
	_event_timer = randf_range(38.0, 52.0)
	var ev: Dictionary = GameData.CHAOTIC_EVENTS[randi() % GameData.CHAOTIC_EVENTS.size()]
	GameManager.trigger_chaotic_event(ev)

	match String(ev["id"]):
		"bocil_raid":
			for i in range(3):
				_spawn_random_npc("bocil")
		"copet_wave":
			for i in range(2):
				_spawn_random_npc("copet")
		"preman_palak":
			if not GameManager.preman_paid_today:
				_spawn_random_npc("preman")
		"study_tour":
			for i in range(6):
				_spawn_random_npc("warga")
		"lost_kid":
			_spawn_random_npc("lost_kid")
		"pak_rt_audit":
			var all_ok := true
			for r in rides:
				if is_instance_valid(r) and r.durability < 50.0:
					all_ok = false
					break
			if all_ok and GameManager.permit_days_left > 0:
				GameManager.add_income(120000, "tip_income")
				GameManager.adjust_reputation(0.25)
				GameManager.show_toast("LULUS INSPEKSI PAK RT! Bonus Rp 120.000 & Reputasi naik!", Color(0.35, 1.0, 0.6))
			else:
				GameManager.spend_money(60000)
				GameManager.show_toast("Denda Inspeksi Pak RT -Rp 60.000! Rawat wahana & izin!", Color(1.0, 0.4, 0.3))
		"influencer":
			GameManager.add_viral_clout(60, {"reason": "TIKTOKER LIVESTREAM DI PASAR MALAM!"})
			GameManager.night_hype = minf(100.0, GameManager.night_hype + 20.0)
		"real_ghost":
			GameManager.night_hype = minf(100.0, GameManager.night_hype + 25.0)
			GameManager.add_income(80000, "tip_income")

## Returns nearest interactable target dict: {"type", "node", "prompt", "dist"}
func find_nearest_interactable() -> Dictionary:
	var best: Dictionary = {}
	var best_d := 4.8
	var p := player.global_position

	# 1. Interactive NPCs (Copet, Bocil, Preman, Lost Kid) get high priority
	for n in npcs:
		if is_instance_valid(n) and n.can_player_interact():
			var d := p.distance_to(n.global_position)
			if d < 3.6 and d < best_d:
				best_d = d
				best = {"type": "npc", "node": n, "prompt": n.get_interaction_prompt(), "dist": d}

	# 2. Hazards (Trash / Vomit)
	for h in hazards:
		if is_instance_valid(h) and not h.cleaned:
			var d := p.distance_to(h.global_position)
			if d < 3.2 and d < best_d:
				best_d = d
				best = {"type": "hazard", "node": h, "prompt": h.get_interaction_prompt(), "dist": d}

	# 3. Genset
	var dg := p.distance_to(generator.global_position)
	if dg < 4.0 and dg < best_d:
		best_d = dg
		best = {"type": "genset", "node": generator, "prompt": generator.get_interaction_prompt(), "dist": dg}

	# 4. Fixed Stations (Pertamini, Pak RT, Motor TOA)
	var dp := p.distance_to(PERTAMINI_POS)
	if dp < 3.8 and dp < best_d:
		best_d = dp
		best = {"type": "pertamini", "node": null, "prompt": "Isi Jeriken Solar (Rp 15.000)", "dist": dp}

	var drt := p.distance_to(PAK_RT_POS)
	if drt < 3.8 and drt < best_d:
		best_d = drt
		best = {"type": "pak_rt", "node": null, "prompt": "Perpanjang Izin Pak RT (Sisa %d hr)" % GameManager.permit_days_left, "dist": drt}

	var dtoa := p.distance_to(TOA_MOTOR_POS)
	if dtoa < 3.8 and dtoa < best_d:
		best_d = dtoa
		best = {"type": "toa", "node": null, "prompt": "Promosi Keliling Motor TOA (+Hype)", "dist": dtoa}

	# 5. Rides / Stalls
	for r in rides:
		if is_instance_valid(r):
			var dr := p.distance_to(r.global_position)
			if dr < 5.0 and dr < best_d:
				best_d = dr
				best = {"type": "ride", "node": r, "prompt": r.get_interaction_prompt(), "dist": dr}

	return best

func execute_interaction(target: Dictionary) -> void:
	if target.is_empty():
		return
	player.swing_tool_feedback()
	match String(target["type"]):
		"npc":
			var n: NpcAgent = target["node"]
			if is_instance_valid(n):
				n.player_interact()
		"hazard":
			var h: HazardProp = target["node"]
			if is_instance_valid(h):
				h.clean_up()
		"genset":
			generator.interact()
		"pertamini":
			GameManager.active_tool = GameData.ToolType.FUEL_CAN
			GameManager.buy_fuel_at_pertamini()
		"pak_rt":
			GameManager.pay_pak_rt_permit()
		"toa":
			GameManager.do_toa_promotion()
		"ride":
			var r: RideEntity = target["node"]
			if is_instance_valid(r):
				if GameManager.active_tool == GameData.ToolType.WRENCH and r.durability < 98.0:
					r.repair_ride()
				else:
					ride_panel_requested.emit(r)
