class_name PlayerController
extends CharacterBody3D

## Hybrid First-Person / Third-Person Mobile Protagonist (Juragan Pasar Malam)
## Supports floating touch joystick, touch camera drag, desktop WASD/arrows fallback,
## 3D held tools, real SpotLight3D flashlight, stamina sprint, and proximity interaction.

@export var base_speed := 6.8
@export var sprint_speed := 10.2

var move_input := Vector2.ZERO
var look_delta := Vector2.ZERO
var is_sprinting := false

var _yaw := 0.0
var _pitch := -0.08
var _head: Node3D
var _camera: Camera3D
var _flashlight: SpotLight3D
var _held_tool_root: Node3D
var _avatar_root: Node3D
var _tool_meshes: Dictionary = {}
var _tool_bob := 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	_build_player_rig()
	GameManager.state_changed.connect(_sync_visual_state)
	_sync_visual_state()

func _build_player_rig() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)

	# Third-person Juragan Avatar
	_avatar_root = Node3D.new()
	add_child(_avatar_root)
	_add_avatar_box(Vector3(0.45, 0.72, 0.3), Vector3(0, 0.36, 0), Color(0.16, 0.2, 0.32))
	_add_avatar_box(Vector3(0.56, 0.72, 0.34), Vector3(0, 1.05, 0), Color(0.95, 0.56, 0.14))
	_add_avatar_box(Vector3(0.4, 0.4, 0.4), Vector3(0, 1.62, 0), Color(0.88, 0.72, 0.56))
	_add_avatar_box(Vector3(0.46, 0.16, 0.54), Vector3(0, 1.85, -0.04), Color(0.12, 0.12, 0.16))

	# Head & Camera Rig
	_head = Node3D.new()
	_head.position = Vector3(0, 1.62, 0)
	add_child(_head)

	_camera = Camera3D.new()
	_camera.fov = 74.0
	_camera.far = 110.0
	_camera.current = true
	_head.add_child(_camera)

	# Real 3D Flashlight Cone (lifesaver during Mati Lampu!)
	_flashlight = SpotLight3D.new()
	_flashlight.position = Vector3(0.28, -0.18, -0.35)
	_flashlight.spot_range = 24.0
	_flashlight.spot_angle = 38.0
	_flashlight.light_energy = 4.2
	_flashlight.light_color = Color(1.0, 0.96, 0.82)
	_flashlight.visible = false
	_head.add_child(_flashlight)

	# First-Person Held Tool Visuals
	_held_tool_root = Node3D.new()
	_held_tool_root.position = Vector3(0.46, -0.36, -0.68)
	_head.add_child(_held_tool_root)

	_tool_meshes[GameData.ToolType.WRENCH] = _make_tool_mesh(Vector3(0.1, 0.1, 0.52), Color(0.76, 0.8, 0.86))
	_tool_meshes[GameData.ToolType.FUEL_CAN] = _make_tool_mesh(Vector3(0.26, 0.32, 0.2), Color(0.92, 0.22, 0.14))
	_tool_meshes[GameData.ToolType.BROOM] = _make_tool_mesh(Vector3(0.08, 0.55, 0.08), Color(0.32, 0.85, 0.45))
	_tool_meshes[GameData.ToolType.TICKET_ROLL] = _make_tool_mesh(Vector3(0.18, 0.18, 0.14), Color(0.28, 0.72, 1.0))
	_tool_meshes[GameData.ToolType.FLASHLIGHT] = _make_tool_mesh(Vector3(0.1, 0.1, 0.38), Color(0.2, 0.22, 0.28))

func _add_avatar_box(sz: Vector3, pos: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	mi.material_override = m
	_avatar_root.add_child(mi)

func _make_tool_mesh(sz: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	mi.material_override = m
	_held_tool_root.add_child(mi)
	return mi

func _sync_visual_state() -> void:
	var is_tp := GameManager.third_person_camera
	_avatar_root.visible = is_tp
	_held_tool_root.visible = not is_tp
	if is_tp:
		_camera.position = Vector3(0, 1.45, 4.4)
		_camera.rotation_degrees.x = -12.0
	else:
		_camera.position = Vector3.ZERO
		_camera.rotation = Vector3.ZERO

	_flashlight.visible = GameManager.flashlight_on
	_flashlight.spot_range = 34.0 if GameManager.has_upgrade("super_senter") else 24.0
	_flashlight.light_energy = 5.8 if GameManager.has_upgrade("super_senter") else 4.2

	for k in _tool_meshes.keys():
		(_tool_meshes[k] as MeshInstance3D).visible = (int(k) == GameManager.active_tool)

func apply_look(delta_px: Vector2) -> void:
	_yaw -= delta_px.x * 0.0055
	_pitch = clampf(_pitch - delta_px.y * 0.0048, -0.85, 0.72)

func swing_tool_feedback() -> void:
	_held_tool_root.rotation_degrees.x = -38.0

func get_look_forward() -> Vector3:
	return -_head.global_transform.basis.z

func _physics_process(delta: float) -> void:
	if GameManager.is_paused or GameManager.current_phase == GameManager.Phase.SUMMARY:
		return

	# Desktop keyboard fallback for testing + Android touch joystick
	var kb := Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		kb.y += 1.0
	if Input.is_action_pressed("move_back"):
		kb.y -= 1.0
	if Input.is_action_pressed("move_left"):
		kb.x -= 1.0
	if Input.is_action_pressed("move_right"):
		kb.x += 1.0
	if Input.is_key_pressed(KEY_LEFT):
		_yaw += delta * 2.2
	if Input.is_key_pressed(KEY_RIGHT):
		_yaw -= delta * 2.2

	var combined := move_input if move_input.length() > 0.05 else kb
	if combined.length() > 1.0:
		combined = combined.normalized()

	rotation.y = _yaw
	_head.rotation.x = _pitch

	var want_sprint := (is_sprinting or combined.length() > 0.88) and GameManager.player_stamina > 8.0
	var spd := sprint_speed if want_sprint else base_speed
	if GameManager.has_upgrade("carry_boost"):
		spd *= 1.18
	if GameManager.carried_fuel_liters > 0.5 and not GameManager.has_upgrade("carry_boost"):
		spd *= 0.82
	if GameManager.is_raining:
		spd *= 0.86

	var forward := -transform.basis.z
	var right := transform.basis.x
	var move_dir := (right * combined.x + forward * combined.y)
	if move_dir.length() > 0.05:
		velocity.x = move_dir.x * spd
		velocity.z = move_dir.z * spd
		if want_sprint:
			GameManager.player_stamina = maxf(0.0, GameManager.player_stamina - delta * 14.0)
		_tool_bob += delta * (12.0 if want_sprint else 8.0)
		_held_tool_root.position.y = -0.36 + sin(_tool_bob) * 0.035
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 10.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 10.0)

	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = 0.0

	_held_tool_root.rotation_degrees.x = lerpf(_held_tool_root.rotation_degrees.x, 0.0, delta * 12.0)

	move_and_slide()
	# Keep MC comfortably within the Pasar Malam grounds
	global_position.x = clampf(global_position.x, -21.0, 21.0)
	global_position.z = clampf(global_position.z, -21.0, 23.0)
