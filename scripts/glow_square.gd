extends Node2D

var radius := 11.0
var value := 5
var pulse := 0.0
var light: PointLight2D

func setup(xp_value: int, light_texture: Texture2D) -> void:
	value = xp_value
	light = PointLight2D.new()
	light.texture = light_texture
	light.energy = 1.1
	light.texture_scale = 0.55
	light.color = Color(1.0, 0.86, 0.35)
	add_child(light)


func _process(delta: float) -> void:
	pulse += delta * 3.2
	var wave := 0.5 + 0.5 * sin(pulse)
	if light != null:
		light.energy = 0.7 + wave * 0.9
		light.texture_scale = 0.45 + wave * 0.25
	queue_redraw()


func _draw() -> void:
	var wave := 0.5 + 0.5 * sin(pulse)
	var size := 16.0 + wave * 4.0
	draw_rect(Rect2(Vector2(-size, -size) * 0.7, Vector2(size, size) * 1.4), Color(1.0, 0.82, 0.25, 0.16 + wave * 0.12))
	draw_rect(Rect2(Vector2(-size, -size) * 0.5, Vector2(size, size)), Color(1.0, 0.9, 0.35, 0.95))
	draw_rect(Rect2(Vector2(-size, -size) * 0.5, Vector2(size, size)), Color(1.0, 0.98, 0.8, 0.95), false, 2.0)
	draw_rect(Rect2(Vector2(-4, -4), Vector2(8, 8)), Color(1.0, 1.0, 0.9, 0.9))
