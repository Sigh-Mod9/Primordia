extends Control

signal moved(vector: Vector2)

var _active := false
var _pointer_id := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
var _vector := Vector2.ZERO
var enabled := true

const RADIUS := 92.0
const DEADZONE := 0.12

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reset_rest_pose()


func get_vector() -> Vector2:
	if not enabled:
		return Vector2.ZERO
	return _vector


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		_release()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		if not _active:
			_reset_rest_pose()
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	# Full-screen fallback so drag still works if GUI picking misses the stick.
	var pos := Vector2.ZERO
	if event is InputEventScreenTouch:
		pos = (event as InputEventScreenTouch).position
	elif event is InputEventScreenDrag:
		pos = (event as InputEventScreenDrag).position
	elif event is InputEventMouse:
		pos = (event as InputEventMouse).position
	else:
		return
	if pos.y < 170.0 and not _active:
		return
	_gui_input(event)


func _gui_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and not _active:
			_begin(touch.position, touch.index)
			accept_event()
		elif not touch.pressed and touch.index == _pointer_id:
			_release()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _active and drag.index == _pointer_id:
			_drag(drag.position)
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and not _active:
			_begin(mouse.position, 0)
			accept_event()
		elif not mouse.pressed and _pointer_id == 0:
			_release()
			accept_event()
	elif event is InputEventMouseMotion and _active and _pointer_id == 0:
		_drag((event as InputEventMouseMotion).position)
		accept_event()


func _begin(pos: Vector2, pointer_id: int) -> void:
	_active = true
	_pointer_id = pointer_id
	_origin = pos
	_knob = pos
	_vector = Vector2.ZERO
	queue_redraw()


func _drag(pos: Vector2) -> void:
	var delta := pos - _origin
	if delta.length() > RADIUS:
		delta = delta.normalized() * RADIUS
	_knob = _origin + delta
	_vector = delta / RADIUS
	if _vector.length() < DEADZONE:
		_vector = Vector2.ZERO
	moved.emit(_vector)
	queue_redraw()


func _release() -> void:
	_active = false
	_pointer_id = -1
	_vector = Vector2.ZERO
	_reset_rest_pose()
	moved.emit(_vector)
	queue_redraw()


func _play_size() -> Vector2:
	if size.x > 8.0 and size.y > 8.0:
		return size
	return get_viewport_rect().size


func _reset_rest_pose() -> void:
	var play := _play_size()
	_origin = Vector2(play.x * 0.2, play.y * 0.8)
	_knob = _origin


func _draw() -> void:
	if not enabled:
		return
	var base_alpha := 0.42 if _active else 0.28
	draw_circle(_origin, RADIUS, Color(0.35, 0.7, 0.66, base_alpha))
	draw_arc(_origin, RADIUS, 0.0, TAU, 48, Color(0.85, 1.0, 0.95, 0.7), 3.0)
	draw_circle(_knob, 34.0, Color(0.9, 1.0, 0.95, 0.75 if _active else 0.45))
