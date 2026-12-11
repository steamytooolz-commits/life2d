extends CanvasLayer
## Top bar with the name, age, money and stats. Also the buttons, the door
## prompt, the message box, the birthday note and the Life panel.

signal life_button_pressed
signal next_year_pressed
signal life_panel_closed

const StatBar = preload("res://scripts/ui/stat_bar.gd")
const LifePanel = preload("res://scripts/ui/life_panel.gd")

const STAT_ORDER := ["health", "happiness", "smarts", "looks", "fitness"]
const STAT_COLORS := {
	"health": Color("6fd18a"),
	"happiness": Color("f2ce5c"),
	"smarts": Color("6fa8e8"),
	"looks": Color("e08bb8"),
	"fitness": Color("ef9a58"),
}

var _name_label: Label
var _age_label: Label
var _money_label: Label
var _prompt_label: Label
var _birthday_label: Label
var _toast: ColorRect
var _toast_label: Label
var _bars := {}
var _panel: CanvasLayer
var _toast_time := 0.0
var _birthday_time := 0.0

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var top := ColorRect.new()
	top.color = Color(0.06, 0.08, 0.11, 0.93)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 184.0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)

	var edge := ColorRect.new()
	edge.color = Color(0.22, 0.28, 0.35, 1.0)
	edge.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	edge.offset_top = 184.0
	edge.offset_bottom = 186.0
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(edge)

	_name_label = _label(root, "Alex", 21, Color("f2f4f8"))
	_name_label.offset_left = 14
	_name_label.offset_top = 4
	_name_label.offset_right = 300
	_name_label.offset_bottom = 32

	_age_label = _label(root, "Age 8", 15, Color("9aa3b0"))
	_age_label.offset_left = 14
	_age_label.offset_top = 38
	_age_label.offset_right = 200
	_age_label.offset_bottom = 60

	_money_label = _label(root, "$0", 20, Color("ffd479"))
	_money_label.anchor_left = 1.0
	_money_label.anchor_right = 1.0
	_money_label.offset_left = -220
	_money_label.offset_right = -14
	_money_label.offset_top = 42
	_money_label.offset_bottom = 68
	_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var life_button := Button.new()
	life_button.text = "Life"
	life_button.anchor_left = 1.0
	life_button.anchor_right = 1.0
	life_button.offset_left = -104
	life_button.offset_right = -12
	life_button.offset_top = 6
	life_button.offset_bottom = 40
	_style_button(life_button, Color("33506b"))
	life_button.add_theme_font_size_override("font_size", 16)
	life_button.pressed.connect(func() -> void: life_button_pressed.emit())
	root.add_child(life_button)

	var y := 76.0
	for key in STAT_ORDER:
		var bar := StatBar.new()
		bar.name = "Bar_" + key
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.offset_left = 14
		bar.offset_right = -14
		bar.offset_top = y
		bar.offset_bottom = y + 16
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.setup(key.capitalize(), STAT_COLORS[key])
		root.add_child(bar)
		_bars[key] = bar
		y += 21.0

	_prompt_label = _label(root, "", 14, Color("f2f4f8"))
	_prompt_label.anchor_left = 0.0
	_prompt_label.anchor_right = 1.0
	_prompt_label.anchor_top = 1.0
	_prompt_label.anchor_bottom = 1.0
	_prompt_label.offset_left = 10
	_prompt_label.offset_right = -10
	_prompt_label.offset_top = -214
	_prompt_label.offset_bottom = -184
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_prompt_label.add_theme_constant_override("outline_size", 5)

	var next_button := Button.new()
	next_button.text = "Next year"
	next_button.anchor_left = 1.0
	next_button.anchor_right = 1.0
	next_button.anchor_top = 1.0
	next_button.anchor_bottom = 1.0
	next_button.offset_left = -146
	next_button.offset_right = -12
	next_button.offset_top = -112
	next_button.offset_bottom = -54
	_style_button(next_button, Color("2f6d4a"))
	next_button.add_theme_font_size_override("font_size", 16)
	next_button.pressed.connect(func() -> void: next_year_pressed.emit())
	root.add_child(next_button)

	_toast = ColorRect.new()
	_toast.color = Color(0.07, 0.09, 0.13, 0.95)
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.offset_left = -214
	_toast.offset_right = 214
	_toast.offset_top = 268
	_toast.offset_bottom = 372
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	root.add_child(_toast)

	_toast_label = _label(_toast, "", 15, Color("eef1f5"))
	_toast_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_label.offset_left = 16
	_toast_label.offset_top = 12
	_toast_label.offset_right = -16
	_toast_label.offset_bottom = -12
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_birthday_label = _label(root, "", 22, Color("ffd479"))
	_birthday_label.anchor_left = 0.0
	_birthday_label.anchor_right = 1.0
	_birthday_label.offset_left = 10
	_birthday_label.offset_right = -10
	_birthday_label.offset_top = 200
	_birthday_label.offset_bottom = 240
	_birthday_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_birthday_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_birthday_label.add_theme_constant_override("outline_size", 6)
	_birthday_label.visible = false

	_panel = LifePanel.new()
	add_child(_panel)
	_panel.closed.connect(func() -> void: life_panel_closed.emit())

func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast.visible = false
	if _birthday_time > 0.0:
		_birthday_time -= delta
		if _birthday_time <= 0.0:
			_birthday_label.visible = false

# ---------------------------------------------------------------- public

func refresh(life: RefCounted) -> void:
	_name_label.text = life.first_name
	_age_label.text = "Age %d" % life.age
	_money_label.text = _money_text(life.money)
	_money_label.add_theme_color_override("font_color",
			Color("ff8f7a") if life.money < 0 else Color("ffd479"))
	for key in STAT_ORDER:
		_bars[key].set_value(life.get_stat(key))

func show_message(title: String, text: String, seconds: float = 4.0) -> void:
	var body := text if title.is_empty() else title + "\n" + text
	_toast_label.text = body
	_toast.visible = true
	_toast_time = seconds

func show_birthday(age: int) -> void:
	_birthday_label.text = "Happy birthday! You are %d." % age
	_birthday_label.visible = true
	_birthday_time = 3.0

func set_prompt(text: String) -> void:
	_prompt_label.text = text

func open_life(life: RefCounted) -> void:
	_panel.open(life)

func is_life_open() -> bool:
	return _panel.visible

# ---------------------------------------------------------------- helpers

func _money_text(amount: int) -> String:
	if amount < 0:
		return "-$%d" % absi(amount)
	return "$%d" % amount

func _label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _style_button(button: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.set_corner_radius_all(8)
	normal.set_content_margin_all(6)
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = color.lightened(0.14)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", Color("f4f6f9"))
