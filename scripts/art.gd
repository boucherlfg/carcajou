class_name Art
# The drawings in assets/ for the main characters, simple shapes for the food.

const TEXTURES := {
	"wolverine": preload("res://assets/wolverine.png"),
	"bear": preload("res://assets/bear.png"),
	"jeep": preload("res://assets/jeep.png"),
	"tank": preload("res://assets/tank.png"),
	"jet": preload("res://assets/jet.png"),
}


static func sprite(canvas: CanvasItem, kind: String, rect: Rect2, flip: bool, tint := Color.WHITE) -> void:
	var centre := rect.get_center()
	canvas.draw_set_transform(centre, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	canvas.draw_texture_rect(TEXTURES[kind], Rect2(-rect.size * 0.5, rect.size), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)


# Draws food inside rect; shapes are described in a 0..1 box, y going down.
static func food(canvas: CanvasItem, kind: String, rect: Rect2) -> void:
	if rect.size.x < 3.0 or rect.size.y < 3.0:
		return
	var p := func(u: float, v: float) -> Vector2: return rect.position + rect.size * Vector2(u, v)
	var box := func(u: float, v: float, w: float, h: float, color: Color) -> void:
		canvas.draw_rect(Rect2(p.call(u, v), rect.size * Vector2(w, h)), color)
	var blob := func(u: float, v: float, rx: float, ry: float, color: Color) -> void:
		var points := PackedVector2Array()
		for i in 20:
			var angle := TAU * i / 20.0
			points.append(p.call(u + cos(angle) * rx, v + sin(angle) * ry))
		canvas.draw_colored_polygon(points, color)
	var triangle := func(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
		canvas.draw_colored_polygon(PackedVector2Array([p.call(a.x, a.y), p.call(b.x, b.y), p.call(c.x, c.y)]), color)
	var windows := func(columns: int, rows: int, color: Color) -> void:
		for i in columns:
			for j in rows:
				box.call((i + 0.25) / columns, 0.05 + 0.85 * j / rows, 0.5 / columns, 0.45 / rows, color)

	var brown := Color("7a4a24")
	var green := Color("2f7d32")
	var glass := Color("9ed8f0")
	match kind:
		"berry":
			blob.call(0.3, 0.7, 0.28, 0.28, Color("5b2a86"))
			blob.call(0.7, 0.7, 0.28, 0.28, Color("6d35a0"))
			blob.call(0.5, 0.35, 0.28, 0.28, Color("7b3fb5"))
		"mushroom":
			box.call(0.38, 0.5, 0.24, 0.5, Color("eee3c8"))
			blob.call(0.5, 0.4, 0.5, 0.3, Color("c0392b"))
			blob.call(0.35, 0.33, 0.07, 0.07, Color.WHITE)
			blob.call(0.66, 0.42, 0.06, 0.06, Color.WHITE)
		"fish":
			blob.call(0.42, 0.55, 0.4, 0.35, Color("e8825a"))
			triangle.call(Vector2(0.75, 0.55), Vector2(1, 0.2), Vector2(1, 0.9), Color("e8825a"))
			blob.call(0.2, 0.45, 0.04, 0.07, Color.BLACK)
		"rabbit":
			blob.call(0.55, 0.72, 0.4, 0.28, Color("bdbdbd"))
			blob.call(0.3, 0.45, 0.22, 0.2, Color("cccccc"))
			blob.call(0.25, 0.17, 0.07, 0.17, Color("cccccc"))
			blob.call(0.42, 0.17, 0.07, 0.17, Color("bdbdbd"))
			blob.call(0.22, 0.42, 0.03, 0.03, Color.BLACK)
		"beaver":
			blob.call(0.5, 0.65, 0.32, 0.34, brown)
			blob.call(0.22, 0.42, 0.2, 0.24, brown)
			blob.call(0.85, 0.85, 0.15, 0.12, Color("4a2f1b"))
			blob.call(0.17, 0.37, 0.025, 0.035, Color.BLACK)
			box.call(0.07, 0.52, 0.06, 0.12, Color.WHITE)
		"bush":
			blob.call(0.25, 0.7, 0.25, 0.3, green)
			blob.call(0.75, 0.7, 0.25, 0.3, green)
			blob.call(0.5, 0.5, 0.33, 0.48, green.lightened(0.15))
		"deer", "moose":
			var coat := Color("b5793f") if kind == "deer" else Color("5d4330")
			for leg in [0.25, 0.37, 0.67, 0.8]:
				box.call(leg, 0.65, 0.07, 0.35, coat.darkened(0.2))
			blob.call(0.54, 0.6, 0.34, 0.17, coat)
			box.call(0.2, 0.3, 0.13, 0.32, coat)
			blob.call(0.2, 0.3, 0.17, 0.1, coat)
			for horn in [0.2, 0.3, 0.4]:
				triangle.call(Vector2(horn - 0.07, 0), Vector2(0.24, 0.24), Vector2(0.3, 0.24), Color("e0cfa8"))
		"tree":
			box.call(0.42, 0.6, 0.16, 0.4, brown)
			triangle.call(Vector2(0.5, 0), Vector2(0.95, 0.45), Vector2(0.05, 0.45), green.lightened(0.1))
			triangle.call(Vector2(0.5, 0.2), Vector2(1, 0.75), Vector2(0, 0.75), green)
		"hydrant":
			box.call(0.25, 0.25, 0.5, 0.75, Color("d63a2f"))
			blob.call(0.5, 0.25, 0.28, 0.22, Color("d63a2f"))
			box.call(0.05, 0.45, 0.9, 0.2, Color("a92a22"))
		"car", "bus":
			var paint := Color("2b7bd4") if kind == "car" else Color("f2b52b")
			box.call(0, 0.45, 1, 0.4, paint)
			box.call(0.2 if kind == "car" else 0.02, 0.05, 0.6 if kind == "car" else 0.96, 0.42, paint)
			for i in 3 if kind == "car" else 6:
				var step := 0.18 if kind == "car" else 0.155
				box.call((0.24 if kind == "car" else 0.06) + i * step, 0.14, step * 0.75, 0.27, glass)
			blob.call(0.2, 0.84, 0.09, 0.16, Color("222222"))
			blob.call(0.8, 0.84, 0.09, 0.16, Color("222222"))
		"streetlight":
			box.call(0.42, 0.08, 0.16, 0.92, Color("4a515c"))
			box.call(0.42, 0.05, 0.58, 0.04, Color("4a515c"))
			blob.call(0.8, 0.13, 0.2, 0.05, Color("ffe680"))
		"house", "shop":
			var wall := Color("e7c590") if kind == "house" else Color("a83a2e")
			box.call(0.08, 0.42, 0.84, 0.58, wall)
			triangle.call(Vector2(0.5, 0), Vector2(1, 0.45), Vector2(0, 0.45), Color("6b3b34"))
			box.call(0.42, 0.68, 0.17, 0.32, Color("4a2f1b"))
			box.call(0.16, 0.55, 0.15, 0.16, glass)
			box.call(0.69, 0.55, 0.15, 0.16, glass)
		"apartment":
			box.call(0, 0, 1, 1, Color("b06a4f"))
			windows.call(4, 7, Color("f5e6a0"))
		"office":
			box.call(0, 0.02, 1, 0.98, Color("7f8c9a"))
			windows.call(3, 12, Color("cfe9f5"))
		"skyscraper":
			box.call(0.47, 0, 0.06, 0.2, Color("555f6b"))
			box.call(0.2, 0.12, 0.6, 0.2, Color("46688c"))
			box.call(0, 0.28, 1, 0.72, Color("517aa3"))
			windows.call(4, 24, Color("bfe0f5"))
		"hill":
			blob.call(0.5, 0.75, 0.5, 0.25, Color("5c9a45"))
			box.call(0, 0.75, 1, 0.25, Color("5c9a45"))
		"mountain":
			triangle.call(Vector2(0.5, 0), Vector2(1, 1), Vector2(0, 1), Color("6e6a68"))
			triangle.call(Vector2(0.5, 0), Vector2(0.65, 0.3), Vector2(0.35, 0.3), Color.WHITE)
		"cloud":
			for part in [[0.25, 0.65, 0.25, 0.35], [0.75, 0.65, 0.25, 0.35], [0.5, 0.45, 0.3, 0.45]]:
				blob.call(part[0], part[1], part[2], part[3], Color("f4f4f8"))
		"island":
			blob.call(0.5, 0.85, 0.5, 0.15, Color("e8d28a"))
			box.call(0.52, 0.25, 0.04, 0.6, brown)
			blob.call(0.54, 0.22, 0.22, 0.2, green)
		"country", "continent":
			blob.call(0.5, 0.6, 0.45, 0.38, Color("68a84f"))
			blob.call(0.25, 0.45, 0.22, 0.32, Color("7bb85c"))
			blob.call(0.72, 0.7, 0.28, 0.28, Color("c9b565"))
		"ocean":
			blob.call(0.5, 0.6, 0.5, 0.4, Color("2670c9"))
			blob.call(0.35, 0.45, 0.2, 0.08, Color("79b6f2"))
			blob.call(0.65, 0.7, 0.2, 0.08, Color("79b6f2"))
		"moon":
			blob.call(0.5, 0.5, 0.5, 0.5, Color("c9c9cf"))
			blob.call(0.35, 0.35, 0.12, 0.12, Color("a5a5ad"))
			blob.call(0.66, 0.62, 0.17, 0.17, Color("a5a5ad"))
