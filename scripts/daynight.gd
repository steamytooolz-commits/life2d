extends Node2D
## Sky tint by the hour and street lamp glows at night.

var city: Node2D = null
var life: RefCounted = null
var modulate_node: CanvasModulate = null
var darkness := 0.0

var _last_hour := -1
var _last_weather := ""

func setup(city_map: Node2D, life_model: RefCounted, night_modulate: CanvasModulate) -> void:
	city = city_map
	life = life_model
	modulate_node = night_modulate
	_apply(true)

func _process(_delta: float) -> void:
	_apply(false)

func _apply(force: bool) -> void:
	if life == null:
		return
	var hour_value: int = life.hour()
	if not force and hour_value == _last_hour and life.weather == _last_weather:
		return
	_last_hour = hour_value
	_last_weather = life.weather
	if modulate_node != null:
		modulate_node.color = sky_color(hour_value, life.weather)
	darkness = day_darkness(hour_value)
	queue_redraw()

## The colour the whole canvas is multiplied by.
static func sky_color(hour_value: int, weather: String) -> Color:
	var night := Color(0.30, 0.36, 0.58)
	var day := Color(1.0, 1.0, 1.0)
	var dusk := Color(0.88, 0.70, 0.56)
	var tint := day
	if hour_value < 5:
		tint = night
	elif hour_value < 7:
		tint = night.lerp(day, (hour_value - 5) / 2.0)
	elif hour_value < 18:
		tint = day
	elif hour_value < 20:
		tint = day.lerp(dusk, (hour_value - 18) / 2.0)
	elif hour_value < 22:
		tint = dusk.lerp(night, (hour_value - 20) / 2.0)
	else:
		tint = night
	match weather:
		"rain":
			tint = tint.lerp(Color(0.62, 0.68, 0.78), 0.35)
		"storm":
			tint = tint.lerp(Color(0.42, 0.46, 0.58), 0.5)
	return tint

## 0 in daylight, 1 at night.
static func day_darkness(hour_value: int) -> float:
	if hour_value >= 7 and hour_value < 19:
		return 0.0
	if hour_value >= 19 and hour_value < 22:
		return (hour_value - 19) / 3.0
	if hour_value >= 22 or hour_value < 5:
		return 1.0
	return maxf(0.0, (6.0 - hour_value) / 2.0)

func _draw() -> void:
	if darkness <= 0.0 or city == null:
		return
	var alpha := 0.22 * darkness
	for prop in city.props:
		if str(prop["kind"]) != "lamp":
			continue
		var tile: Vector2i = prop["tile"]
		draw_circle(Vector2(tile.x * 32 + 16, tile.y * 32 + 10), 34.0,
				Color(1.0, 0.9, 0.6, alpha))
