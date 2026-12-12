extends Node2D
## A car that drives a loop on the roads and stops at crossings.

const Art = preload("res://scripts/art_library.gd")

var route: Array = []
var route_index := 0
var speed := 150.0
var body_color := Color("8a3a3a")
var _wait := 0.0
var _angle := 0.0
var _tex_index := 0
var sprite: Sprite2D

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = Art.car_texture(_tex_index)
	sprite.centered = true
	add_child(sprite)

func setup(points: Array, color: Color) -> void:
	route = points
	if not route.is_empty():
		position = route[0]
	body_color = color
	_tex_index = absi(color.to_rgba32()) % 24
	if sprite != null:
		sprite.texture = Art.car_texture(_tex_index)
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
	if sprite != null:
		sprite.rotation = _angle
	position += direction * speed * delta

func _draw() -> void:
	draw_circle(Vector2(0, 4), 12.0, Color(0, 0, 0, 0.15))
