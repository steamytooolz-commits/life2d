extends Control
## Start screen: Continue or a new life with a name and a family background.

const Backgrounds = preload("res://data/backgrounds.gd")

const BG_COLOR := Color("12161c")
const CARD_COLOR := Color("1c2530")

var _form: Control
var _name_edit: LineEdit
var _chosen := "Normal"
var _bg_buttons := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# A thin strip of town at the bottom of the screen.
	var grass := ColorRect.new()
	grass.color = Color("4c7f43")
	grass.anchor_left = 0.0
	grass.anchor_right = 1.0
	grass.anchor_top = 1.0
	grass.anchor_bottom = 1.0
	grass.offset_top = -96
	add_child(grass)

	var road := ColorRect.new()
	road.color = Color("4b5058")
	road.anchor_left = 0.0
	road.anchor_right = 1.0
	road.anchor_top = 1.0
	road.anchor_bottom = 1.0
	road.offset_top = -56
	road.offset_bottom = -24
	add_child(road)

	var title := _label(self, "LIFE 2D", 46, Color("f6e7c8"))
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.offset_top = 132
	title.offset_bottom = 200
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var subtitle := _label(self, "A small life in a small town.", 17, Color("9aa3b0"))
	subtitle.anchor_left = 0.0
	subtitle.anchor_right = 1.0
	subtitle.offset_top = 208
	subtitle.offset_bottom = 236
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var continue_button := _button(self, "Continue", 440)
	continue_button.disabled = not GameState.has_game
	continue_button.pressed.connect(_on_continue)
	if not GameState.has_game:
		continue_button.text = "Continue (no save)"

	var new_button := _button(self, "New game", 506)
	_style_button(new_button, Color("2f6d4a"))
	new_button.pressed.connect(_open_form)

	var hint := _label(self, "Born at age 8. Grow up, work, and grow old.", 16, Color("7f8a99"))
	hint.anchor_left = 0.0
	hint.anchor_right = 1.0
	hint.offset_top = 600
	hint.offset_bottom = 626
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_build_form()

func _build_form() -> void:
	_form = Control.new()
	_form.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_form.visible = false
	add_child(_form)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.07, 0.85)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_form.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 10
	panel.offset_right = -10
	panel.offset_top = 18
	panel.offset_bottom = -18
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.border_color = Color("3d4b5c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	_form.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	_label(column, "New life", 24, Color("f6e7c8"))
	_label(column, "First name", 16, Color("8d99a8"))

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Alex"
	_name_edit.max_length = 16
	_name_edit.custom_minimum_size = Vector2(0, 50)
	_name_edit.add_theme_font_size_override("font_size", 18)
	column.add_child(_name_edit)

	_label(column, "Family background", 16, Color("8d99a8"))
	for background_name in Backgrounds.ORDER:
		var data: Dictionary = Backgrounds.get_data(background_name)
		var button := Button.new()
		button.text = "%s  -  $%d to start\n%s" % [background_name, int(data["money"]), _bonus_text(background_name)]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 70)
		button.add_theme_font_size_override("font_size", 16)
		button.pressed.connect(_choose_background.bind(background_name))
		column.add_child(button)
		_bg_buttons[background_name] = button

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	column.add_child(spacer)

	var start := Button.new()
	start.text = "Start life"
	start.custom_minimum_size = Vector2(0, 50)
	_style_button(start, Color("2f6d4a"))
	start.add_theme_font_size_override("font_size", 19)
	start.pressed.connect(_start_game)
	column.add_child(start)

	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(0, 44)
	_style_button(back, Color("2b333d"))
	back.add_theme_font_size_override("font_size", 15)
	back.pressed.connect(func() -> void: _form.visible = false)
	column.add_child(back)

	_choose_background(_chosen)

func _bonus_text(background_name: String) -> String:
	match background_name:
		"Poor":
			return "Hard life. Good Smarts and Fitness."
		"Rich":
			return "Easy life. Good Looks and Happiness."
		_:
			return "Steady life. Nothing special."

func _choose_background(background_name: String) -> void:
	_chosen = background_name
	for key in _bg_buttons:
		var button: Button = _bg_buttons[key]
		var color := Color("2f6d4a") if key == _chosen else Color("2b333d")
		_style_button(button, color)

func _open_form() -> void:
	_form.visible = true
	_name_edit.grab_focus()

func _start_game() -> void:
	var player_name := "Alex"
	if _name_edit != null:
		var typed := _name_edit.text.strip_edges()
		if not typed.is_empty():
			player_name = typed
	GameState.new_game(player_name, _chosen)
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_continue() -> void:
	if not GameState.has_game and not GameState.continue_game():
		return
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _button(parent: Node, text: String, top: float) -> Button:
	var button := Button.new()
	button.text = text
	button.anchor_left = 0.5
	button.anchor_right = 0.5
	button.offset_left = -150
	button.offset_right = 150
	button.offset_top = top
	button.offset_bottom = top + 56
	button.add_theme_font_size_override("font_size", 19)
	_style_button(button, Color("33506b"))
	parent.add_child(button)
	return button

func _style_button(button: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.set_corner_radius_all(10)
	normal.set_content_margin_all(8)
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = color.lightened(0.14)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color("252b33")
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", Color("f4f6f9"))
	button.add_theme_color_override("font_disabled_color", Color("6b7480"))

func _label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
