extends Node2D
## The game: the city, the player, the clock, the people, the cars and the UI.

const WorldScene = preload("res://scenes/world.tscn")
const PlayerScene = preload("res://scenes/player.tscn")
const HudScript = preload("res://scripts/ui/hud.gd")
const TouchScript = preload("res://scripts/ui/touch_controls.gd")
const DoorPanelScript = preload("res://scripts/ui/door_panel.gd")
const DoorScreensScript = preload("res://scripts/ui/door_screens.gd")
const DeathScreenScript = preload("res://scripts/ui/death_screen.gd")
const PhoneScript = preload("res://scripts/ui/phone.gd")
const MapPanelScript = preload("res://scripts/ui/city_map_panel.gd")
const ClockScript = preload("res://scripts/game_clock.gd")
const NpcScript = preload("res://scripts/npc.gd")
const CarScript = preload("res://scripts/car.gd")
const DayNightScript = preload("res://scripts/daynight.gd")
const AmbienceScript = preload("res://scripts/ambience.gd")
const WeatherScript = preload("res://scripts/ui/weather_fx.gd")
const City = preload("res://data/city.gd")

var city: Node2D
var player: Node2D
var camera: Camera2D
var hud: CanvasLayer
var controls: Control
var door_panel: CanvasLayer
var screens: RefCounted
var death_screen: CanvasLayer
var phone: CanvasLayer
var map_panel: CanvasLayer
var clock: RefCounted
var people: Array = []
var cars: Array = []

var _near_name := ""
var _refresh_timer := 0.0
var _district_timer := 0.0
var _last_hour := 7

func _ready() -> void:
	if not GameState.has_game:
		GameState.new_game("Alex", "Normal")
	clock = ClockScript.new()

	city = WorldScene.instantiate()
	add_child(city)

	player = PlayerScene.instantiate()
	player.world = city
	add_child(player)
	player.position = city.start_position()

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.zoom = Vector2(0.85, 0.85)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(city.world_size.x)
	camera.limit_bottom = int(city.world_size.y)
	player.add_child(camera)
	camera.make_current()

	var night := CanvasModulate.new()
	night.color = Color.WHITE
	add_child(night)
	var day_night := DayNightScript.new()
	day_night.setup(city, GameState.life, night)
	add_child(day_night)

	var ambience := AmbienceScript.new()
	ambience.z_index = 3
	city.add_child(ambience)

	_spawn_people()
	_spawn_cars()

	var ui_layer := CanvasLayer.new()
	ui_layer.name = "TouchLayer"
	ui_layer.layer = 5
	add_child(ui_layer)
	controls = TouchScript.new()
	controls.name = "TouchControls"
	ui_layer.add_child(controls)
	controls.tapped.connect(_on_tapped)

	var weather_layer := CanvasLayer.new()
	weather_layer.layer = 6
	add_child(weather_layer)
	var weather := WeatherScript.new()
	weather_layer.add_child(weather)
	weather.set_weather(GameState.life.weather)
	GameState.state_changed.connect(func() -> void: weather.set_weather(GameState.life.weather))

	hud = HudScript.new()
	hud.name = "HUD"
	add_child(hud)
	hud.phone_pressed.connect(_open_phone)
	hud.minimap_pressed.connect(_open_map)
	hud.speed_pressed.connect(_set_speed)
	hud.skip_day_pressed.connect(_sleep_now)
	hud.action_pressed.connect(_use_action)
	hud.refresh(GameState.life, clock.speed)
	hud.minimap.setup(city, player)
	GameState.state_changed.connect(_refresh)

	door_panel = DoorPanelScript.new()
	door_panel.name = "DoorPanel"
	add_child(door_panel)
	door_panel.closed.connect(_on_panel_closed)
	screens = DoorScreensScript.new(door_panel, GameState.life, _on_life_changed)
	screens.on_sleep = _sleep_now

	map_panel = MapPanelScript.new()
	map_panel.name = "MapPanel"
	add_child(map_panel)
	map_panel.closed.connect(_on_panel_closed)
	map_panel.travel_to.connect(_travel)

	phone = PhoneScript.new()
	phone.name = "Phone"
	add_child(phone)
	phone.closed.connect(_on_panel_closed)
	phone.save_requested.connect(func() -> void: GameState.save_game())
	phone.settings_changed.connect(_refresh)

	death_screen = DeathScreenScript.new()
	death_screen.name = "DeathScreen"
	add_child(death_screen)
	death_screen.new_life_pressed.connect(_on_new_life)

	if GameState.life.dead:
		_show_death()

func _process(delta: float) -> void:
	if GameState.life.dead:
		return
	var minutes: float = clock.tick(delta, GameState.life)
	if minutes > 0.0:
		_refresh_timer += delta
		if _refresh_timer >= 0.2:
			_refresh_timer = 0.0
			_refresh()
		var hour_value: int = GameState.life.hour()
		if hour_value == 2 and _last_hour != 2:
			_sleep_now()
		_last_hour = hour_value
		_district_timer += delta
		if _district_timer > 1.0:
			_district_timer = 0.0
			_check_district()
	player.input_vector = controls.get_vector()
	_update_prompt()

func _refresh() -> void:
	hud.refresh(GameState.life, clock.speed)
	var district: Dictionary = city.district_at_world(player.position)
	if not district.is_empty():
		hud.set_prompt("" if _near_name.is_empty() else _near_name)

func _check_district() -> void:
	var district: Dictionary = city.district_at_world(player.position)
	if district.is_empty():
		return
	var district_id := str(district["id"])
	if not GameState.life.visited_districts.has(district_id):
		GameState.life.visited_districts.append(district_id)
		hud.show_message("New district", str(district["name"]), 3.0)

func _update_prompt() -> void:
	var nearest := ""
	var door: Dictionary = city.nearest_door(player.position, 110.0)
	if not door.is_empty():
		nearest = "%s - tap the door" % door["name"]
	else:
		var person := _nearest_person(player.position, 60.0)
		if person != null:
			nearest = "%s - tap to say hello" % person.person_name
	if nearest != _near_name:
		_near_name = nearest
		hud.set_prompt(nearest)

func _nearest_person(world_pos: Vector2, max_distance: float) -> Node:
	var best: Node = null
	var best_distance := max_distance
	for person in people:
		if not person.visible:
			continue
		var distance: float = person.position.distance_to(world_pos)
		if distance < best_distance:
			best_distance = distance
			best = person
	return best

# ---------------------------------------------------------------- people and cars

func _spawn_people() -> void:
	var homes: Array = city.buildings_by_kind("home") + city.buildings_by_kind("motel")
	var workplaces: Array = []
	for kind in ["shop", "office", "factory", "bank", "mall", "school", "hospital", "restaurant", "library"]:
		workplaces += city.buildings_by_kind(kind)
	var leisure: Array = city.buildings_by_kind("park") + city.buildings_by_kind("bar") + city.buildings_by_kind("mall")
	if homes.is_empty() or workplaces.is_empty() or leisure.is_empty():
		return
	for i in range(40):
		var npc = NpcScript.new()
		var home: Dictionary = homes[i % homes.size()]
		var work: Dictionary = workplaces[i % workplaces.size()]
		var fun_place: Dictionary = leisure[i % leisure.size()]
		var person_name := "%s %s" % [City.FIRST_NAMES[i % City.FIRST_NAMES.size()],
				City.LAST_NAMES[i % City.LAST_NAMES.size()]]
		npc.setup(city, home, work, fun_place, person_name, str(work["name"]),
				City.LOOKS[i % City.LOOKS.size()], City.SHIRTS[i % City.SHIRTS.size()])
		npc.z_index = 2
		npc.uses_bus = i % 4 == 0
		npc.life = GameState.life
		city.add_child(npc)
		people.append(npc)
		if not GameState.life.contacts.any(func(c): return str(c["name"]) == person_name):
			GameState.life.add_contact(person_name, str(work["name"]), str(home["name"]))

func _spawn_cars() -> void:
	var routes := [
		[Vector2(18.5, 18.5), Vector2(62.5, 18.5), Vector2(62.5, 62.5), Vector2(18.5, 62.5)],
		[Vector2(40.5, 40.5), Vector2(84.5, 40.5), Vector2(84.5, 84.5), Vector2(40.5, 84.5)],
		[Vector2(18.5, 62.5), Vector2(62.5, 62.5), Vector2(62.5, 104.5), Vector2(18.5, 104.5)],
		[Vector2(62.5, 18.5), Vector2(84.5, 18.5), Vector2(84.5, 62.5), Vector2(62.5, 62.5)],
	]
	var colors := [Color("8a3a3a"), Color("3a5a8a"), Color("4a7a4a"), Color("8a8a3a"), Color("6a4a8a")]
	for i in range(10):
		var car = CarScript.new()
		var route_tiles: Array = routes[i % routes.size()]
		var points: Array = []
		for point in route_tiles:
			points.append(point * 32.0)
		car.setup(points, colors[i % colors.size()])
		car.position += Vector2(i * 37.0, 0)
		car.z_index = 1
		city.add_child(car)
		cars.append(car)

# ---------------------------------------------------------------- input

func _on_tapped(screen_pos: Vector2) -> void:
	if get_tree().paused or door_panel.is_open():
		return
	var world_pos: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	var person := _nearest_person(world_pos, 34.0)
	if person != null and player.position.distance_to(person.position) < 90.0:
		_greet(person)
		return
	var door: Dictionary = city.nearest_door(world_pos, 60.0)
	if door.is_empty():
		return
	if player.position.distance_to(city.door_position(door)) > 130.0:
		return
	_open_door(door)

func _use_action() -> void:
	if get_tree().paused:
		return
	var door: Dictionary = city.nearest_door(player.position, 120.0)
	if not door.is_empty():
		_open_door(door)
		return
	var person := _nearest_person(player.position, 70.0)
	if person != null:
		_greet(person)

func _greet(person: Node) -> void:
	var result: Dictionary = GameState.life.greet(person.person_name)
	var line: String = person.say_line()
	if bool(result.get("ok", false)):
		hud.show_message(person.person_name, "%s\nFriend %d" % [line, int(result["friendship"])], 3.5)
	else:
		hud.show_message(person.person_name, line, 3.0)
	_refresh()

func _open_door(building: Dictionary) -> void:
	get_tree().paused = true
	hud.set_prompt("")
	screens.open(building)

# ---------------------------------------------------------------- day and panels

func _set_speed(value: int) -> void:
	clock.set_speed(value)
	_refresh()

func _sleep_now() -> void:
	if get_tree().paused and not door_panel.is_open():
		return
	get_tree().paused = true
	var summary: Dictionary = GameState.next_day()
	_refresh()
	if GameState.life.dead:
		_show_death()
		return
	screens.show_summary(summary)

func _open_phone() -> void:
	if door_panel.is_open():
		return
	get_tree().paused = true
	phone.open(GameState.life)

func _open_map() -> void:
	if door_panel.is_open():
		return
	get_tree().paused = true
	map_panel.open(city, GameState.life)

func _on_panel_closed() -> void:
	get_tree().paused = false
	GameState.save_game()
	_refresh()

func _on_life_changed() -> void:
	GameState.save_game()
	_refresh()

func _travel(district_id: String) -> void:
	var district: Dictionary = City.get_district(district_id)
	if district.is_empty():
		return
	var r: Array = district["rect"]
	var center := Vector2((int(r[0]) + int(r[2]) * 0.5) * City.TILE,
			(int(r[1]) + int(r[3]) * 0.5) * City.TILE)
	player.position = city.safe_spot(center)
	camera.reset_smoothing()
	map_panel.close()
	_refresh()

func _show_death() -> void:
	get_tree().paused = true
	death_screen.show_death(GameState.life)

func _on_new_life() -> void:
	GameState.delete_save()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")
