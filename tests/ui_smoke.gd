extends SceneTree
## Headless UI smoke test: opens each card, checks font sizes and clipping.

const Economy = preload("res://data/economy.gd")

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

	for i in range(4):
		Economy.tick_day(state.life.city, state.life.day + i, RandomNumberGenerator.new(), state.life.weather)
	main._open_phone()
	await process_frame
	for tab in ["Life", "Stats", "Money", "Bag", "People", "Calendar", "Tasks", "Awards", "News", "Jobs", "Gigs", "Street", "Politics", "Economy", "Dynasty", "Rivals", "Market", "Paper", "Settings"]:
		main.phone._select(tab)
		await process_frame
		_check(main.phone, "phone " + tab)
	print("PHONE TEXTS: %d" % _texts(main.phone).size())
	# Politics at 18: join, speak, and open the laws page.
	state.life.age = 18
	state.life.add_need("energy", 100.0)
	main.phone._do_join_party("workers")
	await process_frame
	main.phone._do_speech("park")
	await process_frame
	_check(main.phone, "phone politics campaign")
	state.life.political["stage"] = 3
	state.life.political_funds = 400
	main.phone._select("Politics")
	await process_frame
	_check(main.phone, "phone politics in office")
	state.life.political["stage"] = 8
	main.phone._select("Politics")
	await process_frame
	_check(main.phone, "phone politics president")
	main.phone._select("Dynasty")
	await process_frame
	_check(main.phone, "phone family tree")
	main.phone._select("Rivals")
	await process_frame
	_check(main.phone, "phone rivals")
	main.phone._select("Market")
	await process_frame
	_check(main.phone, "phone market power")
	main.phone._select("Paper")
	await process_frame
	_check(main.phone, "phone town paper")
	main.phone._select("Economy")
	await process_frame
	_check(main.phone, "phone economy with history")
	print("POLITICS UI: %s, support %.0f, funds %d" % [state.life.political_stage_name(), state.life.political_support(), state.life.political_funds])
	print("ECONOMY UI: bread $%d, inflation %+d%%, history %d" % [Economy.price_int(state.life.city, "bread"), Economy.inflation_percent(state.life.city), Economy.history(state.life.city).size()])
	main.phone.close()
	await create_timer(0.3).timeout

	# Gig app: make an offer, accept it, walk to the pin and get paid.
	main._open_phone()
	main.phone._select("Gigs")
	main.phone._request_gig("ride")
	await process_frame
	_check(main.phone, "phone gig offer")
	main.phone._do_accept_gig()
	await process_frame
	print("GIG ACTIVE: %s" % str(not state.life.gig_active.is_empty()))
	print("GIG PIN: %s" % str(main.gig_pin != null))
	if main.gig_pin != null:
		var done_before: int = state.life.gig_done
		main.player.position = main.gig_pin.position
		await process_frame
		await process_frame
		print("GIG DONE: %d -> %d, rating %.1f" % [done_before, state.life.gig_done, state.life.gig_rating])
		_check(main.hud, "hud after gig")

	# Shift card at a real workplace.
	state.life.employed = true
	state.life.career_id = "cashier"
	state.life.job = "Cashier"
	state.life.minutes = 8.0 * 60.0
	state.life.shift_done = false
	state.life.shift_day = state.life.day
	var mall: Dictionary = main.city.buildings_by_kind("mall")[0]
	main._open_door(mall)
	await process_frame
	_check(main.door_panel, "shift card")
	for text in _texts(main.door_panel):
		if text.length() > 2:
			print("  SHIFT: ", text)
	main.screens._do_shift()
	await process_frame
	_check(main.door_panel, "shift result")
	print("SHIFT WORKED: %d, warnings %d" % [state.life.shifts_worked, state.life.shift_warnings])
	main.door_panel.close()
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
	state.life.money = 5000
	main.screens._furniture_shop(0)
	await process_frame
	_check(main.door_panel, "shop furniture page")
	main.door_panel.close()
	await create_timer(0.3).timeout

	# The home room editor: buy, place, tick, guest and close.
	state.life.money = 8000
	main.home_editor.open()
	await process_frame
	_check(main.home_editor, "home room editor")
	main.home_editor._buy("bed")
	main.home_editor.place_at(0, 0)
	main.home_editor._confirm()
	await process_frame
	_check(main.home_editor, "home room with bed")
	print("HOME ROOM: score %d, items %d, saved %s" % [state.life.home_score(), state.life.home_layout.size(), str(state.life.home_layout_saved)])
	main.home_editor._close()
	await create_timer(0.3).timeout

	# The interactive work task: play every round at the mall.
	state.life.shift_done = false
	state.life.shift_day = state.life.day
	state.life.minutes = 8.0 * 60.0
	main.door_panel.close()
	main._open_door(mall)
	await process_frame
	main.work_panel.open(mall)
	await process_frame
	_check(main.work_panel, "work task panel")
	var guard := 0
	while main.work_panel._playing and guard < 8:
		guard += 1
		var task_session: Dictionary = main.work_panel.session
		var round_data: Dictionary = task_session["rounds"][int(task_session["index"])]
		main.work_panel._choose(int(round_data["answer"]))
		await process_frame
	await process_frame
	_check(main.work_panel, "work task result")
	print("WORK UI: score %d, pay %d, standing %d" % [state.life.last_work_score, state.life.last_work_pay, state.life.boss_standing])
	main.work_panel._close()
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

	state.life.dead = true
	state.life.death_cause = "Test old age"
	main.death_screen.show_death(state.life)
	await process_frame
	_check(main.death_screen, "death and heir card")
	print("HEIR BUTTON: %s" % str(state.life.has_heir()))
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
