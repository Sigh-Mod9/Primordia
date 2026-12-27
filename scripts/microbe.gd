extends Node2D

enum Kind { GRAZER, HUNTER, LURKER }

var kind: Kind = Kind.GRAZER
var radius := 13.0
var hp := 2
var speed := 28.0
var contact_damage := 1
var xp_value := 3
var velocity := Vector2.ZERO
var wander_timer := 0.0
var lunge_timer := 0.0
var revealed := false
var sting_cooldown := 0.0
var player: Node2D
var dish_radius := 900.0

func setup(p_kind: Kind, p_player: Node2D, p_dish_radius: float) -> void:
	kind = p_kind
	player = p_player
	dish_radius = p_dish_radius
	var kind_name := "grazer"
	match kind:
		Kind.GRAZER:
			kind_name = "grazer"
			radius = 13.0
			speed = 26.0 + GameState.wave * 1.4
		Kind.HUNTER:
			kind_name = "hunter"
			radius = 12.0
			speed = 48.0 + GameState.wave * 2.0
		Kind.LURKER:
			kind_name = "lurker"
			radius = 16.0
			speed = 18.0
	var data := GameState.enemy_data(kind_name)
	hp = int(data.get("hp", 2))
	contact_damage = int(data.get("damage", 1))
	xp_value = int(data.get("xp", 3))
	_pick_wander()
	queue_redraw()


func _process(delta: float) -> void:
	sting_cooldown = max(0.0, sting_cooldown - delta)
	if player == null or not is_instance_valid(player):
		return
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	revealed = dist <= GameState.vision + 10.0

	match kind:
		Kind.GRAZER:
			wander_timer -= delta
			if wander_timer <= 0.0:
				_pick_wander()
			velocity = velocity.lerp(velocity.normalized() * speed if velocity.length() > 0.1 else Vector2.RIGHT * speed, 0.08)
		Kind.HUNTER:
			if dist < 260.0:
				velocity = to_player.normalized() * speed
			else:
				wander_timer -= delta
				if wander_timer <= 0.0:
					_pick_wander()
		Kind.LURKER:
			lunge_timer -= delta
			if dist < GameState.vision * 0.72 and lunge_timer <= 0.0:
				velocity = to_player.normalized() * (speed + 92.0)
				lunge_timer = 1.6
			elif velocity.length() > speed + 10.0:
				velocity = velocity.lerp(Vector2.ZERO, 1.8 * delta)
			else:
				velocity = velocity.lerp(Vector2.ZERO, 0.6 * delta)

	global_position += velocity * delta
	if global_position.length() > dish_radius - radius:
		global_position = global_position.normalized() * (dish_radius - radius)
		velocity = -velocity

	if GameState.sting > 0 and dist < radius + 18.0 and sting_cooldown <= 0.0:
		take_damage(GameState.sting)
		sting_cooldown = 0.45

	queue_redraw()


func take_damage(amount: int) -> void:
	hp -= amount
	if hp <= 0:
		queue_free()


func _pick_wander() -> void:
	var angle := randf() * TAU
	velocity = Vector2.from_angle(angle) * speed
	wander_timer = randf_range(0.8, 2.2)


func _draw() -> void:
	var alpha := 1.0
	if kind == Kind.LURKER and not revealed:
		alpha = 0.0
	elif kind == Kind.LURKER:
		alpha = 0.95
	if alpha <= 0.01:
		return

	match kind:
		Kind.GRAZER:
			draw_circle(Vector2.ZERO, radius, Color(0.95, 0.38, 0.36, 0.96 * alpha))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(0.95, 0.7, 0.65, alpha), 2.0)
			draw_circle(Vector2(3, -2), 2.4, Color(0.2, 0.08, 0.08, alpha))
		Kind.HUNTER:
			var dir := velocity.normalized() if velocity.length() > 0.1 else Vector2.RIGHT
			var side := Vector2(-dir.y, dir.x)
			var pts := PackedVector2Array([
				dir * (radius + 4.0),
				-dir * radius + side * radius * 0.8,
				-dir * radius - side * radius * 0.8
			])
			draw_colored_polygon(pts, Color(1.0, 0.62, 0.22, 0.96 * alpha))
			draw_circle(dir * 3.0, 2.2, Color(0.15, 0.08, 0.04, alpha))
		Kind.LURKER:
			draw_circle(Vector2.ZERO, radius + 3.0, Color(0.25, 0.12, 0.32, 0.35 * alpha))
			draw_circle(Vector2.ZERO, radius, Color(0.42, 0.29, 0.54, 0.95 * alpha))
			draw_circle(Vector2(-4, -3), 2.6, Color(0.95, 0.85, 0.4, alpha))
			draw_circle(Vector2(4, -3), 2.6, Color(0.95, 0.85, 0.4, alpha))
			draw_arc(Vector2.ZERO, radius, 0.2, PI - 0.2, 12, Color(0.15, 0.08, 0.18, alpha), 1.6)
