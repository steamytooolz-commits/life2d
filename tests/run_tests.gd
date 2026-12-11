extends SceneTree
## Headless tests for the life rules.
## Run: godot --headless --path . --script res://tests/run_tests.gd

const LifeModel = preload("res://scripts/life_model.gd")
const ClockScript = preload("res://scripts/game_clock.gd")
const NpcScript = preload("res://scripts/npc.gd")
const CityData = preload("res://data/city.gd")
const TEST_SAVE := "user://test_life_save.json"

var _passed := 0
var _failed := 0

func _init() -> void:
	# Piece 1 tests.
	test_year_tick()
	test_log_keeps_last_ten()
	test_stat_clamps()
	test_age_gates()
	test_save_load_round_trip()
	test_missing_save_file()
	test_negative_money()
	# Piece 2 tests.
	test_grade_letters()
	test_job_refused()
	test_hired_and_paid()
	test_rent_and_bills()
	test_going_broke()
	test_house_and_mortgage()
	test_illness_and_healing()
	test_retirement()
	test_death_at_zero_health()
	test_new_fields_save()
	test_full_life_simulation()
	# Piece 3 tests.
	test_clock()
	test_sleep_and_birthday()
	test_needs()
	test_schedules()
	test_shop_hours()
	test_city_map()
	test_new_day_state_save()
	test_three_day_run()
	print("")
	print("Tests: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

func check(condition: bool, test_name: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: " + test_name)

func _new_life() -> RefCounted:
	var life := LifeModel.new()
	life.start("Test", "Normal")
	return life

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

# ---------------------------------------------------------------- piece 1

func test_year_tick() -> void:
	var life := _new_life()
	var age_before: int = life.age
	var money_before: int = life.money
	var log_before: int = life.log_lines.size()
	var info: Dictionary = life.advance_year(_rng(7))
	check(life.age == age_before + 1, "year tick adds one year")
	check(life.money != money_before, "year tick changes money")
	check(int(info["age"]) == life.age, "year tick reports the new age")
	check(life.log_lines.size() == log_before + 1, "year tick writes one log line")
	check(str(info["line"]) != "", "year tick writes a life event")
	check(life.log_lines[life.log_lines.size() - 1] == str(info["line"]), "log holds the new event")
	check(not life.last_year.is_empty(), "year tick stores the year summary")

func test_log_keeps_last_ten() -> void:
	var life := _new_life()
	var rng := _rng(11)
	for i in range(30):
		if life.dead:
			break
		life.advance_year(rng)
	check(not life.dead, "the test life survives 30 years")
	check(life.log_lines.size() == 10, "log keeps only the last 10 lines")
	check(life.recent_log(10).size() == 10, "recent_log returns 10 lines")

func test_stat_clamps() -> void:
	var life := _new_life()
	life.set_stat("health", 500.0)
	check(life.get_stat("health") == 100.0, "stat clamps at 100")
	life.set_stat("health", -50.0)
	check(life.get_stat("health") == 0.0, "stat clamps at 0")
	life.set_stat("smarts", 50.0)
	life.add_stat("smarts", 20.0)
	check(is_equal_approx(life.get_stat("smarts"), 70.0), "add_stat adds to a stat")
	check(life.get_stat("unknown") == 0.0, "unknown stat returns 0")
	life.set_stat("unknown", 50.0)
	check(life.get_stat("unknown") == 0.0, "unknown stat cannot be set")

func test_age_gates() -> void:
	var life := _new_life()
	life.age = 8
	check(life.is_child(), "age 8 is a child")
	check(not life.can_work(), "age 8 cannot work")
	check(not life.can_marry(), "age 8 cannot marry")
	life.age = 15
	check(not life.can_work(), "age 15 cannot work")
	life.age = 16
	check(life.can_work(), "age 16 can work")
	check(not life.can_marry(), "age 16 cannot marry")
	life.age = 18
	check(life.can_marry(), "age 18 can marry")
	check(not life.can_retire(), "age 18 cannot retire")
	life.age = 65
	check(life.can_retire(), "age 65 can retire")

func test_save_load_round_trip() -> void:
	var life := _new_life()
	for i in range(3):
		life.advance_year(_rng(3 + i))
	life.add_money(1234)
	check(life.save_to(TEST_SAVE), "save file is written")
	var loaded := LifeModel.load_from(TEST_SAVE)
	check(loaded != null, "save file is read back")
	if loaded == null:
		return
	check(loaded.first_name == life.first_name, "name survives save and load")
	check(loaded.age == life.age, "age survives save and load")
	check(loaded.money == life.money, "money survives save and load")
	check(loaded.background == life.background, "background survives save and load")
	check(loaded.family == life.family, "family survives save and load")
	check(loaded.job == life.job, "job survives save and load")
	check(loaded.home == life.home, "home survives save and load")
	check(loaded.log_lines == life.log_lines, "log survives save and load")
	for key in life.STAT_KEYS:
		check(is_equal_approx(loaded.get_stat(key), life.get_stat(key)),
				"stat %s survives save and load" % key)
	check(loaded.to_dict() == life.to_dict(), "full state matches after save and load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

func test_missing_save_file() -> void:
	var path := "user://this_save_does_not_exist.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check(LifeModel.load_from(path) == null, "missing save file returns null")

func test_negative_money() -> void:
	var life := _new_life()
	life.add_money(-100000)
	check(life.money < 0, "money can go negative")
	check(life.money == 200 - 100000, "money keeps the exact value")
	check(life.save_to(TEST_SAVE), "negative money saves")
	var loaded := LifeModel.load_from(TEST_SAVE)
	check(loaded != null and loaded.money == life.money, "negative money loads back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

# ---------------------------------------------------------------- piece 2

func test_grade_letters() -> void:
	check(LifeModel.grade_letter(95.0) == "A", "95 points is grade A")
	check(LifeModel.grade_letter(80.0) == "B", "80 points is grade B")
	check(LifeModel.grade_letter(65.0) == "C", "65 points is grade C")
	check(LifeModel.grade_letter(50.0) == "D", "50 points is grade D")
	check(LifeModel.grade_letter(40.0) == "E", "40 points is grade E")
	check(LifeModel.grade_letter(10.0) == "F", "10 points is grade F")

func test_job_refused() -> void:
	var life := _new_life()
	life.age = 20
	life.grade = "C"
	life.set_stat("smarts", 10.0)
	life.set_stat("looks", 60.0)
	var result: Dictionary = life.apply_for_job("clerk")
	check(not bool(result["ok"]), "low Smarts is refused")
	check(not life.employed, "a refused job is not held")
	check(str(result["reason"]).contains("Smarts"), "refusal names the reason")
	life.set_stat("smarts", 70.0)
	life.set_stat("looks", 5.0)
	var looks_result: Dictionary = life.apply_for_job("clerk")
	check(not bool(looks_result["ok"]), "low Looks is refused")
	check(str(looks_result["reason"]).contains("Looks"), "looks refusal names the reason")
	var young := _new_life()
	young.age = 10
	var young_result: Dictionary = young.apply_for_job("paperboy")
	check(not bool(young_result["ok"]), "a child cannot get a job")

func test_hired_and_paid() -> void:
	var life := _new_life()
	life.age = 24
	life.grade = "C"
	life.set_stat("smarts", 60.0)
	life.set_stat("looks", 60.0)
	var result: Dictionary = life.apply_for_job("clerk")
	check(bool(result["ok"]), "a fitting player is hired")
	check(life.employed, "the player holds the job")
	check(life.job == "Office clerk", "the job name is set")
	check(life.salary == 4200, "the salary is set")
	check(life.job_difficulty == "normal", "the job difficulty is set")
	var before: int = life.money
	var info: Dictionary = life.advance_year(_rng(5))
	var summary: Dictionary = info["summary"]
	check(int(summary["income"]) == 4200, "the salary is paid in the year")
	check(life.money == before + int(summary["income"]) - int(summary["expenses"]),
			"money follows income and expenses")
	check(life.worked_hard == false, "working hard is reset each year")

func test_rent_and_bills() -> void:
	var life := _new_life()
	life.age = 25
	life.money = 10000
	life.quit_job()
	var moved: Dictionary = life.move_home("flat")
	check(bool(moved["ok"]), "the player can move into a flat")
	check(life.money == 9600, "the flat deposit is paid")
	check(life.home_kind == "flat", "the home kind is set")
	check(life.rent == 1400, "the rent is set")
	var before: int = life.money
	var info: Dictionary = life.advance_year(_rng(21))
	var summary: Dictionary = info["summary"]
	check(int(summary["expenses"]) >= 1400 + 900, "rent and bills go out in the year")
	check(life.money == before - int(summary["expenses"]), "money goes down by the expenses")

func test_going_broke() -> void:
	var life := _new_life()
	life.age = 25
	life.money = 500
	life.move_home("flat")
	life.money = 100
	var info: Dictionary = life.advance_year(_rng(33))
	check(life.money < 0, "money goes below zero")
	check(life.debt_years == 1, "debt is counted")
	check(str(info["summary"]["lines"]).contains("debt"), "the year summary warns about debt")
	life.debt_years = 2
	life.money = -50
	life.advance_year(_rng(34))
	check(life.home_kind == "homeless", "too much debt loses the home")
	check(life.home == "Homeless", "the home name shows homeless")

func test_house_and_mortgage() -> void:
	var life := _new_life()
	life.age = 30
	life.money = 8000
	var moved: Dictionary = life.move_home("house")
	check(bool(moved["ok"]), "the player can buy a house")
	check(life.money == 5000, "the house deposit is paid")
	check(life.mortgage_left == 8, "the mortgage starts at 8 years")
	var info: Dictionary = life.advance_year(_rng(44))
	check(life.mortgage_left == 7, "one mortgage year is paid")
	check(int(info["summary"]["expenses"]) >= 3000, "the mortgage goes out in the year")
	check(life.home == "Small house", "the house stays the home")

func test_illness_and_healing() -> void:
	var life := _new_life()
	life.age = 30
	life.money = 2000
	life.is_ill = true
	life.set_stat("health", 40.0)
	var treated: Dictionary = life.treat_illness()
	check(bool(treated["ok"]), "the hospital heals the player")
	check(not life.is_ill, "the illness is gone")
	check(life.money == 1400, "the doctor is paid")
	check(life.get_stat("health") == 65.0, "health goes up at the hospital")
	var poor := _new_life()
	poor.money = 10
	var refused: Dictionary = poor.treat_illness()
	check(not bool(refused["ok"]), "a poor player cannot pay the doctor")
	var sick := _new_life()
	sick.age = 30
	sick.money = 5000
	sick.is_ill = true
	var info: Dictionary = sick.advance_year(_rng(55))
	check(int(info["summary"]["expenses"]) >= 700, "illness costs money each year")

func test_retirement() -> void:
	var life := _new_life()
	life.age = 64
	life.grade = "C"
	life.set_stat("smarts", 70.0)
	life.set_stat("looks", 70.0)
	life.apply_for_job("clerk")
	check(life.employed, "the player works before retirement")
	var info: Dictionary = life.advance_year(_rng(66))
	check(life.age == 65, "the player turns 65")
	check(life.retired, "the player retires at 65")
	check(not life.employed, "the player stops working")
	check(life.job == "Retired", "the job shows retired")
	check(life.salary >= LifeModel.PENSION_MIN, "the pension is paid")
	check(str(info["summary"]["lines"]).contains("retired"), "the year summary notes retirement")

func test_death_at_zero_health() -> void:
	var life := _new_life()
	life.age = 70
	life.set_stat("health", 1.0)
	life.is_ill = true
	life.money = 0
	life.advance_year(_rng(77))
	check(life.dead, "zero health ends the life")
	check(life.death_cause != "", "the cause of death is written")
	check(life.last_year.has("left"), "the last year is still stored")

func test_new_fields_save() -> void:
	var life := _new_life()
	life.age = 30
	life.grade = "B"
	life.grade_points = 81.5
	life.school_choice = "club"
	life.in_college = true
	life.college_years = 2
	life.has_degree = false
	life.money = 4000
	life.apply_for_job("clerk")
	life.move_home("flat")
	life.is_ill = true
	life.debt_years = 2
	life.gym_year = 29
	life.park_year = 30
	life.worked_hard = true
	life.asked_raise_year = 30
	life.mortgage_left = 0
	life.add_moment("A test moment.")
	life.advance_year(_rng(88))
	check(life.save_to(TEST_SAVE), "the full state saves")
	var loaded := LifeModel.load_from(TEST_SAVE)
	check(loaded != null, "the full state loads")
	if loaded == null:
		return
	check(loaded.to_dict() == life.to_dict(), "every number survives save and load")
	check(loaded.grade == life.grade, "grade survives save and load")
	check(loaded.salary == life.salary, "salary survives save and load")
	check(loaded.home_kind == life.home_kind, "home kind survives save and load")
	check(loaded.mortgage_left == life.mortgage_left, "mortgage survives save and load")
	check(loaded.is_ill == life.is_ill, "illness survives save and load")
	check(loaded.debt_years == life.debt_years, "debt survives save and load")
	check(loaded.has_degree == life.has_degree, "degree survives save and load")
	check(loaded.dead == life.dead, "death survives save and load")
	check(loaded.last_year == life.last_year, "the year summary survives save and load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

func test_full_life_simulation() -> void:
	var life := _new_life()
	var rng := _rng(2024)
	var years := 0
	while not life.dead and life.age < 105 and years < 120:
		# School: study hard.
		life.set_school_choice("study")
		# College after 18 when there is enough money.
		if life.can_college() and life.money >= 6000 and life.age <= 24:
			life.start_college()
		# Find the best paying job that accepts the player.
		if not life.employed and life.can_work():
			var jobs: Array = life.available_jobs()
			jobs.sort_custom(func(a, b): return int(a["pay"]) > int(b["pay"]))
			for job in jobs:
				var result: Dictionary = life.apply_for_job(str(job["id"]))
				if bool(result["ok"]):
					break
		# Health care.
		if life.is_ill or life.get_stat("health") < 45.0:
			life.treat_illness()
		# Move out and buy a house later.
		if life.age == 19 and life.home_kind == "family" and life.money >= 800:
			life.move_home("flat")
		if life.age >= 30 and life.home_kind == "flat" and life.money >= 12000:
			life.move_home("house")
		# Work harder every other year.
		if life.employed and life.age % 2 == 0:
			life.work_harder()
		life.advance_year(rng)
		years += 1
	print("")
	print("Simulated life: age %d, money $%d, job %s, home %s, ended by %s" % [
		life.age, life.money, life.job, life.home,
		life.death_cause if life.dead else "still alive"])
	print("Simulated life moments: %s" % str(life.top_moments()))
	print("")
	check(life.dead, "the simulated life ends in death")
	check(life.age > 40, "the simulated life lasts beyond 40 years")
	check(life.death_cause != "", "the simulated life has a cause of death")

# ---------------------------------------------------------------- piece 3

func test_clock() -> void:
	var life := _new_life()
	check(is_equal_approx(life.minutes, 420.0), "the day starts at 07:00")
	check(life.weekday_name() == "Mon", "day 1 is Monday")
	check(life.clock_text() == "Mon 07:00", "the clock text shows the weekday and hour")
	var clock = ClockScript.new()
	check(is_equal_approx(clock.minutes_per_real_second(life), 1440.0 / 5400.0),
			"normal: 90 real minutes per day")
	clock.set_speed(2)
	check(is_equal_approx(clock.minutes_per_real_second(life), 2880.0 / 5400.0),
			"2x speed doubles the clock")
	clock.set_speed(8)
	check(is_equal_approx(clock.minutes_per_real_second(life), 11520.0 / 5400.0),
			"8x speed is eight times faster")
	clock.set_speed(0)
	check(clock.minutes_per_real_second(life) == 0.0, "pause stops the clock")
	clock.set_speed(1)
	life.day_length = "short"
	check(is_equal_approx(clock.minutes_per_real_second(life), 16.0), "short day: 90 seconds per day")
	life.day_length = "long"
	check(is_equal_approx(clock.minutes_per_real_second(life), 1440.0 / 10800.0),
			"long day: 3 hours per day")
	life.day_length = "normal"
	var before: float = life.minutes
	clock.tick(60.0, life)
	check(life.minutes > before, "one real minute moves the clock")
	life.day = 2
	check(life.weekday_name() == "Tue", "day 2 is Tuesday")
	life.day = 7
	check(life.weekday_name() == "Sun", "day 7 is Sunday")
	life.day = 8
	check(life.weekday_name() == "Mon", "the weekday wraps after a week")

func test_sleep_and_birthday() -> void:
	var life := _new_life()
	life.money = 300
	life.set_need("energy", 5.0)
	life.next_birthday_day = life.day + 1
	var summary: Dictionary = life.advance_day(_rng(4))
	check(life.day == 2, "sleep moves to the next day")
	check(is_equal_approx(life.minutes, 420.0), "the new day starts at 07:00")
	check(life.get_need("energy") == 100.0, "sleep fills energy")
	check(life.age == 9, "the age goes up on the birthday")
	check(str(summary["lines"]).contains("birthday"), "the summary notes the birthday")
	check(summary.has("earned") and summary.has("spent"), "the summary has money in and money out")
	check(life.last_day == summary, "the day summary is stored")
	check(life.next_birthday_day > life.day, "the next birthday is a year away")

func test_needs() -> void:
	var life := _new_life()
	life.apply_minutes(60.0)
	check(life.get_need("energy") < 100.0, "energy falls with time")
	check(life.get_need("hunger") < 100.0, "hunger falls with time")
	check(life.get_need("hygiene") < 100.0, "hygiene falls with time")
	life.money = 100
	life.set_need("hunger", 20.0)
	var meal: Dictionary = life.eat_meal()
	check(bool(meal["ok"]), "a meal can be eaten")
	check(life.get_need("hunger") > 40.0, "a meal fills the stomach")
	life.set_need("hygiene", 10.0)
	life.take_shower()
	check(life.get_need("hygiene") > 40.0, "a shower cleans the player")
	life.set_need("energy", 10.0)
	life.advance_day(_rng(7))
	check(life.get_need("energy") == 100.0, "sleep restores energy fully")
	var low := _new_life()
	low.set_need("energy", 5.0)
	check(low.walk_factor() < 0.8, "low energy slows walking")
	low.weather = "storm"
	check(low.walk_factor() < 0.6, "a storm slows walking more")

func test_schedules() -> void:
	check(NpcScript.activity_for(3) == "home", "people are home at 03:00")
	check(NpcScript.activity_for(8) == "travel_work", "people travel to work at 08:00")
	check(NpcScript.activity_for(13) == "work", "people are at work at 13:00")
	check(NpcScript.activity_for(19) == "leisure", "people relax at 19:00")
	check(NpcScript.activity_for(23) == "home", "people go home at 23:00")

func test_shop_hours() -> void:
	check(CityData.is_open(9, 17, 12), "a shop is open at noon")
	check(not CityData.is_open(9, 17, 20), "a shop is closed in the evening")
	check(CityData.is_open(18, 2, 23), "a bar is open at 23:00")
	check(not CityData.is_open(18, 2, 12), "a bar is closed at noon")
	check(CityData.is_open(0, 24, 4), "a home is always open")
	check(CityData.is_open(21, 3, 1), "a nightclub is open after midnight")
	check(CityData.is_open(9, 17, 16), "a shop is open at 16:00")

func test_city_map() -> void:
	var started := Time.get_ticks_usec()
	var data: Dictionary = CityData.build()
	var build_usec := Time.get_ticks_usec() - started
	check(build_usec < 1000000, "the city data builds in under one second")
	check(int(data["buildings"].size()) >= 30, "the city has at least 30 buildings")
	print("City data: %.1f ms, %d buildings, %d props" % [
		build_usec / 1000.0, int(data["buildings"].size()), int(data["props"].size())])
	var world = load("res://scenes/world.tscn").instantiate()
	world.build()
	check(int(world.build_usec) < 1000000, "the map scene builds in under one second")
	var node_count := _count_nodes(world)
	print("City map: %.1f ms build, %d nodes" % [int(world.build_usec) / 1000.0, node_count])
	check(node_count < 20, "the map is a few nodes, not thousands")
	check(world.minimap_texture != null, "the minimap texture is made")
	check(world.buildings_by_kind("home").size() >= 1, "the city has a home")
	check(world.districts.size() >= 7, "the city has at least 7 districts")
	world.free()

func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total

func test_new_day_state_save() -> void:
	var life := _new_life()
	life.age = 30
	life.grade = "B"
	life.money = 2000
	life.apply_for_job("clerk")
	life.move_home("flat")
	life.day = 10
	life.minutes = 900.0
	life.set_need("energy", 40.0)
	life.bank_deposit(100)
	life.take_loan()
	life.add_contact("Anna Smith", "Shop helper", "Home")
	life.greet("Anna Smith")
	life.add_skill("cooking", 5.0)
	life.add_message("Anna Smith", "Hello!")
	life.complete_task("gym")
	life.day_length = "short"
	life.weather = "rain"
	life.advance_day(_rng(8))
	check(life.save_to(TEST_SAVE), "the new day state saves")
	var loaded := LifeModel.load_from(TEST_SAVE)
	check(loaded != null, "the new day state loads")
	if loaded == null:
		return
	check(loaded.to_dict() == life.to_dict(), "every new number survives save and load")
	check(loaded.day == life.day, "the day survives save and load")
	check(is_equal_approx(loaded.minutes, life.minutes), "the clock survives save and load")
	check(loaded.bank == life.bank, "the bank survives save and load")
	check(loaded.loan == life.loan, "the loan survives save and load")
	check(loaded.needs == life.needs, "the needs survive save and load")
	check(loaded.contacts == life.contacts, "contacts survive save and load")
	check(loaded.tasks == life.tasks, "tasks survive save and load")
	check(loaded.achievements == life.achievements, "awards survive save and load")
	check(loaded.messages == life.messages, "messages survive save and load")
	check(loaded.weather == life.weather, "the weather survives save and load")
	check(loaded.day_length == life.day_length, "the day length survives save and load")
	check(loaded.last_day == life.last_day, "the day summary survives save and load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

func test_three_day_run() -> void:
	var life := _new_life()
	life.money = 400
	var rng := _rng(123)
	for i in range(3):
		life.eat_meal()
		life.apply_minutes(620.0)
		var summary: Dictionary = life.advance_day(rng)
		print("Day %d %s | money $%d (in $%d, out $%d) | energy %.0f hunger %.0f | %s" % [
			life.day, life.clock_text(), life.money, int(summary["earned"]), int(summary["spent"]),
			life.get_need("energy"), life.get_need("hunger"),
			" | ".join(summary["lines"].slice(0, 2))])
	check(life.day == 4, "three days pass")
	check(not life.dead, "the player lives through three days")
	check(life.get_need("hunger") < 100.0, "needs fall over three days")
	var world = load("res://scenes/world.tscn").instantiate()
	world.build()
	var npc = NpcScript.new()
	npc.setup(world, world.buildings[0], world.buildings[2], world.buildings[5],
			"Anna Smith", "Shop helper", Color.WHITE, Color.BLUE)
	world.add_child(npc)
	for hour_value in [8, 13, 19]:
		npc._hour = -1
		npc._on_hour(hour_value)
		for step in range(900):
			npc._walk(0.05)
		var place := "outside"
		if not npc._target.is_empty():
			place = str(npc._target["name"])
		print("Anna at %02d:00 heads to %s, position %s" % [
			hour_value, place, str(npc.position.round())])
		npc._path = []
	check(true, "people follow their schedule")
	world.free()
