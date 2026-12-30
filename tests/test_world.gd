extends TestCase


func _world(size: float = World.START_SIZE) -> World:
	var world := World.new(1, false)
	world.size = size
	world.view_size = size
	return world


func _put(world: World, size: float, x: float = 0.0, kind: String = "bush") -> Thing:
	var thing := Thing.new(kind, x, size, 1.0)
	world.things.append(thing)
	return thing


func test_moves_left_and_right() -> void:
	var world := _world()
	world.step(0.1, 1.0, false)
	check(world.x > 0.0, "did not move right")
	check_eq(world.facing, 1.0, "facing")
	world.step(0.2, -1.0, false)
	check(world.x < 0.0, "did not move left")
	check_eq(world.facing, -1.0, "facing")


func test_jumps_and_lands() -> void:
	var world := _world()
	world.step(0.05, 0.0, true)
	check(world.y > 0.0, "did not leave the ground")
	for i in 120:
		world.step(1.0 / 60.0, 0.0, false)
	check_eq(world.y, 0.0, "did not land")


func test_eats_smaller_things_and_grows() -> void:
	var world := _world(1.0)
	_put(world, 0.5)
	world.step(0.01, 0.0, false)
	check_eq(world.things.size(), 0, "things left")
	check(world.size > 1.0, "did not grow")


func test_does_not_eat_bigger_things() -> void:
	var world := _world(1.0)
	_put(world, 2.0)
	world.step(0.01, 0.0, false)
	check_eq(world.things.size(), 1, "things left")
	check_eq(world.size, 1.0, "size")


func test_bigger_enemy_shrinks_you_once_while_safe() -> void:
	var world := _world(0.8)
	_put(world, 1.0, 0.0, "bear")
	world.step(0.01, 0.0, false)
	world.step(0.01, 0.0, false)
	check(is_equal_approx(world.size, 0.8 * World.HIT_SHRINK), "size was %f" % world.size)


func test_smaller_enemy_is_food() -> void:
	var world := _world(5.0)
	_put(world, 1.0, 0.0, "bear")
	world.step(0.01, 0.0, false)
	check(world.size > 5.0, "did not eat the bear")


func test_jumping_clears_an_enemy() -> void:
	var world := _world(0.8)
	var bear := _put(world, 1.0, 100.0, "bear")
	world.y = 2.0
	bear.x = world.x
	check(not world.touches(bear), "touched a bear from above")


func test_game_over_when_too_small() -> void:
	var world := _world()
	_put(world, 0.2, 0.0, "shell")
	world.step(0.01, 0.0, false)
	check(not world.over, "one hit at the start is survivable")
	world.safe = 0.0
	_put(world, 0.2, 0.0, "shell")
	world.step(0.01, 0.0, false)
	check(world.over, "should be over")


func test_winning_at_planet_size() -> void:
	var world := _world(World.GOAL_SIZE * 0.96)
	_put(world, 3500000.0, 0.0, "moon")
	world.step(0.01, 0.0, false)
	check(world.won, "should have won")
	check_eq(world.size, World.GOAL_SIZE, "size")


func test_there_is_always_something_to_eat() -> void:
	var size := World.START_SIZE
	while size < World.GOAL_SIZE:
		check(not World.edible_kinds(size).is_empty(), "nothing to eat at %f m" % size)
		size *= 1.05


func test_growth_reaches_the_planet_in_reasonable_time() -> void:
	var world := _world()
	var meals := 0
	while not world.won and meals < 1000:
		_put(world, world.size * 0.6, world.x)
		world.view_size = world.size
		world.step(0.001, 0.0, false)
		meals += 1
	check(world.won, "not won after %d meals" % meals)
	check(meals > 100 and meals < 250, "%d meals" % meals)


func test_new_world_has_food_but_none_underfoot() -> void:
	var world := World.new(3)
	check_eq(world.things.size(), World.FOOD_COUNT, "food")
	for thing in world.things:
		check(not world.touches(thing), "%s starts on the player" % thing.kind)


func test_each_enemy_attacks_in_its_own_stage() -> void:
	for kind: String in Kinds.ENEMIES:
		var world := _world(Kinds.ENEMIES[kind]["from"])
		var enemy := world.spawn_enemy(kind)
		check(enemy.is_enemy(), "%s is not an enemy" % kind)
		check(world.news_time > 0.0, "%s was not announced" % kind)


func test_tank_shoots_and_jet_bombs() -> void:
	var world := _world(5.0)
	_put(world, 2.6, 20.0, "tank")
	world.step(0.01, 0.0, false)
	check(world.things.any(func(t: Thing) -> bool: return t.kind == "shell"), "no shell")
	var jet := _put(world, 4.0, 0.0, "jet")
	jet.y = 12.0
	world.step(0.01, 0.0, false)
	check(world.things.any(func(t: Thing) -> bool: return t.kind == "bomb"), "no bomb")


func test_bear_wakes_when_close() -> void:
	var world := _world(1.0)
	var bear := _put(world, 1.0, 50.0, "bear")
	world.step(0.01, 0.0, false)
	check(not bear.awake, "woke too early")
	bear.x = 4.0
	world.step(0.01, 0.0, false)
	check(bear.awake and bear.vx < 0.0, "did not charge")


func test_sizes_are_readable() -> void:
	check_eq(World.format_size(0.5), "50 cm", "cm")
	check_eq(World.format_size(12.34), "12.3 m", "m")
	check_eq(World.format_size(World.GOAL_SIZE), "12742 km", "km")


func test_starts_in_the_forest() -> void:
	var world := World.new(5)
	var forest := Kinds.food_in("forest").map(func(k: Dictionary) -> String: return k["name"])
	for thing in world.things:
		check(forest.has(thing.kind), "%s is not from the forest" % thing.kind)


func test_growing_leads_from_the_forest_to_the_city() -> void:
	var world := _world(Kinds.CITY_SIZE * 0.95)
	check_eq(Kinds.zone(world.size), "forest", "zone before")
	_put(world, 2.8, 0.0, "moose")
	world.step(0.01, 0.0, false)
	check_eq(Kinds.zone(world.size), "city", "zone after")
	check_eq(world.news, "The city!", "news")
	check_eq(Kinds.zone(Kinds.WORLD_SIZE), "world", "final zone")


func test_bigger_things_block_the_way() -> void:
	var world := _world(1.0)
	var tree := _put(world, 6.0, 10.0, "tree")
	for i in 600:
		world.step(1.0 / 60.0, 1.0, false)
	check(world.x < tree.x - tree.width() * 0.35, "walked into the tree: %f" % world.x)
	var stopped := world.x
	for i in 60:
		world.step(1.0 / 60.0, -1.0, false)
	check(world.x < stopped - 3.0, "could not walk back")


func test_can_jump_onto_something_low_enough() -> void:
	var world := _world(1.0)
	var rock := _put(world, 1.5, 4.0)
	rock.aspect = 3.0
	for i in 45:
		world.step(1.0 / 60.0, 1.0, true)
	for i in 30:
		world.step(1.0 / 60.0, 0.0, false)
	check_eq(world.y, rock.top(), "not standing on it")
	for i in 240:
		world.step(1.0 / 60.0, 1.0, false)
	check_eq(world.y, 0.0, "did not fall off the far side")


func test_shrinking_inside_something_does_not_trap_you() -> void:
	var world := _world(1.0)
	_put(world, 2.0)
	world.step(0.1, 1.0, false)
	check(world.x > 0.0, "stuck")


func test_food_drops_in_when_boxed_in() -> void:
	var world := World.new(7)
	world.things.clear()
	_put(world, 20.0, -2.5, "tree").aspect = 0.1
	_put(world, 20.0, 2.5, "tree").aspect = 0.1
	world.step(0.01, 0.0, false)
	var span := world.reachable_span()
	check(span.x > -2.5 and span.y < 2.5, "not boxed in: %s" % span)
	check(world.reachable_food() >= World.REACHABLE_FOOD, "%d snacks" % world.reachable_food())


func test_there_is_always_reachable_food_while_playing() -> void:
	for start: float in [0.5, 3.9, 4.0, 40.0, 1000.0, 100000.0, 5000000.0]:
		var world := World.new(11)
		world.size = start
		world.view_size = start
		for i in 300:
			world.size = start
			world.over = false
			world.step(1.0 / 60.0, 1.0 if i < 150 else -1.0, i % 90 == 0)
		check(world.reachable_food() >= 1, "nothing to eat at %f m" % start)


func test_there_is_a_danger_at_every_size() -> void:
	var size := 0.7
	while size < World.GOAL_SIZE:
		var dangers := Kinds.ENEMIES.values().filter(func(e: Dictionary) -> bool:
			return size >= e["from"] and size < e["to"])
		check(not dangers.is_empty(), "no danger at %f m" % size)
		size *= 1.1


func test_hazards_hurt_even_when_small() -> void:
	for kind: String in ["trap", "wasps", "missile", "meteor"]:
		var world := _world(10.0)
		_put(world, 1.0, 0.0, kind)
		world.step(0.001, 0.0, false)
		check(world.size < 10.0, "%s did not hurt" % kind)


func test_helicopter_and_ufo_follow_and_bomb() -> void:
	for kind: String in ["helicopter", "ufo"]:
		var world := _world(10.0)
		var craft := _put(world, 6.0, 15.0, kind)
		craft.y = 23.0
		for i in 120:
			world.step(1.0 / 60.0, 0.0, false)
		check(absf(craft.x - world.x) < 15.0, "%s did not follow" % kind)
		check(craft.cooldown > 0.0, "%s never dropped a bomb" % kind)
