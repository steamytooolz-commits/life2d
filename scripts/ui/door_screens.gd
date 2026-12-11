extends RefCounted
## The screens behind every door, plus the year summary.
## Each screen is built from code and uses the shared DoorPanel helpers.

const Jobs = preload("res://data/jobs.gd")
const ShopItems = preload("res://data/shop_items.gd")
const Homes = preload("res://data/homes.gd")
const LifeModel = preload("res://scripts/life_model.gd")

var panel: CanvasLayer
var life: RefCounted
var on_change: Callable

var _current := ""
var _notice := ""
var _notice_good := true
var _rng := RandomNumberGenerator.new()

func _init(door_panel: CanvasLayer, life_model: RefCounted, changed: Callable) -> void:
	panel = door_panel
	life = life_model
	on_change = changed
	_rng.randomize()

func open(building_name: String) -> void:
	_notice = ""
	_show(building_name)

## Shows the small report of the year that just passed.
func show_summary(info: Dictionary) -> void:
	var body: VBoxContainer = panel.begin("Year %d" % life.age, 520)
	panel.heading(body, "You are now %d years old." % life.age)
	var summary: Dictionary = info.get("summary", {})
	if summary.has("report") and str(summary["report"]) != "" and life.can_school():
		panel.row(body, "Report card", str(summary["report"]))
	panel.row(body, "Money in", "+$%d" % int(summary.get("income", 0)))
	panel.row(body, "Money out", "-$%d" % int(summary.get("expenses", 0)))
	panel.row(body, "Money left", _money_text(int(summary.get("left", life.money))))
	panel.divider(body)
	var lines: Array = summary.get("lines", [])
	for line in lines:
		var text := str(line)
		if text.is_empty() or text.begins_with("You are now"):
			continue
		panel.label(body, text, 16, Color("c9d1db"))
	if life.is_ill:
		panel.note(body, "You are ill. Go to the hospital.")
	if life.money < 0:
		panel.label(body, "You are in debt.", 16, Color("ff9a8a"))
	panel.gap(body, 4)
	panel.button(body, "Continue", _close_current, true, Color("2f6d4a"))

func _close_current() -> void:
	_notice = ""
	panel.close()

# ---------------------------------------------------------------- screens

func _show(building_name: String) -> void:
	_current = building_name
	match building_name:
		"Home":
			_home()
		"School":
			_school()
		"Job Office":
			_jobs()
		"Shop":
			_shop()
		"Gym":
			_gym()
		"Hospital":
			_hospital()
		"Bar":
			_bar()
		"Park":
			_park()
		_:
			var body: VBoxContainer = panel.begin(building_name, 260)
			panel.note(body, "There is nothing here yet.")

func _refresh() -> void:
	_notice = ""
	on_change.call()
	_show(_current)

func _notice_line(body: Node, good: bool = true) -> void:
	if _notice.is_empty():
		return
	panel.label(body, _notice, 17, Color("8ee0a0") if good else Color("ff9a8a"))

func _money_text(amount: int) -> String:
	if amount < 0:
		return "-$%d" % absi(amount)
	return "$%d" % amount

func _home():
	var body: VBoxContainer = panel.begin("Home", 560)
	_notice_line(body, _notice_good)
	panel.heading(body, life.home)
	match life.home_kind:
		"flat":
			panel.row(body, "Rent each year", "$%d" % life.rent)
		"house":
			if life.mortgage_left > 0:
				panel.row(body, "Mortgage left", "%d years" % life.mortgage_left)
			else:
				panel.row(body, "Mortgage", "Paid off")
		"family":
			panel.note(body, "You live with your family.")
		_:
			panel.note(body, "You have no home. Your Health and Happiness fall.")
	panel.row(body, "Money", _money_text(life.money))
	panel.divider(body)
	panel.heading(body, "Move home")
	if not life.can_move_home():
		panel.note(body, "You can move home at age 18.")
	for kind in ["flat", "house", "homeless"]:
		_add_home_option(body, kind)

func _add_home_option(body: Node, kind: String) -> void:
	var data: Dictionary = Homes.get_home(kind)
	var text := str(data["name"])
	if kind == "flat":
		text += "\n$%d deposit, then $%d rent a year" % [int(data["deposit"]), int(data["rent"])]
	elif kind == "house":
		text += "\n$%d deposit, then $%d a year for %d years" % [
			int(data["deposit"]), int(data["mortgage"]), int(data["years"])]
	else:
		text += "\nFree. Your Health and Happiness fall."
	var can_move: bool = life.can_move_home() and life.money >= int(data["deposit"])
	panel.button(body, text, func() -> void: _do_move(kind), can_move)

func _do_move(kind: String) -> void:
	var result: Dictionary = life.move_home(kind)
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _school():
	if life.age >= 18:
		_college()
		return
	var body: VBoxContainer = panel.begin("School", 560)
	_notice_line(body, _notice_good)
	panel.heading(body, "Grade: %s" % life.grade)
	panel.row(body, "Smarts", "%d" % int(life.get_stat("smarts")))
	panel.row(body, "Your age", "%d" % life.age)
	panel.note(body, "School is for ages 6 to 18. Your choice counts for this year.")
	panel.divider(body)
	panel.heading(body, "What will you do this year?")
	_add_choice(body, "study", "Study hard\nRaises Smarts and grades")
	_add_choice(body, "skip", "Skip class\nRaises Happiness, lowers grades")
	_add_choice(body, "club", "Join a club\nRaises Happiness and Fitness")

func _add_choice(body: Node, choice: String, text: String) -> void:
	var label_text := text
	if life.school_choice == choice:
		label_text = "[Your choice] " + text
	var color := Color("2f6d4a") if life.school_choice == choice else Color("2f4763")
	panel.button(body, label_text, func() -> void: _do_choice(choice), true, color)

func _do_choice(choice: String) -> void:
	life.set_school_choice(choice)
	_notice = "Your choice for this year: %s." % choice
	_notice_good = true
	on_change.call()
	_show(_current)

func _college():
	var body: VBoxContainer = panel.begin("College", 540)
	_notice_line(body, _notice_good)
	panel.heading(body, "College")
	panel.row(body, "Your age", "%d" % life.age)
	panel.row(body, "Money", _money_text(life.money))
	if life.has_degree:
		panel.label(body, "You have a college degree. The best jobs are open to you.", 17)
		return
	if life.in_college:
		panel.row(body, "College year", "%d of %d" % [life.college_years, LifeModel.COLLEGE_YEARS])
		panel.note(body, "Tuition is $%d each year." % LifeModel.COLLEGE_COST)
		panel.button(body, "Leave college", _leave_college)
	else:
		panel.note(body, "College takes %d years and costs $%d each year." % [
			LifeModel.COLLEGE_YEARS, LifeModel.COLLEGE_COST])
		panel.note(body, "A degree opens the best jobs and raises your pay.")
		panel.button(body, "Start college ($%d)" % LifeModel.COLLEGE_COST,
				_start_college, life.money >= LifeModel.COLLEGE_COST)

func _start_college() -> void:
	var result: Dictionary = life.start_college()
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _leave_college() -> void:
	life.leave_college()
	_notice = "You left college."
	_notice_good = false
	on_change.call()
	_show(_current)

func _jobs():
	var body: VBoxContainer = panel.begin("Job Office", 580)
	_notice_line(body, _notice_good)
	if life.employed:
		panel.heading(body, life.job)
		panel.row(body, "Pay each year", _money_text(life.salary))
		panel.row(body, "How hard", life.job_difficulty)
		panel.row(body, "Your grade", life.grade)
		panel.divider(body)
		if life.worked_hard:
			panel.note(body, "You are working harder this year.")
		else:
			panel.button(body, "Work harder this year\nMay raise pay, may burn you out",
					_do_work_harder)
		panel.button(body, "Ask for a raise", _do_ask_raise, true, Color("2f6d4a"))
		panel.button(body, "Quit this job", _do_quit, true, Color("6b3535"))
		return

	if life.age < LifeModel.WORK_AGE:
		panel.note(body, "You are %d. Jobs start at age %d." % [life.age, LifeModel.WORK_AGE])
	var jobs: Array = life.available_jobs()
	if jobs.is_empty():
		panel.note(body, "No jobs fit your age and grades yet. Stay in school.")
		return
	panel.heading(body, "Jobs that fit you")
	panel.note(body, "Your job is picked by your Smarts and Looks.")
	for job in jobs:
		var text := "%s\n$%d a year - %s\nNeeds Smarts %d, Looks %d" % [
			job["name"], int(job["pay"]), job["difficulty"],
			int(job["smarts"]), int(job["looks"])]
		panel.button(body, text, func() -> void: _do_apply(str(job["id"])))

func _do_apply(job_id: String) -> void:
	var result: Dictionary = life.apply_for_job(job_id)
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _do_work_harder() -> void:
	var result: Dictionary = life.work_harder()
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _do_ask_raise() -> void:
	var result: Dictionary = life.ask_for_raise(_rng)
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _do_quit() -> void:
	life.quit_job()
	_notice = "You quit your job."
	_notice_good = true
	on_change.call()
	_show(_current)

func _shop():
	var body: VBoxContainer = panel.begin("Shop", 560)
	_notice_line(body, _notice_good)
	panel.row(body, "Money", _money_text(life.money))
	panel.divider(body)
	for item in ShopItems.LIST:
		var effect := ""
		var stats: Dictionary = item["stats"]
		for key in stats:
			effect += "%s +%d  " % [str(key).capitalize(), int(stats[key])]
		var text := "%s - $%d\n%s" % [item["name"], int(item["price"]), effect.strip_edges()]
		var can_buy: bool = life.money >= int(item["price"]) and life.age >= int(item["min_age"])
		panel.button(body, text, func() -> void: _do_buy(str(item["id"])), can_buy)

func _do_buy(item_id: String) -> void:
	var result: Dictionary = life.buy_item(item_id)
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _gym():
	var body: VBoxContainer = panel.begin("Gym", 480)
	_notice_line(body, _notice_good)
	panel.row(body, "Fitness", "%d" % int(life.get_stat("fitness")))
	panel.row(body, "Fee", "$%d" % LifeModel.GYM_FEE)
	if life.gym_year == life.age:
		panel.note(body, "You already trained this year. Come back next year.")
	else:
		panel.button(body, "Train now ($%d)" % LifeModel.GYM_FEE, _do_gym, true, Color("2f6d4a"))

func _do_gym() -> void:
	var result: Dictionary = life.visit_gym()
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _hospital():
	var body: VBoxContainer = panel.begin("Hospital", 520)
	_notice_line(body, _notice_good)
	panel.row(body, "Health", "%d" % int(life.get_stat("health")))
	if life.is_ill:
		panel.label(body, "You are ill. It costs $%d each year." % LifeModel.ILL_COST, 17, Color("ff9a8a"))
	else:
		panel.note(body, "You are not ill.")
	panel.note(body, "The doctor costs $%d and gives you %d Health." % [
		LifeModel.HOSPITAL_FEE, int(LifeModel.HOSPITAL_GAIN)])
	panel.button(body, "See the doctor ($%d)" % LifeModel.HOSPITAL_FEE, _do_heal, true, Color("2f6d4a"))

func _do_heal() -> void:
	var result: Dictionary = life.treat_illness()
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _bar():
	var body: VBoxContainer = panel.begin("Bar", 480)
	_notice_line(body, _notice_good)
	panel.row(body, "Happiness", "%d" % int(life.get_stat("happiness")))
	panel.row(body, "A drink", "$%d" % LifeModel.BAR_FEE)
	if life.age < 18:
		panel.note(body, "You must be 18 to go into the bar.")
		return
	panel.note(body, "You may meet people. There is a small risk of a fight.")
	panel.button(body, "Have a drink ($%d)" % LifeModel.BAR_FEE, _do_bar, true, Color("2f6d4a"))

func _do_bar() -> void:
	var result: Dictionary = life.visit_bar(_rng)
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _park():
	var body: VBoxContainer = panel.begin("Park", 440)
	_notice_line(body, _notice_good)
	panel.row(body, "Happiness", "%d" % int(life.get_stat("happiness")))
	panel.note(body, "The park is free. A walk raises Happiness a little.")
	if life.park_year == life.age:
		panel.note(body, "You already walked here this year.")
	else:
		panel.button(body, "Walk in the park (free)", _do_park, true, Color("2f6d4a"))

func _do_park() -> void:
	var result: Dictionary = life.visit_park()
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)
