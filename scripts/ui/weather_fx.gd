extends Control
## Rain and storm lines over the screen. A few dozen lines, no particles.

var drops: Array = []
var intensity := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_weather(weather: String) -> void:
	intensity = 0
	match weather:
		"rain":
			intensity = 46
		"storm":
			intensity = 90
		_:
			intensity = 0
	drops.clear()
	for i in range(intensity):
		drops.append({
			"x": randf_range(0.0, 600.0),
			"y": randf_range(-40.0, 340.0),
			"speed": randf_range(320.0, 520.0),
			"len": randf_range(8.0, 16.0),
		})
	queue_redraw()

func _process(delta: float) -> void:
	if intensity <= 0 or drops.is_empty():
		return
	for drop in drops:
		drop["y"] += drop["speed"] * delta
		drop["x"] -= drop["speed"] * 0.25 * delta
		if drop["y"] > size.y + 20.0:
			drop["y"] = -20.0
			drop["x"] = randf_range(-20.0, size.x + 20.0)
	queue_redraw()

func _draw() -> void:
	if intensity <= 0:
		return
	var color := Color(0.75, 0.85, 1.0, 0.35)
	for drop in drops:
		var start := Vector2(drop["x"], drop["y"])
		draw_line(start, start + Vector2(-4, drop["len"]), color, 1.0)
