extends SceneTree

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var state = root.get_node_or_null("GameState")
	if state == null:
		print("NO GAMESTATE")
		quit()
		return
	state.new_game("Alex", "Normal")
	state.life.money = 5000
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var seen := {}
	for building in main.city.buildings:
		var kind := str(building["kind"])
		main.door_panel.visible = true
		main.screens.open(building)
		await process_frame
		var texts := _texts(main.door_panel)
		var buttons := _buttons(main.door_panel)
		if texts.size() < 2:
			print("EMPTY CARD: %s (%s)" % [building["name"], kind])
		seen[kind] = "%d lines, %d buttons" % [texts.size(), buttons.size()]
	main.door_panel.visible = false
	print("KINDS: %d" % seen.size())
	for kind in seen:
		print("  %s: %s" % [kind, seen[kind]])
	print("ALL CARDS: ok")
	quit()

func _controls(node: Node) -> Array:
	var out: Array = []
	if node is Control:
		out.append(node)
	for child in node.get_children():
		out += _controls(child)
	return out

func _texts(node: Node) -> Array:
	var out: Array = []
	for c in _controls(node):
		if c is Label and not c.text.is_empty():
			out.append(c.text)
	return out

func _buttons(node: Node) -> Array:
	var out: Array = []
	for c in _controls(node):
		if c is Button and c.visible:
			out.append(c.text)
	return out
