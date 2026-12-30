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

var x := 0.0
var y := 0.0
var vy := 0.0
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
	return y <= 0.0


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


func _move_player(dt: float, direction: float, jump: bool) -> void:
	if direction != 0.0:
		facing = signf(direction)
	x += clampf(direction, -1.0, 1.0) * 4.0 * size * dt
	if jump and on_ground():
		vy = 12.0 * size
	if vy != 0.0 or y > 0.0:
		vy -= 24.0 * size * dt
		y = maxf(0.0, y + vy * dt)
		if y == 0.0:
			vy = 0.0


func _update_thing(thing: Thing, dt: float) -> void:
	var toward := signf(x - thing.x)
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
			thing.cooldown -= dt
			if thing.cooldown <= 0.0 and absf(x - thing.x) < 2.0 * view_size:
				thing.cooldown = 2.0
				var bomb := Thing.new("bomb", thing.x, view_size * 0.3, 1.0)
				bomb.y = thing.y
				bomb.vx = thing.vx * 0.3
				things.append(bomb)
		"bomb":
			thing.vy -= 6.0 * view_size * dt
	thing.x += thing.vx * dt
	thing.y += thing.vy * dt
	if thing.kind == "bomb" and thing.y < 0.0:
		things.erase(thing)


func touches(thing: Thing) -> bool:
	# Hitboxes are a bit smaller than the drawings.
	var reach := (size * ASPECT * 0.7 + thing.width() * 0.8) * 0.5
	if absf(thing.x - x) >= reach:
		return false
	return y < thing.y + thing.size * 0.7 and thing.y < y + size * 0.8


func _collide(thing: Thing) -> void:
	if not things.has(thing) or not touches(thing):
		return
	if thing.is_projectile():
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
	# Mostly snacks, plus some bigger things to grow toward.
	var pool := edible_kinds(size)
	if pool.is_empty() or rng.randf() < 0.2:
		var bigger := Kinds.food_in(Kinds.zone(size)).filter(func(kind: Dictionary) -> bool:
			return kind["size"] >= size and kind["size"] < size * 4.0)
		if not bigger.is_empty():
			pool = bigger
	if pool.is_empty():
		pool = [Kinds.FOOD[-1]]
	var kind: Dictionary = pool[rng.randi() % pool.size()]
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var distance := rng.randf_range(near, far) * view_size
	things.append(Thing.new(kind["name"], x + side * distance, kind["size"] * rng.randf_range(0.85, 1.1), kind["aspect"]))


func spawn_enemy(kind: String) -> Thing:
	var data: Dictionary = Kinds.ENEMIES[kind]
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var enemy := Thing.new(kind, x + side * 9.0 * view_size, data["size"], data["aspect"])
	match kind:
		"jeep":
			enemy.vx = -side * maxf(enemy.size, size) * 1.2
		"tank":
			enemy.vx = -side * maxf(enemy.size, size) * 0.4
			enemy.cooldown = 1.0
		"jet":
			# Stays visible however big the wolverine gets.
			enemy.size = maxf(enemy.size, size * 0.5)
			enemy.y = size * 2.5
			enemy.vx = -side * size * 5.0
	things.append(enemy)
	if not announced.has(kind):
		_announce(kind, {"bear": "A bear!", "jeep": "The army is here!", "tank": "Tanks!", "jet": "Fighter jets!"}[kind])
	return enemy


func _populate(dt: float) -> void:
	things.assign(things.filter(func(thing: Thing) -> bool:
		return absf(thing.x - x) < 20.0 * view_size and (thing.is_projectile() or thing.size > view_size * 0.08)))
	var food := things.filter(func(thing: Thing) -> bool:
		return not thing.is_enemy() and not thing.is_projectile())
	for i in FOOD_COUNT - food.size():
		_spawn_food(7.0, 16.0)
	enemy_timer -= dt
	if enemy_timer > 0.0:
		return
	enemy_timer = rng.randf_range(4.0, 7.0)
	if things.filter(func(thing: Thing) -> bool: return thing.is_enemy()).size() >= 2:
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
