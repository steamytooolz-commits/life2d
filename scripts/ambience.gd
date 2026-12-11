extends Node2D
## Small life: three birds over the park, a cat by the lake, leaves on the wind.
## Very few shapes and one redraw per frame.

var _time := 0.0
var _park := Vector2(1900, 620)
var _cat := Vector2(1700, 780)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	# Birds: two small wings each, circling the park.
	for i in range(3):
		var angle := _time * (0.5 + i * 0.13) + i * 2.1
		var center := _park + Vector2(cos(angle) * (120.0 + i * 40.0), sin(angle) * (60.0 + i * 20.0))
		var flap := 2.0 if int(_time * 8.0) % 2 == 0 else 0.0
		draw_rect(Rect2(center + Vector2(-4, -flap), Vector2(4, 2)), Color("3a3a44"))
		draw_rect(Rect2(center + Vector2(0, -flap), Vector2(4, 2)), Color("3a3a44"))
		draw_rect(Rect2(center + Vector2(-1, 0), Vector2(2, 2)), Color("3a3a44"))
	# A cat sleeping by the lake.
	draw_rect(Rect2(_cat + Vector2(-6, -6), Vector2(12, 6)), Color("a88a6a"))
	draw_rect(Rect2(_cat + Vector2(4, -10), Vector2(6, 5)), Color("a88a6a"))
	draw_rect(Rect2(_cat + Vector2(5, -11), Vector2(2, 2)), Color("8a7050"))
	draw_rect(Rect2(_cat + Vector2(8, -11), Vector2(2, 2)), Color("8a7050"))
	# Leaves drifting on the wind.
	for i in range(6):
		var t := _time * (14.0 + i * 3.0)
		var x := fposmod(t + i * 90.0, 420.0) - 60.0 + _park.x
		var y := _park.y + 40.0 + sin(t * 0.2 + i) * 14.0 + i * 7.0
		draw_rect(Rect2(Vector2(x, y), Vector2(3, 2)), Color("c9a24a"))
