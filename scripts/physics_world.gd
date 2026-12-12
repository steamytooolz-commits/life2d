extends Node2D
## Real Godot 2D physics near the player: bins, crates, balls and cans that
## roll and knock over, walls that stop them, and doors that swing.
## Only a small pool is alive near the player, so the city stays smooth.

const SwingDoor = preload("res://scripts/swing_door.gd")
const Art = preload("res://scripts/art_library.gd")

var city: Node2D = null
var player: Node2D = null
var props: Array = []
var doors: Array = []

var _rng := RandomNumberGenerator.new()
var _spawned := {}
var _last_center := Vector2(-9999, -9999)
var _kinds := ["bin", "crate", "ball", "can", "crate", "bin", "ball", "can"]

func setup(city_map: Node2D, player_node: Node2D) -> void:
	city = city_map
	player = player_node
	_rng.seed = int(city.city_seed) * 17 + 3
	_add_walls()
	_add_doors()
	_update_near(player.position, true)

## Static walls from every building, so a rolling can really stops.
func _add_walls() -> void:
	for building in city.buildings:
		var rect: Rect2i = building["rect"]
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(rect.size.x * 32, rect.size.y * 32)
		shape.shape = box
		shape.position = Vector2(rect.size.x * 16, rect.size.y * 16)
		body.position = Vector2(rect.position.x * 32, rect.position.y * 32)
		body.add_child(shape)
		add_child(body)
	var size: Vector2 = city.world_size
	for edge in [
		[Vector2(size.x * 0.5, -8), Vector2(size.x, 16)],
		[Vector2(size.x * 0.5, size.y + 8), Vector2(size.x, 16)],
		[Vector2(-8, size.y * 0.5), Vector2(16, size.y)],
		[Vector2(size.x + 8, size.y * 0.5), Vector2(16, size.y)],
	]:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = edge[1]
		shape.shape = box
		body.position = edge[0]
		body.add_child(shape)
		add_child(body)

func _add_doors() -> void:
	var count := 0
	for building in city.buildings:
		if count >= 14:
			break
		var door := SwingDoor.new()
		door.setup(player, city.door_position(building))
		add_child(door)
		doors.append(door)
		count += 1

## Spawns a small pool of physics things when the player reaches new ground.
func _update_near(center: Vector2, force: bool = false) -> void:
	if not force and center.distance_to(_last_center) < 140.0:
		return
	_last_center = center
	var made := 0
	for i in range(40):
		if props.size() >= 30:
			break
		var angle := _rng.randf() * TAU
		var distance := _rng.randf_range(90.0, 560.0)
		var point := center + Vector2(cos(angle), sin(angle)) * distance
		if point.x < 20 or point.y < 20 or point.x > city.world_size.x - 20 or point.y > city.world_size.y - 20:
			continue
		var tile: Vector2i = city.world_to_tile(point)
		var key := "%d_%d" % [tile.x, tile.y]
		if _spawned.has(key):
			continue
		if city.tile_type(tile) == 4 or city.tile_type(tile) == 3:
			continue
		_spawned[key] = true
		_spawn_prop(_kinds[(props.size() + i) % _kinds.size()], point)
		made += 1
		if made >= 8:
			break

func _spawn_prop(kind: String, point: Vector2) -> void:
	var body := RigidBody2D.new()
	body.position = point
	body.gravity_scale = 0.0
	body.linear_damp = 2.2
	body.angular_damp = 3.0
	body.collision_layer = 2
	body.collision_mask = 1 | 2
	var material := PhysicsMaterial.new()
	material.friction = 0.6
	material.bounce = 0.0
	var radius := 0.0
	var size := Vector2.ZERO
	var color := Color("6a7a8a")
	match kind:
		"bin":
			size = Vector2(20, 20)
			color = Color("5a6068")
			body.mass = 3.0
			material.bounce = 0.1
		"crate":
			size = Vector2(26, 26)
			color = Color("8a6a44")
			body.mass = 8.0
		"ball":
			radius = 7.0
			color = Color("d96a6a")
			body.mass = 0.4
			material.bounce = 0.8
			body.linear_damp = 0.6
		"can":
			radius = 5.0
			color = Color("b8c0c8")
			body.mass = 0.2
			material.bounce = 0.5
			body.linear_damp = 1.0
	body.physics_material_override = material
	var shape := CollisionShape2D.new()
	if radius > 0.0:
		var circle := CircleShape2D.new()
		circle.radius = radius
		shape.shape = circle
	else:
		var box := RectangleShape2D.new()
		box.size = size
		shape.shape = box
	body.add_child(shape)
	var visual := Sprite2D.new()
	var texture: Texture2D = Art.PROPS.get(kind, null)
	if texture == null:
		texture = Art.PROPS["ball"]
		visual.self_modulate = Color(0.85, 0.88, 0.92)
	visual.texture = texture
	var tex_size := texture.get_size()
	var wanted := 24.0 if kind in ["bin", "crate"] else 16.0
	visual.scale = Vector2.ONE * (wanted / maxf(tex_size.x, tex_size.y))
	body.add_child(visual)
	body.set_meta("kind", kind)
	add_child(body)
	props.append(body)

func _physics_process(delta: float) -> void:
	if player != null:
		_update_near(player.position)
		_push_props(delta)
	for body in props:
		if not is_instance_valid(body):
			continue
		if str(body.get_meta("kind", "")) == "bin" and not bool(body.freeze):
			if absf(body.rotation) > 0.55 and body.angular_velocity < 0.4:
				body.freeze = true

## The player pushes what is in the way.
func _push_props(delta: float) -> void:
	for body in props:
		if not is_instance_valid(body) or body.freeze:
			continue
		var to_body: Vector2 = body.position - player.position
		if to_body.length() > 26.0:
			continue
		var push := to_body.normalized()
		if push == Vector2.ZERO:
			push = Vector2(0.2, 0.2)
		var strength: float = 90.0 + player.velocity.length() * 1.2
		body.apply_central_impulse(push * strength * delta)
		if str(body.get_meta("kind", "")) == "bin":
			body.apply_torque_impulse(push.x * 18.0 * delta)
