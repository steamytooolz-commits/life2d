extends SceneTree
## Measures the game with 200 people: hourly simulation, frame cost, nodes
## and memory. Run: godot --headless --path . --script res://tests/perf_smoke.gd

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var state = root.get_node_or_null("GameState")
	if state == null:
		print("NO GAMESTATE")
		quit()
		return
	state.delete_save()
	state.new_game("Alex", "Normal", 4242)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var pop = main.population
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var started := Time.get_ticks_usec()
	for i in range(20):
		pop.tick_hour(i % 24, 1 + i / 24, rng)
	var hourly := float(Time.get_ticks_usec() - started) / 20.0

	var frame_started := Time.get_ticks_usec()
	for i in range(120):
		main._process(1.0 / 60.0)
	var frame_ms := float(Time.get_ticks_usec() - frame_started) / 120.0 / 1000.0

	print("PEOPLE: %d simulated" % pop.people.size())
	print("HOURLY SIM: %.2f ms for all people" % (hourly / 1000.0))
	print("FRAME: %.3f ms" % frame_ms)
	print("NODES: %d" % _count(main))
	print("MEMORY: %.1f MB" % (float(OS.get_static_memory_usage()) / 1048576.0))
	print("DRAWN PEOPLE NODES: %d" % main.people.size())
	quit()

func _count(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count(child)
	return total
