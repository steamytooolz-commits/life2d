extends Node2D
## A person in the city with a home, a job and a daily schedule.
## The origin is at the feet.

const City = preload("res://data/city.gd")
const Art = preload("res://scripts/art_library.gd")

var person_name := "Anna"
var job_name := "Shop helper"
var home_building: Dictionary = {}
var work_building: Dictionary = {}
var leisure_building: Dictionary = {}
var skin := Color("e8b98a")
var shirt := Color("4a90d9")
var city: Node2D = null
var life: RefCounted = null
var uses_bus := false
var person: Dictionary = {}
var person_id := -1
## Piece 6: a person can be hurt. The health bar is drawn above the head.
var health := 100.0
var max_health := 100.0
var dead := false
var stun_time := 0.0
var _hurt_flash := 0.0
var lines: Array[String] = [
	"Nice day, is it not?",
	"Good to see you.",
	"I am late for work.",
	"The city is busy today.",
]

var _state := "inside"
var _hidden := true
var _path: Array = []
var _path_index := 0
var _inside_building: Dictionary = {}
var _target: Dictionary = {}
var _hour := -1
var _wait := 0.0
var _bus_pending := false
var _speed := 44.0
var _walk_time := 0.0
var _moving := false
var _dir := 0
var sprite: Sprite2D

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = Art.person_texture(0)
	sprite.hframes = 4
	sprite.vframes = 5
	sprite.centered = true
	sprite.offset = Vector2(0, -12)
	sprite.scale = Vector2(1.2, 1.2)
	sprite.frame = 16
	add_child(sprite)

## What a person does at a given hour.
static func activity_for(hour_value: int) -> String:
	if hour_value < 7:
		return "home"
	if hour_value < 9:
		return "travel_work"
	if hour_value < 17:
		return "work"
	if hour_value < 21:
		return "leisure"
	return "home"

func setup(city_node: Node2D, home: Dictionary, work: Dictionary, leisure: Dictionary,
		new_name: String, new_job: String, new_skin: Color, new_shirt: Color) -> void:
	city = city_node
	home_building = home
	work_building = work
	leisure_building = leisure
	person_name = new_name
	job_name = new_job
	skin = new_skin
	shirt = new_shirt
	_inside_building = home
	_hidden = true
	if sprite != null:
		var index := absi(person_name.hash()) + person_id if person_id >= 0 else absi(person_name.hash())
		sprite.texture = Art.person_texture(index)
	if not home.is_empty():
		position = city.door_front(home)
	queue_redraw()

## Takes the damage of a weapon. Returns true when this person dies.
func take_damage(amount: float, stun: float = 0.0) -> bool:
	health = maxf(0.0, health - amount)
	stun_time = maxf(stun_time, stun)
	_hurt_flash = 0.45
	if health <= 0.0:
		dead = true
		visible = false
		_state = "inside"
		_moving = false
		queue_redraw()
		return true
	queue_redraw()
	return false

func _process(delta: float) -> void:
	if dead:
		visible = false
		return
	if _hurt_flash > 0.0:
		_hurt_flash = maxf(0.0, _hurt_flash - delta)
		queue_redraw()
	if stun_time > 0.0:
		stun_time = maxf(0.0, stun_time - delta)
		queue_redraw()
		return
	if city == null or life == null:
		return
	var hour_value: int = life.hour()
	if hour_value != _hour:
		_hour = hour_value
		_on_hour(hour_value)
	if _state == "walking":
		_walk(delta)
	elif _state == "waiting":
		_wait -= delta
		if _wait <= 0.0:
			_on_wait_done()
	visible = not _hidden
	if sprite != null:
		if _moving and not _hidden:
			var row: int = [0, 1, 2, 3][_dir]
			sprite.frame = row * 4 + int(_walk_time * 8.0) % 4
		else:
			sprite.frame = 16

func _on_hour(hour_value: int) -> void:
	var activity := activity_for(hour_value)
	# A simulated person has their own activity, chosen by the population.
	if not person.is_empty():
		match str(person.get("activity", "")):
			"travel":
				activity = "travel_work"
			"work":
				activity = "work"
			"leisure", "out":
				activity = "leisure"
			"home":
				activity = "home"
	match activity:
		"home":
			_go_to(home_building, false)
		"travel_work":
			_go_to(work_building, uses_bus)
		"work":
			_go_to(work_building, false)
		"leisure":
			_go_to(leisure_building, false)

func _go_to(building: Dictionary, by_bus: bool) -> void:
	if building.is_empty():
		return
	if not _hidden and building == _target and _state == "walking":
		return
	_target = building
	if _hidden and not _inside_building.is_empty() and building == _inside_building:
		return
	if _hidden and not _inside_building.is_empty():
		position = city.door_front(_inside_building)
	_hidden = false
	visible = true
	_bus_pending = by_bus
	var goal: Vector2 = city.door_front(building)
	if by_bus:
		var stop: Vector2 = city.nearest_prop("busstop", position)
		if stop != Vector2.ZERO and position.distance_to(stop) < 1200.0:
			goal = stop
	_path = city.find_path(position, goal)
	_path_index = 0
	if _path.is_empty():
		_arrive()
	else:
		_state = "walking"
	queue_redraw()

func _walk(delta: float) -> void:
	if _path_index >= _path.size():
		_arrive()
		return
	var target: Vector2 = _path[_path_index]
	var to_target := target - position
	if to_target.length() < 3.0:
		position = target
		_path_index += 1
		return
	var direction := to_target.normalized()
	if absf(direction.x) > absf(direction.y):
		_dir = 2 if direction.x > 0.0 else 1
	else:
		_dir = 0 if direction.y > 0.0 else 3
	position += direction * _speed * delta
	_walk_time += delta
	_moving = true
	queue_redraw()

func _arrive() -> void:
	_state = "inside"
	_moving = false
	if _bus_pending:
		_bus_pending = false
		_state = "waiting"
		_wait = 3.0
		return
	_hidden = true
	_inside_building = _target
	position = city.door_front(_target)
	queue_redraw()

func _on_wait_done() -> void:
	if _target.is_empty():
		_state = "inside"
		return
	_path = city.find_path(position, city.door_front(_target))
	_path_index = 0
	_state = "walking" if not _path.is_empty() else "inside"

## Takes the data of a simulated person and walks with that life.
func apply_person(data: Dictionary, home: Dictionary, work: Dictionary, leisure: Dictionary) -> void:
	person = data
	person_id = int(data.get("id", -1))
	setup(city, home, work, leisure, str(data.get("name", "A person")), str(data.get("job", "")),
			City.LOOKS[int(data.get("skin", 0)) % City.LOOKS.size()],
			City.SHIRTS[int(data.get("shirt", 0)) % City.SHIRTS.size()])
	_inside_building = home
	_hour = -1

func say_line() -> String:
	return lines[randi() % lines.size()]

func _draw() -> void:
	draw_circle(Vector2(0, -2), 6.0, Color(0, 0, 0, 0.20))
	draw_rect(Rect2(Vector2(-4, -3), Vector2(8, 2)), Color(0, 0, 0, 0.12))
	if dead or health >= max_health:
		return
	var ratio := clampf(health / max_health, 0.0, 1.0)
	draw_rect(Rect2(Vector2(-11, -32), Vector2(22, 4)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(Vector2(-11, -32), Vector2(22.0 * ratio, 4)),
		Color(0.9, 0.28, 0.25) if ratio < 0.5 else Color(0.95, 0.72, 0.25))
	if stun_time > 0.0:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(-10, -36), "stunned", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("9fe3ff"))
