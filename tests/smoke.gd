extends Node

func _ready() -> void:
	var failures: PackedStringArray = []

	if GameState.upgrades.is_empty():
		failures.append("upgrades failed to load")
	if GameState.stages.is_empty():
		failures.append("stages failed to load")
	if GameState.get_upgrade("flagellum").is_empty():
		failures.append("flagellum upgrade missing")
	if GameState.get_upgrade("mouth").is_empty():
		failures.append("mouth upgrade missing")
	if str(GameState.get_stage("pixel").get("inverts_into", "")) != "cell":
		failures.append("pixel stage should invert into cell")
	if str(GameState.get_stage("cell").get("inverts_into", "")) != "fish":
		failures.append("cell stage should invert into fish")

	GameState.reset_run()
	if GameState.cube_count != 1:
		failures.append("run should start as a single cube")
	if GameState.vision > 90.0:
		failures.append("starting vision should be tight")

	GameState.add_xp(GameState.xp_to_next)
	if GameState.cube_count < 2:
		failures.append("level-up should add a cube")

	var choices := GameState.pick_upgrade_choices(3)
	if choices.size() != 3:
		failures.append("level-up should offer 3 choices")

	GameState.apply_upgrade("photophore")
	if GameState.vision <= 78.0:
		failures.append("vision upgrade did not apply")

	GameState.has_flagellum = true
	GameState.has_mouth = true
	GameState.stage_id = "cell"
	GameState.cube_count = 16
	if not GameState.can_evolve():
		failures.append("flagellum + mouth + cube threshold should allow fish invert")

	var body := Node2D.new()
	body.set_script(load("res://scripts/cube_body.gd"))
	add_child(body)
	body.configure("pixel", 1)
	if body.layout.size() != 1:
		failures.append("pixel body should draw one cube")
	body.sync_cubes(4)
	if body.layout.size() != 4:
		failures.append("cube body should grow with cube count")

	var menu: PackedScene = load("res://scenes/main_menu.tscn")
	var game: PackedScene = load("res://scenes/cell_game.tscn")
	var over: PackedScene = load("res://scenes/game_over.tscn")
	var fish: PackedScene = load("res://scenes/fish_stage.tscn")
	if menu == null or game == null or over == null or fish == null:
		failures.append("one or more scenes failed to load")
	else:
		var menu_node := menu.instantiate()
		var game_node := game.instantiate()
		var over_node := over.instantiate()
		var fish_node := fish.instantiate()
		if menu_node.get_script() == null or game_node.get_script() == null or over_node.get_script() == null or fish_node.get_script() == null:
			failures.append("one or more scene scripts failed to load")
		menu_node.free()
		game_node.free()
		over_node.free()
		fish_node.free()

	if body.get_script() == null:
		failures.append("cube body script failed to load")

	if failures.is_empty():
		print("SMOKE OK")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
			print("SMOKE FAIL: ", failure)
		get_tree().quit(1)
