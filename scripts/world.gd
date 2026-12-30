class_name World
extends RefCounted
# The rules of the game, with no drawing or input. Distances are in metres,
# stored as 64-bit floats so that a wolverine and a planet both fit.

const START_SIZE := 0.5
const DEATH_SIZE := 0.35
const GOAL_SIZE := 12742000.0
const ASPECT := 1.74
const GROWTH := 0.18
const HIT_SHRINK := 0.75
const SAFE_TIME := 1.5
const FOOD_COUNT := 16
# A jump peaks three wolverine heights up.
const JUMP_HEIGHT := 3.0
# How many snacks are always kept where the wolverine can get to them.
const REACHABLE_FOOD := 3

var x := 0.0
var y := 0.0
var vy := 0.0
# What the wolverine stands on: the ground, or the top of something big.
var floor_height := 0.0
var size := START_SIZE
# Follows size smoothly: the camera and the spawning are based on it.
var view_size := START_SIZE
var facing := 1.0
var safe := 0.0
var things: Array[Thing] = []
var over := false
var won := false
var spawning := true
var enemy_timer := 4.0
var announced := {}
var news := ""
var news_time := 0.0
var rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0, p_spawning: bool = true) -> void:
	rng.seed = seed_value
	spawning = p_spawning
	if spawning:
		for i in FOOD_COUNT:
			_spawn_food(2.0, 9.0)


func on_ground() -> bool:
	return y <= floor_height


func step(dt: float, direction: float, jump: bool) -> void:
	if over or won:
		return
	_move_player(dt, direction, jump)
	view_size += (size - view_size) * minf(1.0, dt * 2.0)
	safe = maxf(0.0, safe - dt)
	news_time = maxf(0.0, news_time - dt)
	for thing in things.duplicate():
		if things.has(thing):
			_update_thing(thing, dt)
			_collide(thing)
	if spawning and not over and not won:
		_populate(dt)


func is_solid(thing: Thing) -> bool:
	return thing.is_food() and thing.size >= size and thing.vy == 0.0


# Half the distance between centres at which the wolverine bumps into a thing.
func _bump(thing: Thing) -> float:
	return (size * ASPECT * 0.6 + thing.width() * 0.7) * 0.5


func _move_player(dt: float, direction: float, jump: bool) -> void:
	if direction != 0.0:
		facing = signf(direction)
	var next := x + clampf(direction, -1.0, 1.0) * 4.0 * size * dt
	if jump and on_ground():
		vy = 12.0 * size
	for thing in things:
		if not is_solid(thing) or y >= thing.top() * 0.999:
			continue
		# Only stop on the way in, so nobody gets stuck inside something
		# after shrinking.
		var side := signf(x - thing.x)
		var reach := _bump(thing)
		if (x - thing.x) * side >= reach * 0.999 and (next - thing.x) * side < reach:
			next = thing.x + side * reach
	x = next
	floor_height = 0.0
	for thing in things:
		if is_solid(thing) and absf(x - thing.x) < _bump(thing) * 0.999 and y >= thing.top() * 0.999:
			floor_height = maxf(floor_height, thing.top())
	if vy != 0.0 or y > floor_height:
		vy -= 24.0 * size * dt
		y = maxf(floor_height, y + vy * dt)
		if y == floor_height:
			vy = 0.0


func _update_thing(thing: Thing, dt: float) -> void:
	var toward := signf(x - thing.x)
	thing.age += dt
	match thing.kind:
		"bear":
			# Sleeps until the wolverine comes close, then charges.
			if not thing.awake and absf(x - thing.x) < 5.0 * view_size:
				thing.awake = true
				thing.vx = toward * 1.5 * thing.size
		"tank":
			thing.cooldown -= dt
			if thing.cooldown <= 0.0 and absf(x - thing.x) < 10.0 * view_size:
				thing.cooldown = 3.0
				var shell := Thing.new("shell", thing.x + toward * thing.width() * 0.5, thing.size * 0.15, 2.0)
				shell.y = thing.size * 0.55
				shell.vx = toward * 3.0 * view_size
				things.append(shell)
		"jet":
			_drop_bombs(thing, dt, 2.0)
		"helicopter", "ufo":
			# Hovers after the wolverine for a while, then flies off.
			if thing.age < 8.0:
				thing.vx = clampf(x - thing.x, -view_size, view_size) * 2.5
			elif absf(thing.vx) < 4.0 * view_size:
				thing.vx = -4.0 * view_size if toward >= 0.0 else 4.0 * view_size
			_drop_bombs(thing, dt, 2.5 if thing.kind == "helicopter" else 1.8)
		"wasps":
			thing.y = size * (0.4 + 0.4 * sin(thing.age * 5.0))
		"bomb":
			thing.vy -= 6.0 * view_size * dt
	thing.x += thing.vx * dt
	if thing.is_food():
		# Snacks dropping from the sky.
		if thing.vy < 0.0:
			thing.y = maxf(0.0, thing.y + thing.vy * dt)
			if thing.y == 0.0:
				thing.vy = 0.0
	else:
		thing.y += thing.vy * dt
	if (thing.kind == "bomb" or thing.kind == "meteor") and thing.y < 0.0:
		things.erase(thing)


func _drop_bombs(thing: Thing, dt: float, every: float) -> void:
	thing.cooldown -= dt
	if thing.cooldown <= 0.0 and absf(x - thing.x) < 2.0 * view_size:
		thing.cooldown = every
		var bomb := Thing.new("bomb", thing.x, view_size * 0.3, 1.0)
		bomb.y = thing.y
		bomb.vx = thing.vx * 0.3
		things.append(bomb)


func touches(thing: Thing) -> bool:
	# Hitboxes are a bit smaller than the drawings.
	var reach := (size * ASPECT * 0.7 + thing.width() * 0.8) * 0.5
	if absf(thing.x - x) >= reach:
		return false
	return y < thing.y + thing.size * 0.7 and thing.y < y + size * 0.8


func _collide(thing: Thing) -> void:
	if not things.has(thing) or not touches(thing):
		return
	if thing.is_projectile() or thing.is_hazard():
		things.erase(thing)
		_hit()
	elif thing.size < size:
		things.erase(thing)
		_eat(thing)
	elif thing.is_enemy():
		_hit()


func _eat(thing: Thing) -> void:
	var before := Kinds.zone(size)
	var ratio := minf(thing.size / size, 1.0)
	size = minf(GOAL_SIZE, size * (1.0 + GROWTH * ratio))
	var zone := Kinds.zone(size)
	if zone != before and not announced.has(zone):
		_announce(zone, "The city!" if zone == "city" else "The whole world!")
	if size >= GOAL_SIZE:
		won = true


func _announce(key: String, text: String) -> void:
	announced[key] = true
	news = text
	news_time = 3.0


func _hit() -> void:
	if safe > 0.0:
		return
	safe = SAFE_TIME
	size *= HIT_SHRINK
	if size < DEATH_SIZE:
		over = true


static func edible_kinds(player_size: float) -> Array:
	return Kinds.food_in(Kinds.zone(player_size)).filter(func(kind: Dictionary) -> bool:
		return kind["size"] < player_size and kind["size"] >= player_size * 0.12)


func _spawn_food(near: float, far: float) -> void:
	# Mostly snacks, plus some bigger things that stand in the way.
	var pool := edible_kinds(size)
	var big := false
	if pool.is_empty() or rng.randf() < 0.25:
		var bigger := Kinds.food_in(Kinds.zone(size)).filter(func(kind: Dictionary) -> bool:
			return kind["size"] >= size and kind["size"] < size * 4.5)
		if not bigger.is_empty():
			pool = bigger
			big = true
	if pool.is_empty():
		pool = [Kinds.FOOD[-1]]
	var thing := _new_food(pool[rng.randi() % pool.size()], big)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	for attempt in 30:
		thing.x = x + side * (rng.randf_range(near, far) + attempt) * view_size
		if _has_room(thing):
			things.append(thing)
			return
		side = -side


func _new_food(kind: Dictionary, big: bool) -> Thing:
	var height: float = kind["size"] * rng.randf_range(0.85, 1.1)
	height = maxf(height, size * 1.05) if big else minf(height, size * 0.95)
	return Thing.new(kind["name"], 0.0, height, kind["aspect"])


# Snacks must not hide inside something solid, and solid things must leave
# enough room between them to walk and jump.
func _has_room(thing: Thing) -> bool:
	var solid := thing.size >= size
	for other in things:
		if other == thing or not other.is_food() or not (solid or other.size >= size):
			continue
		var gap := absf(thing.x - other.x) - (thing.width() + other.width()) * 0.5
		if gap < (size * ASPECT * 2.0 if solid and other.size >= size else 0.0):
			return false
	return true


# The stretch of ground between the nearest things too tall to jump over.
func reachable_span() -> Vector2:
	var left := x - 7.0 * view_size
	var right := x + 7.0 * view_size
	for thing in things:
		if is_solid(thing) and thing.top() >= size * JUMP_HEIGHT * 0.95:
			if thing.x < x:
				left = maxf(left, thing.x + _bump(thing))
			else:
				right = minf(right, thing.x - _bump(thing))
	return Vector2(left, maxf(left, right))


func reachable_food() -> int:
	var span := reachable_span()
	return things.filter(func(thing: Thing) -> bool:
		return thing.is_food() and thing.size < size and thing.x >= span.x and thing.x <= span.y and _has_room(thing)).size()


func _feed() -> void:
	var kinds := edible_kinds(size)
	if kinds.is_empty():
		return
	var span := reachable_span()
	for i in maxi(0, REACHABLE_FOOD - reachable_food()):
		var thing := _new_food(kinds[rng.randi() % kinds.size()], false)
		for attempt in 20:
			thing.x = rng.randf_range(span.x, span.y)
			if _has_room(thing):
				break
		# Anything appearing on screen drops in from the sky.
		if absf(thing.x - x) < 5.5 * view_size:
			thing.y = view_size * rng.randf_range(4.5, 6.0)
			thing.vy = -5.0 * view_size
		things.append(thing)


func spawn_enemy(kind: String) -> Thing:
	var data: Dictionary = Kinds.ENEMIES[kind]
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var height := maxf(data["size"], size * data.get("scale", 0.0))
	var enemy := Thing.new(kind, x + side * 9.0 * view_size, height, data["aspect"])
	match kind:
		"trap":
			enemy.x = x + side * 7.0 * view_size
		"wasps":
			enemy.vx = -side * size * 2.0
		"jeep":
			enemy.vx = -side * maxf(enemy.size, size) * 1.2
		"police":
			enemy.vx = -side * maxf(enemy.size, size) * 2.5
		"tank":
			enemy.vx = -side * maxf(enemy.size, size) * 0.4
			enemy.cooldown = 1.0
		"jet":
			enemy.y = size * 2.5
			enemy.vx = -side * size * 5.0
		"helicopter", "ufo":
			enemy.y = size * 2.3
			enemy.cooldown = 1.0
		"missile":
			enemy.y = size * 0.2
			enemy.vx = -side * size * 6.0
		"meteor":
			# Falls on where the wolverine is now: move!
			enemy.x = x + side * 4.0 * view_size
			enemy.y = 8.0 * view_size
			enemy.vx = -side * 2.0 * view_size
			enemy.vy = -4.0 * view_size
	things.append(enemy)
	if not announced.has(kind):
		_announce(kind, data["news"])
	return enemy


func _populate(dt: float) -> void:
	things.assign(things.filter(func(thing: Thing) -> bool:
		return absf(thing.x - x) < 20.0 * view_size and (not thing.is_food() or thing.size > view_size * 0.08)))
	var food := things.filter(func(thing: Thing) -> bool: return thing.is_food())
	for i in FOOD_COUNT - food.size():
		_spawn_food(7.0, 16.0)
	_feed()
	enemy_timer -= dt
	if enemy_timer > 0.0:
		return
	enemy_timer = rng.randf_range(2.5, 4.5)
	if things.filter(func(thing: Thing) -> bool: return thing.is_enemy()).size() >= 3:
		return
	var pool := Kinds.ENEMIES.keys().filter(func(kind: String) -> bool:
		return size >= Kinds.ENEMIES[kind]["from"] and size < Kinds.ENEMIES[kind]["to"])
	if not pool.is_empty():
		spawn_enemy(pool[rng.randi() % pool.size()])


static func format_size(metres: float) -> String:
	if metres < 1.0:
		return "%d cm" % roundi(metres * 100.0)
	if metres < 1000.0:
		return "%.1f m" % metres
	return "%d km" % roundi(metres / 1000.0)


func progress() -> float:
	return clampf(log(size / START_SIZE) / log(GOAL_SIZE / START_SIZE), 0.0, 1.0)
