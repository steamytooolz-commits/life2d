extends Control
## A compact bar: name and value on one line, the bar under it.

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
	draw_string(font, Vector2(0, 13), stat_name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, 16, Color("d5dae2"))
	draw_string(font, Vector2(size.x - 28, 13), "%d" % int(round(value)),
			HORIZONTAL_ALIGNMENT_RIGHT, 28, 16, Color("9aa3b0"))
	var bar := Rect2(0, 16, size.x, 7)
	draw_rect(bar, Color("2b323d"))
	var filled := bar.size.x * value / 100.0
	if filled > 0.0:
		draw_rect(Rect2(bar.position, Vector2(filled, bar.size.y)), bar_color)
