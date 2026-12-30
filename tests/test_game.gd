extends TestCase


func test_main_scene_runs_the_game() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	game.restart()
	check(game.world is World, "no world")
	game._physics_process(1.0 / 60.0)
	check(not game.world.over, "over at once")
	game.free()


func test_drawings_are_loaded() -> void:
	for kind: String in ["wolverine", "bear", "jeep", "tank", "jet"]:
		check(Art.TEXTURES[kind].get_width() > 100, "%s is missing" % kind)


func test_touch_buttons() -> void:
	var left: Vector2 = TouchControls.BUTTONS["left"].get_center()
	var jump: Vector2 = TouchControls.BUTTONS["jump"].get_center()
	var pressed := TouchControls.pressed([left, jump])
	check(pressed["left"] and pressed["jump"] and not pressed["right"], "%s" % pressed)
