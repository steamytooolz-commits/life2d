extends Control
## The thumb stick, rebuilt for a real phone.
##
## The stick floats: a touch in the left part of the screen puts the base under
## that finger. A drag that starts anywhere else still walks, as a fallback.
## One finger owns the stick. Other fingers work the Jump, Use, Hit and Aim
## buttons, so the stick never fights them.
##
## Touches are read in _input, not _unhandled_input: a HUD Control can eat an
## unhandled touch, and that made the stick dead on the owner's phone.
## The first finger of a touch is tracked by its own id, so a mouse event that
## the system makes from the same touch can no longer steal the stick.

signal tapped(screen_pos: Vector2)

const BASE_RADIUS := 62.0
const KNOB_RADIUS := 26.0
const FULL_SPEED_RADIUS := 44.0
const DEAD_ZONE := 4.0
const TAP_MAX_MOVE := 16.0
const TAP_MAX_TIME_MS := 400
const LEFT_PART := 0.55
const NO_FINGER := -1
const MOUSE_FINGER := -2

var _vector := Vector2.ZERO
var _finger := NO_FINGER
var _base := Vector2.ZERO
var _origin := Vector2.ZERO
var _float_stick := false
var _drag_mode := false
var _press_time := 0
var _press_moved := 0.0
var _mouse_down := false
var _debug := false
var _last_pos := Vector2.ZERO
var _last_index := NO_FINGER
var _player_speed := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base = _joy_point()
	# Input runs even while the HUD holds other touches.
	set_process_input(true)

## Where the stick sits when no finger is on it.
func _joy_point() -> Vector2:
	return Vector2(66.0, size.y - 58.0)

func get_vector() -> Vector2:
	return _vector

func is_joy_active() -> bool:
	return _finger != NO_FINGER

func get_finger() -> int:
	return _finger

func get_base() -> Vector2:
	return _base

func set_debug_visible(value: bool) -> void:
	_debug = value
	queue_redraw()

func is_debug_visible() -> bool:
	return _debug

func set_player_speed(value: float) -> void:
	_player_speed = value

## Tests and the debug line read this. It says what the game last received.
func get_debug_text() -> String:
	return "touch %d  at %d,%d  move %+.2f,%+.2f  speed %d" % [
		_last_index, int(_last_pos.x), int(_last_pos.y),
		_vector.x, _vector.y, int(round(_player_speed))]

## A touch can arrive in viewport pixels or, on some phones, in raw screen
## pixels. A point outside the viewport is scaled from the window size.
func to_local_point(pos: Vector2) -> Vector2:
	var view := size
	if view.x <= 0.0 or view.y <= 0.0:
		return pos
	if pos.x >= 0.0 and pos.x <= view.x and pos.y >= 0.0 and pos.y <= view.y:
		return pos
	var window := Vector2(get_window().size)
	if window.x > 0.0 and window.y > 0.0:
		return pos * view / window
	return pos

func _input(event: InputEvent) -> void:
	if is_inside_tree() and get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_press(to_local_point(touch.position), touch.index)
		elif touch.index == _finger:
			_release(touch.position)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _finger:
			_move(to_local_point(drag.position))
		elif _finger == MOUSE_FINGER:
			# The real finger can still take over from the mouse copy.
			_pass_to_touch(drag)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			# A touch already owns the stick. The mouse copy must not take it.
			if _finger != NO_FINGER and _finger != MOUSE_FINGER:
				return
			_mouse_down = true
			_press(to_local_point(event.position), MOUSE_FINGER)
		elif _mouse_down:
			_mouse_down = false
			_release(event.position)
	elif event is InputEventMouseMotion and _mouse_down and _finger == MOUSE_FINGER:
		_move(to_local_point(event.position))

## Kept for old callers and tests: the same handler, one event.
func _unhandled_input(event: InputEvent) -> void:
	_input(event)

func _pass_to_touch(drag: InputEventScreenDrag) -> void:
	_mouse_down = false
	_finger = drag.index
	_last_index = drag.index
	_move(to_local_point(drag.position))

func _press(pos: Vector2, index: int) -> void:
	if _finger != NO_FINGER:
		return
	_finger = index
	_last_index = index
	_last_pos = pos
	_origin = pos
	_press_time = Time.get_ticks_msec()
	_press_moved = 0.0
	_vector = Vector2.ZERO
	# The left part of the screen floats the base under the thumb.
	if pos.x <= size.x * LEFT_PART and pos.y >= size.y * 0.12:
		_float_stick = true
		_drag_mode = false
		_base = _clamp_base(pos)
	else:
		_float_stick = false
		_drag_mode = true
	queue_redraw()

func _clamp_base(pos: Vector2) -> Vector2:
	var margin := BASE_RADIUS * 0.35
	return Vector2(clampf(pos.x, margin, size.x - margin), clampf(pos.y, margin, size.y - margin))

func _move(pos: Vector2) -> void:
	_last_pos = pos
	if _finger == NO_FINGER:
		return
	var offset := pos - (_base if _float_stick and not _drag_mode else _origin)
	_press_moved = maxf(_press_moved, offset.length())
	if offset.length() < DEAD_ZONE:
		offset = Vector2.ZERO
	_vector = Vector2.ZERO if offset == Vector2.ZERO else offset.limit_length(FULL_SPEED_RADIUS) / FULL_SPEED_RADIUS
	queue_redraw()

func _release(pos: Vector2) -> void:
	if _finger == NO_FINGER:
		return
	_last_pos = pos
	var was_active := _finger != NO_FINGER
	var quick := Time.get_ticks_msec() - _press_time < TAP_MAX_TIME_MS
	var small := _press_moved < TAP_MAX_MOVE
	_finger = NO_FINGER
	_float_stick = false
	_drag_mode = false
	_vector = Vector2.ZERO
	_base = _joy_point()
	if was_active and quick and small:
		tapped.emit(pos)
	queue_redraw()

func _draw() -> void:
	if size.x <= 0.0:
		return
	_base = _base if (_float_stick and is_joy_active()) else _joy_point()
	var touched := is_joy_active()
	var edge := Color(0.30, 0.42, 0.58, 0.55) if not touched else Color(0.55, 0.78, 1.0, 0.75)
	if touched:
		draw_circle(_base, BASE_RADIUS + 14.0, Color(0.35, 0.65, 1.0, 0.12))
		draw_circle(_base, BASE_RADIUS + 6.0, Color(0.45, 0.75, 1.0, 0.16))
	draw_circle(_base, BASE_RADIUS, Color(0.07, 0.10, 0.15, 0.42))
	draw_arc(_base, BASE_RADIUS - 1.0, 0.0, TAU, 40, edge, 2.0, true)
	draw_arc(_base, BASE_RADIUS * 0.55, 0.0, TAU, 28, Color(1, 1, 1, 0.10), 1.0, true)
	var knob := _base + _vector.limit_length(1.0) * (BASE_RADIUS - KNOB_RADIUS + 4.0)
	draw_circle(knob, KNOB_RADIUS, Color(0.62, 0.86, 1.0, 0.55) if touched else Color(0.45, 0.55, 0.68, 0.55))
	draw_circle(knob, KNOB_RADIUS - 6.0, Color(0.95, 0.99, 1.0, 0.95))
	if _debug:
		var font := ThemeDB.fallback_font
		var text := get_debug_text()
		draw_rect(Rect2(Vector2(4, 4), Vector2(300, 20)), Color(0, 0, 0, 0.6))
		draw_string(font, Vector2(8, 19), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("8ef0a8"))
