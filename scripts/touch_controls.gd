class_name TouchControls
# On-screen buttons for phones, in viewport coordinates.

const BUTTONS := {
	"left": Rect2(20, 420, 100, 100),
	"right": Rect2(140, 420, 100, 100),
	"jump": Rect2(840, 420, 100, 100),
}


static func pressed(points: Array) -> Dictionary:
	var result := {"left": false, "right": false, "jump": false}
	for point: Vector2 in points:
		for button: String in BUTTONS:
			if BUTTONS[button].grow(10).has_point(point):
				result[button] = true
	return result
