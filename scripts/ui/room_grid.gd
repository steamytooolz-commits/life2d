extends Control
## The 8x6 home room grid. Tap a stored item, then tap a cell. Drag to move.

const Furniture = preload("res://data/furniture.gd")
const CELL := 30.0

var editor: Node
var selected_uid := -1
var _drag_uid := -1
var _dragging := false

func _ready() -> void:
	custom_minimum_size = Vector2(Furniture.GRID_W * CELL, Furniture.GRID_H * CELL)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP

func _item_at(cell: Vector2i) -> Dictionary:
	for placed in editor.life.home_layout:
		var item: Dictionary = Furniture.get_item(str(placed.get("id", "")))
		if item.is_empty():
			continue
		var p := Vector2i(int(placed.get("x", 0)), int(placed.get("y", 0)))
		var s := Furniture.footprint(item, int(placed.get("rot", 0)))
		if cell.x >= p.x and cell.x < p.x + s.x and cell.y >= p.y and cell.y < p.y + s.y:
			return placed
	return {}

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		var cell := Vector2i(int(mouse.position.x / CELL), int(mouse.position.y / CELL))
		if mouse.pressed:
			var found := _item_at(cell)
			if not found.is_empty():
				selected_uid = int(found["uid"])
				editor.select_placed(selected_uid)
				_drag_uid = selected_uid
				_dragging = true
			elif editor.selected_storage >= 0:
				editor.place_at(cell.x, cell.y)
			queue_redraw()
		else:
			if _dragging and _drag_uid >= 0:
				editor.drop_at(_drag_uid, cell.x, cell.y)
			_dragging = false
			_drag_uid = -1
			queue_redraw()
	elif event is InputEventMouseMotion and _dragging:
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("1b2229"))
	for x in range(Furniture.GRID_W + 1):
		draw_line(Vector2(x * CELL, 0), Vector2(x * CELL, size.y), Color("3a4855"), 1.0)
	for y in range(Furniture.GRID_H + 1):
		draw_line(Vector2(0, y * CELL), Vector2(size.x, y * CELL), Color("3a4855"), 1.0)
	for placed in editor.life.home_layout:
		var item: Dictionary = Furniture.get_item(str(placed.get("id", "")))
		if item.is_empty():
			continue
		var p := Vector2(int(placed.get("x", 0)) * CELL + 2, int(placed.get("y", 0)) * CELL + 2)
		var s := Furniture.footprint(item, int(placed.get("rot", 0)))
		var rect := Rect2(p, Vector2(s.x * CELL - 4, s.y * CELL - 4))
		var fill := Color("3f6d55") if int(placed.get("uid", -1)) != selected_uid else Color("5c9a78")
		draw_rect(rect, fill)
		draw_rect(rect, Color("d8f0c8") if int(placed.get("uid", -1)) == selected_uid else Color("23332c"), 2.0)
		var label := str(item["name"])
		if label.length() > 9:
			label = label.substr(0, 9)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(3, 18), label, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 4, 12, Color("f2f6ef"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("a8c0d0"), false, 2.0)
