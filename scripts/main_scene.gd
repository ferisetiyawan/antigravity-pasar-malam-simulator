extends Control

## Main gameplay scene bootstrapper connecting the cozy 2D CarnivalWorld2D and Mobile HUDController.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if not GameManager.is_game_active:
		GameManager.reset_new_game(true)

	var world := CarnivalWorld2D.new()
	world.name = "CarnivalWorld2D"
	add_child(world)

	var hud := HUDController.new()
	hud.name = "HUDController"
	add_child(hud)
	hud.setup(world)
