extends SceneTree

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var problems := 0
	var title = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	await process_frame
	await process_frame
	problems += _check(title, "title")
	title.free()
	var Death = load("res://scripts/ui/death_screen.gd")
	var death = Death.new()
	root.add_child(death)
	await process_frame
	var life = load("res://scripts/life_model.gd").new()
	life.start("Alex", "Normal")
	life.dead = true
	life.death_cause = "Old age."
	death.show_death(life)
	await process_frame
	problems += _check(death, "death")
	print("TITLE/DEATH PROBLEMS: %d" % problems)
	quit()

func _check(node: Node, label: String) -> int:
	var count := 0
	for control in _controls(node):
		if not (control is Control) or not control.visible:
			continue
		var font_size: int = control.get_theme_font_size("font_size") if control is Label or control is Button else 0
		if font_size > 0 and font_size < 16:
			print("SMALL %d in %s: %s" % [font_size, label, control.name])
			count += 1
		if control is PanelContainer and control.size.x + 1.0 < control.get_combined_minimum_size().x:
			print("WIDE CLIP in %s: %s" % [label, control.name])
			count += 1
		if control is PanelContainer and control.size.y + 1.0 < control.get_combined_minimum_size().y:
			print("TALL CLIP in %s: %s" % [label, control.name])
			count += 1
	return count

func _controls(node: Node) -> Array:
	var out: Array = []
	if node is Control:
		out.append(node)
	for child in node.get_children():
		out += _controls(child)
	return out
