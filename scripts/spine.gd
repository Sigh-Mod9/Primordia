extends Node2D

var velocity := Vector2.ZERO

func _ready() -> void:
	velocity = Vector2.from_angle(randf() * TAU) * randf_range(40.0, 90.0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var dir := velocity.normalized() if velocity.length() > 0.1 else Vector2.RIGHT
	var side := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([
		dir * 16.0,
		-dir * 10.0 + side * 6.0,
		-dir * 10.0 - side * 6.0
	])
	draw_colored_polygon(pts, Color(0.78, 0.42, 0.38, 0.95))
	draw_rect(Rect2(-4, -4, 8, 8), Color(0.55, 0.22, 0.22, 0.9))
