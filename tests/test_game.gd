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


func test_every_food_has_a_drawing_with_the_right_shape() -> void:
	for kind: Dictionary in Kinds.FOOD:
		var texture := Art.texture(kind["name"])
		check(texture != null, "%s has no drawing" % kind["name"])
		if texture != null:
			var aspect := float(texture.get_width()) / texture.get_height()
			check(absf(aspect / kind["aspect"] - 1.0) < 0.05, "%s drawing has aspect %f" % [kind["name"], aspect])


func test_scenery_and_projectiles_have_drawings() -> void:
	for kind: String in ["shell", "bomb", "bg_tree", "bg_building", "tuft"]:
		check(Art.texture(kind) != null, "%s has no drawing" % kind)


func test_drawings_stay_loaded_after_use() -> void:
	var first := Art.texture("berry").get_instance_id()
	check(is_instance_id_valid(first), "the berry drawing was freed: it would render white")


func test_every_danger_has_a_drawing() -> void:
	for kind: String in Kinds.ENEMIES:
		var texture := Art.texture(kind)
		check(texture != null, "%s has no drawing" % kind)
		if texture != null:
			var aspect := float(texture.get_width()) / texture.get_height()
			check(absf(aspect / Kinds.ENEMIES[kind]["aspect"] - 1.0) < 0.05, "%s aspect %f" % [kind, aspect])
