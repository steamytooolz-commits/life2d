extends RefCounted
## Court, prison and injury cards. They use the same door panel as every
## other card, so the game can show them while paused.

const LifeModel = preload("res://scripts/life_model.gd")
const Crime = preload("res://data/crime.gd")

var panel: CanvasLayer
var life: RefCounted
var on_change: Callable
var rng := RandomNumberGenerator.new()

func _init(door_panel: CanvasLayer, life_model: RefCounted, changed: Callable) -> void:
	panel = door_panel
	life = life_model
	on_change = changed
	rng.randomize()

# ---------------------------------------------------------------- arrest

func show_arrest() -> void:
	var witnesses := int(life.crime_context.get("witnesses", 0))
	if not life.arrest_pending:
		life.begin_arrest(str(life.chase_crime), witnesses, rng)
	var charge := str(life.arrest_charge if life.arrest_charge != "" else life.last_crime)
	var crime: Dictionary = Crime.get_crime(charge)
	var body: VBoxContainer = panel.begin("Arrest", 300)
	panel.heading(body, "A police officer stops you")
	panel.row(body, "Charge", str(crime.get("name", "A crime")))
	panel.row(body, "Wanted level", "%d" % int(life.wanted))
	panel.row(body, "Witnesses", "%d" % int(life.arrest_witnesses))
	panel.row(body, "Chance they arrest you", "%d%%" % life.arrest_chance())
	panel.row(body, "Resist chance", "%d%%" % clampi(62 - int(life.wanted) * 8 - int(life.arrest_witnesses) * 5, 10, 70))
	panel.row(body, "Fine at the roadside", "$%d" % (Crime.fine(charge) * 2))
	panel.note(body, "Resist, pay the fine, or go quietly to the court.")
	panel.divider(body)
	panel.button(body, "Resist the officer", _resist, true, Color("8a3a3a"))
	panel.button(body, "Pay the fine ($%d)" % (Crime.fine(charge) * 2), _pay_fine,
		int(life.money) >= Crime.fine(charge) * 2, Color("2f6d4a"))
	panel.button(body, "Go quietly to court", _quietly)

func _resist() -> void:
	var result: Dictionary = life.resist_arrest(rng)
	on_change.call()
	if bool(result.get("escaped", false)):
		var body: VBoxContainer = panel.begin("You ran", 250)
		panel.heading(body, "You broke free")
		panel.row(body, "Chance", "%d%%" % int(result["chance"]))
		panel.row(body, "Roll", "%d" % int(result["roll"]))
		panel.note(body, str(result["reason"]))
		panel.button(body, "Run!", func() -> void: panel.close(), true, Color("8a3a3a"))
		return
	show_arrest()

func _pay_fine() -> void:
	var result: Dictionary = life.pay_arrest_fine()
	on_change.call()
	var body: VBoxContainer = panel.begin("Released", 240)
	panel.heading(body, "The roadside")
	panel.note(body, str(result.get("reason", "")))
	panel.button(body, "Close", func() -> void: panel.close(), true, Color("2f6d4a"))

func _quietly() -> void:
	life.go_quietly()
	on_change.call()
	show_court()

# ---------------------------------------------------------------- court

func show_court() -> void:
	var charge := str(life.arrest_charge if life.arrest_charge != "" else life.last_crime)
	var crime: Dictionary = Crime.get_crime(charge)
	var body: VBoxContainer = panel.begin("Court", 300)
	panel.heading(body, "The court: %s" % str(crime.get("name", "A crime")))
	panel.row(body, "Your record", "%d crimes" % int(life.convictions))
	panel.row(body, "Chance to go free", "%d%%" % clampi(Crime.verdict_base(charge, int(life.convictions)) - (10 if life.arrest_resisted else 0), 5, 95))
	panel.row(body, "Sentence if guilty", "%d days" % (Crime.sentence_days(charge) + int(life.convictions) + (2 if life.arrest_resisted else 0)))
	panel.row(body, "Bail", "$%d" % int(life.bail_amount))
	panel.note(body, "The judge looks at the charge, your record and your lawyer. The roll is real.")
	panel.divider(body)
	for option in life.lawyer_options():
		var option_id := str(option["id"])
		var fee := int(option["fee"])
		var label := "%s" % str(option["name"])
		if fee > 0:
			label += " ($%d, +%d%%)" % [fee, int(option["bonus"])]
		panel.button(body, label, func() -> void: _verdict(option_id),
			int(life.money) >= fee, Color("2f6d4a") if fee > 0 else Color("2b333d"))
	panel.button(body, "Pay bail ($%d)" % int(life.bail_amount), _pay_bail,
		life.bail_available(), Color("6b5a35"))

func _pay_bail() -> void:
	var result: Dictionary = life.pay_bail()
	on_change.call()
	var body: VBoxContainer = panel.begin("Bail", 240)
	panel.heading(body, "Bail paid" if bool(result.get("ok", false)) else "No bail")
	panel.note(body, str(result.get("reason", "")))
	panel.button(body, "Close", func() -> void: panel.close(), bool(result.get("ok", false)), Color("2f6d4a"))

func _verdict(lawyer_id: String) -> void:
	var result: Dictionary = life.stand_trial(lawyer_id, rng)
	if not bool(result.get("ok", false)):
		var body: VBoxContainer = panel.begin("Court", 250)
		panel.heading(body, "The court")
		panel.note(body, str(result.get("reason", "The court waits.")))
		panel.button(body, "Back", show_court)
		return
	on_change.call()
	if str(result["verdict"]) == "not guilty":
		var body: VBoxContainer = panel.begin("Verdict", 250)
		panel.heading(body, "Not guilty")
		panel.row(body, "Chance", "%d%%" % int(result["chance"]))
		panel.row(body, "Roll", "%d" % int(result["roll"]))
		panel.note(body, "You walk out of the court free.")
		panel.button(body, "Close", func() -> void: panel.close(), true, Color("2f6d4a"))
	else:
		show_prison(result)

# ---------------------------------------------------------------- prison

var _prison_room := "cell"
var _prison_notice := ""

func show_prison(result: Dictionary = {}) -> void:
	if not life.in_prison:
		show_release()
		return
	life.prison_parole = life.parole_chance()
	var body: VBoxContainer = panel.begin("Prison", 300)
	panel.heading(body, "Prison - %d days left" % int(life.prison_days))
	panel.row(body, "Charge", str(Crime.get_crime(str(life.prison_reason)).get("name", "a crime")))
	panel.row(body, "Days served", "%d of %d" % [int(life.prison_served), int(life.prison_total)])
	panel.row(body, "Behaviour", "%d" % int(life.prison_behavior))
	panel.row(body, "Parole chance", "%d%%" % int(life.prison_parole))
	if life.prison_gang != "":
		panel.row(body, "Gang", str(life.prison_gang))
	if _prison_notice != "":
		panel.note(body, _prison_notice)
		_prison_notice = ""
	if not result.is_empty():
		panel.row(body, "Verdict", "guilty")
		panel.row(body, "Fine paid", "$%d" % int(result.get("fine", 0)))
		panel.row(body, "Roll", "%d vs %d%%" % [int(result.get("roll", 0)), int(result.get("chance", 0))])
	panel.divider(body)
	if _prison_room == "yard":
		panel.note(body, "THE YARD: weights, the gang and the fence.")
		panel.button(body, "Lift weights (Fitness)", _action.bind("weights"), true, Color("2f4763"))
		panel.button(body, "Join or leave the gang", _toggle_gang, true, Color("6b3535"))
		panel.button(body, "Trade goods (+$40)", _action.bind("trade"), not life.stolen_goods.is_empty())
		panel.button(body, "Try to escape", _action.bind("escape"), true, Color("8a3a3a"))
		panel.button(body, "Go to your cell", _switch_room.bind("cell"))
	else:
		panel.note(body, "YOUR CELL: work, study, eat and sleep. A visit keeps your people close.")
		panel.button(body, "Work a day (+$18)", _action.bind("work"), true, Color("2f6d4a"))
		panel.button(body, "Study (Smarts)", _action.bind("study"))
		panel.button(body, "Eat", _action.bind("eat"))
		panel.button(body, "Sleep", _action.bind("sleep"))
		panel.button(body, "Take a visit", _visit, int(life.prison_last_visit_day) != int(life.day))
		panel.button(body, "Go to the yard", _switch_room.bind("yard"))

func _switch_room(room: String) -> void:
	_prison_room = room
	show_prison()

func _toggle_gang() -> void:
	var kind := "gang_avoid" if life.prison_gang != "" else "gang_join"
	_action(kind)

func _visit() -> void:
	var result: Dictionary = life.prison_visit()
	on_change.call()
	_prison_notice = str(result.get("reason", ""))
	show_prison()

func _action(kind: String) -> void:
	var result: Dictionary = life.prison_action(kind, rng)
	on_change.call()
	if not bool(result.get("ok", false)):
		_prison_notice = str(result.get("reason", ""))
		show_prison()
		return
	if bool(result.get("escaped", false)):
		show_release()
		return
	_prison_notice = str(result.get("text", ""))
	if not life.in_prison:
		show_release()
		return
	show_prison()

func show_release() -> void:
	var info: Dictionary = life.release_info
	var body: VBoxContainer = panel.begin("Released", 300)
	if bool(info.get("escaped", false)):
		panel.heading(body, "You escaped")
		panel.note(body, "You are free, but the police want you.")
	else:
		panel.heading(body, "You are out")
	panel.row(body, "Days served", "%d of %d" % [int(info.get("served", life.prison_served)), int(info.get("sentence", life.prison_total))])
	panel.row(body, "Record", "%d crimes" % int(life.convictions))
	panel.row(body, "Money kept", "$%d" % int(life.money))
	var lost: Array = info.get("lost", [])
	panel.row(body, "Lost", ", ".join(lost) if not lost.is_empty() else "Nothing")
	if bool(info.get("paroled", false)):
		panel.row(body, "Parole", "%d days, until day %d" % [int(info.get("parole_days", 90)), int(life.parole_until_day)])
	else:
		panel.row(body, "Parole", "none")
	panel.note(body, "A record makes trusted jobs refuse you and public office harder.")
	panel.divider(body)
	panel.button(body, "Go straight", _go_straight, true, Color("2f6d4a"))
	panel.button(body, "Close", func() -> void: panel.close())

func _work_day() -> void:
	var result: Dictionary = life.prison_work_day()
	on_change.call()
	if bool(result.get("released", false)):
		show_release()
	else:
		show_prison()

func _rest_day() -> void:
	var result: Dictionary = life.prison_rest_day()
	on_change.call()
	if bool(result.get("released", false)):
		show_release()
	else:
		show_prison()

func _go_straight() -> void:
	var result: Dictionary = life.go_straight()
	on_change.call()
	var body: VBoxContainer = panel.begin("A new way", 250)
	panel.heading(body, "You chose to go straight")
	panel.note(body, str(result.get("reason", "")))
	panel.note(body, "Your record stays, but no more crime.")
	panel.button(body, "Close", func() -> void: panel.close(), true, Color("2f6d4a"))

# ---------------------------------------------------------------- injuries

func show_fall(result: Dictionary) -> void:
	var odds := float(result.get("odds", LifeModel.BROKEN_LEGS_ODDS))
	if bool(result.get("broke_legs", false)):
		show_injury("broken_legs", "You fell from the tree branch. Odds were %.1f%%, and the roll went against you." % odds)
		return
	var body: VBoxContainer = panel.begin("You fell", 260)
	panel.heading(body, "You landed")
	panel.row(body, "Broken-leg odds", "%.1f%%" % odds)
	panel.row(body, "Your roll", "%.1f" % float(result.get("roll", 0.0)))
	panel.note(body, "Your legs are fine. A high fall is never safe.")
	panel.button(body, "Close", func() -> void: panel.close(), true, Color("2f6d4a"))

func show_injury(injury_id: String, note: String = "") -> void:
	var data: Dictionary = LifeModel.INJURY_TABLE.get(injury_id, {})
	var body: VBoxContainer = panel.begin("Injury", 300)
	panel.heading(body, str(data.get("name", injury_id)))
	if note != "":
		panel.note(body, note)
	panel.row(body, "Days to heal", "%d" % _days_left(injury_id))
	panel.row(body, "Hospital", "$%d" % int(data.get("cost", 0)))
	panel.row(body, "Roll odds", "%d%%" % int(LifeModel.INJURY_ODDS.get(injury_id, 0)))
	panel.note(body, "Free healing takes days. Rest at home, or pay the hospital now.")
	panel.divider(body)
	panel.button(body, "Pay the hospital ($%d)" % int(data.get("cost", 0)),
		func() -> void: _treat(injury_id), int(life.money) >= int(data.get("cost", 0)),
		Color("2f6d4a"))
	panel.button(body, "Rest and heal free", func() -> void: _rest(injury_id))
	panel.button(body, "Close", func() -> void: panel.close())

func _days_left(injury_id: String) -> int:
	for injury in life.injuries:
		if str(injury["id"]) == injury_id:
			return int(injury["days_left"])
	return 0

func _treat(injury_id: String) -> void:
	var result: Dictionary = life.treat_injury(injury_id)
	on_change.call()
	var body: VBoxContainer = panel.begin("Injury", 250)
	panel.heading(body, "The hospital")
	panel.note(body, str(result.get("reason", "")))
	panel.button(body, "Close", func() -> void: panel.close(), true, Color("2f6d4a"))

func _rest(injury_id: String) -> void:
	var result: Dictionary = life.heal_injury(injury_id)
	on_change.call()
	var body: VBoxContainer = panel.begin("Injury", 250)
	panel.heading(body, "Home rest")
	panel.note(body, str(result.get("reason", "")))
	panel.button(body, "Close", func() -> void: panel.close())
