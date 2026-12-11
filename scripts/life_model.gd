extends RefCounted
## One person's life: age, money, stats, family, job, home and the life log.
## This file holds the rules only. It does not touch the scene tree, so the
## tests can use it directly.

const Backgrounds = preload("res://data/backgrounds.gd")
const LifeEvents = preload("res://data/life_events.gd")

const START_AGE := 8
const MIN_STAT := 0.0
const MAX_STAT := 100.0
const MAX_LOG := 10
const SAVE_VERSION := 1

const STAT_KEYS := ["health", "happiness", "smarts", "looks", "fitness"]
const STAT_LABELS := {
	"health": "Health",
	"happiness": "Happiness",
	"smarts": "Smarts",
	"looks": "Looks",
	"fitness": "Fitness",
}

var first_name := "Alex"
var age := START_AGE
var money := 0
var background := "Normal"
var family := "Mother and father"
var job := "Student"
var home := "Small house"
var stats := {}
var log_lines: Array[String] = []

func _init() -> void:
	_reset_stats()

func _reset_stats() -> void:
	stats = {"health": 80.0, "happiness": 70.0, "smarts": 55.0, "looks": 55.0, "fitness": 55.0}

## Starts a brand new life at the given age.
func start(player_name: String, family_background: String) -> void:
	first_name = _clean_name(player_name)
	background = family_background if Backgrounds.TABLE.has(family_background) else "Normal"
	var data: Dictionary = Backgrounds.get_data(background)
	var start_stats: Dictionary = data["stats"]
	_reset_stats()
	for key in STAT_KEYS:
		stats[key] = float(start_stats[key])
	age = START_AGE
	money = int(data["money"])
	home = data["home"]
	family = data["family"]
	job = "Student"
	log_lines.clear()
	add_log_line(data["line"])
	add_log_line("You are %d years old. You live in a %s." % [age, home.to_lower()])

func _clean_name(player_name: String) -> String:
	var clean := player_name.strip_edges()
	if clean.is_empty():
		return "Alex"
	return clean.substr(0, 16)

# ---------------------------------------------------------------- stats

func get_stat(key: String) -> float:
	if not stats.has(key):
		return 0.0
	return clampf(float(stats[key]), MIN_STAT, MAX_STAT)

func set_stat(key: String, value: float) -> void:
	if not stats.has(key):
		return
	# One decimal is enough, and it keeps the save file exact.
	stats[key] = snappedf(clampf(value, MIN_STAT, MAX_STAT), 0.1)

func add_stat(key: String, amount: float) -> void:
	set_stat(key, get_stat(key) + amount)

func stat_label(key: String) -> String:
	return STAT_LABELS.get(key, key)

# ---------------------------------------------------------------- money

func add_money(amount: int) -> void:
	money += amount

# ---------------------------------------------------------------- age gates

func is_child() -> bool:
	return age < 16

func can_work() -> bool:
	return age >= 16

func can_marry() -> bool:
	return age >= 18

func can_retire() -> bool:
	return age >= 65

# ---------------------------------------------------------------- the year

## Moves the life forward by one year. Returns info about the new year.
func advance_year(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	age += 1
	_pay_year()
	_drift_stats(rng)
	var line: String = LifeEvents.pick(rng, age)
	add_log_line(line)
	if age == 16:
		job = "Part-time worker"
		add_log_line("You are 16. You can work now.")
	elif age == 18:
		add_log_line("You are 18. You are an adult now.")
	elif age == 65:
		job = "Retired"
		add_log_line("You are 65. You can retire now.")
	return {"age": age, "line": line}

## Money changes once a year. Children cost money, workers earn money.
func _pay_year() -> void:
	if age < 16:
		money -= 40
	elif age < 65:
		money += 900
	else:
		money += 600

## Stats move a little every year. Old age takes health and looks away.
func _drift_stats(rng: RandomNumberGenerator) -> void:
	add_stat("happiness", rng.randf_range(-4.0, 4.0))
	add_stat("smarts", 2.0 if age <= 22 else -0.6)
	add_stat("fitness", 1.0 if age <= 25 else -1.0)
	if age > 30:
		add_stat("health", -1.2)
	if age > 60:
		add_stat("health", -1.0)
	if age > 35:
		add_stat("looks", -0.7)
	for key in STAT_KEYS:
		set_stat(key, get_stat(key))

# ---------------------------------------------------------------- log

func add_log_line(text: String) -> void:
	log_lines.append(text)
	while log_lines.size() > MAX_LOG:
		log_lines.remove_at(0)

func recent_log(count: int = 10) -> Array[String]:
	var out: Array[String] = []
	var start: int = maxi(0, log_lines.size() - count)
	for i in range(start, log_lines.size()):
		out.append(log_lines[i])
	return out

# ---------------------------------------------------------------- save and load

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"first_name": first_name,
		"age": age,
		"money": money,
		"background": background,
		"family": family,
		"job": job,
		"home": home,
		"stats": stats.duplicate(),
		"log_lines": log_lines.duplicate(),
	}

func from_dict(data: Dictionary) -> void:
	first_name = str(data.get("first_name", "Alex"))
	age = int(data.get("age", START_AGE))
	money = int(data.get("money", 0))
	background = str(data.get("background", "Normal"))
	family = str(data.get("family", "Mother and father"))
	job = str(data.get("job", "Student"))
	home = str(data.get("home", "Small house"))
	_reset_stats()
	var saved_stats: Dictionary = data.get("stats", {})
	for key in STAT_KEYS:
		if saved_stats.has(key):
			stats[key] = snappedf(clampf(float(saved_stats[key]), MIN_STAT, MAX_STAT), 0.1)
	log_lines.clear()
	for line in data.get("log_lines", []):
		add_log_line(str(line))

func save_to(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write the save file: %s" % path)
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return true

## Reads a save file. Returns null if the file is missing or broken.
static func load_from(path: String) -> RefCounted:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Save file is not valid JSON: %s" % path)
		return null
	var life := new()
	life.from_dict(data)
	return life
