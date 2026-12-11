extends CanvasLayer
## Top bar with the name, age, money, job, home and stats. Also the buttons,
## the door prompt, the message box and the Life panel.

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
const TOP_HEIGHT := 192.0

var _name_label: Label
var _age_label: Label
var _money_label: Label
var _status_label: Label
var _prompt_label: Label
var _toast: ColorRect
var _toast_label: Label
var _bars := {}
var _panel: CanvasLayer
var _toast_time := 0.0

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var top := ColorRect.new()
	top.color = Color(0.06, 0.08, 0.11, 0.94)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = TOP_HEIGHT
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)

	var edge := ColorRect.new()
	edge.color = Color(0.22, 0.28, 0.35, 1.0)
	edge.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	edge.offset_top = TOP_HEIGHT
	edge.offset_bottom = TOP_HEIGHT + 2.0
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(edge)

	_name_label = _label(root, "Alex", 18, Color("f2f4f8"))
	_name_label.offset_left = 10
	_name_label.offset_top = 2
	_name_label.offset_right = 220
	_name_label.offset_bottom = 26

	_age_label = _label(root, "Age 8", 16, Color("9aa3b0"))
	_age_label.offset_left = 10
	_age_label.offset_top = 28
	_age_label.offset_right = 140
	_age_label.offset_bottom = 50

	_money_label = _label(root, "$0", 18, Color("ffd479"))
	_money_label.anchor_left = 1.0
	_money_label.anchor_right = 1.0
	_money_label.offset_left = -160
	_money_label.offset_right = -10
	_money_label.offset_top = 30
	_money_label.offset_bottom = 54
	_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var life_button := Button.new()
	life_button.text = "Life"
	life_button.anchor_left = 1.0
	life_button.anchor_right = 1.0
	life_button.offset_left = -70
	life_button.offset_right = -10
	life_button.offset_top = 2
	life_button.offset_bottom = 32
	_style_button(life_button, Color("33506b"))
	life_button.add_theme_font_size_override("font_size", 17)
	life_button.pressed.connect(func() -> void: life_button_pressed.emit())
	root.add_child(life_button)

	_status_label = _label(root, "", 16, Color("e8edf3"))
	_status_label.offset_left = 10
	_status_label.offset_top = 52
	_status_label.offset_right = 350
	_status_label.offset_bottom = 74
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	var y := 78.0
	for key in STAT_ORDER:
		var bar := StatBar.new()
		bar.name = "Bar_" + key
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.offset_left = 10
		bar.offset_right = -10
		bar.offset_top = y
		bar.offset_bottom = y + 20
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.setup(key.capitalize(), STAT_COLORS[key])
		root.add_child(bar)
		_bars[key] = bar
		y += 21.0

	_prompt_label = _label(root, "", 17, Color("f2f4f8"))
	_prompt_label.anchor_left = 0.0
	_prompt_label.anchor_right = 1.0
	_prompt_label.anchor_top = 1.0
	_prompt_label.anchor_bottom = 1.0
	_prompt_label.offset_left = 10
	_prompt_label.offset_right = -10
	_prompt_label.offset_top = -196
	_prompt_label.offset_bottom = -168
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_prompt_label.add_theme_constant_override("outline_size", 5)

	var next_button := Button.new()
	next_button.text = "Next year"
	next_button.anchor_left = 1.0
	next_button.anchor_right = 1.0
	next_button.anchor_top = 1.0
	next_button.anchor_bottom = 1.0
	next_button.offset_left = -124
	next_button.offset_right = -10
	next_button.offset_top = -110
	next_button.offset_bottom = -58
	_style_button(next_button, Color("2f6d4a"))
	next_button.add_theme_font_size_override("font_size", 17)
	next_button.pressed.connect(func() -> void: next_year_pressed.emit())
	root.add_child(next_button)

	_toast = ColorRect.new()
	_toast.color = Color(0.07, 0.09, 0.13, 0.95)
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.offset_left = -168
	_toast.offset_right = 168
	_toast.offset_top = 214
	_toast.offset_bottom = 310
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	root.add_child(_toast)

	_toast_label = _label(_toast, "", 16, Color("eef1f5"))
	_toast_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_label.offset_left = 12
	_toast_label.offset_top = 10
	_toast_label.offset_right = -12
	_toast_label.offset_bottom = -10
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_panel = LifePanel.new()
	add_child(_panel)
	_panel.closed.connect(func() -> void: life_panel_closed.emit())

func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast.visible = false

# ---------------------------------------------------------------- public

func refresh(life: RefCounted) -> void:
	_name_label.text = life.first_name
	_age_label.text = "Age %d" % life.age
	_money_label.text = _money_text(life.money)
	_money_label.add_theme_color_override("font_color",
			Color("ff8f7a") if life.money < 0 else Color("ffd479"))
	_status_label.text = "%s  ·  %s" % [life.job, life.home]
	for key in STAT_ORDER:
		_bars[key].set_value(life.get_stat(key))
	var warnings: Array[String] = []
	if life.is_ill:
		warnings.append("You are ill")
	if life.get_stat("health") < 30.0:
		warnings.append("Health is low")
	if life.get_stat("health") < 10.0:
		warnings.append("You are in danger")
	if life.money < 0:
		warnings.append("You are in debt")
	if warnings.is_empty():
		_status_label.add_theme_color_override("font_color", Color("e8edf3"))
	else:
		_status_label.text = "  ·  ".join(warnings)
		_status_label.add_theme_color_override("font_color", Color("ff9a8a"))

func show_message(title: String, text: String, seconds: float = 4.0) -> void:
	var body := text if title.is_empty() else title + "\n" + text
	_toast_label.text = body
	_toast.visible = true
	_toast_time = seconds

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
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _style_button(button: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.set_corner_radius_all(8)
	normal.set_content_margin_all(4)
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = color.lightened(0.14)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", Color("f4f6f9"))
