extends Control
## Landscape joystick in the lower left and drag-anywhere walking.
## Touch events use their own finger index, so the action buttons keep working.
## A short tap goes to the game (doors and people).

signal tapped(screen_pos: Vector2)

const JOY_RADIUS := 44.0
const JOY_KNOB := 18.0
const DRAG_RADIUS := 40.0
const TAP_MAX_MOVE := 14.0
const TAP_MAX_TIME_MS := 400

var _vector := Vector2.ZERO
var _joy_center := Vector2(66, 250)
var _joy_active := false
var _drag_active := false
var _drag_origin := Vector2.ZERO
var _press_origin := Vector2.ZERO
var _press_time := 0
var _press_moved := 0.0
var _touch_index := -1
var _mouse_down := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _joy_point() -> Vector2:
	return Vector2(66.0, size.y - 58.0)

func get_vector() -> Vector2:
	return _vector

func is_joy_active() -> bool:
	return _joy_active

## A finger start. The first finger owns the stick. Other fingers are ignored,
## so a second finger can press Jump or Use at the same time.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin(touch.position, touch.index)
		elif touch.index == _touch_index:
			_end(touch.position, touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update(drag.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mouse_down = true
			_begin(event.position, -2)
		elif _mouse_down:
			_mouse_down = false
			_end(event.position, -2)
	elif event is InputEventMouseMotion and _mouse_down:
		_update(event.position)

func _begin(pos: Vector2, index: int) -> void:
	if _touch_index != -1:
		return
	_touch_index = index
	_joy_center = _joy_point()
	_press_origin = pos
	_press_time = Time.get_ticks_msec()
	_press_moved = 0.0
	if pos.distance_to(_joy_center) < 100.0:
		_joy_active = true
		_drag_active = false
		_update(pos)
	else:
		_drag_active = true
		_joy_active = false
		_vector = Vector2.ZERO
	queue_redraw()

func _update(pos: Vector2) -> void:
	if _joy_active:
		var offset := pos - _joy_center
		_press_moved = maxf(_press_moved, offset.length())
		_vector = offset.limit_length(JOY_RADIUS) / JOY_RADIUS
	else:
		var offset := pos - _press_origin
		_press_moved = maxf(_press_moved, offset.length())
		_vector = offset.limit_length(DRAG_RADIUS) / DRAG_RADIUS
	queue_redraw()

func _end(pos: Vector2, index: int) -> void:
	if index != _touch_index:
		return
	var was_active := _joy_active or _drag_active
	_touch_index = -1
	_joy_active = false
	_drag_active = false
	_vector = Vector2.ZERO
	if was_active:
		var quick := Time.get_ticks_msec() - _press_time < TAP_MAX_TIME_MS
		if quick and _press_moved < TAP_MAX_MOVE:
			tapped.emit(pos)
	queue_redraw()

func _draw() -> void:
	_joy_center = _joy_point()
	draw_circle(_joy_center, JOY_RADIUS, Color(0.10, 0.13, 0.18, 0.30))
	draw_circle(_joy_center, JOY_RADIUS, Color(0.85, 0.90, 1.0, 0.25))
	draw_circle(_joy_center, JOY_RADIUS - 3.0, Color(0.10, 0.13, 0.18, 0.30))
	var knob := _joy_center + _vector.limit_length(1.0) * (JOY_RADIUS - JOY_KNOB + 5.0)
	draw_circle(knob, JOY_KNOB, Color(0.78, 0.84, 0.92, 0.75))
	draw_circle(knob, JOY_KNOB - 4.0, Color(0.92, 0.95, 1.0, 0.9))
