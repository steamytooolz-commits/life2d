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

# ---------------------------------------------------------------- court

func show_court() -> void:
	var crime: Dictionary = Crime.get_crime(str(life.last_crime))
	var title := str(crime.get("name", "A crime"))
	var body: VBoxContainer = panel.begin("Court", 290)
	panel.heading(body, "The court: %s" % title)
	panel.row(body, "Your record", "%d crimes" % int(life.convictions))
	var base := Crime.verdict_base(str(life.last_crime), int(life.convictions))
	panel.row(body, "Chance to go free", "%d%%" % base)
	panel.row(body, "Lawyer", "$%d, +25%%" % LifeModel.LAWYER_FEE)
	panel.note(body, "The court rolls a real number. A lawyer costs money and helps.")
	panel.divider(body)
	panel.button(body, "Get a lawyer ($%d)" % LifeModel.LAWYER_FEE,
		func() -> void: _verdict(true), int(life.money) >= LifeModel.LAWYER_FEE,
		Color("2f6d4a"))
	panel.button(body, "Speak for yourself", func() -> void: _verdict(false))

func _verdict(use_lawyer: bool) -> void:
	var result: Dictionary = life.go_to_court(rng, use_lawyer)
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

func show_prison(result: Dictionary = {}) -> void:
	var body: VBoxContainer = panel.begin("Prison", 300)
	panel.heading(body, "Prison - %d days left" % int(life.prison_days))
	if not result.is_empty():
		panel.row(body, "Verdict", "guilty")
		panel.row(body, "Fine paid", "$%d" % int(result.get("fine", 0)))
		panel.row(body, "Roll", "%d vs %d%%" % [int(result.get("roll", 0)), int(result.get("chance", 0))])
	panel.row(body, "Crime", str(Crime.get_crime(str(life.prison_reason)).get("name", "a crime")))
	panel.note(body, "Days pass on the clock. Work a little, or rest. A record waits for you outside.")
	panel.divider(body)
	panel.button(body, "Work a day (+$25)", _work_day, true, Color("2f6d4a"))
	panel.button(body, "Rest a day", _rest_day)
	panel.button(body, "Go straight after this", _go_straight)

func _work_day() -> void:
	var result: Dictionary = life.prison_work_day()
	on_change.call()
	if bool(result.get("released", false)):
		_show_release(str(result.get("reason", "")))
	else:
		show_prison()

func _rest_day() -> void:
	var result: Dictionary = life.prison_rest_day()
	on_change.call()
	if bool(result.get("released", false)):
		_show_release(str(result.get("reason", "")))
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

func _show_release(reason: String) -> void:
	var body: VBoxContainer = panel.begin("Released", 280)
	panel.heading(body, "You are out")
	panel.note(body, reason)
	panel.row(body, "Record", "%d crimes" % int(life.convictions))
	panel.note(body, "A record makes trusted jobs refuse you and people colder.")
	panel.button(body, "Go straight", _go_straight, true, Color("2f6d4a"))
	panel.button(body, "Close", func() -> void: panel.close())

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
