extends SceneTree
## Headless smoke test for the piece 6 screens: arrest, court, prison and release.
## Run: godot --headless --path . --script res://tests/prison_ui_smoke.gd

const JusticeScript = preload("res://scripts/ui/justice_screens.gd")
const DoorPanelScript = preload("res://scripts/ui/door_panel.gd")

var problems := 0

func _init() -> void:
	var state = load("res://scripts/game_state.gd").new()
	state.name = "GameState"
	root.add_child(state)
	await process_frame
	var life = state.life
	life.age = 20
	life.money = 5000
	life.wanted = 3
	life.last_crime = "burgle"
	life.contacts.append({"name": "Ruth", "job": "Nurse", "home": "Flat", "friendship": 40})
	var panel = DoorPanelScript.new()
	root.add_child(panel)
	await process_frame
	var justice = JusticeScript.new(panel, life, func() -> void: pass)

	justice.show_arrest()
	_report("arrest", panel, ["charge", "witnesses", "fine"])
	justice._quietly()
	_report("court", panel, ["lawyer", "bail"])
	var verdict: Dictionary = {}
	var seed_value := 1
	while seed_value < 60 and not life.in_prison:
		justice.rng.seed = seed_value
		life.bail_amount = 0
		justice._verdict("none")
		verdict = life.last_attack
		seed_value += 1
		if not life.arrest_pending and life.last_crime != "":
			life.last_crime = "burgle"
			life.arrest_pending = true
			life.arrest_charge = "burgle"
	_report("verdict", panel, [])
	if not life.in_prison:
		life.in_prison = true
		life.prison_days = 4
		life.prison_total = 4
		life.prison_served = 0
		life.prison_reason = "burgle"
	justice.show_prison()
	_report("prison cell", panel, ["Behaviour", "Parole"])
	justice._switch_room("yard")
	_report("prison yard", panel, ["weights", "escape"])
	justice._action("work")
	_report("prison after a day", panel, [])
	life.prison_days = 1
	justice._action("work")
	_report("release", panel, ["Days served", "Money kept"])
	print("PRISON UI PROBLEMS: %d" % problems)
	quit(1 if problems > 0 else 0)

func _report(screen_name: String, panel: CanvasLayer, must_contain: Array) -> void:
	var texts: Array[String] = []
	var buttons := 0
	var body: VBoxContainer = panel._body
	for child in body.get_children():
		if child is Label:
			texts.append((child as Label).text)
		elif child is Button:
			buttons += 1
			texts.append((child as Button).text)
		elif child is HBoxContainer:
			for row_child in child.get_children():
				if row_child is Label:
					texts.append((row_child as Label).text)
	var joined := " | ".join(texts)
	var lower := joined.to_lower()
	var missing: Array[String] = []
	for word in must_contain:
		if not lower.contains(str(word).to_lower()):
			missing.append(str(word))
	if panel.visible:
		pass
	else:
		problems += 1
		print("PROBLEM: %s screen is not visible" % screen_name)
	if not missing.is_empty():
		problems += 1
		print("PROBLEM: %s screen misses %s" % [screen_name, ", ".join(missing)])
	print("%s: %d buttons, %d labels | %s" % [screen_name, buttons, texts.size(), joined.substr(0, 220)])
