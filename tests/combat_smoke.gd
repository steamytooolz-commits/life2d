extends SceneTree
## Headless smoke test for the piece 6 fight buttons in the real scene.
## Run: godot --headless --path . --script res://tests/combat_smoke.gd

var problems := 0
var main: Node = null

func _init() -> void:
	var state = load("res://scripts/game_state.gd").new()
	state.name = "GameState"
	root.add_child(state)
	state.delete_save()
	state.new_game("Tester", "Normal", 4242)
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in range(4):
		await process_frame
	# The running game owns the life. Use that exact object.
	var life = main.player.life
	life.age = 20
	life.money = 500
	life.ammo["bullet"] = 6
	main._refresh()
	_check(main.hud.get_node_or_null("HudRoot/HitButton") != null, "the HIT button exists")
	_check(main.hud.get_node_or_null("HudRoot/AimButton") != null, "the AIM button exists")
	var target: Node = null
	for person in main.people:
		if person.visible:
			target = person
			break
	_check(target != null, "a person is on the street")
	if target == null:
		_finish()
		return
	target.person_name = "Anna"
	target.health = 100.0
	# The weapon must be in reach and in front of the player.
	main.player.position = target.position - Vector2(0, 20)
	main.player.facing = 0
	life.equip_assault("fist")
	main._next_hit_ms = 0
	print("same life: %s, weapon: %s" % [str(life.get_instance_id() == main.life_id()), str(life.weapon_id)])
	main._do_hit()
	_check(target.health < 100.0, "HIT takes health from the person")
	print("HIT: fist took the target to %.0f health, last %s" % [target.health, str(life.last_attack)])
	# A pistol shot at range, through the AIM lock.
	life.equip_assault("pistol")
	main._next_hit_ms = 0
	main.hud._aim_button.button_pressed = true
	main._update_aim()
	_check(main._aim_target != null, "AIM locks a target")
	main.hud._aim_button.set_pressed_no_signal(false)
	main._on_aim_changed(false)
	_check(life.ammo_left("bullet") == 5, "a pistol shot uses one bullet")
	print("AIM: pistol fired, bullets left %d, target health %.0f, last %s" % [life.ammo_left("bullet"), target.health, str(life.last_attack)])
	# A killing blow must raise the wanted level and start the police.
	life.ammo["bullet"] = 6
	main._next_hit_ms = 0
	target.health = 10.0
	main._resolve_attack("pistol", target)
	_check(bool(target.dead), "a killing blow kills the person")
	_check(int(life.wanted) >= 1, "a kill raises the wanted level")
	_check(life.chase_active, "a kill starts a police chase")
	_check(main.officers.size() > 0, "police officers appear after a kill")
	print("KILL: wanted %d, officers %d, people alive %d" % [int(life.wanted), main.officers.size(), _alive(main)])
	_finish()

func _alive(node: Node) -> int:
	var count := 0
	for person in node.people:
		if not bool(person.dead):
			count += 1
	return count

func _check(condition: bool, text: String) -> void:
	if condition:
		print("ok - " + text)
		return
	problems += 1
	print("PROBLEM - " + text)

func _finish() -> void:
	print("COMBAT PROBLEMS: %d" % problems)
	quit(1 if problems > 0 else 0)
