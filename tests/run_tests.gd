extends SceneTree
## Headless tests for the life rules.
## Run: godot --headless --path . --script res://tests/run_tests.gd

const LifeModel = preload("res://scripts/life_model.gd")
const TEST_SAVE := "user://test_life_save.json"

var _passed := 0
var _failed := 0

func _init() -> void:
	test_year_tick()
	test_log_keeps_last_ten()
	test_stat_clamps()
	test_age_gates()
	test_save_load_round_trip()
	test_missing_save_file()
	test_negative_money()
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

func test_year_tick() -> void:
	var life := _new_life()
	var age_before: int = life.age
	var money_before: int = life.money
	var log_before: int = life.log_lines.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var info: Dictionary = life.advance_year(rng)
	check(life.age == age_before + 1, "year tick adds one year")
	check(life.money != money_before, "year tick changes money")
	check(int(info["age"]) == life.age, "year tick reports the new age")
	check(life.log_lines.size() == log_before + 1, "year tick writes one log line")
	check(str(info["line"]) != "", "year tick writes a life event")
	check(life.log_lines[life.log_lines.size() - 1] == str(info["line"]), "log holds the new event")

func test_log_keeps_last_ten() -> void:
	var life := _new_life()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(30):
		life.advance_year(rng)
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
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in range(3):
		life.advance_year(rng)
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
