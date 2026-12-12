extends CanvasLayer
## The inside view of the home. A grid room with a furniture shop and home actions.
## Built for a 568x320 landscape phone.

const Furniture = preload("res://data/furniture.gd")
const RoomGridScript = preload("res://scripts/ui/room_grid.gd")

signal closed

var life: RefCounted
var on_change := Callable()
var on_sleep := Callable()
var selected_uid := -1
var selected_storage := -1
var _root: Control
var _grid: Control
var _money: Label
var _notice: Label
var _catalog: VBoxContainer
var _catalog_scroll: ScrollContainer
var _catalog_open := false
var _built := false

func setup(life_model: RefCounted, changed: Callable, sleep_call: Callable) -> void:
	life = life_model
	on_change = changed
	on_sleep = sleep_call
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	if _built:
		return
	_built = true
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color("10151a")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(shade)
	var title := Label.new()
	title.text = "MY ROOM"
	title.position = Vector2(10, 6)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("f6e7c8"))
	_root.add_child(title)
	_money = Label.new()
	_money.position = Vector2(10, 30)
	_money.add_theme_font_size_override("font_size", 16)
	_root.add_child(_money)
	_notice = Label.new()
	_notice.position = Vector2(10, 286)
	_notice.size = Vector2(548, 28)
	_notice.add_theme_font_size_override("font_size", 16)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_notice)

	_grid = RoomGridScript.new()
	_grid.editor = self
	_grid.position = Vector2(292, 54)
	_root.add_child(_grid)

	_add_button("Buy furniture", Vector2(10, 54), Vector2(128, 34), _toggle_catalog, Color("6b5a35"))
	_add_button("Place", Vector2(144, 54), Vector2(70, 34), _use_storage)
	_add_button("Turn", Vector2(220, 54), Vector2(62, 34), _rotate)
	_add_button("Sell", Vector2(10, 94), Vector2(70, 34), _sell, Color("6b3535"))
	_add_button("TICK save", Vector2(86, 94), Vector2(98, 34), _confirm, Color("2f6d4a"))
	_add_button("Sleep", Vector2(190, 94), Vector2(92, 34), _sleep, Color("2f6d4a"))
	_add_button("Study", Vector2(10, 134), Vector2(70, 34), _study)
	_add_button("Train", Vector2(86, 134), Vector2(70, 34), _train)
	_add_button("Rest", Vector2(162, 134), Vector2(70, 34), _rest)
	_add_button("Eat $5", Vector2(238, 134), Vector2(46, 34), _eat)
	_add_button("Shower", Vector2(10, 174), Vector2(74, 34), _shower)
	_add_button("Guest", Vector2(90, 174), Vector2(74, 34), _guest)
	_add_button("Close", Vector2(170, 174), Vector2(70, 34), _close, Color("3a3f46"))
	_add_button("Sell bag", Vector2(246, 174), Vector2(38, 34), _sell_stored, Color("6b3535"))

	_catalog_scroll = ScrollContainer.new()
	_catalog_scroll.position = Vector2(10, 214)
	_catalog_scroll.size = Vector2(274, 68)
	_catalog_scroll.visible = false
	_root.add_child(_catalog_scroll)
	_catalog = VBoxContainer.new()
	_catalog.custom_minimum_size = Vector2(256, 0)
	_catalog.add_theme_constant_override("separation", 2)
	_catalog_scroll.add_child(_catalog)
	_refresh()
	visible = false

func _add_button(text: String, pos: Vector2, button_size: Vector2, action: Callable, color: Color = Color("2b333d")) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = button_size
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", 16)
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.set_corner_radius_all(5)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = color.lightened(0.12)
	button.add_theme_stylebox_override("hover", hover)
	var pressed_box := normal.duplicate() as StyleBoxFlat
	pressed_box.bg_color = color.darkened(0.12)
	button.add_theme_stylebox_override("pressed", pressed_box)
	button.pressed.connect(action)
	_root.add_child(button)
	return button

func open() -> void:
	visible = true
	_refresh()
	_on_change_safe()
	visible = true

func _refresh() -> void:
	if _money == null:
		return
	_money.text = "Money $%d   Home score %d   %s" % [int(life.money), life.home_score(),
		"Saved" if life.home_layout_saved else "Not saved"]
	_money.add_theme_color_override("font_color", Color("8ee0a0") if life.home_layout_saved else Color("ffcf7a"))
	_notice.text = "Tap a bought item, then tap the room. Drag an item to move it."
	_grid.queue_redraw()
	_grid.visible = not _catalog_open
	_catalog_scroll.visible = _catalog_open
	if _catalog_open:
		_build_catalog()

func _build_catalog() -> void:
	for child in _catalog.get_children():
		child.queue_free()
	for item in Furniture.all():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var label := Label.new()
		var price: int = life.furniture_price(str(item["id"]))
		label.text = "%s $%d" % [str(item["name"]), price]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", 16)
		row.add_child(label)
		var buy := Button.new()
		buy.text = "Buy"
		buy.custom_minimum_size = Vector2(56, 30)
		buy.add_theme_font_size_override("font_size", 16)
		var item_id := str(item["id"])
		buy.pressed.connect(func() -> void: _buy(item_id))
		row.add_child(buy)
		_catalog.add_child(row)

func _toggle_catalog() -> void:
	_catalog_open = not _catalog_open
	_refresh()

func _buy(item_id: String) -> void:
	var result: Dictionary = life.buy_furniture(item_id)
	_notice.text = str(result.get("reason", ""))
	if bool(result.get("ok", false)):
		selected_storage = life.home_storage.size() - 1
		_catalog_open = false
		_on_change_safe()
	_refresh()

func _use_storage() -> void:
	if life.home_storage.is_empty():
		_notice.text = "Buy furniture first."
		return
	selected_storage = (selected_storage + 1) % life.home_storage.size()
	var stored: Dictionary = life.home_storage[selected_storage]
	_notice.text = "%s ready. Tap the room to place it." % str(Furniture.get_item(str(stored["id"])).get("name", "Item"))
	_catalog_open = false
	_refresh()

func place_at(x: int, y: int) -> void:
	if selected_storage < 0 or selected_storage >= life.home_storage.size():
		_notice.text = "Choose Place, then tap the room."
		return
	var result: Dictionary = life.place_furniture(selected_storage, x, y)
	_notice.text = str(result.get("reason", ""))
	if bool(result.get("ok", false)):
		selected_uid = int(result["uid"])
		selected_storage = -1
	_on_change_safe()
	_refresh()

func drop_at(uid: int, x: int, y: int) -> void:
	var result: Dictionary = life.move_furniture(uid, x, y)
	_notice.text = str(result.get("reason", ""))
	selected_uid = uid
	_on_change_safe()
	_refresh()

func select_placed(uid: int) -> void:
	selected_uid = uid
	selected_storage = -1
	_notice.text = "Drag to move. Turn or Sell this item."

func _rotate() -> void:
	if selected_uid < 0:
		_notice.text = "Tap an item in the room first."
		return
	var result: Dictionary = life.rotate_furniture(selected_uid)
	_notice.text = str(result.get("reason", ""))
	_on_change_safe()
	_refresh()

func _sell() -> void:
	if selected_uid < 0:
		_notice.text = "Tap an item in the room first."
		return
	var result: Dictionary = life.sell_furniture(selected_uid)
	_notice.text = str(result.get("reason", ""))
	selected_uid = -1
	_on_change_safe()
	_refresh()

func _sell_stored() -> void:
	if life.home_storage.is_empty():
		_notice.text = "Nothing is waiting to be placed."
		return
	var result: Dictionary = life.sell_stored_furniture(life.home_storage.size() - 1)
	_notice.text = str(result.get("reason", ""))
	_on_change_safe()
	_refresh()

func _confirm() -> void:
	life.confirm_home_layout()
	_notice.text = "Room saved. Your layout will still be here tomorrow."
	_on_change_safe()
	_refresh()

func _sleep() -> void:
	if on_sleep.is_valid():
		visible = false
		on_sleep.call()

func _study() -> void:
	_notice.text = str(life.study_at_home().get("reason", ""))
	_on_change_safe()
	_refresh()

func _train() -> void:
	_notice.text = str(life.exercise_at_home().get("reason", ""))
	_on_change_safe()
	_refresh()

func _rest() -> void:
	_notice.text = str(life.rest_at_home().get("reason", ""))
	_on_change_safe()
	_refresh()

func _eat() -> void:
	_notice.text = str(life.eat_meal().get("reason", ""))
	_on_change_safe()
	_refresh()

func _shower() -> void:
	_notice.text = str(life.take_shower().get("reason", ""))
	_on_change_safe()
	_refresh()

func _guest() -> void:
	var result: Dictionary = life.host_guest()
	_notice.text = str(result.get("reaction", result.get("reason", "")))
	_on_change_safe()
	_refresh()

func _on_change_safe() -> void:
	if on_change.is_valid():
		on_change.call()

func _close() -> void:
	visible = false
	closed.emit()
