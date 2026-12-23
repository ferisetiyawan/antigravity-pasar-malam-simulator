class_name GeneratorUnit
extends Node3D

## Stylized 3D Indonesian Genset (Portable -> Diesel Medium -> Industrial Silent)
## Handles visual vibration, exhaust puffs, status beacons, fuel gauge, and player interaction.

var body_mesh: MeshInstance3D
var status_bulb: MeshInstance3D
var status_mat: StandardMaterial3D
var fuel_bar_mesh: MeshInstance3D
var label_3d: Label3D
var _vibe_time := 0.0
var _last_tier := 0

func _ready() -> void:
	_build_visuals()
	GameManager.state_changed.connect(_refresh_tier)

func _build_visuals() -> void:
	# Base concrete slab
	var slab := MeshInstance3D.new()
	var slab_box := BoxMesh.new()
	slab_box.size = Vector3(3.0, 0.25, 2.2)
	slab.mesh = slab_box
	slab.position = Vector3(0, 0.125, 0)
	var slab_mat := StandardMaterial3D.new()
	slab_mat.albedo_color = Color(0.35, 0.35, 0.38)
	slab.material_override = slab_mat
	add_child(slab)

	# Main Genset Engine Housing
	body_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.2, 1.35, 1.45)
	body_mesh.mesh = box
	body_mesh.position = Vector3(0, 0.92, 0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.85, 0.24, 0.16)
	bmat.roughness = 0.45
	body_mesh.material_override = bmat
	add_child(body_mesh)

	# Exhaust pipe
	var pipe := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.1
	cyl.bottom_radius = 0.12
	cyl.height = 1.0
	pipe.mesh = cyl
	pipe.position = Vector3(0.85, 1.8, -0.4)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.2, 0.2, 0.22)
	pmat.metallic = 0.6
	pipe.material_override = pmat
	add_child(pipe)

	# Status Beacon Lamp
	status_bulb = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.2
	status_bulb.mesh = sph
	status_bulb.position = Vector3(-0.75, 1.75, 0.5)
	status_mat = StandardMaterial3D.new()
	status_mat.albedo_color = Color(0.2, 1.0, 0.4)
	status_mat.emission_enabled = true
	status_mat.emission = Color(0.2, 1.0, 0.4)
	status_mat.emission_energy_multiplier = 2.0
	status_bulb.material_override = status_mat
	add_child(status_bulb)

	# Visual Fuel Level Column
	fuel_bar_mesh = MeshInstance3D.new()
	var fbox := BoxMesh.new()
	fbox.size = Vector3(0.32, 1.0, 0.12)
	fuel_bar_mesh.mesh = fbox
	fuel_bar_mesh.position = Vector3(0.0, 0.95, 0.76)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.68, 0.12)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.6, 0.1)
	fmat.emission_energy_multiplier = 0.8
	fuel_bar_mesh.material_override = fmat
	add_child(fuel_bar_mesh)

	# Static collision
	var col_body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.8, 1.8, 2.0)
	col.shape = shape
	col.position = Vector3(0, 0.9, 0)
	col_body.add_child(col)
	add_child(col_body)

	# Floating 3D Status Label
	label_3d = Label3D.new()
	label_3d.position = Vector3(0, 2.75, 0)
	label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_3d.font_size = 42
	label_3d.outline_size = 8
	label_3d.pixel_size = 0.008
	add_child(label_3d)
	_refresh_tier()

func _refresh_tier() -> void:
	if _last_tier == GameManager.genset_tier:
		return
	_last_tier = GameManager.genset_tier
	if not body_mesh or not body_mesh.material_override:
		return
	var mat := body_mesh.material_override as StandardMaterial3D
	match GameManager.genset_tier:
		1:
			mat.albedo_color = Color(0.85, 0.24, 0.16)
			body_mesh.scale = Vector3(1.0, 1.0, 1.0)
		2:
			mat.albedo_color = Color(0.95, 0.68, 0.14)
			body_mesh.scale = Vector3(1.22, 1.15, 1.18)
		_:
			mat.albedo_color = Color(0.18, 0.62, 0.88)
			body_mesh.scale = Vector3(1.42, 1.28, 1.32)

func _process(delta: float) -> void:
	var fuel_frac := clampf(GameManager.genset_fuel / 100.0, 0.02, 1.0)
	fuel_bar_mesh.scale.y = fuel_frac
	fuel_bar_mesh.position.y = 0.45 + 0.5 * fuel_frac

	if GameManager.genset_on and GameManager.genset_fuse_ok and GameManager.genset_fuel > 0.0:
		_vibe_time += delta * 42.0
		body_mesh.position.x = sin(_vibe_time) * 0.025
		var overloaded := GameManager.current_watt_load > int(GameManager.get_generator_info()["max_watt"])
		var col := Color(1.0, 0.2, 0.15) if overloaded else Color(0.2, 1.0, 0.45)
		status_mat.albedo_color = col
		status_mat.emission = col
	else:
		body_mesh.position.x = 0.0
		var col := Color(1.0, 0.15, 0.15) if not GameManager.genset_fuse_ok else Color(0.45, 0.45, 0.5)
		status_mat.albedo_color = col
		status_mat.emission = col

	var gen_info := GameManager.get_generator_info()
	var status_str := "NYALA"
	if not GameManager.genset_fuse_ok:
		status_str = "SEKRING PUTUS!"
	elif GameManager.genset_fuel <= 0.5:
		status_str = "SOLAR HABIS!"
	elif not GameManager.genset_on:
		status_str = "MATI (OFF)"

	label_3d.text = "%s\n%s | Solar: %d%% | %d/%dW" % [
		String(gen_info["name"]),
		status_str,
		int(GameManager.genset_fuel),
		GameManager.current_watt_load,
		int(gen_info["max_watt"]),
	]
	label_3d.modulate = Color(1.0, 0.35, 0.3) if (not GameManager.genset_fuse_ok or GameManager.genset_fuel < 15.0) else Color(1.0, 0.96, 0.78)

func get_interaction_prompt() -> String:
	if not GameManager.genset_fuse_ok:
		return "Ganti Sekring Genset (Kunci)"
	if GameManager.carried_fuel_liters > 0.5 and GameManager.genset_fuel < 98.0:
		return "Tuang Solar ke Genset (+%d%%)" % int(GameManager.carried_fuel_liters)
	if not GameManager.genset_on:
		return "Nyalakan Genset"
	return "Cek Genset (Solar %d%%)" % int(GameManager.genset_fuel)

func interact() -> void:
	if not GameManager.genset_fuse_ok:
		GameManager.active_tool = GameData.ToolType.WRENCH
		GameManager.repair_genset_fuse()
	elif GameManager.carried_fuel_liters > 0.5 and GameManager.genset_fuel < 98.0:
		GameManager.active_tool = GameData.ToolType.FUEL_CAN
		GameManager.refuel_genset()
	elif not GameManager.genset_on:
		GameManager.restore_power_if_ready()
	else:
		GameManager.show_toast("Genset normal! Ambil solar di Pertamini bila tangki mulai menipis.", Color(0.65, 0.95, 1.0))
