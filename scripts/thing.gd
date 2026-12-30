class_name Thing
extends RefCounted
# Something in the world. x is its centre, y the height of its bottom.

var kind: String
var x := 0.0
var y := 0.0
var size := 1.0
var aspect := 1.0
var vx := 0.0
var vy := 0.0
var cooldown := 0.0
var awake := false


func _init(p_kind: String, p_x: float, p_size: float, p_aspect: float) -> void:
	kind = p_kind
	x = p_x
	size = p_size
	aspect = p_aspect


func width() -> float:
	return size * aspect


func is_enemy() -> bool:
	return Kinds.ENEMIES.has(kind)


func is_projectile() -> bool:
	return kind == "shell" or kind == "bomb"
