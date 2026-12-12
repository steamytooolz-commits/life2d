extends Node2D
## A police officer who runs after the player during a chase.

var target: Node2D = null
var speed := 148.0

func setup(player_node: Node2D) -> void:
	target = player_node
	z_index = 3

func _process(delta: float) -> void:
	if target == null:
		return
	var to_target: Vector2 = target.position - position
	if to_target.length() > 8.0:
		position += to_target.normalized() * speed * delta
	queue_redraw()

func distance_to_target() -> float:
	if target == null:
		return 9999.0
	return position.distance_to(target.position)

func _draw() -> void:
	var flash := int(Time.get_ticks_msec() / 220) % 2 == 0
	draw_circle(Vector2(0, -2), 6.0, Color(0, 0, 0, 0.25))
	draw_rect(Rect2(Vector2(-5, -18), Vector2(10, 14)), Color("2a3f6a"))
	draw_rect(Rect2(Vector2(-4, -27), Vector2(8, 9)), Color("e8b98a"))
	draw_rect(Rect2(Vector2(-5, -29), Vector2(10, 4)), Color("1a2a4a"))
	draw_circle(Vector2(0, -31), 3.0, Color("ff6a6a") if flash else Color("6a9aff"))
