extends Control

var demo: Node2D
var demo_cubes := 1
var demo_timer := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func _process(delta: float) -> void:
	if demo != null:
		demo.position = Vector2(size.x * 0.5, size.y * 0.2)
	demo_timer += delta
	if demo != null and demo_timer > 0.7:
		demo_timer = 0.0
		demo_cubes = 1 if demo_cubes >= 8 else demo_cubes + 1
		demo.sync_cubes(demo_cubes)
		if demo_cubes == 8:
			demo.play_invert("cell", 8)


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.024, 0.078, 0.102)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	demo = Node2D.new()
	demo.set_script(load("res://scripts/cube_body.gd"))
	demo.position = Vector2(360, 280)
	demo.scale = Vector2(4.0, 4.0)
	add_child(demo)
	demo.configure("pixel", 1)
	resized.connect(func() -> void:
		demo.position = Vector2(size.x * 0.5, size.y * 0.2)
	)

	var title := Label.new()
	title.text = "PRIMORDIA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 360
	title.offset_bottom = 430
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(0.86, 0.98, 0.94))
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "You begin as one cube in the dark.\nGrow senses. Add cubes. Invert into a new body."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.set_anchors_preset(Control.PRESET_TOP_WIDE)
	subtitle.offset_top = 440
	subtitle.offset_bottom = 520
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.86, 0.82))
	add_child(subtitle)

	var start := Button.new()
	start.text = "Begin"
	start.set_anchors_preset(Control.PRESET_CENTER)
	start.offset_left = -180
	start.offset_right = 180
	start.offset_top = 40
	start.offset_bottom = 128
	start.add_theme_font_size_override("font_size", 28)
	start.pressed.connect(_start_run)
	add_child(start)

	var how := Label.new()
	how.text = "Move: WASD, arrows, or drag the stick.\nThe dark is lethal while you are young."
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	how.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	how.offset_top = -140
	how.offset_bottom = -40
	how.add_theme_font_size_override("font_size", 20)
	how.add_theme_color_override("font_color", Color(0.62, 0.78, 0.74))
	add_child(how)


func _start_run() -> void:
	Sfx.play_ui()
	GameState.reset_run()
	get_tree().change_scene_to_file("res://scenes/cell_game.tscn")
