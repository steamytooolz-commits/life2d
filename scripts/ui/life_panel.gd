extends CanvasLayer
## The full-screen "Life" panel: who you are, your home and job, and the
## last 10 log lines.

signal closed

const PANEL_BG := Color("1b2430")

var _values := {}
var _log_box: VBoxContainer
var _root: Control

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func _build() -> void:
	_root = Control.new()
	_root.name = "LifePanelRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.07, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 10
	panel.offset_right = -10
	panel.offset_top = 46
	panel.offset_bottom = -46
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = Color("3d4b5c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	_root.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	column.add_child(_label("Life", 24, Color("f6e7c8")))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	for key in ["Name", "Age", "Family", "Job", "Home", "Grade"]:
		grid.add_child(_label(key, 16, Color("8d99a8")))
		var value_label := _label("-", 16, Color("eef1f5"))
		value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value_label.custom_minimum_size = Vector2(200, 0)
		grid.add_child(value_label)
		_values[key] = value_label

	column.add_child(HSeparator.new())
	column.add_child(_label("Life log", 16, Color("8d99a8")))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_log_box = VBoxContainer.new()
	_log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_log_box)

	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(0, 52)
	back.add_theme_font_size_override("font_size", 18)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("2f6d4a")
	normal.set_corner_radius_all(8)
	back.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color("387f57")
	back.add_theme_stylebox_override("hover", hover)
	back.add_theme_stylebox_override("pressed", hover)
	back.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back.pressed.connect(close)
	column.add_child(back)

func open(life: RefCounted) -> void:
	_values["Name"].text = life.first_name
	_values["Age"].text = "Age %d" % life.age
	_values["Family"].text = life.family
	_values["Job"].text = life.job
	_values["Home"].text = life.home
	_values["Grade"].text = life.grade
	if life.has_degree:
		_values["Grade"].text = "%s (college degree)" % life.grade
	for child in _log_box.get_children():
		_log_box.remove_child(child)
		child.queue_free()
	var lines: Array[String] = life.recent_log(10)
	if lines.is_empty():
		_log_box.add_child(_label("No events yet.", 16, Color("9aa3b0")))
	else:
		for line in lines:
			var item := _label("• " + line, 16, Color("c9d1db"))
			item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_log_box.add_child(item)
	visible = true

func close() -> void:
	visible = false
	closed.emit()

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
