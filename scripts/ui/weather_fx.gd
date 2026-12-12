extends Control
## Weather on the screen: rain, storm wind and leaves, fog, heat shimmer and
## cold snow. Uses the real art files, so it costs almost nothing.

const Art = preload("res://scripts/art_library.gd")

var weather := "sun"
var drops: Array = []
var leaves: Array = []
var flakes: Array = []
var _time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_weather(value: String) -> void:
	weather = value
	drops.clear()
	leaves.clear()
	flakes.clear()
	var rain_count := 0
	match weather:
		"rain":
			rain_count = 46
		"storm":
			rain_count = 80
		"cold":
			for i in range(34):
				flakes.append({"x": randf_range(0, 600), "y": randf_range(0, 320), "speed": randf_range(14, 34)})
	if rain_count > 0:
		for i in range(rain_count):
			drops.append({"x": randf_range(0, 600), "y": randf_range(-40, 340),
				"speed": randf_range(320, 520), "len": randf_range(8, 16)})
	if weather == "storm":
		for i in range(26):
			leaves.append({"x": randf_range(0, 600), "y": randf_range(0, 320),
				"speed": randf_range(90, 190), "color": [Color("7a8a4a"), Color("9a7a4a"), Color("4a6a4a")][i % 3]})
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	for drop in drops:
		drop["y"] += drop["speed"] * delta
		drop["x"] -= drop["speed"] * 0.3 * delta
		if drop["y"] > size.y + 20:
			drop["y"] = -20
			drop["x"] = randf_range(-20, size.x + 20)
	for leaf in leaves:
		leaf["x"] += leaf["speed"] * delta
		leaf["y"] += sin(_time * 2.0 + leaf["x"] * 0.01) * 20.0 * delta
		if leaf["x"] > size.x + 20:
			leaf["x"] = -20
			leaf["y"] = randf_range(0, size.y)
	for flake in flakes:
		flake["y"] += flake["speed"] * delta
		if flake["y"] > size.y + 10:
			flake["y"] = -10
			flake["x"] = randf_range(0, size.x)
	if not drops.is_empty() or not leaves.is_empty() or not flakes.is_empty():
		queue_redraw()

func _draw() -> void:
	match weather:
		"heat":
			draw_rect(Rect2(0, 0, size.x, size.y), Color(1.0, 0.55, 0.15, 0.07))
			for i in range(14):
				var y := fmod(float(i) * 24.0 + _time * 30.0, size.y)
				draw_line(Vector2(0, y), Vector2(size.x, y + 6), Color(1.0, 0.85, 0.4, 0.06), 2.0)
		"cold":
			draw_rect(Rect2(0, 0, size.x, size.y), Color(0.45, 0.65, 1.0, 0.10))
			for flake in flakes:
				draw_circle(Vector2(flake["x"], flake["y"]), 1.6, Color(0.9, 0.95, 1.0, 0.7))
		"fog":
			draw_rect(Rect2(0, 0, size.x, size.y), Color(0.72, 0.76, 0.8, 0.48))
			for i in range(5):
				var y := fmod(float(i) * 70.0 + _time * 9.0, size.y + 60.0) - 30.0
				draw_rect(Rect2(0, y, size.x, 38), Color(0.85, 0.88, 0.9, 0.10))
		"storm":
			draw_rect(Rect2(0, 0, size.x, size.y), Color(0.2, 0.26, 0.4, 0.18))
			for i in range(8):
				var y := fmod(float(i) * 42.0 + _time * 220.0, size.y + 40.0) - 20.0
				draw_line(Vector2(0, y), Vector2(size.x, y + 18), Color(0.8, 0.85, 0.95, 0.10), 2.0)
	var leaf_index := 0
	for leaf in leaves:
		draw_texture_rect(Art.LEAVES[leaf_index % 3], Rect2(leaf["x"], leaf["y"], 8, 8), false,
			Color(1, 1, 1, 0.9))
		leaf_index += 1
	if not drops.is_empty():
		for drop in drops:
			draw_texture_rect(Art.RAIN, Rect2(drop["x"], drop["y"], 5, drop["len"] * 1.4), false)
		for i in range(8):
			var x := fmod(float(i) * 83.0 + _time * 40.0, size.x)
			var y := fmod(float(i) * 47.0 + _time * 25.0, size.y)
			draw_texture_rect(Art.SPLASH, Rect2(x - 8, y, 16, 8), false, Color(1, 1, 1, 0.55))
	if weather == "storm" and fmod(_time, 5.0) < 0.12:
		draw_rect(Rect2(0, 0, size.x, size.y), Color(1, 1, 1, 0.18))
