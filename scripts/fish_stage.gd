extends Node2D

var player: Node2D
var body: Node2D
var camera: Camera2D
var stick: Control
var hud: Label
var hint: Label
var spines: Array[Node2D] = []
var motes: Array[Node2D] = []
var elapsed := 0.0
var invuln := 0.0
var ended := false
var cleared := false

func _ready() -> void:
	GameState.stage_id = "fish"
	GameState.cube_count = max(GameState.cube_count, int(GameState.get_stage("fish").get("start_cubes", 22)))
	GameState.vision = max(GameState.vision, 220.0)
	GameState.speed = max(GameState.speed, 150.0)
	_build()
	Sfx.play_evolve()


func _process(delta: float) -> void:
	if ended:
		return
	elapsed += delta
	invuln = max(0.0, invuln - delta)
	_move_player(delta)
	_update_hazards(delta)
	_update_motes(delta)
	hud.text = "Fish    Hearts %d / %d    %ds" % [GameState.hp, GameState.max_hp, int(elapsed)]
	if body.is_inverting():
		hint.text = "Cubes invert and re-form into a swimming body."
	elif cleared:
		hint.text = "The current carries you onward. Later stages are still forming."
	else:
		hint.text = "Dodge the spines. Later stages will lean harder on this kind of swimming."
	if elapsed > 24.0 and not cleared:
		cleared = true
	if GameState.hp <= 0:
		ended = true
		GameState.last_cause = "A spine found the new body."
		get_tree().change_scene_to_file("res://scenes/game_over.tscn")


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.12, 0.16)
	bg.size = Vector2(2400, 2400)
	bg.position = Vector2(-1200, -1200)
	add_child(bg)

	player = Node2D.new()
	player.z_index = 4
	add_child(player)
	body = Node2D.new()
	body.set_script(load("res://scripts/cube_body.gd"))
	player.add_child(body)
	body.configure("cell", max(8, GameState.cube_count - 6))
	body.play_invert("fish", GameState.cube_count)

	camera = Camera2D.new()
	camera.enabled = true
	player.add_child(camera)

	for i in 16:
		_spawn_spine()
	for i in 12:
		_spawn_mote()

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(24, 24)
	hud.add_theme_font_size_override("font_size", 24)
	layer.add_child(hud)
	hint = Label.new()
	hint.position = Vector2(24, 64)
	hint.add_theme_font_size_override("font_size", 18)
	layer.add_child(hint)

	var menu := Button.new()
	menu.text = "Menu"
	menu.position = Vector2(560, 20)
	menu.size = Vector2(136, 48)
	menu.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	layer.add_child(menu)

	var stick_layer := CanvasLayer.new()
	stick_layer.layer = 9
	add_child(stick_layer)
	stick = Control.new()
	stick.set_script(load("res://scripts/virtual_stick.gd"))
	stick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stick_layer.add_child(stick)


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
	body.set_motion(input, input.length())
	player.position += input * GameState.speed * delta
	player.position.x = clampf(player.position.x, -700.0, 700.0)
	player.position.y = clampf(player.position.y, -700.0, 700.0)


func _spawn_spine() -> void:
	var spine := Node2D.new()
	spine.set_script(load("res://scripts/spine.gd"))
	spine.position = Vector2(randf_range(-640, 640), randf_range(-640, 640))
	add_child(spine)
	spines.append(spine)


func _spawn_mote() -> void:
	var mote := Node2D.new()
	mote.set_script(load("res://scripts/food_pellet.gd"))
	mote.position = Vector2(randf_range(-640, 640), randf_range(-640, 640))
	add_child(mote)
	motes.append(mote)


func _update_hazards(delta: float) -> void:
	for spine in spines:
		if not is_instance_valid(spine):
			continue
		spine.position += spine.velocity * delta
		if absf(spine.position.x) > 720.0 or absf(spine.position.y) > 720.0:
			spine.position = Vector2(randf_range(-640, 640), randf_range(-640, 640))
		if spine.position.distance_to(player.position) < 22.0 and invuln <= 0.0:
			GameState.hp -= 1
			invuln = GameState.hit_invuln
			body.flash_hurt()
			Sfx.play_hit()


func _update_motes(_delta: float) -> void:
	for mote in motes:
		if not is_instance_valid(mote):
			continue
		if mote.position.distance_to(player.position) < 24.0:
			GameState.food_eaten += 1
			GameState.hp = min(GameState.max_hp, GameState.hp + 1)
			body.pulse_eat()
			Sfx.play_eat()
			mote.position = Vector2(randf_range(-640, 640), randf_range(-640, 640))
