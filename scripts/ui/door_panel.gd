extends CanvasLayer
## A sheet that slides up over the town. Every door screen uses this.
## The sheet has a title, a Close button and a body that can scroll.

signal closed

const SHEET_BG := Color("1b2430")
const TEXT_COLOR := Color("e8edf3")
const MUTED_COLOR := Color("9aa3b0")
const GOLD := Color("f6e7c8")
const GOOD := Color("8ee0a0")
const BAD := Color("ff9a8a")

var _root: Control
var _sheet: PanelContainer
var _title: Label
var _body: VBoxContainer
var _height := 520.0
var _is_open := false

func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func _build() -> void:
	_root = Control.new()
	_root.name = "DoorPanelRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.06, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.anchor_left = 0.0
	_sheet.anchor_right = 1.0
	_sheet.anchor_top = 1.0
	_sheet.anchor_bottom = 1.0
	_sheet.offset_left = 6.0
	_sheet.offset_right = -6.0
	_sheet.offset_top = 0.0
	_sheet.offset_bottom = 520.0
	var style := StyleBoxFlat.new()
	style.bg_color = SHEET_BG
	style.border_color = Color("3d4b5c")
	style.set_border_width_all(2)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.set_content_margin_all(12)
	_sheet.add_theme_stylebox_override("panel", style)
	_root.add_child(_sheet)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_sheet.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	column.add_child(header)

	_title = label(header, "Town", 22, GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(74, 44)
	close_button.add_theme_font_size_override("font_size", 17)
	close_button.add_theme_stylebox_override("normal", _box(Color("2b333d")))
	close_button.add_theme_stylebox_override("hover", _box(Color("3a4552")))
	close_button.add_theme_stylebox_override("pressed", _box(Color("3a4552")))
	close_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	close_button.add_theme_color_override("font_color", TEXT_COLOR)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	scroll.add_child(_body)

## Opens the sheet with the given title and height. Returns the body to fill.
func begin(title_text: String, height: float) -> VBoxContainer:
	_height = clampf(height, 240.0, _viewport_height() - 20.0)
	_title.text = title_text
	_clear_body()
	visible = true
	_sheet.offset_top = -_height
	_sheet.offset_bottom = 0.0
	if not _is_open:
		_is_open = true
		_sheet.offset_top = 0.0
		_sheet.offset_bottom = _height
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(_sheet, "offset_top", -_height, 0.18) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(_sheet, "offset_bottom", 0.0, 0.18) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return _body

func close() -> void:
	if not _is_open:
		return
	_is_open = false
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_sheet, "offset_top", 0.0, 0.16) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(_sheet, "offset_bottom", _height, 0.16) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_after_close)

func _after_close() -> void:
	visible = false
	closed.emit()

func is_open() -> bool:
	return _is_open

# ---------------------------------------------------------------- helpers

func label(parent: Node, text: String, font_size: int = 17, color: Color = TEXT_COLOR) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(node)
	return node

func heading(parent: Node, text: String) -> Label:
	return label(parent, text, 20, GOLD)

func note(parent: Node, text: String) -> Label:
	return label(parent, text, 16, MUTED_COLOR)

func row(parent: Node, left: String, right: String, font_size: int = 17) -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	var left_label := label(box, left, font_size, MUTED_COLOR)
	left_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right_label := label(box, right, font_size, TEXT_COLOR)
	right_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	right_label.size_flags_horizontal = Control.SIZE_SHRINK_END

func divider(parent: Node) -> void:
	var line := ColorRect.new()
	line.color = Color("334152")
	line.custom_minimum_size = Vector2(0, 1)
	parent.add_child(line)

func gap(parent: Node, height: float = 6.0) -> void:
	var space := Control.new()
	space.custom_minimum_size = Vector2(0, height)
	parent.add_child(space)

func button(parent: Node, text: String, pressed: Callable,
		enabled: bool = true, color: Color = Color("2f4763")) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(0, 48)
	node.add_theme_font_size_override("font_size", 18)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_stylebox_override("normal", _box(color))
	node.add_theme_stylebox_override("hover", _box(color.lightened(0.12)))
	node.add_theme_stylebox_override("pressed", _box(color.lightened(0.12)))
	node.add_theme_stylebox_override("disabled", _box(Color("252b33")))
	node.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	node.add_theme_color_override("font_color", TEXT_COLOR)
	node.add_theme_color_override("font_disabled_color", Color("727a85"))
	if enabled:
		node.pressed.connect(pressed)
	else:
		node.disabled = true
	parent.add_child(node)
	return node

func _box(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	return style

func _clear_body() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()

func _viewport_height() -> float:
	return get_viewport().get_visible_rect().size.y
