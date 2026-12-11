extends Node2D
## A car that drives a loop on the roads and stops at crossings.

var route: Array = []
var route_index := 0
var speed := 150.0
var body_color := Color("8a3a3a")
var _wait := 0.0
var _angle := 0.0

func setup(points: Array, color: Color) -> void:
	route = points
	if not route.is_empty():
		position = route[0]
	body_color = color
	queue_redraw()

func _process(delta: float) -> void:
	if route.size() < 2:
		return
	if _wait > 0.0:
		_wait -= delta
		return
	var target: Vector2 = route[route_index]
	var to_target := target - position
	if to_target.length() < 4.0:
		position = target
		route_index = (route_index + 1) % route.size()
		_wait = 0.7
		return
	var direction := to_target.normalized()
	_angle = direction.angle()
	position += direction * speed * delta
	queue_redraw()

func _draw() -> void:
	var car := Rect2(Vector2(-14, -8), Vector2(28, 16))
	draw_rect(car, body_color.darkened(0.25))
	draw_rect(Rect2(Vector2(-10, -7), Vector2(20, 14)), body_color)
	draw_rect(Rect2(Vector2(-5, -5), Vector2(10, 10)), Color("cfe3f0"))
	draw_rect(Rect2(Vector2(9, -6), Vector2(3, 4)), Color("f0e0a0"))
	draw_rect(Rect2(Vector2(9, 2), Vector2(3, 4)), Color("f0e0a0"))
