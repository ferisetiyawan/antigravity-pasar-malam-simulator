class_name HazardProp
extends Node3D

## Ground hazards (trash piles & slippery glowing vomit puddles) that dirty the carnival
## and trip unsuspecting NPCs into hilarious ragdoll slides.

enum Kind { TRASH, VOMIT }

var kind: int = Kind.TRASH
var cleaned := false
var _pulse := 0.0
var _mesh: MeshInstance3D

func setup(hazard_kind: int, pos: Vector3) -> void:
	kind = hazard_kind
	global_position = pos
	_build_visual()

func _build_visual() -> void:
	_mesh = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	if kind == Kind.VOMIT:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.65
		cyl.bottom_radius = 0.72
		cyl.height = 0.06
		_mesh.mesh = cyl
		_mesh.position.y = 0.04
		mat.albedo_color = Color(0.45, 0.92, 0.22)
		mat.emission_enabled = true
		mat.emission = Color(0.35, 0.85, 0.18)
		mat.emission_energy_multiplier = 0.65
		mat.roughness = 0.15
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.55, 0.28, 0.45)
		_mesh.mesh = box
		_mesh.position.y = 0.14
		_mesh.rotation.y = randf() * TAU
		mat.albedo_color = Color(0.86, 0.82, 0.72)
		mat.roughness = 0.8
	_mesh.material_override = mat
	add_child(_mesh)

	var lbl := Label3D.new()
	lbl.position = Vector3(0, 0.85, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 30
	lbl.outline_size = 6
	lbl.pixel_size = 0.007
	lbl.text = "MUNTAH LICIN!" if kind == Kind.VOMIT else "SAMPAH"
	lbl.modulate = Color(0.6, 1.0, 0.35) if kind == Kind.VOMIT else Color(0.95, 0.9, 0.75)
	add_child(lbl)

func _process(delta: float) -> void:
	if kind == Kind.VOMIT and _mesh:
		_pulse += delta * 3.0
		var s := 1.0 + sin(_pulse) * 0.06
		_mesh.scale = Vector3(s, 1.0, s)

func get_interaction_prompt() -> String:
	return "Pel Muntahan (Sapu)" if kind == Kind.VOMIT else "Sapu Sampah"

func clean_up() -> void:
	if cleaned:
		return
	cleaned = true
	GameManager.active_tool = GameData.ToolType.BROOM
	SoundFX.play("clean")
	GameManager.adjust_reputation(0.03 if kind == Kind.VOMIT else 0.015)
	GameManager.show_toast("Muntahan bersih! Warga aman!" if kind == Kind.VOMIT else "Sampah disapu bersih!", Color(0.45, 1.0, 0.65))
	queue_free()
