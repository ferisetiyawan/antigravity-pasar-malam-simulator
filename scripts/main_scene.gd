extends Node

## Main gameplay scene bootstrapper connecting the 3D CarnivalWorld and Mobile HUDController.

func _ready() -> void:
	if not GameManager.is_game_active:
		GameManager.reset_new_game(true)

	var world := CarnivalWorld.new()
	world.name = "CarnivalWorld"
	add_child(world)

	var hud := HUDController.new()
	hud.name = "HUDController"
	add_child(hud)
	hud.setup(world)
