extends Control

var flash := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(320, 42)


func _process(delta: float) -> void:
	flash = max(0.0, flash - delta * 2.4)
	queue_redraw()


func pulse_hit() -> void:
	flash = 1.0


func _draw() -> void:
	var per := GameState.hearts_per_compound
	var compounds := int(GameState.max_hp / per)
	var loose_max := GameState.max_hp % per
	var remaining := GameState.hp
	var x := 0.0

	# Compound hearts keep their stored hits first; leftover hits fill the loose hearts.
	var compound_stores: Array[int] = []
	for i in compounds:
		var stored := clampi(remaining, 0, per)
		compound_stores.append(stored)
		remaining -= stored
	var loose_filled := mini(loose_max, remaining)

	for stored in compound_stores:
		_draw_compound(Vector2(x + 18.0, 20.0), stored, per)
		x += 46.0
	for i in loose_max:
		_draw_heart(Vector2(x + 12.0, 20.0), 11.0, i < loose_filled, false)
		x += 26.0


func _draw_compound(center: Vector2, stored: int, capacity: int) -> void:
	var glow := 0.35 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
	if flash > 0.0:
		glow += flash * 0.3
	draw_circle(center, 20.0, Color(1.0, 0.45, 0.55, 0.18 + glow * 0.25))
	_draw_heart(center, 16.0, stored > 0, true)
	var label := str(stored)
	draw_string(ThemeDB.fallback_font, center + Vector2(-5.0 if stored < 10 else -9.0, 5.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.95, 0.9, 0.95))
	if stored < capacity:
		draw_arc(center, 18.0, -PI * 0.5, -PI * 0.5 + TAU * (float(stored) / float(capacity)), 24, Color(1.0, 0.82, 0.4, 0.9), 2.0)


func _draw_heart(center: Vector2, size: float, filled: bool, compound: bool) -> void:
	var color := Color(0.95, 0.28, 0.38, 0.95) if filled else Color(0.35, 0.16, 0.2, 0.85)
	if compound:
		color = Color(1.0, 0.42, 0.55, 0.98) if filled else Color(0.4, 0.18, 0.24, 0.9)
	if flash > 0.0 and filled:
		color = color.lerp(Color(1.0, 0.9, 0.9), flash * 0.6)
	var pts := PackedVector2Array()
	for i in 20:
		var t := float(i) / 20.0 * TAU
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(center + Vector2(x, y) * (size / 16.0))
	draw_colored_polygon(pts, color)
	draw_polyline(pts, Color(1.0, 0.85, 0.88, 0.7), 1.4, true)
