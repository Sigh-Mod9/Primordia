extends Node2D

signal invert_finished(next_stage: String)

var stage_id := "pixel"
var cube_count := 1
var facing := Vector2.RIGHT
var move_amount := 0.0
var hurt_flash := 0.0
var eat_pulse := 0.0
var grow_pulse := 0.0
var invert_t := -1.0
var invert_duration := 1.35
var from_layout: Array[Dictionary] = []
var to_layout: Array[Dictionary] = []
var layout: Array[Dictionary] = []
var pending_stage := ""

func configure(p_stage_id: String, p_cube_count: int) -> void:
	stage_id = p_stage_id
	cube_count = p_cube_count
	layout = _build_layout(stage_id, cube_count)
	queue_redraw()


func set_motion(direction: Vector2, amount: float) -> void:
	if direction.length() > 0.05:
		facing = direction.normalized()
	move_amount = clampf(amount, 0.0, 1.0)


func flash_hurt() -> void:
	hurt_flash = 1.0


func pulse_eat() -> void:
	eat_pulse = 1.0


func sync_cubes(new_count: int) -> void:
	if new_count == cube_count:
		return
	cube_count = new_count
	layout = _build_layout(stage_id, cube_count)
	grow_pulse = 1.0
	queue_redraw()


func play_invert(next_stage: String, next_count: int) -> void:
	from_layout = layout.duplicate(true)
	pending_stage = next_stage
	to_layout = _build_layout(next_stage, next_count)
	invert_t = 0.0
	queue_redraw()


func is_inverting() -> bool:
	return invert_t >= 0.0


func body_radius() -> float:
	var stage := GameState.get_stage(stage_id)
	var size := float(stage.get("cube_size", 8.0))
	return max(8.0, size * (0.7 + sqrt(float(cube_count)) * 0.55))


func _process(delta: float) -> void:
	hurt_flash = max(0.0, hurt_flash - delta * 3.0)
	eat_pulse = max(0.0, eat_pulse - delta * 4.0)
	grow_pulse = max(0.0, grow_pulse - delta * 2.4)
	if invert_t >= 0.0:
		invert_t += delta / invert_duration
		if invert_t >= 1.0:
			invert_t = -1.0
			stage_id = pending_stage
			cube_count = to_layout.size()
			layout = to_layout
			invert_finished.emit(stage_id)
	queue_redraw()


func _draw() -> void:
	if invert_t >= 0.0:
		_draw_invert()
		return
	_draw_layout(layout, 1.0, false)


func _draw_invert() -> void:
	var t := clampf(invert_t, 0.0, 1.0)
	var fold := 0.0
	if t < 0.45:
		fold = t / 0.45
		_draw_folding(from_layout, fold, false)
	elif t < 0.55:
		var pinch := 1.0 - absf(t - 0.5) / 0.05
		draw_rect(Rect2(Vector2(-3, -3), Vector2(6, 6)), Color(0.95, 1.0, 0.96, 0.4 + pinch * 0.5))
	else:
		fold = (t - 0.55) / 0.45
		_draw_folding(to_layout, 1.0 - fold, true)


func _draw_folding(source: Array[Dictionary], fold: float, emerging: bool) -> void:
	var stage := GameState.get_stage(stage_id if not emerging else pending_stage)
	var size := float(stage.get("cube_size", 8.0))
	for i in source.size():
		var cube: Dictionary = source[i]
		var offset: Vector2 = cube["offset"]
		var inward := offset.lerp(Vector2.ZERO, fold)
		var flip := 1.0 - fold * 2.0
		if emerging:
			flip = -1.0 + fold * 2.0
		var fade := 1.0 - fold if not emerging else fold
		var draw_size := size * absf(flip) * (0.55 + 0.45 * fade)
		var color: Color = cube["color"]
		color.a *= 0.55 + 0.45 * fade
		var pos := Vector2(inward.x * flip, inward.y)
		draw_rect(Rect2(pos - Vector2(draw_size, draw_size) * 0.5, Vector2(draw_size, draw_size)), color)
		draw_rect(Rect2(pos - Vector2(draw_size, draw_size) * 0.5, Vector2(draw_size, draw_size)), Color(1, 1, 1, 0.25), false, 1.0)


func _draw_layout(source: Array[Dictionary], alpha: float, _unused: bool) -> void:
	var stage := GameState.get_stage(stage_id)
	var size := float(stage.get("cube_size", 8.0))
	var detail := int(stage.get("detail", 0))
	var idle_amp := float(stage.get("idle_amp", 0.05))
	var squash := float(stage.get("squash", 0.1))
	var time := Time.get_ticks_msec() * 0.001
	var stretch := 1.0 + move_amount * squash + eat_pulse * 0.08
	var squash_y := 1.0 - move_amount * squash * 0.55
	var angle := facing.angle()

	for i in source.size():
		var cube: Dictionary = source[i]
		var offset: Vector2 = cube["offset"]
		var role := str(cube.get("role", "body"))
		var wobble := sin(time * (2.2 + detail * 0.6) + float(i) * 0.7) * idle_amp * size
		offset += Vector2(0, wobble)
		if role == "flagellum":
			var sway := sin(time * (8.0 + move_amount * 6.0) + float(i) * 0.85)
			offset += Vector2(-facing.y, facing.x) * sway * (2.0 + detail * 1.4 + float(cube.get("tail_index", 0)))
		if role == "fin":
			offset.y += sin(time * 6.0 + float(i)) * (1.2 + detail)

		var local := offset.rotated(angle)
		local.x *= stretch
		local.y *= squash_y
		var cube_size := size
		if i == source.size() - 1:
			cube_size *= 1.0 + grow_pulse * 0.45
		var color: Color = cube["color"]
		if hurt_flash > 0.0:
			color = color.lerp(Color(1.0, 0.42, 0.38), hurt_flash)
		color.a *= alpha
		var rect := Rect2(local - Vector2(cube_size, cube_size) * 0.5, Vector2(cube_size, cube_size))
		draw_rect(rect, color)
		if detail >= 1:
			draw_rect(rect, Color(1, 1, 1, 0.22 * alpha), false, 1.0)
		if detail >= 2:
			var inset := rect.grow(-cube_size * 0.22)
			draw_rect(inset, Color(1, 1, 1, 0.12 * alpha))


func _build_layout(p_stage_id: String, count: int) -> Array[Dictionary]:
	var stage := GameState.get_stage(p_stage_id)
	var size := float(stage.get("cube_size", 8.0))
	var palette: Array = stage.get("palette", ["#7ee0c8"])
	var cubes: Array[Dictionary] = []
	count = max(1, count)
	match p_stage_id:
		"pixel":
			cubes = _pixel_layout(count, size, palette)
		"cell":
			cubes = _cell_layout(count, size, palette)
		"fish":
			cubes = _fish_layout(count, size, palette)
		_:
			cubes = _pixel_layout(count, size, palette)
	return cubes


func _pixel_layout(count: int, size: float, palette: Array) -> Array[Dictionary]:
	var cubes: Array[Dictionary] = []
	var slots: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(size, 0),
		Vector2(0, size),
		Vector2(size, size),
		Vector2(-size, 0),
		Vector2(0, -size),
		Vector2(-size, size),
		Vector2(size, -size),
		Vector2(-size, -size)
	]
	for i in count:
		var offset := slots[i] if i < slots.size() else Vector2.from_angle(float(i) * 0.9) * size * 1.6
		cubes.append({
			"offset": offset,
			"color": _palette_color(palette, i),
			"role": "body"
		})
	return cubes


func _cell_layout(count: int, size: float, palette: Array) -> Array[Dictionary]:
	var cubes: Array[Dictionary] = []
	var body_count := count
	var tail := 0
	if GameState.has_flagellum:
		tail = mini(4, max(2, count / 5))
		body_count = max(4, count - tail)
	for i in body_count:
		var ring := 0 if i == 0 else int(ceil(sqrt(float(i))))
		var offset := Vector2.ZERO
		if i > 0:
			offset = Vector2.from_angle(float(i) * 2.399) * size * 0.72 * float(ring)
		var role := "body"
		var color := _palette_color(palette, i)
		if i == 0:
			role = "nucleus"
			color = _palette_color(palette, 2)
		if GameState.has_mouth and i == 1:
			role = "mouth"
			offset = Vector2(size * 1.15, 0)
			color = Color(0.18, 0.1, 0.12)
		cubes.append({"offset": offset, "color": color, "role": role})
	for t in tail:
		cubes.append({
			"offset": Vector2(-size * (1.6 + float(t) * 0.85), 0),
			"color": _palette_color(palette, 1),
			"role": "flagellum",
			"tail_index": t
		})
	return cubes


func _fish_layout(count: int, size: float, palette: Array) -> Array[Dictionary]:
	var cubes: Array[Dictionary] = []
	var silhouette: Array[Vector2] = [
		Vector2(3, 0), Vector2(2, 0), Vector2(1, 0), Vector2(0, 0), Vector2(-1, 0), Vector2(-2, 0),
		Vector2(2, -1), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1),
		Vector2(2, 1), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1),
		Vector2(1, -2), Vector2(0, -2), Vector2(1, 2), Vector2(0, 2),
		Vector2(-3, 0), Vector2(-4, -1), Vector2(-4, 1), Vector2(-5, 0),
		Vector2(3, -1), Vector2(3, 1), Vector2(-2, -1), Vector2(-2, 1)
	]
	var used := mini(count, silhouette.size())
	for i in used:
		var grid: Vector2 = silhouette[i]
		var role := "body"
		if grid.x <= -3:
			role = "flagellum"
		elif absf(grid.y) >= 2.0:
			role = "fin"
		elif grid.x >= 3:
			role = "mouth"
		var color := _palette_color(palette, i)
		if role == "mouth":
			color = Color(0.16, 0.12, 0.14)
		cubes.append({
			"offset": grid * size,
			"color": color,
			"role": role,
			"tail_index": int(absf(grid.x) - 3.0) if role == "flagellum" else 0
		})
	while cubes.size() < count:
		var extra := cubes.size()
		cubes.append({
			"offset": Vector2.from_angle(float(extra) * 0.7) * size * 1.4,
			"color": _palette_color(palette, extra),
			"role": "body"
		})
	return cubes


func _palette_color(palette: Array, index: int) -> Color:
	if palette.is_empty():
		return Color(0.62, 0.98, 0.88)
	return Color(str(palette[index % palette.size()]))
