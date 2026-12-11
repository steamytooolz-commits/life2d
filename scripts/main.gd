extends Node2D
## The game: builds the town, the player, the camera, the HUD and the door
## panels, and runs the year clock.

const WorldScene = preload("res://scenes/world.tscn")
const PlayerScene = preload("res://scenes/player.tscn")
const HudScript = preload("res://scripts/ui/hud.gd")
const TouchScript = preload("res://scripts/ui/touch_controls.gd")
const DoorPanelScript = preload("res://scripts/ui/door_panel.gd")
const DoorScreensScript = preload("res://scripts/ui/door_screens.gd")
const DeathScreenScript = preload("res://scripts/ui/death_screen.gd")

const YEAR_SECONDS := 45.0

var world: Node2D
var player: Node2D
var camera: Camera2D
var hud: CanvasLayer
var controls: Control
var door_panel: CanvasLayer
var screens: RefCounted
var death_screen: CanvasLayer

var _year_timer := 0.0
var _near_name := ""

func _ready() -> void:
	if not GameState.has_game:
		GameState.new_game("Alex", "Normal")

	world = WorldScene.instantiate()
	add_child(world)

	player = PlayerScene.instantiate()
	player.world = world
	add_child(player)
	player.position = world.start_position()

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world.world_size.x)
	camera.limit_bottom = int(world.world_size.y)
	player.add_child(camera)
	camera.make_current()

	var ui_layer := CanvasLayer.new()
	ui_layer.name = "TouchLayer"
	ui_layer.layer = 5
	add_child(ui_layer)
	controls = TouchScript.new()
	controls.name = "TouchControls"
	ui_layer.add_child(controls)
	controls.tapped.connect(_on_tapped)

	hud = HudScript.new()
	hud.name = "HUD"
	add_child(hud)
	hud.life_button_pressed.connect(_open_life)
	hud.next_year_pressed.connect(_on_next_year)
	hud.life_panel_closed.connect(_on_life_closed)
	hud.refresh(GameState.life)
	GameState.state_changed.connect(_on_state_changed)

	door_panel = DoorPanelScript.new()
	door_panel.name = "DoorPanel"
	add_child(door_panel)
	door_panel.closed.connect(_on_panel_closed)
	screens = DoorScreensScript.new(door_panel, GameState.life, _on_life_changed)

	death_screen = DeathScreenScript.new()
	death_screen.name = "DeathScreen"
	add_child(death_screen)
	death_screen.new_life_pressed.connect(_on_new_life)

	if GameState.life.dead:
		_show_death()

func _process(delta: float) -> void:
	player.input_vector = controls.get_vector()
	_year_timer += delta
	if _year_timer >= YEAR_SECONDS:
		_year_timer = 0.0
		_on_next_year()
	_update_prompt()

func _update_prompt() -> void:
	var found: Dictionary = world.nearest_door(player.position, 120.0)
	var name_text: String = str(found.get("name", ""))
	if name_text == _near_name:
		return
	_near_name = name_text
	if name_text.is_empty():
		hud.set_prompt("")
	else:
		hud.set_prompt("%s - tap the door" % name_text)

func _on_next_year() -> void:
	if GameState.life.dead:
		return
	var info: Dictionary = GameState.next_year()
	hud.refresh(GameState.life)
	if GameState.life.dead:
		_show_death()
		return
	get_tree().paused = true
	screens.show_summary(info)

func _on_state_changed() -> void:
	hud.refresh(GameState.life)

func _on_life_changed() -> void:
	GameState.save_game()
	hud.refresh(GameState.life)

func _open_life() -> void:
	if door_panel.is_open():
		return
	get_tree().paused = true
	hud.open_life(GameState.life)

func _on_life_closed() -> void:
	get_tree().paused = false
	GameState.save_game()

func _on_panel_closed() -> void:
	get_tree().paused = false
	GameState.save_game()
	hud.refresh(GameState.life)

func _open_door(building_name: String) -> void:
	get_tree().paused = true
	_near_name = ""
	hud.set_prompt("")
	screens.open(building_name)

func _show_death() -> void:
	get_tree().paused = true
	death_screen.show_death(GameState.life)

func _on_new_life() -> void:
	GameState.delete_save()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")

func _on_tapped(screen_pos: Vector2) -> void:
	if get_tree().paused or door_panel.is_open() or hud.is_life_open():
		return
	var world_pos: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	var found: Dictionary = world.nearest_door(world_pos, 76.0)
	if found.is_empty():
		return
	var door_pos: Vector2 = world.door_position(found)
	if player.position.distance_to(door_pos) > 170.0:
		return
	_open_door(str(found["name"]))
