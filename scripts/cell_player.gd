extends Node2D

var radius := 10.0
var facing := Vector2.RIGHT
var osmosis_target: Node2D = null
var osmosis_progress := 0.0
var body: Node2D

func _ready() -> void:
	body = Node2D.new()
	body.set_script(load("res://scripts/cube_body.gd"))
	add_child(body)
	body.configure(GameState.stage_id, GameState.cube_count)
	radius = body.body_radius()


func _process(_delta: float) -> void:
	if body != null:
		radius = body.body_radius()
	queue_redraw()


func look_toward(direction: Vector2, amount: float = 0.0) -> void:
	if direction.length() > 0.05:
		facing = direction.normalized()
	if body != null:
		body.set_motion(facing, amount)


func flash_hurt() -> void:
	if body != null:
		body.flash_hurt()


func pulse_eat() -> void:
	if body != null:
		body.pulse_eat()


func sync_form() -> void:
	if body == null:
		return
	if body.stage_id != GameState.stage_id:
		body.configure(GameState.stage_id, GameState.cube_count)
	else:
		body.sync_cubes(GameState.cube_count)
	radius = body.body_radius()


func play_invert(next_stage: String, next_count: int) -> void:
	if body != null:
		body.play_invert(next_stage, next_count)


func is_inverting() -> bool:
	return body != null and body.is_inverting()


func _draw() -> void:
	draw_circle(Vector2.ZERO, GameState.vision, Color(0.45, 0.85, 0.75, 0.05))
	draw_arc(Vector2.ZERO, GameState.vision, 0.0, TAU, 48, Color(0.7, 0.95, 0.88, 0.28), 2.0)
	if osmosis_target != null and is_instance_valid(osmosis_target) and osmosis_progress > 0.0:
		draw_arc(Vector2.ZERO, radius + 8.0, -PI * 0.5, -PI * 0.5 + TAU * osmosis_progress, 24, Color(0.83, 0.96, 0.54, 0.85), 2.0)
