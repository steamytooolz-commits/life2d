extends Node2D
## The game: the city, the player, the clock, the people, the cars and the UI.

const WorldScene = preload("res://scenes/world.tscn")
const PlayerScene = preload("res://scenes/player.tscn")
const HudScript = preload("res://scripts/ui/hud.gd")
const TouchScript = preload("res://scripts/ui/touch_controls.gd")
const DoorPanelScript = preload("res://scripts/ui/door_panel.gd")
const DoorScreensScript = preload("res://scripts/ui/door_screens.gd")
const HomeEditorScript = preload("res://scripts/ui/home_editor.gd")
const WorkTaskScript = preload("res://scripts/ui/work_task_panel.gd")
const DeathScreenScript = preload("res://scripts/ui/death_screen.gd")
const PhoneScript = preload("res://scripts/ui/phone.gd")
const MapPanelScript = preload("res://scripts/ui/city_map_panel.gd")
const ClockScript = preload("res://scripts/game_clock.gd")
const NpcScript = preload("res://scripts/npc.gd")
const CarScript = preload("res://scripts/car.gd")
const DayNightScript = preload("res://scripts/daynight.gd")
const AmbienceScript = preload("res://scripts/ambience.gd")
const WeatherScript = preload("res://scripts/ui/weather_fx.gd")
const PhysicsWorldScript = preload("res://scripts/physics_world.gd")
const PoliceScript = preload("res://scripts/police.gd")
const GigPinScript = preload("res://scripts/gig_pin.gd")
const JusticeScript = preload("res://scripts/ui/justice_screens.gd")
const Crime = preload("res://data/crime.gd")
const Combat = preload("res://data/combat.gd")
const WeatherData = preload("res://data/weather.gd")
const City = preload("res://data/city.gd")
const PopulationScript = preload("res://scripts/population.gd")
const CityState = preload("res://scripts/city_state.gd")
const PERSON_NODES := 28

var city: Node2D
var player: Node2D
var camera: Camera2D
var hud: CanvasLayer
var controls: Control
var door_panel: CanvasLayer
var screens: RefCounted
var home_editor: CanvasLayer
var work_panel: CanvasLayer
var death_screen: CanvasLayer
var phone: CanvasLayer
var map_panel: CanvasLayer
var clock: RefCounted
var population: RefCounted
var people: Array = []
var cars: Array = []
var _sim_rng := RandomNumberGenerator.new()
var _people_timer := 0.0
var _sim_hour := -1

var _near_name := ""
var _refresh_timer := 0.0
var _district_timer := 0.0
var _last_hour := 7
var physics: Node2D
var justice: RefCounted
var weather_fx: Control
var officers: Array = []
var patrols: Array = []
var _chase_shake := 0.0
var _wet_run_time := 0.0
var _last_storm_day := -1
var gig_pin: Node2D = null
var _gig_started_ms := 0
var _gig_crashed := false
var _crime_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _combat_rng := RandomNumberGenerator.new()
var _next_hit_ms := 0
var _aim_target: Node = null

func _ready() -> void:
	if not GameState.has_game:
		GameState.new_game("Alex", "Normal")
	clock = ClockScript.new()

	city = WorldScene.instantiate()
	add_child(city)
	# The seed of the life moves the streets, the buildings and the people.
	city.build(GameState.life.seed)

	player = PlayerScene.instantiate()
	player.world = city
	player.life = GameState.life
	add_child(player)
	player.position = city.start_position()
	player.landed_hard.connect(_on_landed)
	_rng.seed = GameState.life.seed * 103 + 11

	physics = PhysicsWorldScript.new()
	physics.name = "PhysicsWorld"
	physics.z_index = 2
	add_child(physics)
	physics.setup(city, player)
	city.set_wet(WeatherData.is_wet(str(GameState.life.weather)))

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

	_setup_population()
	_spawn_person_nodes()
	_spawn_cars()

	# The thumb stick has its own layer above the HUD, so no button or bar can
	# stand in front of it and eat its touches. It stays below the cards, so a
	# card always covers it.
	var ui_layer := CanvasLayer.new()
	ui_layer.name = "TouchLayer"
	ui_layer.layer = 12
	add_child(ui_layer)
	controls = TouchScript.new()
	controls.name = "TouchControls"
	ui_layer.add_child(controls)
	controls.tapped.connect(_on_tapped)
	controls.set_debug_visible(false)

	var weather_layer := CanvasLayer.new()
	weather_layer.layer = 6
	add_child(weather_layer)
	weather_fx = WeatherScript.new()
	weather_layer.add_child(weather_fx)
	weather_fx.set_weather(GameState.life.weather)
	GameState.state_changed.connect(_on_weather_changed)

	hud = HudScript.new()
	hud.name = "HUD"
	add_child(hud)
	hud.phone_pressed.connect(_open_phone)
	hud.minimap_pressed.connect(_open_map)
	hud.speed_pressed.connect(_set_speed)
	hud.skip_day_pressed.connect(_sleep_now)
	hud.action_pressed.connect(_use_action)
	hud.run_changed.connect(func(value: bool) -> void: player.running = value)
	hud.jump_pressed.connect(func(hold: float) -> void: player.request_jump(hold))
	hud.hit_pressed.connect(_do_hit)
	hud.aim_changed.connect(_on_aim_changed)
	hud.refresh(GameState.life, clock.speed)
	hud.minimap.setup(city, player)
	GameState.state_changed.connect(_refresh)

	door_panel = DoorPanelScript.new()
	door_panel.name = "DoorPanel"
	add_child(door_panel)
	door_panel.closed.connect(_on_panel_closed)
	screens = DoorScreensScript.new(door_panel, GameState.life, _on_life_changed)
	screens.on_sleep = _sleep_now
	screens.on_start_work = _start_work_task
	justice = JusticeScript.new(door_panel, GameState.life, _on_life_changed)

	home_editor = HomeEditorScript.new()
	home_editor.name = "HomeEditor"
	home_editor.setup(GameState.life, _on_life_changed, _sleep_now)
	add_child(home_editor)
	home_editor.closed.connect(_on_panel_closed)

	work_panel = WorkTaskScript.new()
	work_panel.name = "WorkTaskPanel"
	work_panel.setup(GameState.life, _on_life_changed)
	add_child(work_panel)
	work_panel.closed.connect(_on_work_task_closed)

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
	phone.event_chosen.connect(_on_event_chosen)
	phone.crime_committed.connect(_on_crime_committed)
	phone.gig_accepted.connect(_on_gig_accepted)

	death_screen = DeathScreenScript.new()
	death_screen.name = "DeathScreen"
	add_child(death_screen)
	death_screen.new_life_pressed.connect(_on_new_life)
	death_screen.same_seed_pressed.connect(_on_same_seed)
	death_screen.heir_pressed.connect(_on_heir)

	_apply_people()
	if GameState.life.dead:
		_show_death()
	elif GameState.life.in_prison:
		get_tree().paused = true
		justice.show_prison()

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
		if hour_value != _sim_hour:
			_sim_hour = hour_value
			_simulate_hour(hour_value)
		_people_timer += delta
		if _people_timer > 0.6:
			_people_timer = 0.0
			_apply_people()
		_district_timer += delta
		if _district_timer > 1.0:
			_district_timer = 0.0
			_check_district()
	city.focus_position = player.position
	var hour_float: float = float(GameState.life.hour()) + GameState.life.minutes / 60.0
	if hour_float >= 21.0 or hour_float < 5.0:
		city.night_alpha = 1.0
	elif hour_float >= 19.0:
		city.night_alpha = (hour_float - 19.0) / 2.0
	elif hour_float < 7.0:
		city.night_alpha = (7.0 - hour_float) / 2.0
	else:
		city.night_alpha = 0.0
	var joy_vector: Vector2 = controls.get_vector()
	player.input_vector = joy_vector if joy_vector.length() > 0.05 else _keyboard_vector()
	player.wet_weather = bool(WeatherData.is_wet(str(GameState.life.weather)))
	player.running = hud.is_running() and GameState.life.can_run()
	hud.set_stamina(GameState.life.get_need("energy"), hud.is_running())
	_update_prompt()
	_update_chase(delta)
	_update_gig()
	_update_risk(delta)
	_crime_timer += delta
	if _crime_timer > 0.5:
		_crime_timer = 0.0
		_update_crime_context()
	_update_aim()
	controls.set_player_speed(player.velocity.length())
	controls.set_debug_visible(phone.debug_touch)
	if _chase_shake > 0.0:
		_chase_shake = maxf(0.0, _chase_shake - delta)
		camera.offset = Vector2(randf_range(-3, 3), randf_range(-3, 3)) * _chase_shake
	else:
		camera.offset = Vector2.ZERO

## Desktop keys still walk the same player as the touch stick.
func _keyboard_vector() -> Vector2:
	var move := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		move.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		move.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		move.y += 1.0
	return move.normalized() if move.length() > 1.0 else move

func _on_weather_changed() -> void:
	var weather := str(GameState.life.weather)
	weather_fx.set_weather(weather)
	city.set_wet(WeatherData.is_wet(weather))
	if weather == "storm" and _last_storm_day != GameState.life.day:
		_last_storm_day = GameState.life.day
		hud.show_message("Storm", "Wind threw leaves. A branch fell and the bus is stopped.", 4.0)

## Wet and slippery ground can twist an ankle if you keep running on it.
func _update_risk(delta: float) -> void:
	var running: bool = hud.is_running() and player.velocity.length() > 20.0
	if not running or not WeatherData.is_wet(str(GameState.life.weather)):
		_wet_run_time = 0.0
		return
	_wet_run_time += delta
	if _wet_run_time < 25.0:
		return
	_wet_run_time = 0.0
	if GameState.life.try_injury("sprain", _rng):
		_show_injury("sprain", "You ran on wet pavement and twisted your ankle.")

func _update_chase(delta: float) -> void:
	if not GameState.life.chase_active:
		return
	var door: Dictionary = city.nearest_door(player.position, 72.0)
	var state: String = GameState.life.chase_tick(delta, not door.is_empty())
	for officer in officers:
		officer.speed = 132.0 + float(GameState.life.wanted) * 8.0
	if state == "escaped":
		_end_chase()
		hud.show_message("Safe door", "You lost the police and slipped inside.", 3.0)
		_refresh()
	elif state == "caught":
		_end_chase()
		get_tree().paused = true
		justice.show_arrest()

func _end_chase() -> void:
	for officer in officers:
		if is_instance_valid(officer):
			officer.queue_free()
	officers.clear()

func _start_chase() -> void:
	_end_chase()
	for i in range(2 + int(GameState.life.city.get("police_bonus", 0))):
		var officer = PoliceScript.new()
		officer.setup(player)
		officer.position = player.position + Vector2(-120 - i * 40, 90 + i * 30)
		city.add_child(officer)
		officers.append(officer)
	_chase_shake = 1.0
	hud.show_message("Police chase", "Run to a safe door!", 3.0)

# ---------------------------------------------------------------- combat

func _facing_vector() -> Vector2:
	match int(player.facing):
		1:
			return Vector2.UP
		2:
			return Vector2.LEFT
		3:
			return Vector2.RIGHT
	return Vector2.DOWN

func _witnesses_near(pos: Vector2, ignore_id: int = -1) -> int:
	var count := 0
	for person in people:
		if not person.visible or bool(person.dead):
			continue
		if ignore_id >= 0 and int(person.person_id) == ignore_id:
			continue
		if person.position.distance_to(pos) < 170.0:
			count += 1
	return count

## The nearest person in front of the player, inside a reach of pixels.
func _pick_target(max_px: float) -> Node:
	var best: Node = null
	var best_score := 1.0e9
	var facing := _facing_vector()
	for person in people:
		if not person.visible or bool(person.dead):
			continue
		var offset: Vector2 = person.position - player.position
		var distance := offset.length()
		if distance > max_px or distance < 1.0:
			continue
		var ahead: float = offset.normalized().dot(facing)
		if ahead < 0.1:
			continue
		var score := distance - ahead * 40.0
		if score < best_score:
			best_score = score
			best = person
	if best == null:
		best = _nearest_person(player.position, minf(max_px, 70.0))
	return best

## The HIT button: a melee strike with the weapon in the hand.
func _do_hit() -> void:
	if get_tree().paused or GameState.life.in_prison or GameState.life.dead:
		return
	var weapon := str(GameState.life.weapon_id)
	var now := Time.get_ticks_msec()
	if now < _next_hit_ms:
		return
	var block := str(GameState.life.can_strike(weapon))
	if block != "":
		hud.show_message("Cannot attack", block, 2.4)
		return
	var target := _pick_target(Combat.range_px(weapon) + 18.0)
	if target == null:
		hud.show_message("HIT", "Nobody is in reach. Walk closer.", 1.6)
		return
	_next_hit_ms = now + int(round(Combat.cooldown(weapon) * 1000.0))
	_resolve_attack(weapon, target)

## Used by the tests to prove which life the fight acts on.
func life_id() -> int:
	return GameState.life.get_instance_id()

func _resolve_attack(weapon: String, target: Node) -> void:
	var distance: float = player.position.distance_to(target.position)
	var witnesses := _witnesses_near(target.position, int(target.person_id))
	var result: Dictionary = GameState.life.strike(weapon, distance, str(target.person_name),
		float(target.health), witnesses, _combat_rng)
	if not bool(result.get("ok", false)):
		hud.show_message("No attack", str(result.get("reason", "")), 2.0)
		return
	target.take_damage(float(result["damage"]), float(result.get("stun", 0.0)))
	var text := "%s: %d damage to %s." % [Combat.name_of(weapon),
		int(round(float(result["damage"]))), str(target.person_name)]
	if bool(result["killed"]):
		text += " They are dead."
		_on_person_killed(target)
	elif float(result.get("stun", 0.0)) > 0.0:
		text += " Stunned."
	hud.show_message("Attack", text, 2.6)
	if bool(result.get("chase", false)):
		_start_chase()
	GameState.save_game()
	_refresh()

## The AIM button holds a lock. Release fires the weapon in the hand.
func _on_aim_changed(active: bool) -> void:
	if active:
		hud.show_message("AIM", "Hold AIM. Release to fire at the lock.", 1.6)
		return
	if not get_tree().paused:
		_fire_aim()

func _update_aim() -> void:
	if get_tree().paused or not hud.is_aiming():
		_aim_target = null
		hud.clear_target()
		return
	var weapon := str(GameState.life.weapon_id)
	var target := _pick_target(maxf(Combat.range_px(weapon), 96.0))
	_aim_target = target
	if target == null:
		hud.clear_target()
		return
	var screen_pos: Vector2 = get_viewport().get_canvas_transform() * (target.position + Vector2(0, -18))
	hud.set_target(screen_pos, str(target.person_name), float(target.health) / 100.0)

func _fire_aim() -> void:
	if GameState.life.in_prison or GameState.life.dead:
		return
	if _aim_target == null or not is_instance_valid(_aim_target) or bool(_aim_target.dead):
		hud.show_message("AIM", "No target in front of you.", 1.6)
		return
	var weapon := str(GameState.life.weapon_id)
	var distance: float = player.position.distance_to(_aim_target.position)
	if distance > Combat.range_px(weapon) + 24.0:
		hud.show_message("AIM", "That target is out of range. Walk closer.", 2.0)
		return
	_next_hit_ms = 0
	_resolve_attack(weapon, _aim_target)

func _on_person_killed(target: Node) -> void:
	if population != null and int(target.person_id) >= 0:
		population.witness_crime(int(target.person_id), GameState.life.first_name)
	var district: Dictionary = city.district_at_world(target.position)
	CityState.add_news(GameState.life.city, GameState.life.day,
		"A body was found in %s. The police look for a killer." % str(district.get("name", "the city")))
	hud.show_message("A death", "Witnesses talk. The police and the paper know.", 3.5)

func _update_crime_context() -> void:
	var district: Dictionary = city.district_at_world(player.position)
	var door: Dictionary = city.nearest_door(player.position, 150.0)
	var place := "street"
	if not door.is_empty():
		place = str(door.get("kind", "street"))
	var witnesses := 0
	for person in people:
		if person.visible and person.position.distance_to(player.position) < 170.0:
			witnesses += 1
	GameState.life.crime_context = {
		"place": place,
		"district": str(district.get("id", "")),
		"witnesses": witnesses,
		"hour": GameState.life.hour(),
		"outside": GameState.life.outside,
	}

func _on_crime_committed(result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		return
	var district: Dictionary = city.district_at_world(player.position)
	var place := str(district.get("name", "the city"))
	var detail := "%s in %s." % [str(result.get("name", "A crime")).to_lower(), place]
	CityState.add_news(GameState.life.city, GameState.life.day, detail)
	var best := _nearest_person(player.position, 220.0)
	if best != null and int(best.person_id) >= 0 and population != null:
		population.remember_player(int(best.person_id), "I saw you: " + detail, -2, GameState.life.day)
		population.witness_crime(int(best.person_id), GameState.life.first_name)
	if bool(result.get("chase", false)):
		phone.close()
		_start_chase()
	_refresh()

func _on_landed(high_place: bool) -> void:
	_chase_shake = 0.45 if high_place else 0.22
	if not GameState.life.gig_active.is_empty():
		_gig_crashed = true
	if not high_place:
		return
	var result: Dictionary = GameState.life.fall(true, _rng)
	GameState.save_game()
	_refresh()
	get_tree().paused = true
	justice.show_fall(result)

func _on_gig_accepted(request: Dictionary) -> void:
	if gig_pin != null and is_instance_valid(gig_pin):
		gig_pin.queue_free()
	var best: Dictionary = {}
	var best_distance := 0.0
	for building in city.buildings:
		var point: Vector2 = city.door_position(building)
		var distance := point.distance_to(player.position)
		if distance > 260.0 and distance < 1200.0 and distance > best_distance:
			best_distance = distance
			best = building
	if best.is_empty():
		best = city.buildings[0]
	gig_pin = GigPinScript.new()
	gig_pin.position = city.door_position(best)
	gig_pin.z_index = 4
	city.add_child(gig_pin)
	_gig_started_ms = Time.get_ticks_msec()
	_gig_crashed = false
	hud.show_message("Gig accepted", "%s. Go to the pin on the map." % str(request.get("name", "Gig")), 3.5)

func _update_gig() -> void:
	if GameState.life.gig_active.is_empty():
		if gig_pin != null and is_instance_valid(gig_pin):
			gig_pin.queue_free()
			gig_pin = null
		return
	if gig_pin == null or not is_instance_valid(gig_pin):
		return
	if player.position.distance_to(gig_pin.position) > 64.0:
		return
	var elapsed := float(Time.get_ticks_msec() - _gig_started_ms) / 1000.0
	var result: Dictionary = GameState.life.finish_gig(_rng, elapsed, _gig_crashed)
	gig_pin.queue_free()
	gig_pin = null
	_gig_crashed = false
	GameState.save_game()
	_refresh()
	if bool(result.get("ok", false)):
		hud.show_message("Gig done", "+$%d  Rating %.1f" % [int(result["pay"]), float(result["rating"])], 4.0)

func _show_injury(injury_id: String, text: String) -> void:
	GameState.save_game()
	_refresh()
	get_tree().paused = true
	justice.show_injury(injury_id, text)

func _refresh() -> void:
	hud.refresh(GameState.life, clock.speed)
	var closed_now: bool = bool(GameState.life.city.get("factory_closed", false))
	if closed_now != city.factory_closed:
		city.factory_closed = closed_now
		city.queue_redraw()
	_sync_police_patrols()
	var district: Dictionary = city.district_at_world(player.position)
	if not district.is_empty():
		hud.set_prompt("" if _near_name.is_empty() else _near_name)

## A police law puts more officers on the street.
func _sync_police_patrols() -> void:
	var wanted: int = int(GameState.life.city.get("police_bonus", 0))
	if patrols.size() == wanted:
		return
	for officer in patrols:
		if is_instance_valid(officer):
			officer.queue_free()
	patrols.clear()
	for i in range(wanted):
		var officer = PoliceScript.new()
		officer.position = player.position + Vector2(80 + i * 34, 40 + (i % 2) * 34)
		officer.z_index = 3
		city.add_child(officer)
		patrols.append(officer)

func _check_district() -> void:
	var district: Dictionary = city.district_at_world(player.position)
	if district.is_empty():
		return
	var district_id := str(district["id"])
	GameState.life.current_district = district_id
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

func _setup_population() -> void:
	population = PopulationScript.new()
	population.setup(GameState.life.seed, city.buildings, city.districts)
	population.player_convictions = int(GameState.life.convictions)
	if not GameState.life.population_data.is_empty():
		population.from_dict(GameState.life.population_data)
	GameState.population = population
	GameState.life.town_citizens = maxi(1, population.people.size())
	_sim_rng.seed = GameState.life.seed * 31 + 7

## Only a few people get a node. The others live on the cheap simulation.
func _spawn_person_nodes() -> void:
	for i in range(PERSON_NODES):
		var npc = NpcScript.new()
		npc.z_index = 2
		npc.visible = false
		npc.city = city
		npc.life = GameState.life
		city.add_child(npc)
		people.append(npc)

## Binds the nearest simulated people to the drawn nodes.
func _apply_people() -> void:
	if population == null or people.is_empty():
		return
	var sight: float = WeatherData.sight_factor(str(GameState.life.weather))
	var nearest: Array = population.nearby(player.position, people.size(), 1100.0 * clampf(sight, 0.35, 1.0))
	for i in range(people.size()):
		var npc: Node2D = people[i]
		if i >= nearest.size():
			npc.visible = false
			npc.person = {}
			npc.person_id = -1
			continue
		var id := int(nearest[i]["id"])
		var data: Dictionary = population.person(id)
		if data.is_empty():
			continue
		if bool(npc.dead):
			npc.visible = false
			continue
		if npc.person_id != id:
			var home: Dictionary = city.buildings[int(data["home"])]
			var work: Dictionary = city.buildings[int(data["work"])]
			var fun_place: Dictionary = city.buildings[int(data["fun"])]
			npc.apply_person(data, home, work, fun_place)
			npc.position = city.door_front(home)
			npc.uses_bus = id % 4 == 0
		npc.person = data
		npc.visible = true

func _simulate_hour(hour_value: int) -> void:
	if population == null:
		return
	var result: Dictionary = population.tick_hour(hour_value, GameState.life.day, _sim_rng)
	for change in result.get("changes", []):
		CityState.add_news(GameState.life.city, GameState.life.day, str(change.get("text", "")))
		if str(change.get("kind", "")) == "choice" and hour_value >= 18:
			hud.show_message("City life", str(change.get("text", "")), 3.0)

func _sync_population() -> void:
	if population != null:
		GameState.life.population_data = population.to_dict()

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
	if person.person_id < 0 or population == null:
		return
	var talk: Dictionary = population.talk(person.person_id, GameState.life.first_name,
			GameState.life.job, GameState.life.day, GameState.life.reputation)
	if GameState.life.friendship_of(person.person_name) == 0:
		GameState.life.add_contact(person.person_name, person.job_name,
				str(person.home_building.get("name", "Home")))
	var result: Dictionary = GameState.life.greet(person.person_name)
	population.player_convictions = int(GameState.life.convictions)
	population.remember_player(person.person_id, "You said hello to me.", 1, GameState.life.day)
	var body := str(talk.get("line", "Hello."))
	var extra := str(talk.get("extra", ""))
	if not extra.is_empty():
		body += "\n" + extra
	body += "\nFriend %d  Mood %d" % [int(result.get("friendship", 0)), int(talk.get("mood", 50))]
	hud.show_message(person.person_name, body, 3.5)
	_refresh()

func _on_event_chosen(result: Dictionary) -> void:
	if population == null:
		return
	var value := 1
	if int(result.get("money", 0)) < 0:
		value = -1
	var best := 99999.0
	var best_id := -1
	for node in people:
		if not node.visible:
			continue
		var distance: float = node.position.distance_to(player.position)
		if distance < best:
			best = distance
			best_id = int(node.person_id)
	if best_id >= 0:
		population.remember_player(best_id, str(result.get("text", "")), value, GameState.life.day)
	GameState.save_game()
	_refresh()

func _open_door(building: Dictionary) -> void:
	get_tree().paused = true
	hud.set_prompt("")
	if CityState.is_closed(GameState.life.city, str(building["name"]), GameState.life.day):
		screens.show_closed(building, "The city news says this place is closed for a few days.")
		return
	# The home door opens the inside room, unless the player works from home today.
	if str(building.get("kind", "")) == "home" and not GameState.life.can_work_shift_at("home"):
		home_editor.open()
		return
	screens.open(building)

func _start_work_task(building: Dictionary) -> void:
	if not GameState.life.can_work_shift_at(str(building.get("kind", ""))):
		return
	work_panel.open(building)

func _on_work_task_closed() -> void:
	if door_panel.is_open():
		door_panel.close()
	else:
		_on_panel_closed()

# ---------------------------------------------------------------- day and panels

func _set_speed(value: int) -> void:
	clock.set_speed(value)
	_refresh()

func _sleep_now() -> void:
	if get_tree().paused and not door_panel.is_open() and not home_editor.visible:
		return
	get_tree().paused = true
	_sync_population()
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
	_sync_population()
	GameState.save_game()
	_refresh()

func _on_life_changed() -> void:
	if population != null:
		population.player_convictions = int(GameState.life.convictions)
	GameState.save_game()
	_refresh()

func _travel(district_id: String) -> void:
	var district: Dictionary = city.district_by_id(district_id)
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

func _on_heir() -> void:
	if not GameState.continue_as_heir():
		return
	death_screen.visible = false
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_new_life() -> void:
	GameState.delete_save()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")

## Starts again with the same seed: the same city and the same people.
func _on_same_seed(seed_value: int) -> void:
	var old_name: String = GameState.life.first_name
	var old_background: String = GameState.life.background
	GameState.delete_save()
	GameState.new_game(old_name, old_background, seed_value)
	get_tree().paused = false
	get_tree().reload_current_scene()
