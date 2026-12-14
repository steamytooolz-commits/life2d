extends CanvasLayer
## Landscape HUD: name, age, job, home, money, the day clock, stat and need
## bars, speed buttons, the minimap and the phone button.

signal phone_pressed
signal minimap_pressed
signal speed_pressed(value: int)
signal skip_day_pressed
signal action_pressed
signal run_changed(value: bool)
signal jump_pressed(hold: float)
signal hit_pressed
signal aim_changed(active: bool)

class AimMarker extends Control:
	var target := Vector2(-999, -999)
	var target_name := ""
	var target_hp := 0.0
	var active := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func set_target(pos: Vector2, who: String, hp: float) -> void:
		target = pos
		target_name = who
		target_hp = hp
		active = true
		queue_redraw()

	func clear_target() -> void:
		active = false
		queue_redraw()

	func _draw() -> void:
		if not active:
			return
		draw_arc(target, 18.0, 0.0, TAU, 28, Color(1.0, 0.35, 0.30, 0.95), 2.5, true)
		draw_line(target + Vector2(-26, 0), target + Vector2(-10, 0), Color(1, 0.4, 0.35, 0.9), 2.0)
		draw_line(target + Vector2(10, 0), target + Vector2(26, 0), Color(1, 0.4, 0.35, 0.9), 2.0)
		draw_line(target + Vector2(0, -26), target + Vector2(0, -10), Color(1, 0.4, 0.35, 0.9), 2.0)
		draw_line(target + Vector2(0, 10), target + Vector2(0, 26), Color(1, 0.4, 0.35, 0.9), 2.0)
		var bar := Rect2(target + Vector2(-24, -36), Vector2(48, 5))
		draw_rect(bar, Color(0, 0, 0, 0.6))
		draw_rect(Rect2(bar.position, Vector2(48.0 * clampf(target_hp, 0.0, 1.0), 5)), Color(0.9, 0.3, 0.28, 0.95))
		var font := ThemeDB.fallback_font
		draw_string(font, target + Vector2(-40, -42), target_name, HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color("ffd9d4"))

const StatBar = preload("res://scripts/ui/stat_bar.gd")
const MinimapView = preload("res://scripts/ui/minimap_view.gd")
const Weather = preload("res://data/weather.gd")

const TOP_HEIGHT := 90.0
const STAT_KEYS := ["health", "happiness", "smarts", "looks", "fitness", "energy", "hunger", "hygiene", "fun", "thirst"]
const STAT_COLORS := {
	"health": Color("6fd18a"),
	"happiness": Color("f2ce5c"),
	"smarts": Color("6fa8e8"),
	"looks": Color("e08bb8"),
	"fitness": Color("ef9a58"),
	"energy": Color("7ad0e0"),
	"hunger": Color("e0a05a"),
	"hygiene": Color("9ad0a8"),
	"fun": Color("c08ae0"),
	"thirst": Color("7ac0e0"),
}

var _name_label: Label
var _age_label: Label
var _job_label: Label
var _home_label: Label
var _money_label: Label
var _clock_label: Label
var _weather_label: Label
var _prompt_label: Label
var _toast: ColorRect
var _toast_label: Label
var _bars := {}
var _speed_buttons := {}
var minimap: Control
var _toast_time := 0.0
var _status_label: Label
var _stamina: Control
var _run_button: Button
var _jump_holding := false
var _jump_hold := 0.0
var _hit_button: Button
var _aim_button: Button
var _combat_label: Label
var marker: Control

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

	_name_label = _label(root, "Alex", 16, Color("f2f4f8"), 8, 1, 70, 19)
	_age_label = _label(root, "Age 8", 16, Color("9aa3b0"), 74, 1, 136, 19)
	_job_label = _label(root, "Student", 16, Color("d5dae2"), 140, 1, 270, 19)
	_home_label = _label(root, "Small house", 16, Color("9aa3b0"), 274, 1, 400, 19)
	_money_label = _label(root, "$0", 16, Color("ffd479"), 404, 1, 476, 19)
	_clock_label = _label(root, "Day 1  Mon 07:00", 16, Color("cfe3f0"), 8, 22, 210, 40)
	_weather_label = _label(root, "Clear", 16, Color("9aa3b0"), 214, 22, 320, 40)

	var phone := Button.new()
	phone.text = "Phone"
	phone.anchor_left = 1.0
	phone.anchor_right = 1.0
	phone.offset_left = -72
	phone.offset_right = -6
	phone.offset_top = 1
	phone.offset_bottom = 38
	_style_button(phone, Color("33506b"))
	phone.add_theme_font_size_override("font_size", 16)
	phone.pressed.connect(func() -> void: phone_pressed.emit())
	root.add_child(phone)

	# Nine bars in two rows of five.
	var x := 6.0
	var row := 0
	for key in STAT_KEYS:
		var index := STAT_KEYS.find(key)
		if index == 5:
			x = 6.0
			row = 1
		var bar := StatBar.new()
		bar.name = "Bar_" + key
		bar.offset_left = x
		bar.offset_right = x + 108
		bar.offset_top = 42 + row * 24
		bar.offset_bottom = 42 + row * 24 + 22
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.setup(key.capitalize(), STAT_COLORS[key])
		root.add_child(bar)
		_bars[key] = bar
		x += 110.0

	# Speed buttons along the bottom.
	var labels := [["||", 0], ["1x", 1], ["2x", 2], ["8x", 8]]
	var bx := 234.0
	for pair in labels:
		var button := Button.new()
		button.text = str(pair[0])
		button.offset_left = bx
		button.offset_right = bx + 46
		button.anchor_top = 1.0
		button.anchor_bottom = 1.0
		button.offset_top = -32
		button.offset_bottom = -6
		_style_button(button, Color("2b333d"))
		button.add_theme_font_size_override("font_size", 16)
		var speed: int = pair[1]
		button.pressed.connect(func() -> void: speed_pressed.emit(speed))
		root.add_child(button)
		_speed_buttons[speed] = button
		bx += 50.0

	var skip := Button.new()
	skip.text = "Skip day"
	skip.anchor_top = 1.0
	skip.anchor_bottom = 1.0
	skip.offset_left = bx
	skip.offset_right = bx + 74
	skip.offset_top = -32
	skip.offset_bottom = -6
	_style_button(skip, Color("2f6d4a"))
	skip.add_theme_font_size_override("font_size", 16)
	skip.pressed.connect(func() -> void: skip_day_pressed.emit())
	root.add_child(skip)

	minimap = MinimapView.new()
	minimap.anchor_left = 1.0
	minimap.anchor_right = 1.0
	minimap.offset_left = -94
	minimap.offset_right = -6
	minimap.offset_top = 96
	minimap.offset_bottom = 184
	minimap.pressed.connect(func() -> void: minimap_pressed.emit())
	root.add_child(minimap)

	_action = Button.new()
	_action.name = "ActionButton"
	_action.text = "Use"
	_action.anchor_left = 1.0
	_action.anchor_right = 1.0
	_action.anchor_top = 1.0
	_action.anchor_bottom = 1.0
	_action.offset_left = -86
	_action.offset_right = -14
	_action.offset_top = -84
	_action.offset_bottom = -12
	_style_button(_action, Color("2f6d4a"))
	_action.add_theme_font_size_override("font_size", 17)
	_action.pressed.connect(func() -> void: action_pressed.emit())
	root.add_child(_action)

	var jump := Button.new()
	jump.name = "JumpButton"
	jump.text = "Jump"
	jump.anchor_left = 1.0
	jump.anchor_right = 1.0
	jump.anchor_top = 1.0
	jump.anchor_bottom = 1.0
	jump.offset_left = -160
	jump.offset_right = -92
	jump.offset_top = -160
	jump.offset_bottom = -88
	_style_button(jump, Color("33506b"))
	jump.add_theme_font_size_override("font_size", 17)
	jump.button_down.connect(func() -> void:
		_jump_holding = true
		_jump_hold = 0.0)
	jump.button_up.connect(_release_jump)
	root.add_child(jump)

	_run_button = Button.new()
	_run_button.text = "Run"
	_run_button.toggle_mode = true
	_run_button.anchor_left = 1.0
	_run_button.anchor_right = 1.0
	_run_button.anchor_top = 1.0
	_run_button.anchor_bottom = 1.0
	_run_button.offset_left = -234
	_run_button.offset_right = -166
	_run_button.offset_top = -160
	_run_button.offset_bottom = -88
	_style_button(_run_button, Color("6a4a8a"))
	_run_button.add_theme_font_size_override("font_size", 17)
	_run_button.toggled.connect(func(value: bool) -> void: run_changed.emit(value))
	root.add_child(_run_button)

	# Piece 6: the fight buttons. HIT strikes, AIM holds a target then fires.
	_hit_button = Button.new()
	_hit_button.name = "HitButton"
	_hit_button.text = "HIT"
	_hit_button.anchor_left = 1.0
	_hit_button.anchor_right = 1.0
	_hit_button.anchor_top = 1.0
	_hit_button.anchor_bottom = 1.0
	_hit_button.offset_left = -86
	_hit_button.offset_right = -14
	_hit_button.offset_top = -160
	_hit_button.offset_bottom = -88
	_style_button(_hit_button, Color("8a3a3a"))
	_hit_button.add_theme_font_size_override("font_size", 17)
	_hit_button.pressed.connect(func() -> void: hit_pressed.emit())
	root.add_child(_hit_button)

	_aim_button = Button.new()
	_aim_button.name = "AimButton"
	_aim_button.text = "AIM"
	_aim_button.toggle_mode = true
	_aim_button.anchor_left = 1.0
	_aim_button.anchor_right = 1.0
	_aim_button.anchor_top = 1.0
	_aim_button.anchor_bottom = 1.0
	_aim_button.offset_left = -160
	_aim_button.offset_right = -92
	_aim_button.offset_top = -84
	_aim_button.offset_bottom = -12
	_style_button(_aim_button, Color("7a4a2a"))
	_aim_button.add_theme_font_size_override("font_size", 17)
	_aim_button.toggled.connect(func(value: bool) -> void:
		_style_button(_aim_button, Color("c46a2a") if value else Color("7a4a2a"))
		aim_changed.emit(value))
	root.add_child(_aim_button)

	_combat_label = Label.new()
	_combat_label.anchor_left = 0.0
	_combat_label.anchor_right = 0.0
	_combat_label.anchor_top = 1.0
	_combat_label.anchor_bottom = 1.0
	_combat_label.offset_left = 6
	_combat_label.offset_right = 232
	_combat_label.offset_top = -104
	_combat_label.offset_bottom = -84
	_combat_label.add_theme_font_size_override("font_size", 16)
	_combat_label.add_theme_color_override("font_color", Color("ffd9b0"))
	_combat_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_combat_label.add_theme_constant_override("outline_size", 4)
	_combat_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_combat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_combat_label)

	marker = AimMarker.new()
	root.add_child(marker)

	_stamina = StatBar.new()
	_stamina.anchor_left = 0.0
	_stamina.anchor_right = 0.0
	_stamina.anchor_top = 1.0
	_stamina.anchor_bottom = 1.0
	_stamina.offset_left = 6
	_stamina.offset_right = 112
	_stamina.offset_top = -54
	_stamina.offset_bottom = -34
	_stamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamina.setup("Run", Color("7ad0e0"))
	_stamina.visible = false
	root.add_child(_stamina)

	_status_label = Label.new()
	_status_label.anchor_left = 0.0
	_status_label.anchor_right = 0.0
	_status_label.anchor_top = 1.0
	_status_label.anchor_bottom = 1.0
	_status_label.offset_left = 6
	_status_label.offset_right = 232
	_status_label.offset_top = -82
	_status_label.offset_bottom = -60
	_status_label.add_theme_font_size_override("font_size", 16)
	_status_label.add_theme_color_override("font_color", Color("ffb38a"))
	_status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_status_label.add_theme_constant_override("outline_size", 4)
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_status_label)

	_prompt_label = _label(root, "", 17, Color("f2f4f8"), 0, 0, 0, 0)
	_prompt_label.anchor_left = 0.0
	_prompt_label.anchor_right = 1.0
	_prompt_label.anchor_top = 1.0
	_prompt_label.anchor_bottom = 1.0
	_prompt_label.offset_left = 120
	_prompt_label.offset_right = -110
	_prompt_label.offset_top = -56
	_prompt_label.offset_bottom = -34
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_prompt_label.add_theme_constant_override("outline_size", 5)

	_toast = ColorRect.new()
	_toast.color = Color(0.07, 0.09, 0.13, 0.96)
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.offset_left = -220
	_toast.offset_right = 220
	_toast.offset_top = 104
	_toast.offset_bottom = 186
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	root.add_child(_toast)

	_toast_label = _label(_toast, "", 16, Color("eef1f5"), 12, 8, -12, -8)
	_toast_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_label.offset_left = 12
	_toast_label.offset_top = 8
	_toast_label.offset_right = -12
	_toast_label.offset_bottom = -8
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

var _action: Button

func _release_jump() -> void:
	if _jump_holding:
		_jump_holding = false
		jump_pressed.emit(clampf(_jump_hold, 0.0, 1.2))

func _process(delta: float) -> void:
	if _jump_holding:
		_jump_hold += delta
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast.visible = false

func refresh(life: RefCounted, speed: int) -> void:
	_name_label.text = life.first_name
	_age_label.text = "Age %d" % life.age
	_job_label.text = life.job
	_home_label.text = life.home
	_money_label.text = _money_text(life.money)
	_money_label.add_theme_color_override("font_color",
			Color("ff8f7a") if life.money < 0 else Color("ffd479"))
	_clock_label.text = "Day %d  %s" % [life.day, life.clock_text()]
	_weather_label.text = Weather.label(str(life.weather))
	var status: Array = []
	for injury in life.injuries:
		status.append("%s %dd" % [life.injury_name(str(injury["id"])), int(injury["days_left"])])
	if life.illness != "":
		status.append("%s %dd" % [str(life.illness).capitalize(), int(life.sick_days)])
	if int(life.wanted) > 0:
		status.append("WANTED %d" % int(life.wanted))
	if life.in_prison:
		status.append("PRISON %dd" % int(life.prison_days))
	_status_label.text = "  ".join(status)
	_stamina.visible = bool(_run_button.button_pressed) and bool(life.can_run())
	for key in STAT_KEYS:
		if key in ["energy", "hunger", "hygiene", "fun"]:
			_bars[key].set_value(life.get_need(key))
		else:
			_bars[key].set_value(life.get_stat(key))
	for speed_value in _speed_buttons:
		var active: bool = int(speed_value) == speed
		_style_button(_speed_buttons[speed_value], Color("2f6d4a") if active else Color("2b333d"))
	var weapon := "Fist"
	var rounds := -1
	if life.has_method("can_strike"):
		var combat = load("res://data/combat.gd")
		weapon = str(combat.name_of(str(life.weapon_id)))
		var kind: String = str(combat.ammo_kind(str(life.weapon_id)))
		if kind != "":
			rounds = int(life.ammo_left(kind))
	var combat_text := "HP %d  %s" % [int(round(life.get_stat("health"))), weapon]
	if rounds >= 0:
		combat_text += "  ammo %d" % rounds
	_combat_label.text = combat_text

func is_aiming() -> bool:
	return _aim_button.button_pressed

func set_target(world_pos: Vector2, who: String, hp_ratio: float) -> void:
	marker.set_target(world_pos, who, hp_ratio)

func clear_target() -> void:
	marker.clear_target()

func show_message(title: String, text: String, seconds: float = 4.0) -> void:
	_toast_label.text = text if title.is_empty() else title + "\n" + text
	_toast.visible = true
	_toast_time = seconds

func set_prompt(text: String) -> void:
	_prompt_label.text = text

func set_stamina(value: float, show_bar: bool) -> void:
	_stamina.visible = show_bar
	_stamina.set_value(value)

func is_running() -> bool:
	return _run_button.button_pressed

func _money_text(amount: int) -> String:
	if amount < 0:
		return "-$%d" % absi(amount)
	return "$%d" % amount

func _label(parent: Node, text: String, font_size: int, color: Color,
		left: float, top: float, right: float, bottom: float) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.offset_left = left
	node.offset_top = top
	node.offset_right = right
	node.offset_bottom = bottom
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(node)
	return node

func _style_button(button: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.set_corner_radius_all(6)
	normal.set_content_margin_all(2)
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = color.lightened(0.14)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", Color("f4f6f9"))
