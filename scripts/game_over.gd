extends Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.05, 0.06)
	add_child(bg)

	var title := Label.new()
	title.text = "The soup keeps turning"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 180
	title.offset_bottom = 250
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.95, 0.78, 0.72))
	add_child(title)

	var cause := Label.new()
	cause.text = GameState.last_cause if GameState.last_cause != "" else "You were too small for the dark."
	cause.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cause.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cause.set_anchors_preset(Control.PRESET_TOP_WIDE)
	cause.offset_left = 40
	cause.offset_right = -40
	cause.offset_top = 270
	cause.offset_bottom = 340
	cause.add_theme_font_size_override("font_size", 22)
	add_child(cause)

	var stats := Label.new()
	stats.text = "Lived %ds\nLevel %d   Wave %d\nCubes %d   Stage %s\nMotes %d" % [
		int(GameState.survived_time),
		GameState.level,
		GameState.wave,
		GameState.cube_count,
		str(GameState.get_stage().get("name", GameState.stage_id)),
		GameState.food_eaten
	]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.set_anchors_preset(Control.PRESET_CENTER)
	stats.offset_left = -200
	stats.offset_right = 200
	stats.offset_top = -40
	stats.offset_bottom = 140
	stats.add_theme_font_size_override("font_size", 22)
	add_child(stats)

	var retry := Button.new()
	retry.text = "Try again"
	retry.set_anchors_preset(Control.PRESET_CENTER)
	retry.offset_left = -160
	retry.offset_right = 160
	retry.offset_top = 180
	retry.offset_bottom = 248
	retry.pressed.connect(func() -> void:
		Sfx.play_ui()
		get_tree().change_scene_to_file("res://scenes/cell_game.tscn")
	)
	add_child(retry)

	var menu := Button.new()
	menu.text = "Menu"
	menu.set_anchors_preset(Control.PRESET_CENTER)
	menu.offset_left = -160
	menu.offset_right = 160
	menu.offset_top = 264
	menu.offset_bottom = 332
	menu.pressed.connect(func() -> void:
		Sfx.play_ui()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	add_child(menu)
