extends CanvasLayer
## The full city map with district names and fast travel to visited districts.

signal closed
signal travel_to(district_id: String)

var _root: Control
var _texture: Texture2D
var _life: RefCounted
var _list: VBoxContainer

func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func open(city: Node2D, life_model: RefCounted) -> void:
	_texture = city.minimap_texture
	_life = life_model
	_fill_districts(city)
	visible = true

func close() -> void:
	visible = false
	closed.emit()

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.06, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -272
	card.offset_right = 272
	card.offset_top = -146
	card.offset_bottom = 146
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1b2430")
	style.border_color = Color("3d4b5c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", style)
	_root.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var map_holder := Control.new()
	map_holder.custom_minimum_size = Vector2(252, 252)
	row.add_child(map_holder)

	var map_texture := TextureRect.new()
	map_texture.name = "MapTexture"
	map_texture.texture = null
	map_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_texture.stretch_mode = TextureRect.STRETCH_SCALE
	map_texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_holder.add_child(map_texture)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	row.add_child(right)

	var header := HBoxContainer.new()
	right.add_child(header)
	var title := _label(header, "City map", 20, Color("f6e7c8"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(58, 28)
	back.add_theme_font_size_override("font_size", 16)
	_style(back, Color("2b333d"))
	back.pressed.connect(close)
	header.add_child(back)

	_label(right, "Tap a district to travel there.", 16, Color("8d99a8"))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	right.add_child(_list)

func _fill_districts(city: Node2D) -> void:
	if _list == null:
		return
	var map_texture: TextureRect = _root.find_child("MapTexture", true, false)
	if map_texture != null:
		map_texture.texture = _texture
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for district in city.districts:
		var district_id := str(district["id"])
		var known: bool = _life.visited_districts.has(district_id)
		var text := str(district["name"]) if known else "? ? ?"
		var button := Button.new()
		button.text = text
		button.custom_minimum_size = Vector2(0, 26)
		button.add_theme_font_size_override("font_size", 16)
		_style(button, Color("2f4763") if known else Color("252b33"))
		button.disabled = not known
		button.pressed.connect(func() -> void: travel_to.emit(district_id))
		_list.add_child(button)

func _label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(node)
	return node

func _style(button: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.set_corner_radius_all(6)
	normal.set_content_margin_all(3)
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = color.lightened(0.14)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("disabled", normal)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", Color("f4f6f9"))
