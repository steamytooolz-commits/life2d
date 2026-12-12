extends SceneTree
## Headless physics smoke: real bodies knock, push and bounce, and a jump
## clears a low fence but never a wall.

var _problems := 0

func _init() -> void:
	_run()

func _check(ok: bool, text: String) -> void:
	if ok:
		print("ok - ", text)
	else:
		_problems += 1
		print("FAIL - ", text)

func _run() -> void:
	await process_frame
	var state = root.get_node_or_null("GameState")
	if state == null:
		print("NO GAMESTATE")
		quit()
		return
	state.delete_save()
	state.new_game("Alex", "Normal")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await physics_frame
	var physics = main.physics
	var player = main.player
	_check(physics.props.size() > 0, "physics props spawned")
	print("PHYSICS PROPS: %d" % physics.props.size())

	# Find a low fence and a building wall.
	var fence_point := Vector2.ZERO
	for prop in main.city.props:
		if str(prop["kind"]) == "fence":
			var tile: Vector2i = prop["tile"]
			fence_point = Vector2(tile.x * 32 + 16, tile.y * 32 + 20)
			break
	var building: Dictionary = main.city.buildings[0]
	var building_rect: Rect2i = building["rect"]
	var wall_tile: Vector2i = building_rect.position + Vector2i(2, 2)
	var wall_point := Vector2(wall_tile.x * 32 + 16, wall_tile.y * 32 + 16)
	_check(player._can_stand(fence_point) == false, "a fence blocks the player on the ground")
	player._jump_z = 20.0
	_check(player._can_stand(fence_point) == true, "a jump clears the low fence")
	_check(player._can_stand(wall_point) == false, "a jump never clears a wall")
	player._jump_z = 0.0

	# A ball bounces off a building wall.
	var ball: RigidBody2D = null
	for body in physics.props:
		if str(body.get_meta("kind", "")) == "ball":
			ball = body
			break
	_check(ball != null, "a ball exists")
	if ball != null:
		# A test wall in open space, so the bounce is the same for every seed.
		ball.position = Vector2(320, 320)
		var wall := StaticBody2D.new()
		var wall_shape := CollisionShape2D.new()
		var wall_box := RectangleShape2D.new()
		wall_box.size = Vector2(16, 120)
		wall_shape.shape = wall_box
		wall.add_child(wall_shape)
		wall.position = Vector2(390, 320)
		physics.add_child(wall)
		ball.linear_velocity = Vector2(260, 0)
		await create_timer(0.9).timeout
		_check(ball.linear_velocity.x < 0.0, "the ball bounced back off the wall")
		wall.queue_free()

	# The player pushes a crate.
	var crate: RigidBody2D = null
	for body in physics.props:
		if str(body.get_meta("kind", "")) == "crate":
			crate = body
			break
	if crate != null:
		player.position = crate.position - Vector2(18, 0)
		player.velocity = Vector2.ZERO
		var start_x := crate.position.x
		await create_timer(1.0).timeout
		_check(crate.position.x > start_x + 1.0, "the player pushed the crate")
	else:
		_check(false, "a crate exists")

	# A bin can be knocked over and stays over.
	var bin: RigidBody2D = null
	for body in physics.props:
		if str(body.get_meta("kind", "")) == "bin":
			bin = body
			break
	if bin != null:
		bin.apply_torque_impulse(600.0)
		await create_timer(2.0).timeout
		_check(absf(bin.rotation) > 0.3 or bin.freeze, "the bin knocked over and stays down")
	else:
		_check(false, "a bin exists")

	print("PHYSICS PROBLEMS: %d" % _problems)
	quit()
