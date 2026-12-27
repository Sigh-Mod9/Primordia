extends Node2D

var specks: Array[Dictionary] = []

func _ready() -> void:
	for i in 80:
		specks.append({
			"pos": Vector2.from_angle(randf() * TAU) * randf_range(0.0, 1500.0),
			"r": randf_range(1.2, 3.4),
			"a": randf_range(0.08, 0.22)
		})
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 1560.0, Color(0.06, 0.14, 0.16, 1.0))
	draw_circle(Vector2.ZERO, 1500.0, Color(0.12, 0.28, 0.3, 1.0))
	draw_arc(Vector2.ZERO, 1500.0, 0.0, TAU, 80, Color(0.45, 0.78, 0.7, 0.5), 6.0)
	for speck in specks:
		draw_circle(speck["pos"], speck["r"], Color(0.55, 0.85, 0.78, speck["a"] + 0.08))
