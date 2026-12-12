extends Node2D
## The drop-off pin for a gig. It pulses so it is easy to see on the map.

const Art = preload("res://scripts/art_library.gd")

var _time := 0.0
var is_dropoff := true

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var pulse := 1.0 + sin(_time * 4.0) * 0.12
	draw_circle(Vector2.ZERO, 20.0 * pulse, Color(0.95, 0.75, 0.25, 0.18))
	draw_arc(Vector2.ZERO, 17.0 * pulse, 0, TAU, 24, Color("f6e7c8"), 2.0)
	for i in range(7):
		draw_line(Vector2(-6, -34 - i * 4), Vector2(6, -34 - i * 4), Color(0.9, 0.75, 0.3, 0.9 - i * 0.1), 5.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-9, -14), Vector2(9, -14), Vector2(0, -2)]), Color("f0b040"))
	draw_texture_rect(Art.icon("job"), Rect2(-8, -46, 16, 16), false)
