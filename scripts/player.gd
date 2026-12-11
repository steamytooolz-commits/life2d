extends Node2D
## The player character. Walks in four directions with a small bob.
## The origin is at the feet.

const SPEED := 132.0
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

var _moving := false
var _walk_time := 0.0

func _process(delta: float) -> void:
	var move := input_vector
	if move.length() > 1.0:
		move = move.normalized()
	_moving = move.length() > 0.05
	if _moving:
		var factor := 1.0
		if GameState.life != null:
			factor = GameState.life.walk_factor()
		_walk_time += delta
		_update_facing(move)
		_try_move(move * SPEED * factor * delta)
	queue_redraw()

func _update_facing(move: Vector2) -> void:
	if absf(move.x) > absf(move.y):
		facing = 3 if move.x > 0.0 else 2
	else:
		facing = 0 if move.y > 0.0 else 1

func _try_move(step: Vector2) -> void:
	var next_x := position + Vector2(step.x, 0.0)
	if _can_stand(next_x):
		position = next_x
	var next_y := position + Vector2(0.0, step.y)
	if _can_stand(next_y):
		position = next_y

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
		if world.is_solid(feet + offset):
			return false
	return true

func _draw() -> void:
	var bob := 0.0
	if _moving:
		bob = -2.0 if int(_walk_time * 7.0) % 2 == 0 else 0.0
	var base := Vector2(0.0, bob)

	# Shadow stays on the ground.
	draw_circle(Vector2(0, -3), 9.0, Color(0, 0, 0, 0.22))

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
	# Hair and face.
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
