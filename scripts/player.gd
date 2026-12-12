extends Node2D
## The player: top-down movement with acceleration, friction, a run, a jump,
## footstep puffs and splashes. The origin is at the feet.

signal landed_hard(high_place: bool)

const SPEED := 132.0
const ACCEL := 760.0
const FRICTION := 1050.0
const RUN_MULT := 1.45
const GRAVITY := 900.0
const SKIN := Color("f0c49a")
const HAIR := Color("4a3423")
const SHIRT := Color("4a90d9")
const PANTS := Color("2f3d57")
const SHOE := Color("3b2b1f")
const EYE := Color("2a2a2a")

## 0 = down, 1 = up, 2 = left, 3 = right
var facing := 0
var input_vector := Vector2.ZERO
var world: Node = null
var velocity := Vector2.ZERO
var running := false
var wet_weather := false

var _moving := false
var _walk_time := 0.0
var _jump_z := 0.0
var _jump_vz := 0.0
var _on_branch := false
var _fall_high := false
var _climb_wait := 0.0
var _step_timer := 0.0
var _tree_timer := 0.0
var _steps: Array = []

func _process(delta: float) -> void:
	_climb_wait = maxf(0.0, _climb_wait - delta)
	_animate_steps(delta)
	if _on_branch:
		queue_redraw()
		return
	var move := input_vector
	if move.length() > 1.0:
		move = move.normalized()
	_moving = move.length() > 0.05
	var life: RefCounted = GameState.life if GameState.life != null else null
	var factor := 1.0
	if life != null:
		factor = life.walk_factor()
	if _moving:
		_update_facing(move)
		_walk_time += delta
	var max_speed := SPEED * factor
	if running and (life == null or life.can_run()):
		max_speed *= RUN_MULT
	if world != null and world.puddle_at(position):
		max_speed *= 0.9
	var accel := ACCEL
	var friction := FRICTION
	if wet_weather:
		accel *= 0.55
		friction *= 0.45
	if _moving:
		velocity = velocity.move_toward(move * max_speed, accel * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	_try_move(velocity * delta)
	if running and _moving and life != null:
		life.add_need("energy", -0.42 * delta)
	_jump_step(delta)
	if _moving:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.11 if running else 0.22
			_add_step()
		_tree_timer -= delta
		if _tree_timer <= 0.0 and world != null:
			_tree_timer = 0.4
			world.shake_at(position)
	queue_redraw()

func _jump_step(delta: float) -> void:
	if _jump_z <= 0.0 and _jump_vz <= 0.0:
		return
	_jump_vz -= GRAVITY * delta
	_jump_z += _jump_vz * delta
	if _jump_z <= 0.0:
		_jump_z = 0.0
		_jump_vz = 0.0
		if _fall_high:
			_fall_high = false
			landed_hard.emit(true)
		else:
			landed_hard.emit(false)

## Main calls this from the jump button. Hold longer to jump higher.
func request_jump(hold: float = 0.2) -> void:
	var life: RefCounted = GameState.life if GameState.life != null else null
	if _on_branch:
		_on_branch = false
		_fall_high = true
		_jump_z = 58.0
		_jump_vz = 0.0
		return
	if _jump_z > 0.0 and _jump_vz > 0.0:
		return
	if world != null and _climb_wait <= 0.0:
		var high: Dictionary = world.nearest_high_place(position)
		if not high.is_empty():
			_on_branch = true
			_jump_z = 52.0
			_jump_vz = 0.0
			_climb_wait = 1.2
			return
	if life != null and not life.can_jump():
		return
	if _jump_z <= 0.0:
		_jump_vz = clampf(250.0 + hold * 120.0, 250.0, 390.0)
		_jump_z = 1.0

func is_on_branch() -> bool:
	return _on_branch

func jump_height() -> float:
	return _jump_z

func _update_facing(move: Vector2) -> void:
	if absf(move.x) > absf(move.y):
		facing = 3 if move.x > 0.0 else 2
	else:
		facing = 0 if move.y > 0.0 else 1

func _try_move(step: Vector2) -> void:
	if step.length() < 0.001:
		return
	var next_x := position + Vector2(step.x, 0.0)
	if _can_stand(next_x):
		position = next_x
	else:
		velocity.x = 0.0
	var next_y := position + Vector2(0.0, step.y)
	if _can_stand(next_y):
		position = next_y
	else:
		velocity.y = 0.0

func _can_stand(feet: Vector2) -> bool:
	if world == null:
		return true
	if feet.x < 12.0 or feet.x > world.world_size.x - 12.0:
		return false
	if feet.y < 12.0 or feet.y > world.world_size.y - 4.0:
		return false
	var points := [
		Vector2(-9, -4), Vector2(9, -4),
		Vector2(-9, -22), Vector2(9, -22),
	]
	for offset in points:
		var spot: Vector2 = feet + offset
		if world.is_solid(spot):
			return false
		# A low fence or bench blocks only while the feet are on the ground.
		if _jump_z < 14.0 and world.is_low_obstacle(spot):
			return false
	return true

func _add_step() -> void:
	var splash: bool = world != null and world.puddle_at(position)
	_steps.append({"pos": position, "age": 0.0, "splash": splash})
	while _steps.size() > 12:
		_steps.remove_at(0)

func _animate_steps(delta: float) -> void:
	var kept: Array = []
	for step in _steps:
		step["age"] = float(step["age"]) + delta
		if float(step["age"]) < 0.5:
			kept.append(step)
	_steps = kept

func _draw() -> void:
	var jump := _jump_z
	var bob := 0.0
	if _moving and jump <= 0.0:
		bob = -2.0 if int(_walk_time * 7.0) % 2 == 0 else 0.0
	var base := Vector2(0.0, bob - jump)
	# Footstep puffs and splashes stay on the ground.
	for step in _steps:
		var age := float(step["age"])
		var fade := clampf(1.0 - age / 0.5, 0.0, 1.0)
		var local: Vector2 = step["pos"] - position
		if bool(step["splash"]):
			draw_circle(local, 4.0 + age * 8.0, Color(0.6, 0.8, 1.0, 0.5 * fade))
		else:
			draw_circle(local, 2.5 + age * 4.0, Color(0.75, 0.72, 0.6, 0.35 * fade))
	# Shadow stays on the ground and shrinks with height.
	var shadow_scale := clampf(1.0 - jump / 150.0, 0.35, 1.0)
	draw_circle(Vector2(0, -3), 9.0 * shadow_scale, Color(0, 0, 0, 0.22 * shadow_scale))

	# Legs.
	var leg_lift := 0.0
	if _moving:
		leg_lift = 2.0 if int(_walk_time * 7.0) % 2 == 0 else -2.0
	draw_rect(Rect2(base + Vector2(-7, -11), Vector2(6, 10)), PANTS)
	draw_rect(Rect2(base + Vector2(1, -11 + leg_lift), Vector2(6, 10)), PANTS)
	draw_rect(Rect2(base + Vector2(-8, -3), Vector2(8, 3)), SHOE)
	draw_rect(Rect2(base + Vector2(0, -3 + leg_lift), Vector2(8, 3)), SHOE)

	# Body and arms.
	draw_rect(Rect2(base + Vector2(-8, -25), Vector2(16, 15)), SHIRT)
	draw_rect(Rect2(base + Vector2(-11, -23), Vector2(4, 12)), SKIN)
	draw_rect(Rect2(base + Vector2(7, -23), Vector2(4, 12)), SKIN)

	# Head.
	draw_rect(Rect2(base + Vector2(-7, -39), Vector2(14, 14)), SKIN)
	match facing:
		0:
			draw_rect(Rect2(base + Vector2(-8, -40), Vector2(16, 6)), HAIR)
			draw_rect(Rect2(base + Vector2(-8, -35), Vector2(2, 6)), HAIR)
			draw_rect(Rect2(base + Vector2(6, -35), Vector2(2, 6)), HAIR)
			draw_rect(Rect2(base + Vector2(-4, -31), Vector2(2, 2)), EYE)
			draw_rect(Rect2(base + Vector2(2, -31), Vector2(2, 2)), EYE)
		1:
			draw_rect(Rect2(base + Vector2(-8, -40), Vector2(16, 14)), HAIR)
		2:
			draw_rect(Rect2(base + Vector2(-8, -40), Vector2(16, 6)), HAIR)
			draw_rect(Rect2(base + Vector2(-8, -35), Vector2(3, 7)), HAIR)
			draw_rect(Rect2(base + Vector2(-7, -31), Vector2(2, 2)), EYE)
		3:
			draw_rect(Rect2(base + Vector2(-8, -40), Vector2(16, 6)), HAIR)
			draw_rect(Rect2(base + Vector2(5, -35), Vector2(3, 7)), HAIR)
			draw_rect(Rect2(base + Vector2(3, -31), Vector2(2, 2)), EYE)
