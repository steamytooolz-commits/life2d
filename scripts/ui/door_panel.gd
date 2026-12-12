extends CanvasLayer
## A wide card that slides up over the city. Every door and pop-up uses it.

signal closed

const Art = preload("res://scripts/art_library.gd")
const SHEET_BG := Color("1b2430")
const TEXT_COLOR := Color("e8edf3")
const MUTED_COLOR := Color("9aa3b0")
const GOLD := Color("f6e7c8")
const WIDTH := 540.0
const DEFAULT_HEIGHT := 288.0

var _root: Control
var _sheet: PanelContainer
var _title: Label
var _body: VBoxContainer
var _height := DEFAULT_HEIGHT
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
	dim.gui_input.connect(_on_dim_input)
	_root.add_child(dim)

	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.anchor_left = 0.5
	_sheet.anchor_right = 0.5
	_sheet.anchor_top = 0.5
	_sheet.anchor_bottom = 0.5
	_sheet.offset_left = -WIDTH * 0.5
	_sheet.offset_right = WIDTH * 0.5
	_sheet.offset_top = -DEFAULT_HEIGHT * 0.5
	_sheet.offset_bottom = DEFAULT_HEIGHT * 0.5
	var style := StyleBoxTexture.new()
	style.texture = Art.PANEL
	style.set_texture_margin_all(8)
	style.set_content_margin_all(12)
	style.modulate_color = Color(1.05, 1.02, 0.98)
	_sheet.add_theme_stylebox_override("panel", style)
	_root.add_child(_sheet)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_sheet.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	column.add_child(header)

	_title = label(header, "City", 20, GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF

	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(66, 30)
	close_button.add_theme_font_size_override("font_size", 16)
	close_button.add_theme_stylebox_override("normal", _box(Color("2b333d"), Art.BUTTON_NORMAL))
	close_button.add_theme_stylebox_override("hover", _box(Color("3a4552"), Art.BUTTON_HOVER))
	close_button.add_theme_stylebox_override("pressed", _box(Color("3a4552"), Art.BUTTON_PRESSED))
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
	_body.add_theme_constant_override("separation", 5)
	scroll.add_child(_body)

func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()

## Opens the card. Returns the body to fill.
func begin(title_text: String, height: float = DEFAULT_HEIGHT) -> VBoxContainer:
	_height = clampf(height, 200.0, 300.0)
	_title.text = title_text
	_clear_body()
	visible = true
	_sheet.offset_top = -_height * 0.5
	_sheet.offset_bottom = _height * 0.5
	if not _is_open:
		_is_open = true
		_sheet.offset_top = _height * 0.5 + 160.0
		_sheet.offset_bottom = _height * 1.5 + 160.0
		var tween := create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.set_parallel(true)
		tween.tween_property(_sheet, "offset_top", -_height * 0.5, 0.18) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(_sheet, "offset_bottom", _height * 0.5, 0.18) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return _body

func close() -> void:
	if not _is_open:
		return
	_is_open = false
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(_sheet, "offset_top", _height * 0.5 + 160.0, 0.16) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(_sheet, "offset_bottom", _height * 1.5 + 160.0, 0.16) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_after_close)

func _after_close() -> void:
	visible = false
	closed.emit()

func is_open() -> bool:
	return _is_open

# ---------------------------------------------------------------- helpers

func label(parent: Node, text: String, font_size: int = 16, color: Color = TEXT_COLOR) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(node)
	return node

func heading(parent: Node, text: String) -> Label:
	return label(parent, text, 18, GOLD)

func note(parent: Node, text: String) -> Label:
	return label(parent, text, 16, MUTED_COLOR)

func row(parent: Node, left: String, right: String, font_size: int = 16) -> void:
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

func gap(parent: Node, height: float = 4.0) -> void:
	var space := Control.new()
	space.custom_minimum_size = Vector2(0, height)
	parent.add_child(space)

func button(parent: Node, text: String, pressed: Callable,
		enabled: bool = true, color: Color = Color("2f4763")) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(0, 36)
	node.add_theme_font_size_override("font_size", 16)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_stylebox_override("normal", _box(color, Art.BUTTON_NORMAL))
	node.add_theme_stylebox_override("hover", _box(color.lightened(0.12), Art.BUTTON_HOVER))
	node.add_theme_stylebox_override("pressed", _box(color.lightened(0.12), Art.BUTTON_PRESSED))
	node.add_theme_stylebox_override("disabled", _box(Color("252b33"), Art.BUTTON_NORMAL))
	node.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	node.add_theme_color_override("font_color", TEXT_COLOR)
	node.add_theme_color_override("font_disabled_color", Color("727a85"))
	if enabled:
		node.pressed.connect(pressed)
	else:
		node.disabled = true
	parent.add_child(node)
	return node

func _box(color: Color, texture: Texture2D) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.set_texture_margin_all(5)
	style.set_content_margin_all(6)
	style.modulate_color = color.lightened(0.55)
	return style

func _clear_body() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
