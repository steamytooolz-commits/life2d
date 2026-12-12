extends Node2D
## A door that swings open when the player comes close.

var player: Node2D = null

func setup(player_node: Node2D, door_pos: Vector2) -> void:
	player = player_node
	position = door_pos

func _process(delta: float) -> void:
	if player == null:
		return
	var target := -1.15 if player.position.distance_to(position) < 72.0 else 0.0
	rotation = lerp(rotation, target, clampf(delta * 9.0, 0.0, 1.0))

func _draw() -> void:
	draw_rect(Rect2(Vector2(-2, -20), Vector2(5, 40)), Color("8a5a33"))
	draw_circle(Vector2(1, 16), 2.0, Color("f0d58a"))
