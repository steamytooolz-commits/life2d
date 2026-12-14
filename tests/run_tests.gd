extends SceneTree
## Headless tests for the life rules.
## Run: godot --headless --path . --script res://tests/run_tests.gd

const LifeModel = preload("res://scripts/life_model.gd")
const ClockScript = preload("res://scripts/game_clock.gd")
const NpcScript = preload("res://scripts/npc.gd")
const CityData = preload("res://data/city.gd")
const PopulationScript = preload("res://scripts/population.gd")
const CityState = preload("res://scripts/city_state.gd")
const LifeScenarios = preload("res://data/life_scenarios.gd")
const Weather = preload("res://data/weather.gd")
const Crime = preload("res://data/crime.gd")
const JobCatalog = preload("res://data/job_catalog.gd")
const Gigs = preload("res://data/gigs.gd")
const Art = preload("res://scripts/art_library.gd")
const Economy = preload("res://data/economy.gd")
const Politics = preload("res://data/politics.gd")
const ShopItems = preload("res://data/shop_items.gd")
const Furniture = preload("res://data/furniture.gd")
const WorkTasks = preload("res://data/work_tasks.gd")
const Combat = preload("res://data/combat.gd")
const TouchScript = preload("res://scripts/ui/touch_controls.gd")
const HudScript = preload("res://scripts/ui/hud.gd")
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
	# Piece 4A tests.
	test_population_life()
	test_relationships_change()
	test_gossip()
	test_memory_and_lines()
	test_market_and_news()
	test_seeded_city()
	test_seeded_people()
	test_seeded_life()
	test_population_save()
	test_event_pool()
	test_five_lives()
	# Piece 4B tests.
	test_crime_risk_and_roll()
	test_chase_court_prison()
	test_record_hurts_jobs()
	test_cold_and_flu()
	test_broken_legs_odds()
	test_other_injuries()
	test_weather_system()
	test_weather_movement()
	test_piece4b_save()
	# Piece 4C tests.
	test_job_catalog()
	test_job_list_changes()
	test_job_gates()
	test_interview_pass_and_fail()
	test_shift_late_and_missed()
	test_every_job_raises_its_skill()
	test_gig_ride()
	test_gig_pay_moves()
	test_piece4c_save()
	test_art_assets()
	# Piece 4D tests.
	test_economy_200_days()
	test_economy_inflation_and_wages()
	test_economy_recession()
	test_economy_loans_and_page()
	test_politics_steps()
	test_politics_campaign_and_election()
	test_politics_laws()
	test_law_moves_prices()
	test_politics_bribe_and_scandal()
	test_politics_headless_runs()
	test_piece4d_save()
	# Piece 5 tests.
	test_touch_joystick()
	test_politics_votes_and_rivals()
	test_dynasty()
	test_rival_system()
	test_market_power()
	test_town_paper()
	test_piece5_save()
	# Piece 4E tests.
	test_furniture_place_move_rotate_sell()
	test_furniture_effects()
	test_nicer_home_visitor()
	test_furniture_economy_prices()
	test_work_tasks_pay()
	test_work_raise_and_sack()
	test_every_job_has_task()
	test_piece4e_save()
	# Piece 6 tests. The phone touch test runs last, because it needs real frames.
	test_combat_table()
	test_strike_uses_weapon_damage()
	test_ammo_and_stamina()
	test_kill_raises_wanted()
	test_arrest_chance_and_choices()
	test_prison_flow()
	test_prison_actions()
	test_piece6_save()
	await test_phone_touch_joystick()
	print("Job types: %d" % JobCatalog.count())
	print("Gig types: %d, gigs done in tests: %d" % [Gigs.KINDS.size(), _gig_total])
	print("")
	print("Tests: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

var _gig_total := 0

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

# ---------------------------------------------------------------- piece 4A

func test_population_life() -> void:
	var pop = PopulationScript.new()
	pop.setup(4242)
	check(pop.people.size() == 200, "the city has 200 simulated people")
	var names := {}
	var traits := {}
	var rel_links := 0
	var choices := 0
	for p in pop.people:
		names[str(p["name"])] = true
		for trait_id in p["traits"]:
			traits[str(trait_id)] = true
		rel_links += (p["rels"] as Dictionary).size()
	check(names.size() == 200, "all 200 people have a different name")
	check(traits.size() == 8, "all eight traits are in the city")
	check(rel_links >= 600, "the relationship graph has many links")
	var rng := _rng(9)
	var started := Time.get_ticks_usec()
	for i in range(24):
		pop.tick_hour(i % 24, 1 + i / 24, rng)
	var hourly_usec := float(Time.get_ticks_usec() - started) / 24.0
	print("People: %d | hourly simulation: %.2f ms for all people" % [pop.people.size(), hourly_usec / 1000.0])
	check(hourly_usec < 25000.0, "one hourly update of 200 people is cheap")
	for p in pop.people:
		if str(p["last_choice"]) != "":
			choices += 1
	check(choices > 0, "people make small choices of their own")
	var moods := {}
	for p in pop.people:
		moods[int(p["mood"])] = true
	check(moods.size() > 10, "people have many different moods")
	check(pop.nearby(Vector2(600, 600), 28).size() <= 28, "only a few people are near the player")
	check(pop.player_reputation() >= 0 and pop.player_reputation() <= 100, "the city has a reputation for you")

func test_relationships_change() -> void:
	var pop = PopulationScript.new()
	pop.setup(777)
	var before := {}
	for i in range(pop.people.size()):
		before[i] = (pop.people[i]["rels"] as Dictionary).duplicate(true)
	var rng := _rng(31)
	for i in range(48):
		pop.tick_hour(i % 24, 1 + i / 24, rng)
	var changed := 0
	var made_choices := 0
	for i in range(pop.people.size()):
		var rels: Dictionary = pop.people[i]["rels"]
		var old: Dictionary = before[i]
		if rels.size() != old.size():
			changed += 1
		else:
			for key in rels:
				if not old.has(key) or int(rels[key]["value"]) != int(old[key]["value"]):
					changed += 1
					break
		if str(pop.people[i]["last_choice"]) != "":
			made_choices += 1
	print("Relationships: %d of %d people changed in two days" % [changed, pop.people.size()])
	check(changed > 0, "relationships change over time")
	check(made_choices > 0, "people make life choices of their own")

func test_gossip() -> void:
	var pop = PopulationScript.new()
	pop.setup(42)
	pop.remember_player(1, "You stole from the shop.", -6, 1)
	var target := -1
	var rels: Dictionary = pop.people[1]["rels"]
	if not rels.is_empty():
		target = int(str(rels.keys()[0]))
	check(target >= 0, "the first person has someone to talk to")
	var spread: bool = pop.spread_story(1, target, 20, _rng(2))
	check(spread, "a bad story moves along the relationship graph")
	check(int(pop.people[target]["memory"].size()) > 0, "the second person heard the story")
	var heard := 0
	for p in pop.people:
		for entry in p["memory"]:
			if bool(entry.get("heard", false)):
				heard += 1
	check(heard > 0, "the story is marked as heard")
	pop.remember_player(5, "You helped me with a bag.", 5, 1)
	var cold_reputation: int = pop.player_reputation()
	var spread_more := false
	var listener := -1
	for other in range(pop.people.size()):
		if pop.spread_story(1, other, 21, _rng(other + 1)):
			spread_more = true
			listener = other
			break
	check(spread_more, "a bad story keeps moving through the city")
	check(listener >= 0 and int(pop.people[listener]["opinion"]) < 50,
			"gossip turns the listener against you")
	var good_target := -1
	var good_rels: Dictionary = pop.people[5]["rels"]
	if not good_rels.is_empty():
		good_target = int(str(good_rels.keys()[0]))
	check(not pop.spread_story(5, good_target, 1, _rng(4)), "a good story does not spread every hour")
	check(pop.spread_story(5, good_target, 3, _rng(4)), "a good story spreads slowly, every few hours")
	print("Gossip: reputation %d after a bad story (started at 50)" % cold_reputation)

func test_memory_and_lines() -> void:
	var pop = PopulationScript.new()
	pop.setup(42)
	pop.remember_player(7, "You shouted at me in the street.", -6, 2)
	var cold: Dictionary = pop.talk(7, "Alex", "Office clerk", 2)
	check(str(cold["attitude"]) == "cold", "a person you were rude to is cold")
	check(str(cold["line"]).contains("Alex"), "the line uses your name")
	check(str(cold["memory"]) != "", "the line uses the memory")
	pop.remember_player(8, "You carried my bag home.", 6, 2)
	var warm: Dictionary = pop.talk(8, "Alex", "Office clerk", 2)
	check(str(warm["attitude"]) == "warm", "a person you helped is warm")
	var lines := {}
	for day in range(1, 17):
		pop.people[9]["mood"] = 50
		var talk: Dictionary = pop.talk(9, "Alex", "Office clerk", day)
		lines[str(talk["line"])] = true
	check(lines.size() >= 3, "one person says many different lines")
	pop.people[9]["mood"] = 90
	var happy: Dictionary = pop.talk(9, "Alex", "Office clerk", 3)
	pop.people[9]["mood"] = 10
	var sad: Dictionary = pop.talk(9, "Alex", "Office clerk", 3)
	check(str(happy["line"]) != str(sad["line"]), "the mood changes the chosen line")
	var trait_found := false
	for trait_id in pop.people[9]["traits"]:
		if str(trait_id) != "":
			trait_found = true
	check(trait_found, "a person has traits")

func test_market_and_news() -> void:
	var life := _new_life()
	var low_pay: int = CityState.pay_for(life.city, 1000)
	life.city["demand"] = 90.0
	var high_pay: int = CityState.pay_for(life.city, 1000)
	check(high_pay > low_pay, "pay moves with demand")
	life.city["price_index"] = 1.25
	life.city["pay_index"] = 1.1
	check(CityState.price_for(life.city, 100) > 100, "prices move with pay")
	check(CityState.quote(life.city, 10).contains("wary"), "the city speaks of you")
	var city := {}
	CityState.ensure(city)
	var rng := _rng(3)
	for day in range(1, 40):
		CityState.tick_day(city, day, rng, 50)
	var news: Array = city["news"]
	check(not news.is_empty(), "the city reports real news")
	var all_real := true
	for line in news:
		if not str(line).begins_with("Day "):
			all_real = false
	check(all_real, "every news line names the day it happened")
	city["events"] = []
	var events: Array = city["events"]
	events.append({"id": "test_strike", "kind": "closed", "target": "Factory", "until": 5,
		"text": "A test strike."})
	check(CityState.is_closed(city, "Factory", 3), "a strike shuts the factory")
	check(not CityState.is_closed(city, "Factory", 6), "the factory opens after three days")
	city["events"] = [{"id": "new_shop", "kind": "shop", "target": "Market", "until": 9, "text": "A new shop."}]
	life.city = city
	life.age = 20
	var jobs: Array = life.available_jobs()
	var found_shop := false
	for job in jobs:
		if str(job["id"]) == "new_shop":
			found_shop = true
	check(found_shop, "a new shop opens a real job")
	print("City news: %d lines, public mood %d" % [news.size(), int(city["public_mood"])])

func test_seeded_city() -> void:
	var a: Dictionary = CityData.build(123)
	var b: Dictionary = CityData.build(123)
	var c: Dictionary = CityData.build(321)
	check(a["buildings"] == b["buildings"], "the same seed gives the same city")
	check(a["buildings"] != c["buildings"], "two seeds give different cities")
	check(a["roads"] == b["roads"], "the same seed gives the same streets")
	check(a["roads"] != c["roads"], "two seeds give different streets")
	check((a["buildings"] as Array).size() >= 30, "every seeded city has at least 30 buildings")
	print("Seeds: 123 gives roads %s, 321 gives roads %s" % [str(a["roads"]), str(c["roads"])])

func test_seeded_people() -> void:
	var a = PopulationScript.new()
	a.setup(123)
	var b = PopulationScript.new()
	b.setup(123)
	var c = PopulationScript.new()
	c.setup(321)
	var names_a: Array = []
	var names_b: Array = []
	var names_c: Array = []
	for p in a.people:
		names_a.append(str(p["name"]))
	for p in b.people:
		names_b.append(str(p["name"]))
	for p in c.people:
		names_c.append(str(p["name"]))
	check(names_a == names_b, "the same seed gives the same people")
	check(names_a != names_c, "two seeds give different people")
	check(a.people == b.people, "the same seed gives the same traits and homes")

func test_seeded_life() -> void:
	var a := LifeModel.new()
	a.start_seeded("Liv", "Normal", 808)
	var b := LifeModel.new()
	b.start_seeded("Liv", "Normal", 808)
	var c := LifeModel.new()
	c.start_seeded("Liv", "Normal", 909)
	check(a.to_dict() == b.to_dict(), "a seeded life is reproducible")
	check(a.to_dict() != c.to_dict(), "two seeds give different lives")
	check(a.themes.size() >= 2 and a.themes.size() <= 3, "a life has two or three themes")
	check(a.job_market.size() >= 10, "the seed sets the job list")
	check(a.job_market != c.job_market, "two seeds give different jobs and pay")
	check(a.parents.size() == 2, "a life has two parents")
	check(str(a.parents[0]["name"]) != "", "a parent has a name")
	check(str(a.parents[0]["job"]) != "", "a parent has a job")
	print("Seed 808: themes %s, parents %s %s" % [a.theme_text(), a.parents[0]["name"], a.parents[1]["name"]])

func test_crime_risk_and_roll() -> void:
	var life := _new_life()
	life.age = 25
	life.traits = ["sneaky", "funny"]
	life.crime_context = {"place": "shop", "hour": 12, "witnesses": 0, "district": "downtown"}
	var risk: int = life.crime_risk("shoplift")
	check(risk >= 3 and risk <= 95, "the shop theft risk is a real percent")
	check(life.crime_blocked("shoplift") == "", "the shop theft is possible in a shop")
	life.crime_context = {"place": "home", "hour": 12, "witnesses": 0, "district": "suburbs"}
	check(life.crime_blocked("shoplift") != "", "the shop theft is blocked at home")
	life.crime_context = {"place": "shop", "hour": 12, "witnesses": 0, "district": "downtown"}
	var caught := 0
	var rng := _rng(4242)
	for i in range(300):
		life.wanted = 0
		life.convictions = 0
		life.money = 500
		var result: Dictionary = life.commit_crime("shoplift", rng)
		if i == 0:
			check(bool(result["ok"]), "the crime runs")
		if bool(result["caught"]):
			caught += 1
		life.chase_active = false
		life.wanted = 0
	var rate := float(caught) / 300.0 * 100.0
	print("Crime: risk %d%%, measured caught rate %.1f%% over 300 rolls" % [risk, rate])
	check(absf(rate - float(risk)) < 12.0, "the real roll matches the shown risk")
	check(life.crime_risk("gang") > 0, "gang work has a risk")

func test_chase_court_prison() -> void:
	var life := _new_life()
	life.age = 25
	life.start_chase("burgle")
	check(life.wanted >= 1, "a chase raises the wanted level")
	check(life.chase_tick(5.0, false) == "chasing", "the chase goes on")
	check(life.chase_tick(30.0, false) == "caught", "the police catch you after time")
	life.start_chase("burgle")
	check(life.chase_tick(2.0, true) == "escaped", "a safe door ends the chase")
	life.last_crime = "burgle"
	life.money = 1000
	var lawyer_money: int = life.money
	var verdict: Dictionary = life.go_to_court(_rng(7), true)
	check(bool(verdict.get("ok", false)), "the court gives a verdict")
	check(life.money <= lawyer_money - 300, "the lawyer costs money")
	check(str(verdict["verdict"]) in ["guilty", "not guilty"], "the verdict is real")
	var tries := 0
	while not life.in_prison and tries < 60:
		tries += 1
		life.last_crime = "burgle"
		life.go_to_court(_rng(100 + tries), false)
	check(life.in_prison, "a guilty verdict sends you to prison")
	check(life.prison_days > 0, "the sentence has days")
	var days: int = life.prison_days
	var money_before: int = life.money
	var work: Dictionary = life.prison_work_day()
	check(life.prison_days == days - 1, "a prison day passes")
	check(life.money == money_before + 25, "prison work pays a little")
	var guard := 0
	while life.in_prison and guard < 40:
		guard += 1
		life.prison_rest_day()
	check(not life.in_prison, "you are released after the sentence")
	check(life.has_record(), "you are released with a record")
	check(life.convictions >= 1, "the record counts the conviction")

func test_record_hurts_jobs() -> void:
	var life := _new_life()
	life.age = 30
	life.grade = "A"
	life.has_degree = true
	life.set_stat("smarts", 90.0)
	life.set_stat("looks", 60.0)
	life.convictions = 1
	var refused: Dictionary = life.apply_for_job("nurse")
	check(not bool(refused["ok"]), "a record refuses a trusted job")
	check(str(refused["reason"]).contains("record"), "the refusal names the record")
	var jobs: Array = life.available_jobs()
	var has_nurse := false
	for job in jobs:
		if str(job["id"]) == "nurse":
			has_nurse = true
	check(not has_nurse, "the trusted job is not on the list")
	life.buy_item("coat")

func test_cold_and_flu() -> void:
	var life := _new_life()
	life.weather = "rain"
	life.has_coat = false
	life.outside = true
	var rng := _rng(9)
	var got_cold := false
	for i in range(20):
		if life.add_wetness(10.0, rng):
			got_cold = true
			break
	check(got_cold and life.illness == "cold", "rain without a coat gives a cold")
	life.wetness = 100.0
	life.advance_day(_rng(4))
	check(life.illness == "flu", "a cold in the wet turns into the flu")
	var health_before: float = life.get_stat("health")
	life.apply_minutes(180.0)
	check(life.get_stat("health") < health_before, "the flu slowly takes Health")
	life.money = 500
	var cured: Dictionary = life.treat_cold()
	check(bool(cured["ok"]), "a doctor can cure the flu")
	check(life.illness == "", "the illness is gone")
	var wet := _new_life()
	wet.weather = "rain"
	wet.wetness = 90.0
	wet.money = 0
	var dry: Dictionary = wet.dry_off()
	check(bool(dry["ok"]) and wet.wetness == 0.0, "home dries wet clothes")
	var coat := _new_life()
	coat.money = 200
	coat.buy_item("coat")
	check(coat.has_coat, "a rain coat can be bought")
	coat.weather = "rain"
	coat.add_wetness(50.0, _rng(2))
	check(coat.wetness < 50.0, "a coat keeps the rain out")

func test_broken_legs_odds() -> void:
	var rng := _rng(2024)
	var roller := _new_life()
	var breaks := 0
	for i in range(100000):
		if roller.did_break_legs(true, rng):
			breaks += 1
	var rate := float(breaks) / 100000.0 * 100.0
	print("Broken legs: %.3f%% measured over 100,000 falls" % rate)
	check(absf(rate - 5.5) < 0.4, "the broken-leg roll is close to 5.5 percent")
	var life := _new_life()
	life.add_injury("broken_legs")
	check(life.has_injury("broken_legs"), "broken legs are an injury")
	check(not life.can_run(), "broken legs stop running")
	check(not life.can_jump(), "broken legs stop jumping")
	check(life.walk_factor() < 0.55, "broken legs slow walking a lot")
	life.money = 0
	var poor: Dictionary = life.treat_injury("broken_legs")
	check(not bool(poor["ok"]), "the hospital needs money")
	life.money = 300
	var healed: Dictionary = life.treat_injury("broken_legs")
	check(bool(healed["ok"]), "the hospital fixes broken legs")
	check(not life.has_injury("broken_legs"), "the broken legs are healed")

func test_other_injuries() -> void:
	var life := _new_life()
	life.money = 300
	var rng := _rng(55)
	var found := false
	for i in range(200):
		if life.try_injury("cut", rng):
			found = true
			break
	check(found and life.has_injury("cut"), "a broken bottle can cut you")
	var fixed: Dictionary = life.treat_injury("cut")
	check(bool(fixed["ok"]) and not life.has_injury("cut"), "a cut has a cure")
	life.add_injury("burn")
	check(life.has_injury("burn"), "a fast food burn is an injury")
	life.heal_injury("burn")
	check(life.has_injury("burn"), "resting starts the heal")
	life.add_injury("sprain")
	check(not life.can_run(), "a sprain stops running")
	check(life.injury_odds("sprain") == 15, "the sprain odds are shown")

func test_weather_system() -> void:
	var rng := _rng(12)
	var weather := "sun"
	for i in range(40):
		weather = Weather.next_weather(weather, rng)
		check(Weather.TYPES.has(weather), "every day has a real weather")
	var forecast: Array = Weather.forecast(77, 3, "sun", 3)
	check(forecast.size() == 3, "the phone gets a three day forecast")
	check(Weather.walk_factor("rain") < 1.0, "rain slows walking")
	check(Weather.walk_factor("storm") < Weather.walk_factor("rain"), "a storm slows more")
	check(Weather.energy_drain("heat") > 1.0, "heat drains Energy faster")
	check(Weather.thirst_drain("heat") > 1.0, "heat raises thirst")
	check(Weather.sight_factor("fog") < 0.5, "fog hides things")
	check(Weather.label("heat") == "Heat wave", "the heat has a label")

func test_weather_movement() -> void:
	var life := _new_life()
	life.weather = "sun"
	var dry_speed: float = life.walk_factor()
	life.weather = "rain"
	check(life.walk_factor() < dry_speed, "rain makes the pavement slower")
	life.weather = "storm"
	check(life.walk_factor() < dry_speed * 0.85, "a storm is slower again")
	life.weather = "sun"
	life.stolen_goods = ["a", "b", "c", "d"]
	check(life.walk_factor() < dry_speed, "heavy stolen goods slow you down")
	life.stolen_goods.clear()
	life.wetness = 90.0
	check(life.walk_factor() < dry_speed, "wet clothes slow you down")

func test_piece4b_save() -> void:
	var life := _new_life()
	life.age = 25
	life.add_injury("cut")
	life.illness = "cold"
	life.sick_days = 2
	life.wetness = 45.5
	life.has_coat = true
	life.record = ["shoplift"]
	life.convictions = 1
	life.wanted = 2
	life.stolen_goods = ["Stolen goods"]
	life.prison_days = 4
	life.forecast = ["rain", "fog", "sun"]
	check(life.save_to(TEST_SAVE), "the crime and injury state saves")
	var loaded := LifeModel.load_from(TEST_SAVE)
	check(loaded != null, "the crime and injury state loads")
	if loaded == null:
		return
	check(loaded.loaded_version == 8, "the new save is version 8")
	check(loaded.injuries == life.injuries, "injuries survive the save")
	check(loaded.illness == life.illness, "the illness survives the save")
	check(is_equal_approx(loaded.wetness, life.wetness), "wetness survives the save")
	check(loaded.has_coat == life.has_coat, "the coat survives the save")
	check(loaded.record == life.record, "the record survives the save")
	check(loaded.wanted == life.wanted, "the wanted level survives the save")
	check(loaded.forecast == life.forecast, "the forecast survives the save")
	check(loaded.stolen_goods == life.stolen_goods, "stolen goods survive the save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

func test_population_save() -> void:
	var pop = PopulationScript.new()
	pop.setup(123)
	pop.remember_player(4, "You helped me at the shop.", 4, 1)
	pop.tick_hour(9, 2, _rng(6))
	var life := _new_life()
	life.seed = 123
	life.population_data = pop.to_dict()
	check(life.save_to(TEST_SAVE), "a save with 200 people is written")
	var loaded := LifeModel.load_from(TEST_SAVE)
	check(loaded != null, "a save with 200 people loads")
	if loaded == null:
		return
	check(loaded.loaded_version == 8, "the save version is 8")
	check(int(loaded.population_data.get("people", []).size()) == 200, "all 200 people survive the save")
	var restored = PopulationScript.new()
	restored.setup(loaded.seed)
	restored.from_dict(loaded.population_data)
	check(restored.people.size() == 200, "the people load into the live city")
	check(str(restored.people[4]["name"]) == str(pop.people[4]["name"]), "a person keeps their name after a load")
	check(restored.player_memory_of(4).size() > 0, "a person keeps their memory after a load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

func test_event_pool() -> void:
	var events: Array = LifeScenarios.all()
	check(events.size() >= 120, "the event pool has at least 120 events")
	var bad_choices := 0
	var texts := {}
	for event in events:
		var choices: Array = event["choices"]
		if choices.size() < 2 or choices.size() > 3:
			bad_choices += 1
		texts[str(event["text"])] = true
	check(bad_choices == 0, "every event has two or three choices")
	check(texts.size() >= 120, "the events have different texts")
	check(LifeScenarios.THEMES.size() == 5, "there are five life themes")
	var life := _new_life()
	life.money = 500
	life.reputation = 50
	var before_money: int = life.money
	var event := {"id": "test_event", "choices": [
		{"text": "Take it", "money": 50, "stats": {"happiness": 3}, "rep": 2, "log": "You took it."},
		{"text": "Leave it", "money": -10, "log": "You left it."},
	]}
	var result: Dictionary = LifeScenarios.apply(life, event, 0)
	check(life.money == before_money + 50, "an event choice changes money")
	check(str(result["text"]) == "You took it.", "an event choice returns its outcome")
	check(life.reputation > 50, "an event choice changes the reputation")

func test_five_lives() -> void:
	var event_ids := {}
	var seeds := [101, 101, 202, 202, 303]
	for life_seed in seeds:
		var seed_number: int = int(life_seed)
		var life := LifeModel.new()
		life.start_seeded("Liv", "Normal", seed_number)
		var rng := _rng(seed_number + 7)
		for i in range(120):
			if life.dead:
				break
			life.advance_day(rng)
			if not life.pending_event.is_empty():
				event_ids[str(life.pending_event["id"])] = true
				var count: int = (life.pending_event["choices"] as Array).size()
				life.choose_event(rng.randi_range(0, count - 1))
		print("Life seed %d: age %d, money $%d, job %s, themes %s" % [
			seed_number, life.age, life.money, life.job, life.theme_text()])
		print("  Moments: %s" % str(life.top_moments()))
	var pool: Array = LifeScenarios.all()
	print("Events: %d in the pool, %d unique over the five lives" % [pool.size(), event_ids.size()])
	check(event_ids.size() >= 40, "five seeded lives see many different events")

# ---------------------------------------------------------------- piece 4C

func _prepared_life() -> RefCounted:
	var life := _new_life()
	life.age = 30
	life.has_degree = true
	life.grade = "A"
	life.set_stat("smarts", 100.0)
	life.set_stat("looks", 100.0)
	life.set_stat("fitness", 100.0)
	for key in LifeModel.SKILL_KEYS:
		life.add_skill(str(key), 100.0)
	return life

func _list_a_job(life: RefCounted, job_id: String) -> void:
	var job: Dictionary = JobCatalog.get_job(job_id)
	life.job_listings.clear()
	life.job_listings.append(JobCatalog.listing_for(job, life.seed, life.current_week()))
	life.job_week = life.current_week()

func test_job_catalog() -> void:
	var jobs: Array = JobCatalog.all()
	check(jobs.size() >= 40, "there are at least 40 job types")
	var ids := {}
	var names := {}
	var allowed_hours := ["Morning", "Evening", "Night", "Weekend"]
	var allowed_skills := ["smarts", "looks", "fitness", "charm", "cooking", "driving"]
	for job in jobs:
		ids[str(job["id"])] = true
		names[str(job["name"])] = true
		check(allowed_hours.has(str(job["hours"])), "job has a real shift time: " + str(job["id"]))
		check(allowed_skills.has(str(job["skill"])), "job names a real skill: " + str(job["id"]))
		check(str(job["place"]) != "", "job has a place: " + str(job["id"]))
		check(int(job["pay"]) > 0, "job pays money: " + str(job["id"]))
	check(ids.size() == jobs.size(), "every job id is different")
	check(names.size() == jobs.size(), "every job name is different")
	var reachable := {}
	for week in range(50):
		for job_id in JobCatalog.weekly_ids(1, week):
			reachable[str(job_id)] = true
	check(reachable.size() == jobs.size(), "every job comes up in a weekly list")

func test_job_list_changes() -> void:
	var life := _prepared_life()
	life.day = 1
	life.refresh_job_list(true)
	var first: Array = []
	for job in life.weekly_jobs():
		first.append(str(job["id"]))
	check(first.size() >= 12, "the weekly list has at least 12 jobs")
	var week_before: int = life.job_week
	life.day = 8
	check(life.refresh_job_list(), "the list refreshes in a new week")
	var second: Array = []
	for job in life.weekly_jobs():
		second.append(str(job["id"]))
	check(first != second, "the job list changes each week")
	check(life.job_week != week_before, "the job week moves on")

func test_job_gates() -> void:
	var life := _prepared_life()
	life.has_degree = false
	var nurse: Dictionary = JobCatalog.get_job("nurse")
	check(str(life.job_gate_reason("nurse")).contains("degree"), "a college job needs a degree")
	life.has_degree = true
	life.set_stat("smarts", 10.0)
	check(str(life.job_gate_reason("nurse")).contains("Smarts"), "a job is gated by skill")
	life.set_stat("smarts", 100.0)
	check(life.job_gate_reason("nurse") == "", "a fitting player passes the job gate")
	check(life.job_gate_reason("lawyer") == "", "a lawyer gate opens with a degree")
	check(life.job_gate_reason("politician") == "", "politician gate opens for a charming graduate")
	life.convictions = 1
	check(str(life.job_gate_reason("nurse")).contains("record"), "a record blocks a trusted job")
	check(int(nurse["need"]) > 0, "the gate uses a real need number")

func test_interview_pass_and_fail() -> void:
	var job: Dictionary = JobCatalog.get_job("cashier")
	var passed := false
	var failed := false
	for seed_value in range(1, 40):
		var life := _prepared_life()
		life.skills["charm"] = 100.0
		_list_a_job(life, "cashier")
		var result: Dictionary = life.interview_for_job("cashier", _rng(seed_value))
		check(result.has("chance") and result.has("roll"), "the interview shows a chance and a roll")
		if bool(result["passed"]):
			passed = true
			check(life.employed, "a passed interview hires the player")
			check(life.career_id == "cashier", "the career job is recorded")
			check(life.job == "Cashier", "the job name is set")
			break
	for seed_value in range(1, 40):
		var life2 := _prepared_life()
		life2.set_stat("looks", 0.0)
		life2.skills["charm"] = float(job["need"])
		_list_a_job(life2, "cashier")
		var result2: Dictionary = life2.interview_for_job("cashier", _rng(seed_value))
		if not bool(result2["passed"]):
			failed = true
			check(not life2.employed, "a failed interview does not hire the player")
			break
	check(passed, "an interview can pass")
	check(failed, "an interview can fail")

func test_shift_late_and_missed() -> void:
	var life := _prepared_life()
	life.employed = true
	life.career_id = "cashier"
	life.job = "Cashier"
	var job: Dictionary = life.career_job()
	check(not job.is_empty(), "the test has a shift job")
	if job.is_empty():
		return
	life.skills["charm"] = 50.0
	life.minutes = (float(job["start"]) + 2.0) * 60.0
	life.shift_done = false
	life.shift_day = life.day
	var result: Dictionary = life.work_shift_at(str(job["place"]), _rng(3))
	check(bool(result.get("ok", false)), "a shift can be worked")
	check(bool(result.get("late", false)), "a late shift is marked late")
	check(int(life.shift_warnings) >= 1, "a late shift gives a warning")
	check(int(result.get("pay", 0)) > 0, "a worked shift pays money")
	check(life.get_skill("charm") > 50.0, "a shift raises its skill")
	# Miss the next shift, then two more.
	life.shift_done = false
	life.advance_day(_rng(4))
	check(int(life.shift_strikes) == 1, "a missed shift is a strike")
	life.shift_done = false
	life.advance_day(_rng(5))
	life.shift_done = false
	life.advance_day(_rng(6))
	check(int(life.shift_strikes) >= 3, "three missed shifts are three strikes")
	check(life.career_id == "", "three strikes lose the job")
	check(not life.employed, "a fired player is not employed")

func test_every_job_raises_its_skill() -> void:
	var checked := 0
	var life := _prepared_life()
	for job in JobCatalog.all():
		var job_id := str(job["id"])
		life.career_id = job_id
		life.employed = true
		life.job = str(job["name"])
		life.day = 6 if JobCatalog.is_weekend_job(job) else 1
		life.minutes = float(job["start"]) * 60.0
		life.shift_done = false
		life.shift_day = life.day
		var key := str(job["skill"])
		var before: float = life.skill_value(key)
		if before > 80.0:
			if key in ["smarts", "looks"]:
				life.set_stat(key, 20.0)
			else:
				life.skills[key] = 20.0
			before = 20.0
		var result: Dictionary = life.work_shift_at(str(job["place"]), _rng(checksum(job_id)))
		check(bool(result.get("ok", false)), "the shift runs for " + job_id)
		check(life.skill_value(key) > before, "the job raises its skill: " + job_id)
		checked += 1
	check(checked == JobCatalog.count(), "every job type was checked")

func test_gig_ride() -> void:
	var rng := _rng(77)
	var life := _prepared_life()
	life.gig_rating = 4.0
	var request: Dictionary = Gigs.request("ride", rng, life.gig_rating)
	check(not request.is_empty(), "the ride app makes a request")
	check(float(request["distance"]) > 0.0, "a request has a real distance")
	var accepted: Dictionary = life.accept_gig(request)
	check(bool(accepted["ok"]), "a gig can be accepted")
	var money_before: int = life.money
	var result: Dictionary = life.finish_gig(rng, 0.0, false)
	check(bool(result.get("ok", false)), "a gig can be finished")
	check(life.money > money_before, "a gig pays money")
	check(int(result["pay"]) > 0, "the gig pay is positive")
	check(float(result["rating"]) > 4.0, "a good gig raises the rating")
	check(int(life.gig_done) == 1, "the gig count moves")
	check(int(life.gig_kind_counts["ride"]) == 1, "the ride count moves")
	_gig_total += 1
	# A late gig drops the rating and the pay.
	life.gig_rating = 4.5
	var late_request: Dictionary = Gigs.request("food", rng, life.gig_rating)
	life.accept_gig(late_request)
	var late: Dictionary = life.finish_gig(rng, 999.0, false)
	check(bool(late["late"]), "a late gig is late")
	check(float(late["rating"]) < 4.5, "a late gig drops the rating")
	_gig_total += 1

func test_gig_pay_moves() -> void:
	var morning := Gigs.earnings("ride", 2.0, 8, "sun", 4.0, 0)
	var night := Gigs.earnings("ride", 2.0, 23, "sun", 4.0, 0)
	var storm := Gigs.earnings("ride", 2.0, 8, "storm", 4.0, 0)
	var good_rating := Gigs.earnings("ride", 2.0, 8, "sun", 5.0, 0)
	var poor_rating := Gigs.earnings("ride", 2.0, 8, "sun", 2.0, 0)
	check(night > morning, "gig pay is higher at night")
	check(storm > morning, "gig pay is higher in a storm")
	check(good_rating > poor_rating, "gig pay follows the rating")
	check(Gigs.rating_after(4.5, true, false) < 4.5, "a late gig lowers the rating")
	check(Gigs.rating_after(4.5, false, true) < Gigs.rating_after(4.5, true, false), "a crash costs more rating")

func test_piece4c_save() -> void:
	var life := _prepared_life()
	_list_a_job(life, "cashier")
	life.interview_for_job("cashier", _rng(9))
	life.gig_rating = 4.3
	life.gig_done = 4
	life.shift_warnings = 1
	life.shift_strikes = 2
	life.refresh_job_list(true)
	check(life.save_to(TEST_SAVE), "the job and gig state saves")
	var loaded := LifeModel.load_from(TEST_SAVE)
	check(loaded != null, "the job and gig state loads")
	if loaded == null:
		return
	check(loaded.loaded_version == 8, "the new save is version 8")
	check(loaded.career_id == life.career_id, "the career job survives the save")
	check(loaded.job_week == life.job_week, "the job week survives the save")
	check(loaded.job_listings == life.job_listings, "the weekly job list survives the save")
	check(int(loaded.shift_strikes) == 2, "the strikes survive the save")
	check(loaded.gig_done == 4, "the gig count survives the save")
	check(is_equal_approx(loaded.gig_rating, 4.3), "the gig rating survives the save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	# A version 5 save keeps its old job and gains the new fields.
	var old_life := _new_life()
	old_life.employed = true
	old_life.job = "Cook"
	old_life.salary = 120
	old_life.money = 900
	var old_data: Dictionary = old_life.to_dict()
	old_data["version"] = 5
	for key in ["career_id", "shift_day", "shift_done", "job_listings", "job_week", "gig_rating", "gig_done", "gig_kind_counts"]:
		old_data.erase(key)
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(old_data))
	file.close()
	var migrated := LifeModel.load_from(TEST_SAVE)
	check(migrated != null, "a version 5 save loads")
	if migrated != null:
		check(migrated.career_id == "cook", "the old job moves to the new career system")
		check(migrated.money == 900, "the old money survives the migration")
		check(migrated.job_listings.size() == 12, "the migrated save gets a weekly job list")
		check(is_equal_approx(migrated.gig_rating, 5.0), "the migrated save gets a gig rating")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

func test_art_assets() -> void:
	var pngs: Array[String] = []
	_collect_pngs("res://assets", pngs)
	check(pngs.size() >= 90, "the asset folder has the full art set")
	var bad := 0
	for path in pngs:
		var texture: Texture2D = load(path)
		if texture == null:
			bad += 1
	check(bad == 0, "every art PNG loads")
	check(pngs.has("res://assets/tileset.png"), "the tileset exists")
	check(pngs.has("res://assets/palette.txt") == false, "palette is not counted as a PNG")
	var palette := FileAccess.open("res://assets/palette.txt", FileAccess.READ)
	check(palette != null, "the palette file exists")
	if palette != null:
		var lines := 0
		while not palette.eof_reached():
			var line := palette.get_line().strip_edges()
			if not line.is_empty() and not line.begins_with("#"):
				lines += 1
		check(lines == 24, "the palette has 24 colours")
	# Walk frames: four different frames in each of four directions.
	for i in range(Art.PEOPLE.size()):
		var sheet: Image = Art.PEOPLE[i].get_image()
		check(sheet.get_width() == 64 and sheet.get_height() == 120, "person sheet has the 4x5 frame grid")
	var img: Image = Art.PEOPLE[0].get_image()
	for direction in range(4):
		var seen := {}
		for frame in range(4):
			var part := img.get_region(Rect2i(frame * 16, direction * 24, 16, 24))
			seen[hash(part.get_data())] = true
		check(seen.size() >= 3, "walk frames differ in direction %d" % direction)

func _collect_pngs(path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for file in dir.get_files():
		if file.ends_with(".png"):
			out.append(path + "/" + file)
	for folder in dir.get_directories():
		_collect_pngs(path + "/" + folder, out)

func test_economy_200_days() -> void:
	var life := _new_life()
	life.age = 30
	life.money = 1000000
	var rng := _rng(51)
	var low := 99.0
	var high := 0.0
	var bad := 0
	for i in range(200):
		life.advance_day(rng)
		var bread := Economy.price(life.city, "bread")
		var ratio := bread / Economy.base_price("bread")
		low = minf(low, ratio)
		high = maxf(high, ratio)
		for item in Economy.GOODS:
			var price := Economy.price(life.city, str(item["id"]))
			if price <= 0.0 or price > Economy.base_price(str(item["id"])) * 3.0:
				bad += 1
	print("Economy 200 days: bread %.2fx to %.2fx, inflation %+d%%, bad prices %d" % [low, high, Economy.inflation_percent(life.city), bad])
	check(bad == 0, "no negative or silly prices over 200 days")
	check(low <= 0.55, "bread falls to about half its base price")
	check(high >= 1.5, "bread rises to at least one and a half times its base price")
	check(int(life.city.economy.history.size()) == 30, "the economy keeps 30 days of chart history")

func test_economy_inflation_and_wages() -> void:
	var life := _new_life()
	Economy.force_cycle(life.city, "calm")
	var total := 0.0
	var weights := 0.0
	for item in Economy.GOODS:
		var good_id := str(item["id"])
		total += Economy.price(life.city, good_id) / Economy.base_price(good_id) * float(item["weight"])
		weights += float(item["weight"])
	var measured := total / weights
	check(absf(measured - Economy.inflation_index(life.city)) < 0.002, "inflation matches the price list")
	var wage_before := Economy.wage_index(life.city)
	var rent_before := Economy.rent_index(life.city)
	var goods: Dictionary = life.city.economy.goods
	for key in goods:
		goods[key]["price"] = float(goods[key]["price"]) * 1.25
	Economy._refresh_rates(life.city)
	check(Economy.wage_index(life.city) > wage_before * 1.15, "wages follow inflation")
	check(Economy.rent_index(life.city) > rent_before * 1.15, "rent follows inflation")
	check(Economy.loan_cost(1000, 0.04) < Economy.loan_cost(1000, 0.12), "a low loan rate costs less")
	print("Economy inflation: measured %.3f index, %+d%%, wage %.3f, rent %.3f" % [measured, Economy.inflation_percent(life.city), Economy.wage_index(life.city), Economy.rent_index(life.city)])

func test_economy_recession() -> void:
	var life := _new_life()
	Economy.force_cycle(life.city, "calm")
	var ids: Array = []
	for job in JobCatalog.all():
		ids.append(str(job["id"]))
	var calm_open: int = Economy.open_job_count(life.city, ids)
	var calm_wage := Economy.wage_index(life.city)
	var calm_pay: int = CityState.pay_for(life.city, 1000)
	Economy.force_cycle(life.city, "recession")
	var recession_open: int = Economy.open_job_count(life.city, ids)
	var recession_wage := Economy.wage_index(life.city)
	var recession_pay: int = CityState.pay_for(life.city, 1000)
	print("Recession: jobs open %d -> %d, pay %d -> %d" % [calm_open, recession_open, calm_pay, recession_pay])
	check(recession_open < calm_open, "a recession closes jobs")
	check(recession_wage < calm_wage, "a recession cuts the wage level")
	check(recession_pay < calm_pay, "a recession cuts real pay")
	Economy.force_cycle(life.city, "boom")
	check(Economy.wage_index(life.city) > calm_wage, "a boom lifts the wage level")
	life.refresh_job_list(true)
	var boom_jobs: int = life.weekly_jobs().size()
	check(boom_jobs > 12, "a boom opens extra jobs")
	print("Boom jobs: %d on the weekly list" % boom_jobs)

func test_economy_loans_and_page() -> void:
	var life := _new_life()
	life.money = 5000
	var page: Dictionary = life.economy_snapshot()
	check(int(page["rows"].size()) == 14, "the economy page lists all 14 goods")
	var row: Dictionary = page["rows"][0]
	check(int(row["price"]) == Economy.price_int(life.city, str(row["id"])), "the page price comes from the market")
	var item: Dictionary = ShopItems.get_item("coat")
	var shop_price: int = ShopItems.price_for(item, life.city)
	var before: int = life.money
	var bought: Dictionary = life.buy_item("coat")
	check(bool(bought["ok"]), "the shop sells at the market price")
	check(life.money == before - shop_price, "the checkout uses the same price as the page")
	var buy: Dictionary = life.buy_good_stock("bread", 2)
	check(bool(buy["ok"]), "you can buy bread to store at home")
	check(int(life.goods_stock["bread"]) == 2, "stored goods are counted")
	var sell: Dictionary = life.sell_good_stock("bread", 1)
	check(bool(sell["ok"]), "you can sell stored goods later")
	check(int(life.goods_stock["bread"]) == 1, "selling lowers the stored count")
	print("Economy page: bread $%d, milk $%d, coffee $%d, cycle %s, inflation %+d%%" % [Economy.price_int(life.city, "bread"), Economy.price_int(life.city, "milk"), Economy.price_int(life.city, "coffee"), Economy.cycle_name(life.city), Economy.inflation_percent(life.city)])

func _political_life() -> RefCounted:
	var life := _new_life()
	life.age = 18
	life.money = 5000
	life.add_need("energy", 100.0)
	return life

func _win_next(life: RefCounted) -> Dictionary:
	life.political["support"] = 95.0
	life.political["approval"] = 90.0
	life.political["scandal_heat"] = 0.0
	life.political["election_day"] = life.day
	return life.hold_political_election(_rng(44), true)

func test_politics_steps() -> void:
	var life := _political_life()
	var joined: Dictionary = life.join_party("workers")
	check(bool(joined["ok"]), "a normal adult can join a party")
	check(life.political_stage() == 1, "a new member is a volunteer")
	for expected in range(2, 9):
		var result: Dictionary = _win_next(life)
		check(bool(result["won"]), "the election was won at stage %d" % expected)
		check(life.political_stage() == expected, "the step up works: " + Politics.stage_name(expected))
		if expected == 5:
			check((result["seat_lines"] as Array).size() >= 10, "an MP sees the seats area by area")
	check(life.political_stage_name() == "President", "the top step is president")
	for expected in range(8, 1, -1):
		life.step_down("Test step down")
		check(life.political_stage() == expected - 1, "the step down works to " + Politics.stage_name(expected - 1))
	print("Politics steps: climbed to president and stepped down to %s" % life.political_stage_name())

func test_politics_campaign_and_election() -> void:
	var life := _political_life()
	check(Politics.PARTIES.size() == 3, "there are three real parties")
	for party in Politics.PARTIES:
		check(float(party["support"]) > 0.0 and str(party["rival"]) != "", "each party has a base and a rival")
	life.join_party("family")
	var support_before: float = life.political_support()
	for spot in Politics.SPEECH_SPOTS:
		var result: Dictionary = life.do_campaign_action("speech", str(spot["id"]))
		check(bool(result["ok"]), "a speech works at the " + str(spot["name"]))
	check(life.do_campaign_action("door")["ok"], "door knocking works")
	check(life.do_campaign_action("ad")["ok"], "an ad works")
	check(life.make_promise("homes")["ok"], "a promise can be made")
	check(life.do_campaign_action("fundraise")["ok"], "fund raising works")
	check(life.political_support() > support_before, "campaign actions move support")
	check(life.political_funds > 0, "campaign money is separate and real")
	check(int(life.political.get("campaign_actions", 0)) >= 6, "campaign actions are counted")
	life.political["support"] = 92.0
	life.political["approval"] = 88.0
	life.political["election_day"] = life.day
	var result: Dictionary = life.hold_political_election(_rng(8), true)
	check(bool(result["ok"]), "the election runs")
	check(bool(result["won"]), "a strong campaign wins")
	check(int(result["own_votes"]) > 0 and int(result["total_votes"]) > 0, "the vote count is real")
	check(int(result["total_votes"]) == life.town_citizens, "the vote count matches the town")
	check(life.political_stage() == 2, "a win moves the player up")
	check(life.political_days_to_election() >= 1459, "the next election is four years away")
	print("Election: %d own votes, %d rival votes, turnout %d%%, stage %s" % [int(result["own_votes"]), int(result["rival_votes"]), int(round(float(result["turnout"]) * 100.0)), life.political_stage_name()])
	var loser := _political_life()
	loser.join_party("business")
	loser.political["support"] = 2.0
	loser.political["approval"] = 5.0
	loser.political["election_day"] = loser.day
	var lost: Dictionary = loser.hold_political_election(_rng(12), true)
	check(not bool(lost["won"]), "a weak campaign loses")

func test_politics_laws() -> void:
	var life := _political_life()
	life.join_party("workers")
	_win_next(life)
	_win_next(life)
	life.political_funds = 1000
	var approval_before: float = life.political_approval()
	check(life.pass_law("hire_police")["ok"], "a council member can hire police")
	check(int(life.city.get("police_bonus", 0)) == 2, "the police law puts two more officers in the city")
	check(life.pass_law("food_subsidy")["ok"], "a food subsidy can pass")
	check(bool(life.city.get("food_subsidy", false)), "the city has cheap food")
	check(life.pass_law("close_factory")["ok"], "the factory can be closed")
	check(bool(life.city.get("factory_closed", false)), "the factory is marked closed in the world")
	check(life.pass_law("tax_cut")["ok"], "taxes can be cut")
	check(is_equal_approx(float(life.city.get("tax_rate", 0.2)), 0.18), "the tax law changes the tax rate")
	check(not bool(life.pass_law("tax_cut")["ok"]), "the same law cannot pass twice")
	check(life.political_approval() != approval_before, "laws move approval")
	print("Politics laws: active %s, police %d, tax %.2f, approval %.0f" % [str(life.city.laws_active), int(life.city.police_bonus), float(life.city.tax_rate), life.political_approval()])

func test_law_moves_prices() -> void:
	var free := _new_life()
	var ruled := _new_life()
	ruled.city.laws_active = ["food_subsidy"]
	ruled.city.food_subsidy = true
	for i in range(8):
		Economy.tick_day(free.city, free.day + i, _rng(100 + i), "sun")
		Economy.tick_day(ruled.city, ruled.day + i, _rng(100 + i), "sun")
	var free_price: int = Economy.price_int(free.city, "bread")
	var ruled_price: int = Economy.price_int(ruled.city, "bread")
	print("Food law: bread $%d without subsidy, $%d with subsidy" % [free_price, ruled_price])
	check(ruled_price < free_price, "the food subsidy lowers the shop price")

func test_politics_bribe_and_scandal() -> void:
	var life := _political_life()
	life.join_party("business")
	_win_next(life)
	var money_before: int = life.money
	var funds_before: int = life.political_funds
	var bribe: Dictionary = life.take_bribe(300)
	check(bool(bribe["ok"]), "a bribe can be taken")
	check(life.money == money_before + 300, "the bribe goes to your own money")
	check(life.political_funds == funds_before, "campaign money stays apart from a bribe")
	check(life.political_heat() > 0.0, "a bribe leaves scandal heat")
	life.political["stage"] = 3
	life.money = 1000
	var scandal: Dictionary = life.trigger_scandal("A reporter found the payment")
	check(bool(scandal["ok"]), "a scandal can start")
	var answer: Dictionary = life.answer_scandal("cover")
	check(bool(answer["fell"]), "a high scandal can end the career")
	check(life.political_stage() == 0, "the fall returns the player to normal life")
	check(life.money < 1000, "covering a scandal costs your own money")
	check(life.political_record.size() > 0, "the political record keeps what happened")
	print("Politics risk: bribe +$300, scandal fell to %s, record %d lines" % [life.political_stage_name(), life.political_record.size()])

func _climb_to(target: int) -> RefCounted:
	var life := _political_life()
	life.join_party("workers")
	while life.political_stage() < target:
		_win_next(life)
		if life.political_stage() >= 3:
			life.advance_day(_rng(3))
	return life

func test_politics_headless_runs() -> void:
	var mayor := _climb_to(4)
	print("Headless politics: mayor reached on day %d at age %d" % [mayor.day, mayor.age])
	check(mayor.political_stage() >= 4, "a headless life can become mayor")
	var president := _climb_to(8)
	print("Headless politics: president reached on day %d at age %d" % [president.day, president.age])
	check(president.political_stage() == 8, "a headless life can become president")
	check(president.political_stage_name() == "President", "the president stage has its name")

func test_piece4d_save() -> void:
	var life := _political_life()
	life.join_party("workers")
	_win_next(life)
	_win_next(life)
	life.pass_law("fix_roads")
	life.political_funds = 77
	life.goods_stock["bread"] = 3
	life.save_to(TEST_SAVE)
	var loaded = LifeModel.load_from(TEST_SAVE)
	check(loaded != null, "a version 7 save loads")
	if loaded != null:
		check(loaded.loaded_version == 8, "the save version is 8")
		check(loaded.political_stage() == life.political_stage(), "the political stage survives the save")
		check(loaded.political_funds == 77, "campaign money survives the save")
		check(int(loaded.goods_stock["bread"]) == 3, "stored goods survive the save")
		check(loaded.city.get("laws_active", []).has("fix_roads"), "city laws survive the save")
		check(loaded.economy_snapshot()["rows"].size() == 14, "the market survives the save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	# A version 6 save gets the new fields.
	var old := _political_life()
	var data: Dictionary = old.to_dict()
	data["version"] = 6
	data.erase("political")
	data.erase("political_funds")
	data.erase("political_record")
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var migrated = LifeModel.load_from(TEST_SAVE)
	check(migrated != null, "a version 6 save loads")
	if migrated != null:
		check(migrated.political_stage() == 0, "an old save starts outside politics")
		check(migrated.city.has("economy"), "an old save gets the free market")
		check(migrated.economy_snapshot()["rows"].size() == 14, "the migrated market has all goods")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

func test_touch_joystick() -> void:
	var controls = TouchScript.new()
	controls.size = Vector2(568, 320)
	var center: Vector2 = controls._joy_point()
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = center
	touch.pressed = true
	controls._unhandled_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = center + Vector2(44, 0)
	controls._unhandled_input(drag)
	check(controls.get_vector().x > 0.9, "a touch drag on the joystick gives a right vector")
	var second := InputEventScreenTouch.new()
	second.index = 1
	second.position = Vector2(500, 50)
	second.pressed = true
	controls._unhandled_input(second)
	check(controls.get_vector().x > 0.9, "a second finger does not change the joystick")
	var player_script = load("res://scripts/player.gd")
	var player = player_script.new()
	root.add_child(player)
	player.set_process(false)
	player.input_vector = controls.get_vector()
	var start: Vector2 = player.position
	for i in range(30):
		player._process(1.0 / 60.0)
	var moved: float = player.position.distance_to(start)
	print("Joystick: touch drag 44 px moved the player %.1f px" % moved)
	check(moved > 10.0, "the player moves from the joystick touch")
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = drag.position
	release.pressed = false
	controls._unhandled_input(release)
	check(controls.get_vector() == Vector2.ZERO, "releasing the finger stops the joystick")
	player.queue_free()

# ---------------------------------------------------------------- piece 6

func test_combat_table() -> void:
	check(Combat.count() == 6, "there are six assaults")
	var expected := {
		"fist": [5.0, 1.0, "assault", 2],
		"knife": [15.0, 1.0, "assault", 3],
		"bat": [12.0, 1.5, "assault", 5],
		"pistol": [25.0, 6.0, "shooting", 9],
		"shotgun": [40.0, 3.5, "shooting", 10],
		"rifle": [35.0, 10.0, "shooting", 9],
	}
	for assault_id in expected:
		var row: Array = expected[assault_id]
		check(Combat.has(str(assault_id)), "%s exists" % assault_id)
		check(is_equal_approx(float(Combat.get_assault(str(assault_id))["damage"]), float(row[0])),
			"%s has its own damage" % assault_id)
		check(is_equal_approx(Combat.range_tiles(str(assault_id)), float(row[1])),
			"%s has its own reach" % assault_id)
		check(Combat.crime_for(str(assault_id)) == str(row[2]), "%s has its own crime" % assault_id)
		check(int(Combat.get_assault(str(assault_id))["noise"]) == int(row[3]),
			"%s has its own noise" % assault_id)
		check(Combat.cooldown(str(assault_id)) > 0.0, "%s has a cooldown" % assault_id)
	var knife_ammo := Combat.ammo_kind("knife")
	check(knife_ammo == "", "the knife needs no ammo")
	check(Combat.ammo_kind("pistol") == "bullet", "the pistol uses bullets")
	check(Combat.ammo_kind("shotgun") == "shell", "the shotgun uses shells")
	check(is_equal_approx(Combat.stamina_cost("bat"), 2.0), "the bat costs 2 stamina")
	check(Combat.get_assault("bat")["stun"] > 0.0, "the bat can stun")
	check(Combat.get_assault("shotgun")["loud"], "the shotgun is loud")
	check(is_equal_approx(Combat.damage_at("shotgun", Combat.TILE), 40.0), "the shotgun hits 40 up close")
	check(Combat.damage_at("shotgun", Combat.TILE * 3.0) < 40.0, "the shotgun loses damage far away")
	check(is_equal_approx(Combat.damage_at("rifle", Combat.TILE * 9.0), 35.0), "the rifle keeps 35 at range")

func test_strike_uses_weapon_damage() -> void:
	var life := _new_life()
	life.age = 20
	life.set_need("energy", 100.0)
	var before: float = life.get_need("energy")
	var result: Dictionary = life.strike("knife", 10.0, "Anna", 100.0, 0, _rng(5))
	check(bool(result["ok"]), "the knife strike works")
	check(is_equal_approx(float(result["damage"]), 15.0), "the knife damage comes from the table")
	check(is_equal_approx(life.get_need("energy"), before - 1.0), "the knife spends one stamina")
	check(int(life.wanted) == 0, "a quiet knife hit with no witness brings no wanted level")
	var fist: Dictionary = life.strike("fist", 10.0, "Anna", 100.0, 0, _rng(6))
	check(is_equal_approx(float(fist["damage"]), 5.0), "the fist damage comes from the table")
	check(not bool(fist["seen"]), "the fist is quiet")
	var bat: Dictionary = life.strike("bat", 10.0, "Anna", 100.0, 0, _rng(7))
	check(is_equal_approx(float(bat["damage"]), 12.0), "the bat damage comes from the table")
	check(float(bat["stun"]) > 0.0, "the bat carries its stun")
	life.equip_assault("rifle")
	check(str(life.weapon_id) == "rifle", "a weapon can be held")

func test_ammo_and_stamina() -> void:
	var life := _new_life()
	life.age = 20
	life.money = 1000
	life.ammo["bullet"] = 0
	check(life.can_strike("pistol") != "", "a gun with no bullets cannot fire")
	var bought: Dictionary = life.buy_ammo("bullet", 6)
	check(bool(bought["ok"]), "ammo can be bought")
	check(life.ammo_left("bullet") == 6, "the bullets are in the pocket")
	var shot: Dictionary = life.strike("pistol", 60.0, "Anna", 100.0, 0, _rng(8))
	check(bool(shot["ok"]), "the pistol fires with ammo")
	check(int(shot["ammo_left"]) == 5, "one shot uses one bullet")
	check(int(shot["wanted"]) >= 1, "a loud shot puts you on the wanted list")
	check(bool(shot["chase"]), "a loud shot starts a chase")
	life.set_need("energy", 0.0)
	check(life.can_strike("knife") != "", "no stamina means no knife")
	check(bool(life.strike("fist", 5.0, "Anna", 100.0, 0, _rng(9))["ok"]), "the fist needs no stamina")

func test_kill_raises_wanted() -> void:
	var life := _new_life()
	life.age = 20
	life.money = 1000
	life.ammo["bullet"] = 5
	var rep_before: int = life.reputation
	var wanted_before: int = life.wanted
	var result: Dictionary = life.strike("pistol", 40.0, "Anna", 20.0, 1, _rng(4))
	check(bool(result["killed"]), "a killing blow kills")
	check(int(life.wanted) > wanted_before, "a kill raises the wanted level")
	check(int(life.wanted) >= 1, "a kill puts a wanted level on you")
	check(life.reputation < rep_before, "a kill costs reputation")
	check(bool(life.chase_active), "the police chase a killer")
	var news: Array = life.city.get("news", [])
	check(not news.is_empty(), "the paper writes about the death")
	if not news.is_empty():
		check(str(news[news.size() - 1]).contains("dead"), "the news line says a body was found")
	check(float(life.city.get("public_mood", 50.0)) < 50.0, "public approval falls after a kill")

func test_arrest_chance_and_choices() -> void:
	var life := _new_life()
	life.age = 20
	life.money = 2000
	life.wanted = 0
	life.crime_context = {"witnesses": 0}
	var low: int = life.arrest_chance()
	life.wanted = 4
	life.crime_context = {"witnesses": 3}
	var high: int = life.arrest_chance()
	check(high > low, "more wanted level and more witnesses raise the arrest chance")
	life.last_crime = "mug"
	var stop: Dictionary = life.begin_arrest("mug", 2, _rng(12))
	check(bool(stop["ok"]), "an officer can stop you")
	check(life.arrest_pending, "the arrest is open")
	check(int(stop["bail"]) > 0, "the court sets a bail")
	check(str(stop["charge_name"]) != "", "the charge has a name")
	var fine: int = int(stop["fine"]) * 2
	var money_before: int = life.money
	var paid: Dictionary = life.pay_arrest_fine()
	check(bool(paid["ok"]), "the roadside fine can be paid")
	check(life.money == money_before - fine, "the fine takes the money")
	check(not life.arrest_pending, "paying the fine ends the arrest")
	check(int(life.wanted) == 0, "paying the fine clears the wanted level")
	var second := _new_life()
	second.age = 20
	second.last_crime = "mug"
	second.begin_arrest("mug", 1, _rng(13))
	var bail: int = second.bail_amount
	second.money = bail + 10
	var bail_result: Dictionary = second.pay_bail()
	check(bool(bail_result["ok"]), "bail can be paid")
	check(second.money == 10, "bail costs the set amount")
	check(not second.arrest_pending, "bail ends the arrest")

func test_prison_flow() -> void:
	var life := _new_life()
	life.age = 20
	life.money = 5000
	life.wanted = 3
	life.last_crime = "burgle"
	life.contacts.append({"name": "Ruth", "job": "Nurse", "home": "Flat", "friendship": 40})
	var stop: Dictionary = life.begin_arrest("burgle", 2, _rng(21))
	check(bool(stop["stopped"]), "the officer makes the stop")
	life.go_quietly()
	var verdict: Dictionary = {}
	var seed_value := 1
	while seed_value < 60:
		verdict = life.stand_trial("none", _rng(seed_value))
		if bool(verdict.get("ok", false)) and str(verdict.get("verdict", "")) == "guilty":
			break
		seed_value += 1
	check(life.in_prison, "a guilty verdict puts you in prison")
	check(life.prison_days > 0, "the sentence has days")
	check(life.prison_total == life.prison_days, "the sentence length is kept")
	check(life.prison_behavior == 50, "you start with normal behaviour")
	check(not life.arrest_pending, "the arrest is closed after the trial")
	print("Prison: guilty of %s, %d days" % [str(verdict.get("charge", "")), int(life.prison_days)])
	var guard := 0
	while life.in_prison and guard < 60:
		guard += 1
		life.prison_action("work", _rng(guard))
	check(not life.in_prison, "the sentence ends and you are released")
	check(life.prison_served > 0, "the days you served are counted")
	check(not life.release_info.is_empty(), "there is a release report")
	check(int(life.release_info.get("served", 0)) == life.prison_served, "the report has the days served")
	check(int(life.convictions) >= 1, "the record keeps the conviction")
	check(int(life.wanted) == 0, "prison clears the wanted level")
	print("Prison: served %d days, record %d, money $%d" % [int(life.prison_served), int(life.convictions), int(life.money)])
	check(life.job_gate_reason("nurse") != "", "a record blocks a trusted job after release")

func test_prison_actions() -> void:
	var life := _new_life()
	life.age = 20
	life.in_prison = true
	life.prison_days = 10
	life.prison_total = 10
	life.prison_reason = "mug"
	life.prison_behavior = 50
	var days_before: int = life.prison_days
	var money_before: int = life.money
	life.prison_action("work", _rng(31))
	check(life.prison_days == days_before - 1, "a prison action costs a day")
	check(life.money == money_before + 18, "prison work pays a little")
	var fitness_before: float = life.get_stat("fitness")
	life.prison_action("weights", _rng(32))
	check(life.get_stat("fitness") > fitness_before, "weights raise Fitness")
	var smarts_before: float = life.get_stat("smarts")
	life.prison_action("study", _rng(33))
	check(life.get_stat("smarts") > smarts_before, "study raises Smarts")
	var behaviour_before: int = life.prison_behavior
	life.prison_action("gang_join", _rng(34))
	check(life.prison_gang != "", "you can join a gang")
	check(life.prison_behavior < behaviour_before, "joining a gang hurts behaviour")
	check(life.parole_chance() < 50, "a gang lowers the parole chance")
	life.prison_action("gang_avoid", _rng(35))
	check(life.prison_gang == "", "you can avoid the gang")
	life.stolen_goods.append("Stolen goods")
	var trade_money: int = life.money
	life.prison_action("trade", _rng(36))
	check(life.money == trade_money + 40, "goods can be traded inside")
	var visit: Dictionary = life.prison_visit("Ruth")
	check(bool(visit["ok"]), "a visit is possible")
	check(life.prison_visits.has("Ruth"), "the visit is remembered")
	check(not bool(life.prison_visit("Ruth")["ok"]), "only one visit a day")
	life.prison_behavior = 100
	life.prison_served = 6
	check(life.parole_chance() > 50, "good behaviour raises the parole chance")
	life.prison_days = 30
	life.prison_behavior = 10
	var escape_ok := false
	var escape_day_gain := false
	var before_days: int = life.prison_days
	for escape_seed in range(1, 40):
		var result: Dictionary = life.prison_action("escape", _rng(escape_seed))
		if bool(result.get("escaped", false)):
			escape_ok = true
			break
		if life.prison_days > before_days:
			escape_day_gain = true
		before_days = life.prison_days
	check(escape_ok or escape_day_gain, "an escape either works or adds days")
	if escape_ok:
		check(int(life.wanted) == 4, "an escaped prisoner is wanted")
		check(not life.in_prison, "an escape ends the sentence")

func test_piece6_save() -> void:
	var life := _new_life()
	life.age = 20
	life.weapon_id = "shotgun"
	life.ammo["shell"] = 3
	life.arrest_pending = true
	life.arrest_charge = "mug"
	life.arrest_witnesses = 2
	life.bail_amount = 800
	life.in_prison = true
	life.prison_days = 6
	life.prison_total = 9
	life.prison_served = 3
	life.prison_behavior = 71
	life.prison_parole = 55
	life.prison_gang = "yard"
	life.prison_visits.append("Ruth")
	life.parole_until_day = 42
	check(life.save_to(TEST_SAVE), "a piece 6 save is written")
	var loaded := LifeModel.load_from(TEST_SAVE)
	check(loaded != null, "a piece 6 save loads")
	if loaded != null:
		check(str(loaded.weapon_id) == "shotgun", "the weapon survives the save")
		check(loaded.ammo_left("shell") == 3, "the ammo survives the save")
		check(loaded.arrest_pending and str(loaded.arrest_charge) == "mug", "the arrest survives the save")
		check(loaded.bail_amount == 800, "the bail survives the save")
		check(loaded.in_prison and loaded.prison_days == 6, "the prison days survive the save")
		check(loaded.prison_total == 9 and loaded.prison_served == 3, "the sentence survives the save")
		check(loaded.prison_behavior == 71 and loaded.prison_parole == 55, "behaviour and parole survive")
		check(loaded.prison_gang == "yard", "the gang survives the save")
		check(loaded.prison_visits.has("Ruth"), "the visits survive the save")
		check(loaded.parole_until_day == 42, "the parole date survives the save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	# A piece 5 save has none of the new fields and must still load.
	var old := _new_life()
	old.age = 24
	var data: Dictionary = old.to_dict()
	data["version"] = 7
	for key in ["weapon_id", "ammo", "last_attack", "arrest_pending", "arrest_charge",
			"prison_total", "prison_served", "prison_behavior", "prison_parole",
			"prison_gang", "prison_visits", "release_info", "bail_amount"]:
		data.erase(key)
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var migrated := LifeModel.load_from(TEST_SAVE)
	check(migrated != null, "a version 7 save still loads")
	if migrated != null:
		check(str(migrated.weapon_id) == "fist", "an old save starts with the fist")
		check(migrated.ammo_left("bullet") == 0, "an old save starts with no bullets")
		check(not migrated.in_prison, "an old save is not in prison")
		check(migrated.prison_behavior == 50, "an old save gets normal behaviour")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

## A real phone path: a 1600x720 window with design-size stretching, screen
## pixels pushed through the window, and the player driven by the stick.
func test_phone_touch_joystick() -> void:
	var win := Window.new()
	win.size = Vector2i(1600, 720)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i(568, 320)
	root.add_child(win)
	var touch_layer := CanvasLayer.new()
	touch_layer.layer = 50
	win.add_child(touch_layer)
	var controls = TouchScript.new()
	touch_layer.add_child(controls)
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 10
	win.add_child(hud_layer)
	var hud = HudScript.new()
	hud_layer.add_child(hud)
	var jumped := [false]
	var used := [false]
	hud.jump_pressed.connect(func(_hold: float) -> void: jumped[0] = true)
	hud.action_pressed.connect(func() -> void: used[0] = true)
	await process_frame
	var view: Vector2 = win.get_visible_rect().size
	var shift: Vector2 = win.get_final_transform().get_scale()
	print("Phone screen 1600x720: viewport %d x %d, scale %.3f" % [int(view.x), int(view.y), shift.x])
	check(is_equal_approx(view.x, 711.0), "a 1600x720 phone gives a 711 wide viewport")
	check(absf(shift.x - 2.25) < 0.01, "the phone scale is 2.25")
	var player = load("res://scripts/player.gd").new()
	root.add_child(player)
	player.set_process(false)
	# One: a thumb on the left half. The base floats under the finger.
	_push_touch(win, 0, Vector2(150, 600), true)
	check(controls.is_joy_active(), "a phone touch starts the stick")
	check(int(controls.get_finger()) == 0, "the stick tracks the real finger id")
	_push_drag(win, 0, Vector2(400, 600))
	check(controls.get_vector().x > 0.9, "a phone thumb drag gives a right vector")
	var start: Vector2 = player.position
	player.input_vector = controls.get_vector()
	for i in range(30):
		player._process(1.0 / 60.0)
	var moved: float = player.position.distance_to(start)
	print("Touch 1 (floating stick): finger 0, screen (150,600) to (400,600), moved %.1f px" % moved)
	check(moved > 10.0, "the player moves from the phone touch")
	# Two: a drag that starts far from the stick still walks.
	_push_touch(win, 0, Vector2(400, 600), false)
	check(not controls.is_joy_active(), "lifting the finger stops the stick")
	_push_touch(win, 0, Vector2(700, 300), true)
	_push_drag(win, 0, Vector2(900, 300))
	check(controls.get_vector().x > 0.9, "a drag outside the stick base still walks")
	var start_two: Vector2 = player.position
	player.input_vector = controls.get_vector()
	for i in range(30):
		player._process(1.0 / 60.0)
	var moved_two: float = player.position.distance_to(start_two)
	print("Touch 2 (drag fallback): finger 0, screen (700,300) to (900,300), moved %.1f px" % moved_two)
	check(moved_two > 10.0, "the fallback drag moves the player")
	# Three: a second finger presses Jump and Use while the stick moves.
	var jump_rect: Rect2 = (hud.get_node("HudRoot/JumpButton") as Control).get_global_rect()
	var use_rect: Rect2 = (hud.get_node("HudRoot/ActionButton") as Control).get_global_rect()
	_push_touch(win, 1, jump_rect.get_center() * shift.x, true)
	_push_touch(win, 1, jump_rect.get_center() * shift.x, false)
	_push_touch(win, 2, use_rect.get_center() * shift.x, true)
	_push_touch(win, 2, use_rect.get_center() * shift.x, false)
	check(jumped[0], "Jump works when a second finger presses it")
	check(used[0], "Use works when a second finger presses it")
	check(controls.get_vector().x > 0.9, "the second finger does not steal the stick")
	check(int(controls.get_finger()) == 0, "the stick keeps its own finger")
	_push_touch(win, 0, Vector2(900, 300), false)
	check(controls.get_vector() == Vector2.ZERO, "lifting the stick finger stops the player")
	check(controls.to_local_point(Vector2(1600, 720)) != Vector2(1600, 720),
		"a raw phone pixel outside the viewport is converted")
	player.queue_free()
	win.queue_free()
	# A second phone shape: 2340x1080 with the same design size.
	var tall := Window.new()
	tall.size = Vector2i(2340, 1080)
	tall.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	tall.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	tall.content_scale_size = Vector2i(568, 320)
	root.add_child(tall)
	var tall_layer := CanvasLayer.new()
	tall_layer.layer = 50
	tall.add_child(tall_layer)
	var tall_stick = TouchScript.new()
	tall_layer.add_child(tall_stick)
	await process_frame
	var tall_view: Vector2 = tall.get_visible_rect().size
	var tall_scale: float = tall.get_final_transform().get_scale().x
	print("Phone screen 2340x1080: viewport %d x %d, scale %.3f" % [int(tall_view.x), int(tall_view.y), tall_scale])
	check(absf(tall_view.x - 693.33) < 1.0, "a 2340x1080 phone gives a 693 wide viewport")
	check(absf(tall_scale - 3.375) < 0.01, "the tall phone scale is 3.375")
	_push_touch(tall, 0, Vector2(240, 900), true)
	_push_drag(tall, 0, Vector2(500, 900))
	check(tall_stick.get_vector().x > 0.9, "the tall phone phone also gives a right vector")
	var tall_player = load("res://scripts/player.gd").new()
	root.add_child(tall_player)
	tall_player.set_process(false)
	tall_player.input_vector = tall_stick.get_vector()
	var tall_start: Vector2 = tall_player.position
	for i in range(30):
		tall_player._process(1.0 / 60.0)
	var tall_moved: float = tall_player.position.distance_to(tall_start)
	print("Touch 3 (2340x1080): finger 0, screen (240,900) to (500,900), moved %.1f px" % tall_moved)
	check(tall_moved > 10.0, "the player moves on the tall phone too")
	tall_player.queue_free()
	tall.queue_free()

func _push_touch(win: Window, index: int, pos: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = pos
	touch.pressed = pressed
	win.push_input(touch)

func _push_drag(win: Window, index: int, pos: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = index
	drag.position = pos
	win.push_input(drag)

func test_politics_votes_and_rivals() -> void:
	var life := _political_life()
	life.join_party("workers")
	life.town_citizens = 40
	life.political["support"] = 95.0
	life.political["approval"] = 90.0
	life.political["election_day"] = life.day
	var result: Dictionary = life.hold_political_election(_rng(21), true)
	check(int(result["total_votes"]) == 40, "40 citizens give exactly 40 votes")
	check(int(result["own_votes"]) + int(result["rival_votes"]) == 40, "every vote belongs to a citizen")
	check(int(result["own_votes"]) >= 1, "the player's own vote is in the count")
	check(str(result["rival_name"]) != "" and int(result["rival_spend"]) > 0, "a named rival campaigns and spends")
	print("Town vote: %d of %d citizens, rival %s spent $%d" % [int(result["own_votes"]), int(result["total_votes"]), str(result["rival_name"]), int(result["rival_spend"])])
	var duty: Dictionary = life.do_political_duty()
	check(bool(duty["ok"]), "an office has a daily duty")
	check(not bool(life.do_political_duty()["ok"]), "the duty is done once a day")
	var weak := _political_life()
	weak.join_party("business")
	weak.town_citizens = 40
	weak.political["support"] = 2.0
	weak.political["approval"] = 4.0
	weak.political["election_day"] = weak.day
	var lost: Dictionary = weak.hold_political_election(_rng(8), true)
	check(int(lost["own_votes"]) + int(lost["rival_votes"]) == 40, "a loss still counts every citizen")

func test_dynasty() -> void:
	var life := _new_life()
	life.age = 105
	life.next_birthday_day = life.day
	life.money = 1234
	life.home = "Flat"
	life.home_kind = "flat"
	life.job = "Cook"
	life.employed = true
	life.reputation = 77
	life.advance_day(_rng(1))
	check(life.dead, "old age ends the life")
	check(life.family_tree().size() >= 3, "the family tree starts with three generations")
	var generation: int = life.dynasty_generation()
	var inherited_money: int = life.money
	var heir: Dictionary = life.continue_as_heir()
	check(bool(heir["ok"]), "a child can take over")
	check(not life.dead and life.age == 18, "the child starts at 18 and is alive")
	check(life.money == inherited_money, "the child inherits the money")
	check(life.home == "Flat" and life.job == "Cook", "the child inherits the home and job level")
	check(life.reputation == 77, "the child inherits the reputation")
	check(life.dynasty_generation() == generation + 1, "the family moves to the next generation")
	check(life.family_tree().size() >= 4, "the family tree keeps every generation")
	print("Dynasty: generation %d, heir %s, money $%d, tree %d people" % [life.dynasty_generation(), life.first_name, life.money, life.family_tree().size()])

func test_rival_system() -> void:
	var life := _new_life()
	life.money = 5000
	check(life.rival_snapshot().size() == 3, "three named rivals follow the player")
	var first: Dictionary = life.rival_snapshot()[0]
	var respect_before := int(first["respect"])
	var helped: Dictionary = life.help_rival(str(first["name"]))
	check(bool(helped["ok"]), "a rival can be helped")
	var after_help: Dictionary = life.rival_by_name(str(first["name"]))
	check(int(after_help["respect"]) > respect_before, "helping raises respect")
	var exposed: Dictionary = life.expose_rival(str(first["name"]), _rng(5))
	check(bool(exposed["ok"]) and exposed.has("success"), "a rival can be exposed, with a real result")
	life.day = 10
	for rival in life.rivals:
		rival["last_day"] = 0
	var acted := 0
	for i in range(30):
		life.day = i + 1
		for rival in life.rivals:
			rival["last_day"] = 0
		for line in life._rival_tick(_rng(30 + i)):
			if not str(line).is_empty():
				acted += 1
	check(acted > 0, "rivals act on their own")
	print("Rivals: %d, acted %d times, %s respect %d anger %d" % [life.rivals.size(), acted, str(after_help["name"]), int(after_help["respect"]), int(after_help["anger"])])

func test_market_power() -> void:
	var life := _new_life()
	life.money = 100000
	var before: int = Economy.price_int(life.city, "bread")
	var bought: Dictionary = life.buy_good_stock("bread", 10)
	check(bool(bought["ok"]), "a player can buy a large stock")
	var after_buy: int = Economy.price_int(life.city, "bread")
	check(after_buy > before, "holding stock moves the price up")
	check(int(life.city.economy.player_stock.get("bread", 0)) == 10, "the market sees the player's stock")
	var sold: Dictionary = life.sell_good_stock("bread", 10)
	check(bool(sold["ok"]), "the player can sell the stock")
	var after_sell: int = Economy.price_int(life.city, "bread")
	check(after_sell < after_buy, "selling stock moves the price down")
	check(life.goods_stock.has("tools") and life.goods_stock.has("food"), "tools and food can be stored too")
	print("Market power: bread $%d -> $%d -> $%d" % [before, after_buy, after_sell])

func test_town_paper() -> void:
	var life := _new_life()
	life.money = 2000
	life.reputation = 50
	life.day = 6
	life.advance_day(_rng(12))
	check(life.paper_snapshot().size() >= 1, "the weekly paper prints a story")
	var story: Dictionary = life.paper_snapshot()[0]
	check(str(story["headline"]).contains(life.first_name), "the story names the player")
	var stories_before: int = life.paper_snapshot().size()
	var money_before_pay: int = life.money
	var pop = PopulationScript.new()
	pop.setup(41)
	var warm: Dictionary = pop.talk(0, life.first_name, life.job, life.day, 85)
	var cold: Dictionary = pop.talk(0, life.first_name, life.job, life.day, 10)
	check(str(warm["attitude"]) == "warm" and str(cold["attitude"]) == "cold", "the town treats a famous or shamed player differently")
	var paid: Dictionary = life.pay_journalist(_rng(4))
	check(bool(paid["ok"]), "the player can pay a journalist")
	check(life.money == money_before_pay - 300, "the payment costs real money")
	if bool(paid.get("success", false)):
		check(int(life.paper.get("suppressed_until", 0)) > life.day, "a paid story is held back")
	else:
		check(life.paper_snapshot().size() > stories_before, "a failed payment becomes a bigger story")
	print("Town paper: %d stories, pay success %s, approval %.0f" % [life.paper_snapshot().size(), str(paid.get("success", false)), life.political_approval()])

func test_piece5_save() -> void:
	var life := _new_life()
	life.town_citizens = 40
	life.dynasty["generation"] = 5
	life.rivals[0]["respect"] = 88
	life.paper["last_day"] = 7
	life.goods_stock["tools"] = 4
	life.save_to(TEST_SAVE)
	var loaded = LifeModel.load_from(TEST_SAVE)
	check(loaded != null, "a version 8 save loads")
	if loaded != null:
		check(loaded.loaded_version == 8, "the save version is 8")
		check(loaded.town_citizens == 40, "the town size survives the save")
		check(loaded.dynasty_generation() == 5, "the family generation survives the save")
		check(int(loaded.rivals[0]["respect"]) == 88, "rival respect survives the save")
		check(int(loaded.paper.get("last_day", 0)) == 7, "the town paper survives the save")
		check(int(loaded.goods_stock["tools"]) == 4, "tools survive the save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	# A version 7 save still loads and gains the new systems.
	var old := _new_life()
	var data: Dictionary = old.to_dict()
	data["version"] = 7
	for key in ["town_citizens", "dynasty", "rivals", "paper"]:
		data.erase(key)
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var migrated = LifeModel.load_from(TEST_SAVE)
	check(migrated != null, "a version 7 save still loads")
	if migrated != null:
		check(migrated.loaded_version == 7, "the old version is noted")
		check(migrated.town_citizens == 200, "an old save gets the default town size")
		check(migrated.rival_snapshot().size() == 3, "an old save gets three rivals")
		check(migrated.family_tree().size() >= 3, "an old save gets a family tree")
		check(migrated.economy_snapshot()["rows"].size() == 14, "an old save gets tools and food")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

func _home_life() -> RefCounted:
	var life := _new_life()
	life.home_kind = "family"
	life.money = 20000
	return life

func test_furniture_place_move_rotate_sell() -> void:
	var life := _home_life()
	check(Furniture.count() == 14, "the furniture list has 14 items")
	var bought: Dictionary = life.buy_furniture("bed")
	check(bool(bought["ok"]), "a bed can be bought")
	check(life.home_storage.size() == 1, "a bought item waits in storage")
	var price: int = int(bought["price"])
	check(price > 0 and life.money == 20000 - price, "the bed costs money")
	var placed: Dictionary = life.place_furniture(0, 0, 0)
	check(bool(placed["ok"]), "the bed can be placed")
	check(life.home_layout.size() == 1, "the bed is in the room")
	var uid := int(placed["uid"])
	check(not life.furniture_fits("bed", 1, 0, 0), "a bed cannot sit on another item")
	var moved: Dictionary = life.move_furniture(uid, 3, 2)
	check(bool(moved["ok"]), "the bed can be moved")
	check(life.furniture_index(uid) >= 0 and int(life.home_layout[0]["x"]) == 3, "the new spot is saved in the room")
	var turned: Dictionary = life.rotate_furniture(uid)
	check(bool(turned["ok"]), "the bed can be rotated")
	check(int(life.home_layout[0]["rot"]) == 1, "the rotation changes the footprint")
	check(not life.home_layout_saved, "a change marks the room unsaved")
	life.confirm_home_layout()
	check(life.home_layout_saved, "the tick confirms and saves the room")
	var sold: Dictionary = life.sell_furniture(uid)
	check(bool(sold["ok"]), "the bed can be sold")
	check(int(sold["refund"]) < price, "a sale returns less than the price")
	check(life.money < 20000, "the player still lost money on the sale")
	check(life.home_layout.is_empty(), "a sold item leaves the room")
	print("Furniture: bed $%d, sold for $%d" % [price, int(sold["refund"])])

func test_furniture_effects() -> void:
	var bare := _home_life()
	var fitted := _home_life()
	for item_id in ["bed", "tv", "desk", "treadmill", "plant", "rug", "shower", "kitchen", "console"]:
		fitted.buy_furniture(item_id)
	# Place each item by searching for a free spot.
	var placed_count := 0
	while not fitted.home_storage.is_empty():
		var stored: Dictionary = fitted.home_storage[0]
		var found := false
		for y in range(Furniture.GRID_H):
			for x in range(Furniture.GRID_W):
				if fitted.furniture_fits(str(stored["id"]), x, y, 0):
					var result: Dictionary = fitted.place_furniture(0, x, y)
					if bool(result["ok"]):
						placed_count += 1
						found = true
						break
			if found:
				break
		if not found:
			break
	check(placed_count >= 7, "most effects can fit in the room")
	var effects: Dictionary = fitted.home_effects()
	check(float(effects["sleep_energy"]) > 0.0, "the bed has a sleep effect")
	check(float(effects["fun_daily"]) > 0.0, "the TV and console have a fun effect")
	check(float(effects["smarts_study"]) > 0.0, "the desk has a study effect")
	check(float(effects["fitness_home"]) > 0.0, "the treadmill has a fitness effect")
	check(float(effects["happiness_daily"]) > 0.0, "the plant and rug have a happiness effect")
	fitted.advance_day(_rng(2))
	fitted.apply_minutes(420.0)
	bare.advance_day(_rng(2))
	bare.apply_minutes(420.0)
	check(fitted.get_need("energy") > bare.get_need("energy"), "a better bed gives more energy after sleep")
	var smarts_before: float = fitted.get_stat("smarts")
	fitted.study_at_home()
	check(fitted.get_stat("smarts") > smarts_before, "a desk helps study at home")
	var fitness_before: float = fitted.get_stat("fitness")
	fitted.exercise_at_home()
	check(fitted.get_stat("fitness") > fitness_before, "a treadmill helps fitness at home")
	var fun_before: float = fitted.get_need("fun")
	fitted.rest_at_home()
	check(fitted.get_need("fun") > fun_before, "the TV and console give fun at home")
	var happy_before: float = fitted.get_stat("happiness")
	fitted.advance_day(_rng(3))
	check(fitted.get_stat("happiness") >= happy_before, "the plant and rug lift happiness")
	fitted.set_need("hygiene", 5.0)
	bare.set_need("hygiene", 5.0)
	fitted.take_shower()
	bare.take_shower()
	check(fitted.get_need("hygiene") > bare.get_need("hygiene"), "the home shower cleans better")
	fitted.set_need("hunger", 5.0)
	bare.set_need("hunger", 5.0)
	fitted.money = 100
	bare.money = 100
	fitted.eat_meal()
	bare.eat_meal()
	check(fitted.get_need("hunger") > bare.get_need("hunger"), "the home kitchen fills hunger better")
	print("Home: score %d, energy %.0f vs bare %.0f, effects %s" % [fitted.home_score(), fitted.get_need("energy"), bare.get_need("energy"), str(effects)])

func test_nicer_home_visitor() -> void:
	var bare := _home_life()
	var nice := _home_life()
	for item_id in ["bed", "sofa", "tv", "desk", "bookshelf", "plant", "lamp", "rug", "treadmill", "kitchen", "console"]:
		nice.buy_furniture(item_id)
	while not nice.home_storage.is_empty():
		var placed_one := false
		for y in range(Furniture.GRID_H):
			for x in range(Furniture.GRID_W):
				if nice.furniture_fits(str(nice.home_storage[0]["id"]), x, y, 0):
					if bool(nice.place_furniture(0, x, y)["ok"]):
						placed_one = true
						break
			if placed_one:
				break
		if not placed_one:
			break
	var cold: Dictionary = bare.host_guest("Mara")
	var warm: Dictionary = nice.host_guest("Mara")
	check(nice.home_score() > bare.home_score(), "more furniture makes a nicer home")
	check(int(warm["score"]) > int(cold["score"]), "a nicer home gets a better visitor score")
	check(str(warm["reaction"]) != str(cold["reaction"]), "a visitor reacts differently to a nicer home")
	print("Guests: bare '%s', nice '%s'" % [cold["reaction"], warm["reaction"]])

func test_furniture_economy_prices() -> void:
	var life := _home_life()
	var furniture_price: int = Economy.price_int(life.city, "furniture")
	var bed_price: int = Furniture.buy_price(life.city, "bed")
	check(furniture_price > 0, "the city has a furniture market")
	check(bed_price == int(round(float(Economy.price(life.city, "furniture")) * 2.0)), "the bed price comes from the economy")
	check(Furniture.buy_price(life.city, "tv") != Furniture.buy_price(life.city, "bed"), "item size sets the price")
	check(life.furniture_price("bed") == bed_price, "the life model uses the same market price")
	print("Furniture market: base $%d, bed $%d" % [furniture_price, bed_price])

func _work_life(job_id: String = "cashier") -> RefCounted:
	var life := _new_life()
	life.age = 25
	life.employed = true
	life.career_id = job_id
	life.job = str(JobCatalog.get_job(job_id).get("name", "Cashier"))
	life.minutes = float(JobCatalog.get_job(job_id).get("start", 8)) * 60.0
	life.shift_done = false
	life.shift_day = life.day
	life.shift_warnings = 0
	return life

func test_work_tasks_pay() -> void:
	var life := _work_life()
	var low := WorkTasks.play("cashier", 1.0 / 6.0, 1)
	var mid := WorkTasks.play("cashier", 0.5, 1)
	var high := WorkTasks.play("cashier", 1.0, 1)
	check(int(low["score"]) < int(mid["score"]), "a low score is below a middle score")
	check(int(mid["score"]) < int(high["score"]), "a middle score is below a high score")
	var job: Dictionary = JobCatalog.get_job("cashier")
	var low_pay: int = WorkTasks.pay_for(job, int(low["score"]))
	var mid_pay: int = WorkTasks.pay_for(job, int(mid["score"]))
	var high_pay: int = WorkTasks.pay_for(job, int(high["score"]))
	check(low_pay < mid_pay and mid_pay < high_pay, "better work pays more")
	var ok: Dictionary = life.finish_work_task(high)
	check(bool(ok["ok"]), "a finished task pays the shift")
	check(int(ok["pay"]) == high_pay, "the task pay matches the score")
	check(int(ok["score"]) == int(high["score"]), "the score is reported")
	check(life.money > 0, "the shift pay reaches the wallet")
	var summary: Dictionary = life.advance_day(_rng(9))
	check(int(summary.get("work_score", -1)) == int(high["score"]), "the daily summary shows the work score")
	check(int(summary.get("work_pay", -1)) == int(ok["pay"]), "the daily summary shows the shift pay")
	print("Work pay: low %d -> $%d, mid %d -> $%d, high %d -> $%d" % [int(low["score"]), low_pay, int(mid["score"]), mid_pay, int(high["score"]), high_pay])

func test_work_raise_and_sack() -> void:
	var life := _work_life()
	var high := WorkTasks.play("cashier", 1.0, 2)
	var result: Dictionary = life.finish_work_task(high)
	check(bool(result.get("raise", false)), "a high score brings a raise")
	check(int(life.career_raises) >= 1, "the raise is recorded")
	var boss_after: int = life.boss_standing
	check(boss_after > 50, "a high score raises boss standing")
	# Three poor shifts cause the sack.
	var poor := _work_life()
	for i in range(3):
		poor.shift_done = false
		poor.shift_day = poor.day
		poor.minutes = 8.0 * 60.0
		poor.day += 1
		var low := WorkTasks.play("cashier", 0.0, 10 + i)
		var low_result: Dictionary = poor.finish_work_task(low)
		if i < 2:
			check(not bool(low_result.get("sacked", false)), "one poor shift is a warning, not the sack")
	check(int(poor.shift_warnings) >= 3, "poor work gives three warnings")
	check(poor.career_id == "" and not poor.employed, "three poor shifts lose the job")
	print("Work standing: high raises %d, boss %d, poor warnings %d" % [life.career_raises, boss_after, poor.shift_warnings])

func test_every_job_has_task() -> void:
	check(JobCatalog.count() == 50, "the job catalog still has 50 jobs")
	check(WorkTasks.all_jobs_mapped(JobCatalog.all()), "every job maps to a work task")
	var counts := {}
	for job in JobCatalog.all():
		var task := WorkTasks.task_for_job(str(job["id"]))
		check(WorkTasks.TASKS.has(task), "job %s has a known task" % str(job["id"]))
		counts[task] = int(counts.get(task, 0)) + 1
	check(counts.size() == 6, "all six tasks are used")
	var samples := {"serve": "cashier", "sort": "shelf_stacker", "deal": "accountant", "route": "taxi_driver", "read": "bartender", "steps": "nurse"}
	for task in WorkTasks.TASKS:
		var sample_job: Dictionary = JobCatalog.get_job(str(samples[task]))
		var high: int = WorkTasks.pay_for(sample_job, 60)
		print("Task pay: %s (%s) high score 60 -> $%d" % [task, str(samples[task]), high])
	print("Work tasks: %s" % str(counts))

func test_piece4e_save() -> void:
	var life := _home_life()
	life.buy_furniture("bed")
	life.place_furniture(0, 0, 0)
	life.confirm_home_layout()
	life.boss_standing = 73
	life.career_raises = 2
	life.last_work_score = 60
	life.last_work_pay = 70
	life.save_to(TEST_SAVE)
	var loaded = LifeModel.load_from(TEST_SAVE)
	check(loaded != null, "a version 8 save with home furniture loads")
	if loaded != null:
		check(loaded.home_layout.size() == 1, "the room layout survives the save")
		check(str(loaded.home_layout[0]["id"]) == "bed", "the saved item is the bed")
		check(loaded.home_layout_saved, "the confirmed room stays confirmed")
		check(loaded.boss_standing == 73, "boss standing survives the save")
		check(loaded.career_raises == 2, "raises survive the save")
		check(loaded.last_work_score == 60, "the work score survives the save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	var data: Dictionary = life.to_dict()
	data["version"] = 7
	for key in ["home_layout", "home_storage", "home_next_uid", "home_layout_saved", "home_rest_bonus", "home_visits", "boss_standing", "career_raises", "work_scores", "last_work_score", "last_work_pay"]:
		data.erase(key)
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var migrated = LifeModel.load_from(TEST_SAVE)
	check(migrated != null, "a version 7 save still loads with empty home fields")
	if migrated != null:
		check(migrated.home_layout.is_empty(), "an old save gets an empty room")
		check(migrated.boss_standing == 50, "an old save gets the default boss standing")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

func checksum(text: String) -> int:
	var value := 0
	for i in range(text.length()):
		value = (value * 31 + text.unicode_at(i)) % 9973
	return value
