class_name Art
# The owner's drawings in assets/ for the main characters. Everything else is
# in assets/drawn/, made in the same style by tools/draw_art.py.

const TEXTURES := {
	"wolverine": preload("res://assets/wolverine.png"),
	"bear": preload("res://assets/bear.png"),
	"jeep": preload("res://assets/jeep.png"),
	"tank": preload("res://assets/tank.png"),
	"jet": preload("res://assets/jet.png"),
}


# Drawn textures must stay referenced: one freed right after a draw call shows
# up as a white box.
static var _drawn := {}


static func texture(kind: String) -> Texture2D:
	if TEXTURES.has(kind):
		return TEXTURES[kind]
	if not _drawn.has(kind):
		_drawn[kind] = load("res://assets/drawn/%s.png" % kind)
	return _drawn[kind]


static func sprite(canvas: CanvasItem, kind: String, rect: Rect2, flip: bool, tint := Color.WHITE) -> void:
	var centre := rect.get_center()
	canvas.draw_set_transform(centre, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	canvas.draw_texture_rect(texture(kind), Rect2(-rect.size * 0.5, rect.size), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)
