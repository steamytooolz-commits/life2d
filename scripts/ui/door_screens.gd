extends RefCounted
## Every door screen and the day summary card, built from code.

const Jobs = preload("res://data/jobs.gd")
const ShopItems = preload("res://data/shop_items.gd")
const Homes = preload("res://data/homes.gd")
const LifeModel = preload("res://scripts/life_model.gd")
const Economy = preload("res://data/economy.gd")
const Furniture = preload("res://data/furniture.gd")
const WorkTasks = preload("res://data/work_tasks.gd")

var panel: CanvasLayer
var life: RefCounted
var on_change: Callable
var on_sleep := Callable()
var on_start_work := Callable()

var _current: Dictionary = {}
var _notice := ""
var _notice_good := true
var _rng := RandomNumberGenerator.new()

func _init(door_panel: CanvasLayer, life_model: RefCounted, changed: Callable) -> void:
	panel = door_panel
	life = life_model
	on_change = changed
	_rng.randomize()

func open(building: Dictionary) -> void:
	_notice = ""
	if life.can_work_shift_at(str(building.get("kind", ""))):
		_shift_card(building)
		return
	_show(building)

func _shift_card(building: Dictionary) -> void:
	_current = building
	var job: Dictionary = life.career_job()
	var body: VBoxContainer = panel.begin("Shift", 250)
	panel.heading(body, life.job)
	panel.row(body, "Shift", life.shift_status())
	panel.row(body, "Warnings", "%d" % int(life.shift_warnings))
	panel.row(body, "Strikes", "%d of 3" % int(life.shift_strikes))
	panel.row(body, "Place", str(building.get("name", "")))
	var task := WorkTasks.task_for_job(str(job.get("id", "")))
	panel.row(body, "Today's task", WorkTasks.task_name(task))
	panel.note(body, "One short task, one minute. Your score sets today's pay and your standing with the boss.")
	panel.divider(body)
	panel.button(body, "Start work task", _start_work, true, Color("2f6d4a"))
	panel.button(body, "Look around first", func() -> void: _show(building), false, Color("2b333d"))

func _start_work() -> void:
	if on_start_work.is_valid():
		on_start_work.call(_current)
	else:
		_do_shift()

func _do_shift() -> void:
	var result: Dictionary = life.work_shift_at(str(_current.get("kind", "")), _rng)
	on_change.call()
	var body: VBoxContainer = panel.begin("Shift done", 250)
	panel.heading(body, "You worked as a %s" % life.career_job().get("name", life.job))
	panel.note(body, str(result.get("reason", "")))
	if bool(result.get("ok", false)):
		panel.row(body, "Pay", "+$%d" % int(result.get("pay", 0)))
		panel.row(body, "Late", "Yes - warning" if bool(result.get("late", false)) else "No")
		panel.row(body, "Warnings / strikes", "%d / %d" % [int(life.shift_warnings), int(life.shift_strikes)])
	panel.button(body, "Close", _close_current, true, Color("2f6d4a"))

## The card after a night of sleep.
func show_summary(summary: Dictionary) -> void:
	var body: VBoxContainer = panel.begin("Day %d - morning" % life.day, 290)
	panel.heading(body, "You slept. Day %d starts at 07:00." % life.day)
	panel.row(body, "Money in", "+$%d" % int(summary.get("earned", 0)))
	panel.row(body, "Money out", "-$%d" % int(summary.get("spent", 0)))
	panel.row(body, "Money left", _money_text(life.money))
	panel.divider(body)
	for line in summary.get("lines", []):
		panel.label(body, str(line), 16, Color("c9d1db"))
	panel.gap(body, 2)
	panel.button(body, "Start the day", _close_current, true, Color("2f6d4a"))

func _close_current() -> void:
	_notice = ""
	panel.close()

# ---------------------------------------------------------------- routing

func _show(building: Dictionary) -> void:
	_current = building
	if building.is_empty():
		return
	var kind := str(building["kind"])
	if kind != "home" and kind != "motel" and not _open_now(building):
		_closed_card(building)
		return
	match kind:
		"home":
			_home()
		"motel":
			_motel()
		"school":
			_school()
		"college", "university":
			_college()
		"job", "factory", "office":
			_jobs()
		"shop", "mall", "pawn":
			_shop()
		"fast_food":
			_restaurant(true)
		"restaurant":
			_restaurant(false)
		"gym":
			_gym()
		"hospital", "clinic":
			_hospital()
		"bar", "nightclub":
			_nightlife(kind)
		"casino":
			_casino()
		"park":
			_park()
		"pool":
			_pool()
		"library":
			_library()
		"church":
			_church()
		"bank":
			_bank()
		"real_estate":
			_home()
		"car_dealer":
			_car_dealer()
		"cemetery":
			_cemetery()
		_:
			_closed_card(building)

func _open_now(building: Dictionary) -> bool:
	var open_hour := int(building.get("open", 0))
	var close_hour := int(building.get("close", 24))
	if open_hour == close_hour or close_hour == 24 and open_hour == 0:
		return true
	if open_hour < close_hour:
		return life.hour() >= open_hour and life.hour() < close_hour
	return life.hour() >= open_hour or life.hour() < close_hour

## A card for a place that a city event has shut for a few days.
func show_closed(building: Dictionary, reason: String) -> void:
	var body: VBoxContainer = panel.begin(str(building["name"]), 236)
	panel.heading(body, str(building["name"]))
	panel.note(body, reason)
	panel.note(body, "The lights are off and the door is locked.")
	panel.button(body, "Close", _close_current)

func _closed_card(building: Dictionary) -> void:
	var body: VBoxContainer = panel.begin(str(building["name"]), 236)
	panel.heading(body, str(building["name"]))
	if str(building["kind"]) == "closed":
		panel.note(body, "This place is not open yet. It comes in a later update.")
	else:
		panel.note(body, "Closed now. It opens at %02d:00." % int(building.get("open", 0)))
	panel.note(body, "The lights are off and the door is locked.")
	panel.button(body, "Close", _close_current)

func _refresh() -> void:
	_notice = ""
	on_change.call()
	_show(_current)

func _notice_line(body: Node, good: bool = true) -> void:
	if _notice.is_empty():
		return
	panel.label(body, _notice, 16, Color("8ee0a0") if good else Color("ff9a8a"))

func _money_text(amount: int) -> String:
	if amount < 0:
		return "-$%d" % absi(amount)
	return "$%d" % amount

# ---------------------------------------------------------------- home

func _home():
	var body: VBoxContainer = panel.begin("Home", 290)
	_notice_line(body, _notice_good)
	panel.heading(body, life.home)
	match life.home_kind:
		"flat":
			panel.row(body, "Rent each month", "$%d" % int(round(life.rent / 12.0)))
		"house":
			if life.mortgage_left > 0:
				panel.row(body, "Mortgage months left", "%d" % life.mortgage_left)
			else:
				panel.row(body, "Mortgage", "Paid off")
		"family":
			panel.note(body, "You live with your family.")
		_:
			panel.note(body, "You have no home. Your Health and Happiness fall.")
	panel.row(body, "Money", _money_text(life.money))
	panel.divider(body)
	panel.button(body, "Sleep here until morning", _sleep, true, Color("2f6d4a"))
	panel.button(body, "Eat a meal ($5)", _eat)
	panel.button(body, "Take a shower (free)", _shower)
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
		text += " - $%d deposit, $%d a month" % [
			int(data["deposit"]), int(round(int(data["rent"]) / 12.0))]
	elif kind == "house":
		text += " - $%d deposit, $%d a month for %d months" % [
			int(data["deposit"]), int(round(int(data["mortgage"]) / 12.0)), int(data["years"]) * 12]
	else:
		text += " - free, but your Health and Happiness fall"
	var can_move: bool = life.can_move_home() and life.money >= int(data["deposit"])
	panel.button(body, text, func() -> void: _do_move(kind), can_move)

func _do_move(kind: String) -> void:
	var result: Dictionary = life.move_home(kind)
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _sleep() -> void:
	if on_sleep.is_valid():
		on_sleep.call()

func _eat() -> void:
	var result: Dictionary = life.eat_meal()
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _shower() -> void:
	var result: Dictionary = life.take_shower()
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _motel() -> void:
	var body: VBoxContainer = panel.begin("Motel", 236)
	_notice_line(body, _notice_good)
	panel.note(body, "A bed costs $30 for the night.")
	panel.row(body, "Money", _money_text(life.money))
	panel.button(body, "Sleep here ($30)", _motel_sleep, life.money >= 30, Color("2f6d4a"))

func _motel_sleep() -> void:
	if life.money < 30:
		return
	life.money -= 30
	if on_sleep.is_valid():
		on_sleep.call()

# ---------------------------------------------------------------- school

func _school():
	if life.age >= 18:
		_college()
		return
	var body: VBoxContainer = panel.begin("School", 290)
	_notice_line(body, _notice_good)
	panel.heading(body, "Grade: %s" % life.grade)
	panel.row(body, "Smarts", "%d" % int(life.get_stat("smarts")))
	panel.row(body, "Your age", "%d" % life.age)
	panel.note(body, "School is for ages 6 to 18. Your choice changes your grade.")
	panel.divider(body)
	_add_choice(body, "study", "Study hard - Smarts up, better grades")
	_add_choice(body, "skip", "Skip class - Happiness up, grades down")
	_add_choice(body, "club", "Join a club - Happiness and Fitness up")

func _add_choice(body: Node, choice: String, text: String) -> void:
	var label_text := ("[Your choice] " + text) if life.school_choice == choice else text
	var color := Color("2f6d4a") if life.school_choice == choice else Color("2f4763")
	panel.button(body, label_text, func() -> void: _do_choice(choice), true, color)

func _do_choice(choice: String) -> void:
	life.set_school_choice(choice)
	match choice:
		"study":
			life.add_stat("smarts", 1.0)
		"skip":
			life.add_stat("happiness", 2.0)
			life.add_stat("smarts", -1.0)
		"club":
			life.add_stat("happiness", 2.0)
			life.add_stat("fitness", 2.0)
	_notice = "Your choice for now: %s." % choice
	_notice_good = true
	on_change.call()
	_show(_current)

func _college():
	var body: VBoxContainer = panel.begin("College", 290)
	_notice_line(body, _notice_good)
	panel.heading(body, "College and university")
	panel.row(body, "Your age", "%d" % life.age)
	panel.row(body, "Money", _money_text(life.money))
	if life.has_degree:
		panel.label(body, "You have a college degree. The best jobs are open to you.", 16)
		return
	if life.in_college:
		panel.row(body, "College year", "%d of %d" % [life.college_years, LifeModel.COLLEGE_YEARS])
		panel.note(body, "Tuition is $%d each year." % LifeModel.COLLEGE_COST)
		panel.button(body, "Leave college", _leave_college)
	else:
		panel.note(body, "College takes %d years and costs $%d each year." % [
			LifeModel.COLLEGE_YEARS, LifeModel.COLLEGE_COST])
		panel.note(body, "A degree opens the best jobs.")
		panel.button(body, "Start college ($%d)" % LifeModel.COLLEGE_COST,
				_start_college, life.money >= LifeModel.COLLEGE_COST, Color("2f6d4a"))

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

# ---------------------------------------------------------------- work

func _jobs():
	var body: VBoxContainer = panel.begin("Job Office", 300)
	_notice_line(body, _notice_good)
	if life.employed:
		panel.heading(body, life.job)
		panel.row(body, "Pay each year", _money_text(life.salary))
		panel.row(body, "How hard", life.job_difficulty)
		panel.row(body, "Your grade", life.grade)
		if life.worked_hard:
			panel.note(body, "You are working harder this year.")
		else:
			panel.button(body, "Work harder this year", _do_work_harder)
		panel.button(body, "Ask for a raise", _do_ask_raise, true, Color("2f6d4a"))
		panel.button(body, "Quit this job", _do_quit, true, Color("6b3535"))
		return
	if life.age < LifeModel.WORK_AGE:
		panel.note(body, "You are %d. Jobs start at age %d." % [life.age, LifeModel.WORK_AGE])
	var jobs: Array = life.available_jobs()
	if jobs.is_empty():
		panel.note(body, "No jobs fit your age and grades yet. Stay in school.")
		return
	panel.note(body, "Your job is picked by your Smarts and Looks.")
	for job in jobs:
		var text := "%s - $%d a year - %s (Smarts %d, Looks %d)" % [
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

# ---------------------------------------------------------------- small places

func _shop():
	var body: VBoxContainer = panel.begin("Shop", 300)
	_notice_line(body, _notice_good)
	panel.row(body, "Money", _money_text(life.money))
	for item in ShopItems.LIST:
		var price: int = ShopItems.price_for(item, life.city)
		var good_id := str(item.get("good", "bread"))
		var change := Economy.change_text(life.city, good_id)
		var text := "%s $%d %s %s" % [item["name"], price, Economy.arrow(life.city, good_id), change]
		var can_buy: bool = life.money >= price and life.age >= int(item["min_age"])
		panel.button(body, text, func() -> void: _do_buy(str(item["id"])), can_buy)
	panel.divider(body)
	panel.button(body, "Furniture corner", func() -> void: _furniture_shop(0), true, Color("6b5a35"))

func _furniture_shop(start_index: int) -> void:
	var mall: bool = str(_current.get("kind", "")) == "mall"
	var body: VBoxContainer = panel.begin("Furniture - Mall" if mall else "Furniture - Shop", 300)
	_notice_line(body, _notice_good)
	panel.row(body, "Money", _money_text(life.money))
	var index := start_index
	while index < Furniture.count() and index < start_index + 6:
		var item: Dictionary = Furniture.all()[index]
		var price: int = life.furniture_price(str(item["id"]), mall)
		var item_id := str(item["id"])
		panel.button(body, "%s  $%d" % [str(item["name"]), price],
			func() -> void: _do_buy_furniture(item_id, mall), life.money >= price)
		index += 1
	if index < Furniture.count():
		panel.button(body, "More furniture", func() -> void: _furniture_shop(index), true, Color("2b333d"))
	else:
		panel.button(body, "Back to the shop", _shop, false, Color("2b333d"))

func _do_buy_furniture(item_id: String, mall: bool) -> void:
	var result: Dictionary = life.buy_furniture(item_id, mall)
	_notice = str(result.get("reason", ""))
	_notice_good = bool(result.get("ok", false))
	on_change.call()
	_furniture_shop(0)

func _do_buy(item_id: String) -> void:
	var result: Dictionary = life.buy_item(item_id)
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _restaurant(is_fast: bool) -> void:
	var body: VBoxContainer = panel.begin("Fast Food" if is_fast else "Restaurant", 260)
	_notice_line(body, _notice_good)
	var price: int = Economy.price_int(life.city, "fast_food" if is_fast else "bread")
	panel.row(body, "Hunger", "%d" % int(life.get_need("hunger")))
	panel.row(body, "A meal", "$%d" % price)
	panel.note(body, "A warm meal fills you up and lifts your mood.")
	panel.button(body, "Eat here ($%d)" % price, func() -> void: _do_eat_out(price), true, Color("2f6d4a"))
	if is_fast:
		panel.note(body, "The fryer is hot. A shift pays $18 and has an 8% burn risk.")
		panel.button(body, "Work a fryer shift (+$18)", _do_fryer, true, Color("6b5a35"))

func _do_eat_out(price: int) -> void:
	if life.money < price:
		_notice = "You need $%d." % price
		_notice_good = false
	else:
		life.money -= price
		life.add_need("hunger", 55.0)
		life.add_need("fun", 6.0)
		life.add_stat("happiness", 2.0)
		life.add_skill("cooking", 1.0)
		life.complete_task("restaurant")
		_notice = "You had a good meal."
		_notice_good = true
	on_change.call()
	_show(_current)

func _do_fryer() -> void:
	life.money += 18
	life.advance_clock(60)
	life.add_need("energy", -12.0)
	life.add_stat("happiness", -2.0)
	if life.try_injury("burn", _rng):
		_notice = "Hot oil burned your arm. Visit a hospital or rest at home."
		_notice_good = false
	else:
		_notice = "You worked the fryer for an hour. +$18."
		_notice_good = true
	on_change.call()
	_show(_current)

func _gym():
	var body: VBoxContainer = panel.begin("Gym", 260)
	_notice_line(body, _notice_good)
	panel.row(body, "Fitness", "%d" % int(life.get_stat("fitness")))
	panel.row(body, "Fee", "$%d" % LifeModel.GYM_FEE)
	if life.gym_year == life.day:
		panel.note(body, "You already trained today.")
	else:
		panel.button(body, "Train now ($%d)" % LifeModel.GYM_FEE, _do_gym, true, Color("2f6d4a"))

func _do_gym() -> void:
	var result: Dictionary = life.visit_gym()
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _hospital():
	var body: VBoxContainer = panel.begin("Hospital", 280)
	_notice_line(body, _notice_good)
	panel.row(body, "Health", "%d" % int(life.get_stat("health")))
	if life.is_ill:
		panel.label(body, "You are ill. It costs $10 each day.", 16, Color("ff9a8a"))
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

func _nightlife(kind: String) -> void:
	var body: VBoxContainer = panel.begin("Nightclub" if kind == "nightclub" else "Bar", 280)
	_notice_line(body, _notice_good)
	panel.row(body, "Happiness", "%d" % int(life.get_stat("happiness")))
	if life.age < 18:
		panel.note(body, "You must be 18 to come in here.")
		return
	var price := 25 if kind == "nightclub" else 12
	panel.note(body, "Music, people and a drink. There is a small risk of a fight.")
	panel.button(body, "Go in ($%d)" % price, func() -> void: _do_night(price, kind), true, Color("2f6d4a"))

func _do_night(price: int, kind: String) -> void:
	if life.money < price:
		_notice = "You need $%d." % price
		_notice_good = false
	else:
		life.money -= price
		life.add_stat("happiness", 12.0 if kind == "nightclub" else 8.0)
		life.add_need("fun", 18.0)
		life.add_skill("charm", 2.0)
		life.add_log_line("You spent the evening at the %s." % ("nightclub" if kind == "nightclub" else "bar"))
		if _rng.randf() < 0.2:
			if _rng.randf() < 0.5:
				life.add_stat("health", -8.0)
				_notice = "A fight broke out. You lost some Health."
				if life.try_injury("cut", _rng):
					_notice = "A broken bottle cut your hand in the fight. Odds were 12%."
			else:
				life.money -= 100
				_notice = "A fight broke out. You lost $100."
			_notice_good = false
		else:
			_notice = "You had a good night out."
			_notice_good = true
	on_change.call()
	_show(_current)

func _casino():
	var body: VBoxContainer = panel.begin("Casino", 280)
	_notice_line(body, _notice_good)
	panel.row(body, "Money", _money_text(life.money))
	if life.age < 18:
		panel.note(body, "You must be 18 to play.")
		return
	panel.note(body, "Bet $50. You may win $100, or lose it all.")
	panel.button(body, "Play ($50)", _do_casino, life.money >= 50, Color("2f6d4a"))

func _do_casino() -> void:
	life.money -= 50
	if _rng.randf() < 0.4:
		life.money += 100
		life.add_stat("happiness", 8.0)
		_notice = "You won! You got $100."
		_notice_good = true
	else:
		life.add_stat("happiness", -4.0)
		_notice = "You lost $50."
		_notice_good = false
	on_change.call()
	_show(_current)

func _park():
	var body: VBoxContainer = panel.begin("Park", 260)
	_notice_line(body, _notice_good)
	panel.row(body, "Happiness", "%d" % int(life.get_stat("happiness")))
	panel.note(body, "Green grass, a lake and birds. A walk is free.")
	if life.park_year == life.day:
		panel.note(body, "You already walked here today.")
	else:
		panel.button(body, "Walk in the park (free)", _do_park, true, Color("2f6d4a"))

func _do_park() -> void:
	var result: Dictionary = life.visit_park()
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _pool():
	var body: VBoxContainer = panel.begin("Pool", 260)
	_notice_line(body, _notice_good)
	panel.row(body, "Fitness", "%d" % int(life.get_stat("fitness")))
	panel.note(body, "A swim costs $8 and lifts Fitness and Fun.")
	panel.button(body, "Swim ($8)", _do_pool, life.money >= 8, Color("2f6d4a"))

func _do_pool() -> void:
	life.money -= 8
	life.add_stat("fitness", 4.0)
	life.add_need("fun", 10.0)
	life.add_need("hygiene", -6.0)
	life.add_skill("fitness", 2.0)
	_notice = "You swam for an hour."
	_notice_good = true
	on_change.call()
	_show(_current)

func _library():
	var body: VBoxContainer = panel.begin("Library", 260)
	_notice_line(body, _notice_good)
	panel.row(body, "Smarts", "%d" % int(life.get_stat("smarts")))
	panel.note(body, "Read for a while. Study is free and raises Smarts.")
	panel.button(body, "Study here (free)", _do_library, true, Color("2f6d4a"))

func _do_library() -> void:
	life.add_stat("smarts", 2.0)
	life.add_need("fun", 2.0)
	life.add_need("energy", -4.0)
	_notice = "You read a good book."
	_notice_good = true
	on_change.call()
	_show(_current)

func _church():
	var body: VBoxContainer = panel.begin("Church", 260)
	_notice_line(body, _notice_good)
	panel.note(body, "A quiet place. You can sit for a while.")
	panel.button(body, "Sit and rest (free)", _do_church, true, Color("2f6d4a"))

func _do_church() -> void:
	life.add_stat("happiness", 3.0)
	life.add_need("fun", 4.0)
	_notice = "You feel calmer."
	_notice_good = true
	on_change.call()
	_show(_current)

func _cemetery():
	var body: VBoxContainer = panel.begin("Cemetery", 240)
	panel.note(body, "Old stones under the trees. You think about your family.")
	panel.button(body, "Walk among the stones", _do_cemetery)

func _do_cemetery() -> void:
	life.add_stat("happiness", -1.0)
	life.add_stat("smarts", 1.0)
	_notice = "You think about the people who came before you."
	_notice_good = true
	on_change.call()
	_show(_current)

func _car_dealer():
	var body: VBoxContainer = panel.begin("Car Dealer", 280)
	_notice_line(body, _notice_good)
	panel.row(body, "Money", _money_text(life.money))
	panel.note(body, "A used car costs $1200. It makes travel easy and lifts your mood.")
	if life.inventory.has("Used car"):
		panel.note(body, "You already own a used car.")
		return
	panel.button(body, "Buy a used car ($1200)", _do_car, life.money >= 1200, Color("2f6d4a"))

func _do_car() -> void:
	var result: Dictionary = life.buy_item("car")
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	if bool(result["ok"]):
		life.add_skill("driving", 10.0)
		life.unlock("First car")
	on_change.call()
	_show(_current)

func _bank():
	var body: VBoxContainer = panel.begin("Bank", 300)
	_notice_line(body, _notice_good)
	panel.row(body, "Wallet", _money_text(life.money))
	panel.row(body, "Bank", _money_text(life.bank))
	panel.row(body, "Loan", _money_text(life.loan))
	panel.divider(body)
	panel.button(body, "Put $100 in the bank", func() -> void: _do_bank(true, 100), life.money >= 100)
	panel.button(body, "Take $100 from the bank", func() -> void: _do_bank(false, 100), life.bank >= 100)
	if life.loan > 0:
		panel.button(body, "Pay back $200 of the loan", _do_repay, life.money >= 200, Color("2f6d4a"))
	else:
		panel.button(body, "Take a loan of $2000", _do_loan, true, Color("6b5a35"))

func _do_bank(deposit: bool, amount: int) -> void:
	var result: Dictionary = life.bank_deposit(amount) if deposit else life.bank_withdraw(amount)
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _do_loan() -> void:
	var result: Dictionary = life.take_loan()
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)

func _do_repay() -> void:
	var result: Dictionary = life.repay_loan(200)
	_notice = str(result["reason"])
	_notice_good = bool(result["ok"])
	on_change.call()
	_show(_current)
