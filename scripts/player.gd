class_name Player
extends Node2D

const SPEED := 300.0
const RADIUS := 24.0

var bounds := Rect2(0, 0, 960, 540)


func move(direction: Vector2, delta: float) -> void:
	var margin := Vector2(RADIUS, RADIUS)
	var target := position + direction.limit_length(1.0) * SPEED * delta
	position = target.clamp(bounds.position + margin, bounds.end - margin)


func _process(delta: float) -> void:
	move(Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down"), delta)


func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS, Color(0.45, 0.28, 0.16))
