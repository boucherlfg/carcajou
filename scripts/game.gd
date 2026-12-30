extends Node2D
# Input, camera and drawing around a World.

const PIXELS := 100.0
const GROUND := 440.0
const CENTRE := 480.0

var world: World
var touches := {}
var jump_was_down := false
var time := 0.0
var scroll := 0.0


func _ready() -> void:
	restart()


func restart() -> void:
	world = World.new(randi())
	scroll = 0.0
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			if world.over or world.won:
				restart()
		else:
			touches.erase(event.index)
	elif event is InputEventScreenDrag:
		touches[event.index] = event.position


func _physics_process(dt: float) -> void:
	time += dt
	var touch := TouchControls.pressed(touches.values())
	var direction := 0.0
	if touch["left"] or _key([KEY_LEFT, KEY_A]):
		direction -= 1.0
	if touch["right"] or _key([KEY_RIGHT, KEY_D]):
		direction += 1.0
	var jump: bool = touch["jump"] or _key([KEY_SPACE, KEY_UP, KEY_W])
	if (world.over or world.won) and jump and not jump_was_down:
		restart()
	else:
		var before := world.x
		world.step(dt, direction, jump)
		scroll += (world.x - before) * PIXELS / world.view_size
	jump_was_down = jump
	queue_redraw()


func _key(keys: Array) -> bool:
	return keys.any(func(key: Key) -> bool: return Input.is_physical_key_pressed(key))


func screen_rect(x: float, y: float, width: float, height: float) -> Rect2:
	var scale_factor := PIXELS / world.view_size
	var size := Vector2(width, height) * scale_factor
	var bottom := Vector2(CENTRE + (x - world.x) * scale_factor, GROUND - y * scale_factor)
	return Rect2(bottom - Vector2(size.x * 0.5, size.y), size)


func _draw() -> void:
	_draw_background()
	for thing in world.things:
		var rect := screen_rect(thing.x, thing.y, thing.width(), thing.size)
		if rect.end.x < 0.0 or rect.position.x > 960.0:
			continue
		if thing.is_projectile():
			draw_circle(rect.get_center(), maxf(4.0, rect.size.y * 0.5), Color.BLACK)
		elif thing.is_enemy():
			# The jet, jeep, tank and bear drawings all face left.
			Art.sprite(self, thing.kind, rect, thing.vx > 0.0)
			if thing.kind == "bear" and not thing.awake:
				_text(rect.position, "Zzz", 24, Color.WHITE)
		else:
			Art.food(self, thing.kind, rect)
	var bob := 0.0
	if world.on_ground():
		bob = absf(sin(time * 12.0)) * 0.03 * world.size
	var player := screen_rect(world.x, world.y + bob, world.size * World.ASPECT, world.size)
	var blink := world.safe > 0.0 and int(time * 10.0) % 2 == 0
	Art.sprite(self, "wolverine", player, world.facing < 0.0, Color(1, 0.5, 0.5, 0.6) if blink else Color.WHITE)
	_draw_interface()


func _draw_background() -> void:
	var zone := Kinds.zone(world.size)
	# The sky darkens into space as the wolverine outgrows the planet.
	var space := clampf((log(world.view_size) - log(500.0)) / (log(100000.0) - log(500.0)), 0.0, 1.0)
	var sky := Color("b9d3e0") if zone == "city" else Color("8fcdf0")
	draw_rect(Rect2(0, 0, 960, 540), sky.lerp(Color("0b0d24"), space))
	for i in 60:
		draw_circle(Vector2(fmod(i * 157.0, 960.0), fmod(i * 89.0, GROUND)), 1.5, Color(1, 1, 1, space))
	# A distant forest or skyline, scrolling slower than the ground.
	var offset := fposmod(-scroll * 0.3, 960.0)
	for i in 24:
		var left := fposmod(i * 80.0 + offset, 960.0) - 80.0
		var tall := 90.0 + fmod(i * 67.0, 110.0)
		for x in [left, left + 960.0]:
			if zone == "forest":
				draw_colored_polygon(PackedVector2Array([Vector2(x, GROUND), Vector2(x + 55, GROUND - tall), Vector2(x + 110, GROUND)]), Color("4f8a5b"))
			elif zone == "city":
				draw_rect(Rect2(x, GROUND - tall, 66, tall), Color("7d8ea0"))
				for row in int(tall / 24.0):
					draw_rect(Rect2(x + 10, GROUND - tall + 8 + row * 24, 46, 8), Color("a9bccd"))
	var ground: Color = {"forest": Color("5a8f3c"), "city": Color("5c5f66"), "world": Color("2f6b8f")}[zone]
	draw_rect(Rect2(0, GROUND, 960, 540 - GROUND), ground)
	var dash := Color("f2e27a") if zone == "city" else Color(0, 0, 0, 0.15)
	var stripes := fposmod(-scroll, 160.0)
	for i in 8:
		draw_rect(Rect2(i * 160.0 + stripes - 160.0, GROUND + 14, 60, 8), dash)


func _draw_interface() -> void:
	_text(Vector2(24, 44), "Size: " + World.format_size(world.size), 30, Color.WHITE)
	draw_rect(Rect2(24, 56, 300, 12), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(24, 56, 300 * world.progress(), 12), Color("ffcc33"))
	_text(Vector2(336, 68), "planet", 16, Color.WHITE)
	if world.news_time > 0.0:
		_text(Vector2(0, 130), world.news, 40, Color("ffdd44"), 960)
	if world.over:
		_text(Vector2(0, 230), "Too small to go on!  Press jump to retry", 34, Color.WHITE, 960)
	elif world.won:
		_text(Vector2(0, 230), "You are as big as the planet!  Press jump to play again", 32, Color.WHITE, 960)
	if DisplayServer.is_touchscreen_available():
		var labels := {"left": "<", "right": ">", "jump": "^"}
		for button: String in TouchControls.BUTTONS:
			var rect: Rect2 = TouchControls.BUTTONS[button]
			draw_circle(rect.get_center(), 50, Color(0, 0, 0, 0.3))
			_text(Vector2(rect.position.x, rect.position.y + 66), labels[button], 44, Color.WHITE, 100)


func _text(at: Vector2, text: String, font_size: int, color: Color, width := -1.0) -> void:
	var font := ThemeDB.fallback_font
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(font, at, text, align, width, font_size, 6, Color(0, 0, 0, 0.6))
	draw_string(font, at, text, align, width, font_size, color)
