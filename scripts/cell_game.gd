extends Node2D

const DISH_RADIUS := 1500.0
const FOOD_TARGET := 42
const WAVE_SECONDS := 22.0

var player: Node2D
var camera: Camera2D
var stick: Control
var world_modulate: CanvasModulate
var vision_light: PointLight2D
var hearts_hud: Control
var hud_meta: Label
var hud_hint: Label
var xp_bar: ProgressBar
var level_layer: CanvasLayer
var level_root: Control
var pause_layer: CanvasLayer

var foods: Array[Node2D] = []
var glows: Array[Node2D] = []
var microbes: Array[Node2D] = []
var wave_timer := 0.0
var spawn_timer := 0.0
var food_timer := 0.0
var glow_timer := 3.5
var invuln := 0.0
var hint_timer := 9.0
var choosing_upgrade := false
var paused := false
var ended := false
var evolving := false

func _ready() -> void:
	GameState.reset_run()
	_build_world()
	_build_ui()
	_spawn_food_burst(22, 70.0)
	spawn_timer = 3.5
	glow_timer = float(GameState.combat.get("glow_first_spawn_seconds", 3.5))
	_spawn_wave()
	Sfx.play_ui()


func _process(delta: float) -> void:
	if ended:
		return
	if player.is_inverting():
		_update_fog()
		_update_hud()
		return
	if choosing_upgrade:
		_update_fog()
		return
	if paused:
		return

	GameState.survived_time += delta
	invuln = max(0.0, invuln - delta)
	hint_timer = max(0.0, hint_timer - delta)
	wave_timer += delta
	spawn_timer -= delta
	food_timer -= delta
	glow_timer -= delta

	_move_player(delta)
	_update_food(delta)
	_update_microbes()
	_try_eat()
	_update_player_flash()
	_cleanup_lists()
	_update_fog()
	_update_hud()

	if GameState.can_auto_invert():
		_begin_stage_invert()
		return

	if wave_timer >= WAVE_SECONDS:
		wave_timer = 0.0
		GameState.wave += 1
		_spawn_wave()
	if spawn_timer <= 0.0:
		spawn_timer = max(1.1, 3.4 - GameState.wave * 0.18)
		_spawn_one_microbe(_pick_kind_for_wave())
	if food_timer <= 0.0:
		food_timer = 0.7
		if foods.size() < FOOD_TARGET:
			_spawn_food()
	if glow_timer <= 0.0:
		glow_timer = float(GameState.combat.get("glow_spawn_seconds", 8.5))
		if glows.size() < int(GameState.combat.get("glow_max_alive", 2)):
			_spawn_glow()

	if GameState.hp <= 0:
		_die("The dark closed in.")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not choosing_upgrade and not ended and not player.is_inverting():
		_toggle_pause()
	if choosing_upgrade:
		if event.is_action_pressed("pick_1"):
			_choose_card(0)
		elif event.is_action_pressed("pick_2"):
			_choose_card(1)
		elif event.is_action_pressed("pick_3"):
			_choose_card(2)


func _build_world() -> void:
	var bg := Node2D.new()
	bg.z_index = -10
	bg.set_script(load("res://scripts/soup_backdrop.gd"))
	add_child(bg)

	player = Node2D.new()
	player.set_script(load("res://scripts/cell_player.gd"))
	player.z_index = 5
	add_child(player)

	camera = Camera2D.new()
	camera.enabled = true
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.zoom = Vector2(1.45, 1.45)
	player.add_child(camera)

	world_modulate = CanvasModulate.new()
	world_modulate.color = Color(0.07, 0.09, 0.1)
	add_child(world_modulate)

	vision_light = PointLight2D.new()
	vision_light.texture = _make_light_texture()
	vision_light.energy = 1.35
	vision_light.texture_scale = GameState.vision / 64.0
	player.add_child(vision_light)


func _build_ui() -> void:
	var stick_layer := CanvasLayer.new()
	stick_layer.layer = 9
	add_child(stick_layer)
	stick = Control.new()
	stick.set_script(load("res://scripts/virtual_stick.gd"))
	stick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stick_layer.add_child(stick)

	var hud := CanvasLayer.new()
	hud.layer = 10
	add_child(hud)

	var hud_root := Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud_root)

	hearts_hud = Control.new()
	hearts_hud.set_script(load("res://scripts/hearts_hud.gd"))
	hearts_hud.position = Vector2(20, 12)
	hearts_hud.size = Vector2(420, 44)
	hud_root.add_child(hearts_hud)
	hud_meta = _make_label(hud_root, Vector2(24, 58), 20)
	hud_hint = _make_label(hud_root, Vector2(24, 96), 18)
	hud_hint.modulate = Color(0.85, 0.95, 0.8, 0.9)

	xp_bar = ProgressBar.new()
	xp_bar.position = Vector2(24, 132)
	xp_bar.size = Vector2(280, 22)
	xp_bar.show_percentage = false
	xp_bar.max_value = 1
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.08, 0.16, 0.18, 0.9)
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color(0.55, 0.9, 0.62, 0.95)
	xp_bar.add_theme_stylebox_override("background", xp_bg)
	xp_bar.add_theme_stylebox_override("fill", xp_fill)
	hud_root.add_child(xp_bar)

	var pause_btn := Button.new()
	pause_btn.text = "Pause"
	pause_btn.position = Vector2(560, 20)
	pause_btn.size = Vector2(136, 48)
	pause_btn.pressed.connect(_toggle_pause)
	hud_root.add_child(pause_btn)
	hud_root.resized.connect(func() -> void:
		pause_btn.position = Vector2(hud_root.size.x - 160.0, 20.0)
	)

	level_layer = CanvasLayer.new()
	level_layer.layer = 20
	level_layer.visible = false
	add_child(level_layer)
	level_root = Control.new()
	level_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	level_layer.add_child(level_root)

	pause_layer = CanvasLayer.new()
	pause_layer.layer = 19
	pause_layer.visible = false
	add_child(pause_layer)
	_build_pause_panel()


func _build_pause_panel() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.05, 0.72)
	pause_layer.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -160
	box.offset_right = 160
	box.offset_top = -120
	box.offset_bottom = 120
	box.add_theme_constant_override("separation", 16)
	pause_layer.add_child(box)
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	box.add_child(title)
	var resume := Button.new()
	resume.text = "Resume"
	resume.custom_minimum_size = Vector2(0, 56)
	resume.pressed.connect(_toggle_pause)
	box.add_child(resume)
	var quit := Button.new()
	quit.text = "Return to Menu"
	quit.custom_minimum_size = Vector2(0, 56)
	quit.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	box.add_child(quit)


func _make_label(parent: Control, pos: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size + 2)
	label.add_theme_color_override("font_color", Color(0.9, 0.97, 0.94))
	parent.add_child(label)
	return label


func _move_player(delta: float) -> void:
	var input := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	var stick_vec: Vector2 = stick.get_vector()
	if stick_vec.length() > input.length():
		input = stick_vec
	if input.length() > 1.0:
		input = input.normalized()
	player.look_toward(input, input.length())
	player.position += input * GameState.speed * delta
	if player.position.length() > DISH_RADIUS - 20.0:
		player.position = player.position.normalized() * (DISH_RADIUS - 20.0)


func _update_food(delta: float) -> void:
	for food in foods:
		if not is_instance_valid(food):
			continue
		var to_player: Vector2 = player.position - food.position
		var dist := to_player.length()
		if dist < GameState.vision + GameState.magnet and dist > 1.0:
			food.position += to_player.normalized() * GameState.magnet * 2.4 * delta
		if food.position.length() > DISH_RADIUS - 8.0:
			food.position = food.position.normalized() * (DISH_RADIUS - 8.0)


func _update_microbes() -> void:
	for microbe in microbes:
		if not is_instance_valid(microbe):
			continue
		var dist: float = microbe.position.distance_to(player.position)
		if dist < microbe.radius + player.radius:
			if GameState.has_mouth and microbe.kind == microbe.Kind.GRAZER and microbe.hp <= 2:
				GameState.microbes_eaten += 1
				var leveled := GameState.add_xp(microbe.xp_value + GameState.eat_xp_bonus)
				player.pulse_eat()
				player.sync_form()
				Sfx.play_eat()
				microbe.queue_free()
				if GameState.can_auto_invert():
					_begin_stage_invert()
				elif leveled:
					_open_level_up()
			elif invuln <= 0.0:
				GameState.hp -= microbe.contact_damage
				invuln = GameState.hit_invuln
				player.flash_hurt()
				hearts_hud.pulse_hit()
				Sfx.play_hit()
				var push: Vector2 = (player.position - microbe.position).normalized()
				player.position += push * 28.0
				if microbe.kind == microbe.Kind.LURKER:
					GameState.last_cause = "A lurker struck from the dark."
				elif microbe.kind == microbe.Kind.HUNTER:
					GameState.last_cause = "A hunter ran you down."
				else:
					GameState.last_cause = "A grazer crushed your membrane."


func _try_eat() -> void:
	var reach := 22.0 if GameState.has_mouth else 18.0
	var nearest: Node2D = null
	var nearest_dist := 9999.0
	var nearest_is_glow := false
	for food in foods:
		if not is_instance_valid(food):
			continue
		var dist: float = food.position.distance_to(player.position)
		if dist < nearest_dist:
			nearest = food
			nearest_dist = dist
			nearest_is_glow = false
	for glow in glows:
		if not is_instance_valid(glow):
			continue
		var glow_dist: float = glow.position.distance_to(player.position)
		if glow_dist < nearest_dist:
			nearest = glow
			nearest_dist = glow_dist
			nearest_is_glow = true

	var food_amount := GameState.food_xp(GameState.has_mouth) + GameState.eat_xp_bonus
	if nearest_is_glow:
		food_amount = GameState.glow_xp() + GameState.eat_xp_bonus

	if GameState.has_mouth:
		player.osmosis_target = null
		player.osmosis_progress = 0.0
		if nearest != null and nearest_dist <= reach + nearest.radius:
			_eat_food(nearest, food_amount)
		return

	if nearest != null and nearest_dist <= reach + nearest.radius:
		if player.osmosis_target != nearest:
			player.osmosis_target = nearest
			player.osmosis_progress = 0.0
		player.osmosis_progress += get_process_delta_time() / 0.7
		if player.osmosis_progress >= 1.0:
			_eat_food(nearest, food_amount)
	else:
		player.osmosis_target = null
		player.osmosis_progress = 0.0


func _eat_food(food: Node2D, amount: int) -> void:
	GameState.food_eaten += 1
	var leveled := GameState.add_xp(amount)
	player.pulse_eat()
	player.sync_form()
	Sfx.play_eat()
	food.queue_free()
	player.osmosis_target = null
	player.osmosis_progress = 0.0
	if GameState.can_auto_invert():
		_begin_stage_invert()
		return
	if leveled:
		_open_level_up()


func _open_level_up() -> void:
	if choosing_upgrade or ended or player.is_inverting():
		return
	choosing_upgrade = true
	stick.set_enabled(false)
	level_layer.visible = true
	Sfx.play_level()
	_rebuild_level_cards()


func _rebuild_level_cards() -> void:
	for child in level_root.get_children():
		child.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.06, 0.82)
	level_root.add_child(dim)

	var title := Label.new()
	title.text = "Level %d  —  add a cube, choose a sense or a form" % GameState.level
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 36
	title.offset_bottom = 90
	title.add_theme_font_size_override("font_size", 32)
	level_root.add_child(title)

	var choices: Array[Dictionary] = GameState.pick_upgrade_choices(3)
	level_root.set_meta("choices", choices)

	var wide := get_viewport().get_visible_rect().size.x > 900.0
	var box: BoxContainer
	if wide:
		box = HBoxContainer.new()
	else:
		box = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 28
	box.offset_right = -28
	box.offset_top = 110
	box.offset_bottom = -36
	box.add_theme_constant_override("separation", 16)
	level_root.add_child(box)

	for i in choices.size():
		box.add_child(_make_card(choices[i], i))


func _make_card(upgrade: Dictionary, index: int) -> Button:
	var card := Button.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 150)
	var force := str(upgrade.get("force", "")).capitalize()
	card.text = "%d   %s\n[%s]\n%s" % [
		index + 1,
		str(upgrade.get("name", "Upgrade")),
		force,
		str(upgrade.get("description", ""))
	]
	card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_theme_font_size_override("font_size", 28)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.1, 0.2, 0.22, 0.96)
	normal.border_color = Color(0.55, 0.85, 0.78, 0.9)
	normal.set_border_width_all(2)
	normal.set_content_margin_all(16)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.16, 0.3, 0.32, 0.98)
	card.add_theme_stylebox_override("normal", normal)
	card.add_theme_stylebox_override("hover", hover)
	card.add_theme_stylebox_override("pressed", hover)
	card.pressed.connect(func() -> void:
		_choose_card(index)
	)
	return card


func _choose_card(index: int) -> void:
	if not choosing_upgrade:
		return
	var choices: Array = level_root.get_meta("choices", [])
	if index < 0 or index >= choices.size():
		return
	var upgrade: Dictionary = choices[index]
	GameState.apply_upgrade(str(upgrade.get("id", "")))
	player.sync_form()
	Sfx.play_ui()
	choosing_upgrade = false
	level_layer.visible = false
	stick.set_enabled(true)
	invuln = 1.5
	_push_nearby_microbes()

	if str(upgrade.get("kind", "")) == "evolve" or GameState.can_evolve():
		if str(upgrade.get("kind", "")) == "evolve":
			_begin_fish_invert()
			return

	if GameState.can_auto_invert():
		_begin_stage_invert()
		return

	if GameState.pending_level_ups > 0:
		_open_level_up()


func _begin_stage_invert() -> void:
	if player.is_inverting():
		return
	var next_id := str(GameState.get_stage().get("inverts_into", ""))
	if next_id == "":
		return
	stick.set_enabled(false)
	var next_count := maxi(GameState.cube_count, int(GameState.get_stage(next_id).get("start_cubes", GameState.cube_count)))
	player.play_invert(next_id, next_count)
	Sfx.play_evolve()
	if not player.body.invert_finished.is_connected(_on_invert_finished):
		player.body.invert_finished.connect(_on_invert_finished)


func _begin_fish_invert() -> void:
	evolving = true
	_begin_stage_invert()


func _on_invert_finished(next_stage: String) -> void:
	GameState.begin_invert()
	player.sync_form()
	stick.set_enabled(true)
	if next_stage == "fish" or evolving:
		ended = true
		get_tree().change_scene_to_file("res://scenes/fish_stage.tscn")
		return
	if GameState.pending_level_ups > 0:
		_open_level_up()


func _toggle_pause() -> void:
	paused = not paused
	pause_layer.visible = paused
	stick.set_enabled(not paused)


func _spawn_wave() -> void:
	var count := 2 if GameState.wave <= 1 else 2 + GameState.wave * 2
	for i in count:
		_spawn_one_microbe(_pick_kind_for_wave())


func _pick_kind_for_wave() -> int:
	var roll := randf()
	if GameState.wave >= 3 and roll < 0.22:
		return 2
	if GameState.wave >= 2 and roll < 0.48:
		return 1
	return 0


func _spawn_one_microbe(kind: int) -> void:
	var microbe := Node2D.new()
	microbe.set_script(load("res://scripts/microbe.gd"))
	var angle := randf() * TAU
	var dist := GameState.vision + randf_range(70.0, 210.0)
	if kind == 2:
		dist = GameState.vision + randf_range(24.0, 90.0)
	var pos := player.position + Vector2.from_angle(angle) * dist
	if pos.length() > DISH_RADIUS - 30.0:
		pos = pos.normalized() * (DISH_RADIUS - 30.0)
	microbe.position = pos
	add_child(microbe)
	microbe.setup(kind, player, DISH_RADIUS)
	microbes.append(microbe)


func _spawn_food() -> void:
	var food := Node2D.new()
	food.set_script(load("res://scripts/food_pellet.gd"))
	var pos := Vector2.from_angle(randf() * TAU) * randf_range(20.0, DISH_RADIUS - 24.0)
	if randf() < 0.45:
		pos = player.position + Vector2.from_angle(randf() * TAU) * randf_range(30.0, GameState.vision + 80.0)
	food.position = pos
	add_child(food)
	foods.append(food)


func _spawn_food_burst(count: int, radius: float) -> void:
	for i in count:
		var food := Node2D.new()
		food.set_script(load("res://scripts/food_pellet.gd"))
		food.position = player.position + Vector2.from_angle(randf() * TAU) * randf_range(16.0, radius)
		add_child(food)
		foods.append(food)


func _cleanup_lists() -> void:
	var live_food: Array[Node2D] = []
	for food in foods:
		if is_instance_valid(food):
			live_food.append(food)
	foods = live_food
	var live_glows: Array[Node2D] = []
	for glow in glows:
		if is_instance_valid(glow):
			live_glows.append(glow)
	glows = live_glows
	var live_microbes: Array[Node2D] = []
	for microbe in microbes:
		if is_instance_valid(microbe):
			live_microbes.append(microbe)
	microbes = live_microbes


func _update_fog() -> void:
	if vision_light != null:
		vision_light.texture_scale = GameState.vision / 64.0


func _push_nearby_microbes() -> void:
	for microbe in microbes:
		if not is_instance_valid(microbe):
			continue
		var offset: Vector2 = microbe.position - player.position
		if offset.length() < 140.0:
			var dir := offset.normalized() if offset.length() > 0.1 else Vector2.RIGHT
			microbe.position = player.position + dir * 160.0


func _make_light_texture() -> Texture2D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var dist := Vector2(float(x) - 63.5, float(y) - 63.5).length() / 63.5
			var alpha := clampf(1.0 - dist, 0.0, 1.0)
			alpha *= alpha
			img.set_pixel(x, y, Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(img)


func _spawn_glow() -> void:
	var glow := Node2D.new()
	glow.set_script(load("res://scripts/glow_square.gd"))
	var angle := randf() * TAU
	var dist := GameState.vision + randf_range(36.0, 150.0)
	var pos := player.position + Vector2.from_angle(angle) * dist
	if pos.length() > DISH_RADIUS - 24.0:
		pos = pos.normalized() * (DISH_RADIUS - 24.0)
	glow.position = pos
	add_child(glow)
	glow.setup(GameState.glow_xp(), _make_light_texture())
	glows.append(glow)


func _update_player_flash() -> void:
	if invuln > 0.0:
		var blink := 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() * 0.02))
		player.modulate = Color(1.0, blink, blink, 1.0)
	else:
		player.modulate = Color.WHITE


func _update_hud() -> void:
	var stage_name := str(GameState.get_stage().get("name", "Cell"))
	var form := "%s  ·  %d cubes" % [stage_name, GameState.cube_count]
	if GameState.has_flagellum and GameState.has_mouth:
		form += "  ·  ready to invert"
	elif GameState.has_flagellum:
		form += "  ·  flagellum"
	elif GameState.has_mouth:
		form += "  ·  mouth"
	hud_meta.text = "%s    Wave %d    Lv %d    %ds" % [form, GameState.wave, GameState.level, int(GameState.survived_time)]
	xp_bar.max_value = GameState.xp_to_next
	xp_bar.value = GameState.xp
	if player.is_inverting():
		hud_hint.text = "The body folds inward and re-forms."
	elif hint_timer > 0.0:
		hud_hint.text = "You are one cube. Stay in your glow. Eat green motes."
	elif GameState.has_flagellum and GameState.has_mouth and not GameState.can_evolve():
		hud_hint.text = "Grow more cubes. At the threshold the body can invert into a fish."
	elif GameState.can_evolve():
		hud_hint.text = "Flagellum, mouth, and enough cubes. Level up to invert into a fish."
	else:
		hud_hint.text = ""


func _die(fallback: String) -> void:
	ended = true
	GameState.run_active = false
	if GameState.last_cause == "":
		GameState.last_cause = fallback
	get_tree().change_scene_to_file("res://scenes/game_over.tscn")
