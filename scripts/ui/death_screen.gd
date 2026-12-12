extends CanvasLayer
## The end of a life: age, money, job, home, the big moments.

signal new_life_pressed
signal same_seed_pressed(seed_value: int)
signal heir_pressed

var _age_label: Label
var _money_label: Label
var _job_label: Label
var _home_label: Label
var _seed_label: Label
var _cause_label: Label
var _themes_label: Label
var _moments_box: VBoxContainer
var _heir_button: Button
var _seed_value := 0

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

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -268
	card.offset_right = 268
	card.offset_top = -152
	card.offset_bottom = 152
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1b2430")
	style.border_color = Color("6a4a4a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", style)
	root.add_child(card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	card.add_child(column)

	var title := _label(column, "Your life is over", 26, Color("f6e7c8"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cause_label = _label(column, "", 16, Color("ff9a8a"))
	_cause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_themes_label = _label(column, "", 16, Color("9aa3b0"))
	_themes_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	column.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(220, 0)
	left.add_theme_constant_override("separation", 3)
	columns.add_child(left)
	_age_label = _row(left, "Age")
	_money_label = _row(left, "Money")
	_job_label = _row(left, "Job")
	_home_label = _row(left, "Home")
	_seed_label = _row(left, "Seed")

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 2)
	columns.add_child(right)
	_label(right, "Your big moments", 16, Color("9aa3b0"))
	_moments_box = VBoxContainer.new()
	_moments_box.add_theme_constant_override("separation", 2)
	right.add_child(_moments_box)

	_heir_button = Button.new()
	_heir_button.text = "Play as your child"
	_heir_button.custom_minimum_size = Vector2(0, 44)
	_heir_button.add_theme_font_size_override("font_size", 18)
	var heir_style := StyleBoxFlat.new()
	heir_style.bg_color = Color("6a4a8a")
	heir_style.set_corner_radius_all(8)
	_heir_button.add_theme_stylebox_override("normal", heir_style)
	var heir_hover: StyleBoxFlat = heir_style.duplicate()
	heir_hover.bg_color = Color("8059a8")
	_heir_button.add_theme_stylebox_override("hover", heir_hover)
	_heir_button.add_theme_stylebox_override("pressed", heir_hover)
	_heir_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_heir_button.add_theme_color_override("font_color", Color("f4f6f9"))
	_heir_button.pressed.connect(func() -> void: heir_pressed.emit())
	column.add_child(_heir_button)

	var same_seed := Button.new()
	same_seed.text = "Same seed again"
	same_seed.custom_minimum_size = Vector2(0, 40)
	same_seed.add_theme_font_size_override("font_size", 18)
	var seed_style := StyleBoxFlat.new()
	seed_style.bg_color = Color("33506b")
	seed_style.set_corner_radius_all(8)
	same_seed.add_theme_stylebox_override("normal", seed_style)
	var seed_hover: StyleBoxFlat = seed_style.duplicate()
	seed_hover.bg_color = Color("3f6485")
	same_seed.add_theme_stylebox_override("hover", seed_hover)
	same_seed.add_theme_stylebox_override("pressed", seed_hover)
	same_seed.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	same_seed.add_theme_color_override("font_color", Color("f4f6f9"))
	same_seed.pressed.connect(func() -> void: same_seed_pressed.emit(_seed_value))
	column.add_child(same_seed)

	var again := Button.new()
	again.text = "Start a new life"
	again.custom_minimum_size = Vector2(0, 44)
	again.add_theme_font_size_override("font_size", 18)
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color("2f6d4a")
	button_style.set_corner_radius_all(8)
	again.add_theme_stylebox_override("normal", button_style)
	var hover: StyleBoxFlat = button_style.duplicate()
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
	_seed_value = int(life.seed)
	_seed_label.text = "%d" % _seed_value
	_cause_label.text = life.death_cause
	_heir_button.visible = life.has_heir()
	_heir_button.text = "Play as your child (generation %d)" % (life.dynasty_generation() + 1)
	_themes_label.text = "Life themes: %s" % life.theme_text()
	for child in _moments_box.get_children():
		_moments_box.remove_child(child)
		child.queue_free()
	var moments: Array[String] = life.top_moments()
	if moments.is_empty():
		_label(_moments_box, "You lived a quiet life.", 16, Color("c9d1db"))
	else:
		for moment in moments:
			_label(_moments_box, "- " + moment, 16, Color("c9d1db"))
	visible = true

func _row(parent: Node, name_text: String) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)
	var left := _label(box, name_text, 16, Color("9aa3b0"))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value := _label(box, "-", 16, Color("eef1f5"))
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return value

func _money_text(amount: int) -> String:
	if amount < 0:
		return "-$%d" % absi(amount)
	return "$%d" % amount

func _label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(node)
	return node
