extends Control
## Small map of the whole city with the player as a dot. Tap it for the big map.

signal pressed

var city: Node2D
var player: Node2D
var _texture: Texture2D

func _ready() -> void:
	custom_minimum_size = Vector2(88, 88)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)

func setup(city_map: Node2D, player_node: Node2D) -> void:
	city = city_map
	player = player_node
	_texture = city_map.minimap_texture
	queue_redraw()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pressed.emit()
		accept_event()

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("1b2430"))
	if _texture == null:
		return
	draw_texture_rect(_texture, Rect2(2, 2, size.x - 4, size.y - 4), false)
	if player != null and city != null:
		var world_size: Vector2 = city.world_size
		var ratio := Vector2(size.x - 4, size.y - 4) / world_size
		var point := Vector2(2, 2) + player.position * ratio
		draw_circle(point, 3.0, Color("ffffff"))
		draw_circle(point, 2.0, Color("ff4a4a"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("3d4b5c"), false, 2.0)
