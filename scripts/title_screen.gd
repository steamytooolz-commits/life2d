extends Control
## Landscape start screen: Continue or a new life.

const Backgrounds = preload("res://data/backgrounds.gd")

const BG_COLOR := Color("12161c")
const CARD_COLOR := Color("1c2530")

var _form: Control
var _name_edit: LineEdit
var _seed_edit: LineEdit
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

	var grass := ColorRect.new()
	grass.color = Color("4c7f43")
	grass.anchor_left = 0.0
	grass.anchor_right = 1.0
	grass.anchor_top = 1.0
	grass.anchor_bottom = 1.0
	grass.offset_top = -46
	add_child(grass)

	var road := ColorRect.new()
	road.color = Color("4b5058")
	road.anchor_left = 0.0
	road.anchor_right = 1.0
	road.anchor_top = 1.0
	road.anchor_bottom = 1.0
	road.offset_top = -26
	road.offset_bottom = -10
	add_child(road)

	var title := _label(self, "LIFE 2D", 42, Color("f6e7c8"))
	title.offset_left = 26
	title.offset_top = 18
	title.offset_right = 300
	title.offset_bottom = 70

	var subtitle := _label(self, "A small life in a big city.", 18, Color("9aa3b0"))
	subtitle.offset_left = 26
	subtitle.offset_top = 72
	subtitle.offset_right = 320
	subtitle.offset_bottom = 96

	var continue_button := _button(self, "Continue", 26, 120, 216)
	continue_button.disabled = not GameState.has_game
	continue_button.pressed.connect(_on_continue)
	if not GameState.has_game:
		continue_button.text = "Continue (no save)"

	var new_button := _button(self, "New game", 26, 166, 216)
	_style_button(new_button, Color("2f6d4a"))
	new_button.pressed.connect(_open_form)

	var hint := _label(self, "Born at age 8. School, work, a home, and old age.", 16, Color("7f8a99"))
	hint.offset_left = 26
	hint.offset_top = 222
	hint.offset_right = 330
	hint.offset_bottom = 246

	if not GameState.load_note.is_empty():
		var note := _label(self, GameState.load_note, 16, Color("ffd479"))
		note.offset_left = 26
		note.offset_top = 252
		note.offset_right = 330
		note.offset_bottom = 300
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_build_form()

func _build_form() -> void:
	_form = Control.new()
	_form.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_form.visible = false
	add_child(_form)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.07, 0.9)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_form.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -270
	panel.offset_right = 270
	panel.offset_top = -158
	panel.offset_bottom = 158
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.border_color = Color("3d4b5c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	_form.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)

	_label(column, "New life", 22, Color("f6e7c8"))
	_label(column, "First name", 16, Color("8d99a8"))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Alex"
	_name_edit.max_length = 16
	_name_edit.custom_minimum_size = Vector2(0, 30)
	_name_edit.add_theme_font_size_override("font_size", 18)
	column.add_child(_name_edit)

	_label(column, "Seed (empty gives a new city and new people)", 16, Color("8d99a8"))
	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = "A number, or empty for a new seed"
	_seed_edit.custom_minimum_size = Vector2(0, 26)
	_seed_edit.add_theme_font_size_override("font_size", 16)
	column.add_child(_seed_edit)

	var backgrounds := HBoxContainer.new()
	backgrounds.add_theme_constant_override("separation", 6)
	column.add_child(backgrounds)
	for background_name in Backgrounds.ORDER:
		var data: Dictionary = Backgrounds.get_data(background_name)
		var button := Button.new()
		button.text = "%s\n$%d to start\n%s" % [background_name, int(data["money"]), _bonus_text(background_name)]
		button.custom_minimum_size = Vector2(168, 64)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 16)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_choose_background.bind(background_name))
		backgrounds.add_child(button)
		_bg_buttons[background_name] = button

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	column.add_child(actions)
	var start := Button.new()
	start.text = "Start life"
	start.custom_minimum_size = Vector2(0, 42)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.add_theme_font_size_override("font_size", 18)
	_style_button(start, Color("2f6d4a"))
	start.pressed.connect(_start_game)
	actions.add_child(start)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(110, 42)
	back.add_theme_font_size_override("font_size", 16)
	_style_button(back, Color("2b333d"))
	back.pressed.connect(func() -> void: _form.visible = false)
	actions.add_child(back)

	_choose_background(_chosen)

func _bonus_text(background_name: String) -> String:
	match background_name:
		"Poor":
			return "Hard life. Good Smarts."
		"Rich":
			return "Easy life. Good Looks."
		_:
			return "Steady life."

func _choose_background(background_name: String) -> void:
	_chosen = background_name
	for key in _bg_buttons:
		var button: Button = _bg_buttons[key]
		_style_button(button, Color("2f6d4a") if key == _chosen else Color("2b333d"))

func _open_form() -> void:
	_form.visible = true
	_name_edit.grab_focus()

func _start_game() -> void:
	var player_name := "Alex"
	if _name_edit != null:
		var typed := _name_edit.text.strip_edges()
		if not typed.is_empty():
			player_name = typed
	var seed_value := 0
	if _seed_edit != null:
		var typed_seed := _seed_edit.text.strip_edges()
		if typed_seed.is_valid_int():
			seed_value = int(typed_seed)
	GameState.new_game(player_name, _chosen, seed_value)
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_continue() -> void:
	if not GameState.has_game and not GameState.continue_game():
		return
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _button(parent: Node, text: String, left: float, top: float, width: float) -> Button:
	var button := Button.new()
	button.text = text
	button.offset_left = left
	button.offset_top = top
	button.offset_right = left + width
	button.offset_bottom = top + 38
	button.add_theme_font_size_override("font_size", 18)
	_style_button(button, Color("33506b"))
	parent.add_child(button)
	return button

func _style_button(button: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.set_corner_radius_all(8)
	normal.set_content_margin_all(5)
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
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node
