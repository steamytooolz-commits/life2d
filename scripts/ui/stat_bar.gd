extends Control
## One small stat bar: label on the left, bar in the middle, number on the right.

var stat_name := "Health"
var value := 100.0
var bar_color := Color("6fd18a")

func setup(new_name: String, new_color: Color) -> void:
	stat_name = new_name
	bar_color = new_color
	queue_redraw()

func set_value(new_value: float) -> void:
	value = clampf(new_value, 0.0, 100.0)
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, 11), stat_name, HORIZONTAL_ALIGNMENT_LEFT, 76, 12, Color("d5dae2"))
	var bar := Rect2(80, 2, maxf(20.0, size.x - 114.0), 10)
	draw_rect(bar, Color("2b323d"))
	var filled := bar.size.x * value / 100.0
	if filled > 0.0:
		draw_rect(Rect2(bar.position, Vector2(filled, bar.size.y)), bar_color)
	draw_string(font, Vector2(size.x - 32, 11), "%d" % int(round(value)),
			HORIZONTAL_ALIGNMENT_RIGHT, 32, 11, Color("9aa3b0"))
