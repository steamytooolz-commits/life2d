extends CanvasLayer
## Full-screen end of a life: age, money, job, home and the big moments.

signal new_life_pressed

var _age_label: Label
var _money_label: Label
var _job_label: Label
var _home_label: Label
var _cause_label: Label
var _moments_box: VBoxContainer

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.09, 0.98)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var column := VBoxContainer.new()
	column.anchor_left = 0.0
	column.anchor_right = 1.0
	column.anchor_top = 0.0
	column.anchor_bottom = 1.0
	column.offset_left = 18
	column.offset_right = -18
	column.offset_top = 54
	column.offset_bottom = -40
	column.add_theme_constant_override("separation", 10)
	root.add_child(column)

	var title := _label(column, "Your life is over", 28, Color("f6e7c8"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_cause_label = _label(column, "", 17, Color("ff9a8a"))
	_cause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cause_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	column.add_child(HSeparator.new())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	for name_text in ["Age", "Money", "Job", "Home"]:
		_label(grid, name_text, 16, Color("9aa3b0"))
		var value := _label(grid, "-", 17, Color("eef1f5"))
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.custom_minimum_size = Vector2(220, 0)
		match name_text:
			"Age":
				_age_label = value
			"Money":
				_money_label = value
			"Job":
				_job_label = value
			"Home":
				_home_label = value

	column.add_child(HSeparator.new())
	_label(column, "Your big moments", 18, Color("9aa3b0"))
	_moments_box = VBoxContainer.new()
	_moments_box.add_theme_constant_override("separation", 4)
	column.add_child(_moments_box)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)

	var again := Button.new()
	again.text = "Start a new life"
	again.custom_minimum_size = Vector2(0, 56)
	again.add_theme_font_size_override("font_size", 19)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("2f6d4a")
	style.set_corner_radius_all(10)
	again.add_theme_stylebox_override("normal", style)
	var hover: StyleBoxFlat = style.duplicate()
	hover.bg_color = Color("3a855b")
	again.add_theme_stylebox_override("hover", hover)
	again.add_theme_stylebox_override("pressed", hover)
	again.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	again.add_theme_color_override("font_color", Color("f4f6f9"))
	again.pressed.connect(func() -> void: new_life_pressed.emit())
	column.add_child(again)

func show_death(life: RefCounted) -> void:
	_age_label.text = "%d" % life.age
	_money_label.text = _money_text(life.money)
	_job_label.text = life.job
	_home_label.text = life.home
	_cause_label.text = life.death_cause
	for child in _moments_box.get_children():
		_moments_box.remove_child(child)
		child.queue_free()
	var moments: Array[String] = life.top_moments()
	if moments.is_empty():
		_label(_moments_box, "You lived a quiet life.", 16, Color("c9d1db"))
	else:
		for moment in moments:
			_label(_moments_box, "• " + moment, 16, Color("c9d1db"))
	visible = true

func _money_text(amount: int) -> String:
	if amount < 0:
		return "-$%d" % absi(amount)
	return "$%d" % amount

func _label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	parent.add_child(node)
	return node
