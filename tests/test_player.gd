extends TestCase


func _player_at(position: Vector2) -> Player:
	var player := Player.new()
	player.position = position
	return player


func test_moves_at_speed() -> void:
	var player := _player_at(Vector2(100, 100))
	player.move(Vector2.RIGHT, 0.5)
	check_eq(player.position, Vector2(100 + Player.SPEED * 0.5, 100), "position")
	player.free()


func test_diagonal_is_not_faster() -> void:
	var player := _player_at(Vector2(100, 100))
	player.move(Vector2(1, 1), 0.5)
	var distance := player.position.distance_to(Vector2(100, 100))
	check(is_equal_approx(distance, Player.SPEED * 0.5), "distance was %f" % distance)
	player.free()


func test_stays_in_bounds() -> void:
	var player := _player_at(Vector2(100, 100))
	player.move(Vector2.LEFT, 10.0)
	check_eq(player.position.x, Player.RADIUS, "left edge")
	player.move(Vector2.DOWN, 10.0)
	check_eq(player.position.y, player.bounds.end.y - Player.RADIUS, "bottom edge")
	player.free()


func test_main_scene_has_a_player() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	check(main.get_node_or_null("Player") is Player, "Main/Player is missing")
	main.free()
