extends SceneTree
## Headless UI smoke test: opens each card, checks font sizes and clipping.

var _problems := 0

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var state = root.get_node_or_null("GameState")
	if state == null:
		print("NO GAMESTATE AUTOLOAD")
		quit()
		return
	state.delete_save()
	state.new_game("Alex", "Normal")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	print("GAME NODES: %d" % _count(main))
	print("MAP BUILD: %.1f ms" % (main.city.build_usec / 1000.0))
	print("PEOPLE: %d" % main.people.size())

	main._open_phone()
	await process_frame
	for tab in ["Life", "Stats", "Money", "Bag", "People", "Calendar", "Tasks", "Awards", "News", "Street", "Settings"]:
		main.phone._select(tab)
		await process_frame
		_check(main.phone, "phone " + tab)
	print("PHONE TEXTS: %d" % _texts(main.phone).size())
	main.phone.close()
	await create_timer(0.3).timeout

	state.life.last_crime = "car"
	main.justice.show_court()
	await process_frame
	_check(main.door_panel, "court card")
	for text in _texts(main.door_panel):
		if text.length() > 2:
			print("  COURT: ", text)
	main.door_panel.close()
	await create_timer(0.3).timeout
	main.justice.show_fall({"broke_legs": true, "odds": 5.5, "roll": 2.0})
	await process_frame
	_check(main.door_panel, "injury card")
	main.door_panel.close()
	await create_timer(0.3).timeout

	main._open_map()
	await process_frame
	_check(main.map_panel, "map")
	main.map_panel.close()
	await create_timer(0.3).timeout

	var door: Dictionary = main.city.buildings_by_kind("shop")[0]
	main._open_door(door)
	await process_frame
	_check(main.door_panel, "shop door")
	main.door_panel.close()
	await create_timer(0.3).timeout

	main._sleep_now()
	await process_frame
	_check(main.door_panel, "day summary")
	var texts := _texts(main.door_panel)
	print("SUMMARY LINES: %d" % texts.size())
	for text in texts:
		if text.length() > 2:
			print("  ", text)
	main.door_panel.close()
	await create_timer(0.3).timeout

	main._travel("park")
	await process_frame
	print("TRAVEL POS: ", main.player.position)
	print("DAY: %d %s" % [state.life.day, state.life.clock_text()])
	print("PROBLEMS: %d" % _problems)
	quit()

func _check(node: Node, label: String) -> void:
	if not node.visible:
		print("NOT VISIBLE: ", label)
		_problems += 1
	for control in _controls(node):
		var font_size: int = control.get_theme_font_size("font_size")
		if font_size < 16:
			print("SMALL TEXT %d in %s: %s" % [font_size, label, control.text if control is Label else control.name])
			_problems += 1
		if control is PanelContainer and control.size.x + 1.0 < control.get_combined_minimum_size().x:
			print("CLIPPED WIDE in %s: %s (%s < %s)" % [label, control.name, control.size.x, control.get_combined_minimum_size().x])
			_problems += 1
		if control is PanelContainer and control.size.y + 1.0 < control.get_combined_minimum_size().y:
			print("CLIPPED TALL in %s: %s (%s < %s)" % [label, control.name, control.size.y, control.get_combined_minimum_size().y])
			_problems += 1

func _controls(node: Node) -> Array:
	var out: Array = []
	if node is Control:
		out.append(node)
	for child in node.get_children():
		out += _controls(child)
	return out

func _texts(node: Node) -> Array:
	var out: Array = []
	for control in _controls(node):
		if control is Label and not control.text.is_empty():
			out.append(control.text)
	return out

func _count(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count(child)
	return total
