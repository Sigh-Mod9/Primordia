extends Node2D

var radius := 5.0
var drift := Vector2.ZERO
var spin := 0.0
var value := 1

func _ready() -> void:
	drift = Vector2(randf_range(-12.0, 12.0), randf_range(-12.0, 12.0))
	spin = randf() * TAU
	radius = randf_range(6.0, 8.5)


func _process(delta: float) -> void:
	position += drift * delta
	spin += delta * 1.4
	queue_redraw()


func _draw() -> void:
	var size := radius * 1.7
	draw_rect(Rect2(Vector2(-size, -size) * 0.5, Vector2(size, size)), Color(0.78, 1.0, 0.38, 1.0))
	draw_rect(Rect2(Vector2(-size, -size) * 0.5, Vector2(size, size)), Color(0.95, 1.0, 0.75, 0.9), false, 1.5)
