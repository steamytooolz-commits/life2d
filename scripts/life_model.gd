extends RefCounted
## One person's life: age, money, stats, school, job, home, health and death.
## This file holds the rules only. It does not touch the scene tree, so the
## tests can use it directly.

const Backgrounds = preload("res://data/backgrounds.gd")
const LifeEvents = preload("res://data/life_events.gd")
const Jobs = preload("res://data/jobs.gd")
const Homes = preload("res://data/homes.gd")
const ShopItems = preload("res://data/shop_items.gd")

const START_AGE := 8
const MIN_STAT := 0.0
const MAX_STAT := 100.0
const MAX_LOG := 10
const MAX_MOMENTS := 10
const SAVE_VERSION := 2

const SCHOOL_AGE := 6
const SCHOOL_END := 18
const WORK_AGE := 16
const ADULT_AGE := 18
const RETIRE_AGE := 65
const COLLEGE_YEARS := 4
const COLLEGE_COST := 2500

const FOOD_CHILD := 150
const FOOD_ADULT := 900
const ILL_COST := 700
const GYM_FEE := 120
const GYM_GAIN := 8.0
const HOSPITAL_FEE := 600
const HOSPITAL_GAIN := 25.0
const BAR_FEE := 60
const BAR_GAIN := 8.0
const PARK_GAIN := 5.0
const PENSION_MIN := 6000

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
var moments: Array[String] = []

# School and college.
var grade := "F"
var grade_points := 0.0
var school_choice := "study"
var in_college := false
var college_years := 0
var has_degree := false

# Work.
var salary := 0
var job_difficulty := "none"
var employed := false
var worked_hard := false
var asked_raise_year := -1
var promotions := 0
var retired := false

# Home.
var home_kind := "family"
var rent := 0
var mortgage_left := 0

# Health and money trouble.
var is_ill := false
var debt_years := 0
var gym_year := -1
var park_year := -1

# Death and the year summary.
var dead := false
var death_cause := ""
var last_year := {}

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
		stats[key] = snappedf(float(start_stats[key]), 0.1)
	age = START_AGE
	money = int(data["money"])
	home = data["home"]
	home_kind = "family"
	rent = 0
	mortgage_left = 0
	family = data["family"]
	job = "Student"
	employed = false
	salary = 0
	job_difficulty = "none"
	asked_raise_year = -1
	worked_hard = false
	promotions = 0
	retired = false
	in_college = false
	college_years = 0
	has_degree = false
	is_ill = false
	debt_years = 0
	dead = false
	death_cause = ""
	gym_year = -1
	park_year = -1
	last_year = {}
	moments.clear()
	log_lines.clear()
	grade_points = clampf(get_stat("smarts") * 0.8, 0.0, 100.0)
	grade = grade_letter(grade_points)
	add_log_line(data["line"])
	add_log_line("You are %d years old. You live in a %s." % [age, home.to_lower()])
	add_moment("You were born in a %s family." % background.to_lower())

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

func add_money(amount: int) -> void:
	money += amount

# ---------------------------------------------------------------- age gates

func is_child() -> bool:
	return age < WORK_AGE

func can_work() -> bool:
	return age >= WORK_AGE and not retired

func can_marry() -> bool:
	return age >= ADULT_AGE

func can_retire() -> bool:
	return age >= RETIRE_AGE

func can_school() -> bool:
	return age >= SCHOOL_AGE and age <= SCHOOL_END

func can_college() -> bool:
	return age >= ADULT_AGE and not has_degree and not in_college

func can_move_home() -> bool:
	return age >= ADULT_AGE and not dead

# ---------------------------------------------------------------- grades

static func grade_letter(points: float) -> String:
	if points >= 88.0:
		return "A"
	if points >= 76.0:
		return "B"
	if points >= 62.0:
		return "C"
	if points >= 48.0:
		return "D"
	if points >= 35.0:
		return "E"
	return "F"

func grade_rank(letter: String) -> int:
	return Jobs.grade_rank(letter)

# ---------------------------------------------------------------- school and college

## Sets the school choice for the coming year.
func set_school_choice(choice: String) -> void:
	if choice in ["study", "skip", "club"]:
		school_choice = choice

## Starts college. Returns {ok, reason}.
func start_college() -> Dictionary:
	if not can_college():
		return {"ok": false, "reason": "You cannot start college now."}
	if money < COLLEGE_COST:
		return {"ok": false, "reason": "You need $%d to start." % COLLEGE_COST}
	in_college = true
	college_years = 0
	add_moment("You started college.")
	return {"ok": true, "reason": "You start college this year."}

func leave_college() -> void:
	in_college = false
	college_years = 0

func _school_year(rng: RandomNumberGenerator, summary: Dictionary) -> void:
	if age < SCHOOL_AGE or age > SCHOOL_END:
		return
	var bonus := 0.0
	match school_choice:
		"study":
			add_stat("smarts", 5.0)
			add_stat("happiness", -1.0)
			bonus = 12.0
		"skip":
			add_stat("happiness", 5.0)
			add_stat("smarts", -1.0)
			bonus = -12.0
		"club":
			add_stat("happiness", 5.0)
			add_stat("fitness", 5.0)
			bonus = 2.0
	grade_points = clampf(get_stat("smarts") * 0.8 + bonus + rng.randf_range(-6.0, 6.0), 0.0, 100.0)
	grade = grade_letter(grade_points)
	summary["report"] = grade
	summary["lines"].append("Report card: grade %s." % grade)

func _college_year(summary: Dictionary) -> void:
	if money < COLLEGE_COST:
		in_college = false
		college_years = 0
		summary["lines"].append("You could not pay for college. You left.")
		add_log_line("You left college. You had no money for it.")
		return
	money -= COLLEGE_COST
	summary["expenses"] += COLLEGE_COST
	college_years += 1
	summary["lines"].append("College year %d of %d. Tuition $%d." % [college_years, COLLEGE_YEARS, COLLEGE_COST])
	if college_years >= COLLEGE_YEARS:
		has_degree = true
		in_college = false
		add_stat("smarts", 8.0)
		summary["lines"].append("You finished college. You have a degree.")
		add_log_line("You finished college.")
		add_moment("You finished college with a degree.")

# ---------------------------------------------------------------- jobs

## Jobs that fit the age, grade and degree of the player.
func available_jobs() -> Array:
	var out: Array = []
	for def in Jobs.all():
		if age < int(def["age"]):
			continue
		if bool(def["degree"]) and not has_degree:
			continue
		if grade_rank(grade) < grade_rank(str(def["grade"])):
			continue
		out.append(def)
	return out

## Tries to get a job. Returns {ok, reason}.
func apply_for_job(job_id: String) -> Dictionary:
	var def: Dictionary = Jobs.get_job(job_id)
	if def.is_empty():
		return {"ok": false, "reason": "There is no such job."}
	if age < int(def["age"]):
		return {"ok": false, "reason": "You must be %d years old." % int(def["age"])}
	if bool(def["degree"]) and not has_degree:
		return {"ok": false, "reason": "You need a college degree."}
	if grade_rank(grade) < grade_rank(str(def["grade"])):
		return {"ok": false, "reason": "Your grade %s is too low. You need %s." % [grade, def["grade"]]}
	if get_stat("smarts") < float(def["smarts"]):
		return {"ok": false, "reason": "Your Smarts are too low. You need %d." % int(def["smarts"])}
	if get_stat("looks") < float(def["looks"]):
		return {"ok": false, "reason": "Your Looks are too low. You need %d." % int(def["looks"])}
	employed = true
	salary = int(def["pay"])
	job = str(def["name"])
	job_difficulty = str(def["difficulty"])
	worked_hard = false
	add_log_line("You got the job: %s." % job)
	add_moment("You started work as a %s." % job)
	return {"ok": true, "reason": "You got the job: %s." % job}

func quit_job() -> void:
	if not employed:
		return
	add_log_line("You quit your job as a %s." % job)
	employed = false
	salary = 0
	job = "Unemployed"
	job_difficulty = "none"

func work_harder() -> Dictionary:
	if not employed:
		return {"ok": false, "reason": "You have no job."}
	if worked_hard:
		return {"ok": false, "reason": "You already worked hard this year."}
	worked_hard = true
	return {"ok": true, "reason": "You will work harder this year."}

func ask_for_raise(rng: RandomNumberGenerator = null) -> Dictionary:
	if not employed:
		return {"ok": false, "reason": "You have no job."}
	if asked_raise_year == age:
		return {"ok": false, "reason": "You already asked this year."}
	asked_raise_year = age
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var chance := clampf(get_stat("smarts") / 200.0 + get_stat("looks") / 400.0 + 0.2, 0.1, 0.9)
	if rng.randf() < chance:
		salary = int(salary * 1.1) + 100
		return {"ok": true, "reason": "Your boss said yes. Pay is now $%d." % salary}
	return {"ok": false, "reason": "Your boss said no."}

func _work_year(rng: RandomNumberGenerator, summary: Dictionary) -> void:
	if employed:
		var tax := int(salary * 0.2)
		summary["income"] += salary
		summary["expenses"] += tax
		summary["lines"].append("Salary $%d. Tax $%d." % [salary, tax])
		if worked_hard:
			worked_hard = false
			var roll := rng.randf()
			if roll < 0.18:
				add_stat("health", -10.0)
				summary["lines"].append("You worked too hard. You are burned out.")
				add_log_line("You worked too hard and burned out.")
			elif roll < 0.45 and promotions < 3:
				promotions += 1
				salary = int(salary * 1.25)
				summary["lines"].append("Promotion! Your pay is now $%d." % salary)
				add_log_line("You got a promotion.")
				add_moment("You got a promotion as a %s." % job)
			else:
				salary += 300
				summary["lines"].append("Good work. Your pay is now $%d." % salary)
	elif retired:
		summary["income"] += salary
		summary["lines"].append("Pension $%d." % salary)

# ---------------------------------------------------------------- home and money

## Moves to a home. Returns {ok, reason}.
func move_home(kind: String) -> Dictionary:
	if not can_move_home():
		return {"ok": false, "reason": "You are too young to move."}
	var data: Dictionary = Homes.get_home(kind)
	if data.is_empty():
		return {"ok": false, "reason": "There is no such home."}
	var deposit := int(data["deposit"])
	if money < deposit:
		return {"ok": false, "reason": "You need $%d for this home." % deposit}
	money -= deposit
	home_kind = kind
	home = str(data["name"])
	rent = int(data["rent"])
	if kind == "house":
		mortgage_left = int(data["years"])
		add_moment("You bought a house.")
		add_log_line("You bought a small house.")
	elif kind == "flat":
		mortgage_left = 0
		add_moment("You moved into a small flat.")
		add_log_line("You moved into a small flat.")
	else:
		mortgage_left = 0
		add_log_line("You have no home now.")
	return {"ok": true, "reason": "You moved to: %s." % home}

func _home_year(summary: Dictionary) -> void:
	match home_kind:
		"flat":
			summary["expenses"] += rent
			summary["lines"].append("Rent $%d." % rent)
		"house":
			if mortgage_left > 0:
				var payment := int(Homes.get_home("house")["mortgage"])
				summary["expenses"] += payment
				mortgage_left -= 1
				summary["lines"].append("Mortgage $%d. %d years left." % [payment, mortgage_left])
				if mortgage_left == 0:
					summary["lines"].append("You paid off your house.")
					add_moment("You paid off your house.")
			else:
				summary["lines"].append("Your house is paid off.")
		"homeless":
			add_stat("health", -3.0)
			add_stat("happiness", -5.0)
			summary["lines"].append("You have no home. You sleep outside.")
		_:
			pass
	var food := FOOD_CHILD if age < ADULT_AGE else FOOD_ADULT
	summary["expenses"] += food
	summary["lines"].append("Food and bills $%d." % food)

func _debt_check(summary: Dictionary) -> void:
	if money >= 0:
		debt_years = 0
		return
	if debt_years == 0:
		summary["lines"].append("You are in debt.")
	debt_years += 1
	if debt_years >= 3 and home_kind != "homeless" and home_kind != "family":
		home_kind = "homeless"
		home = "Homeless"
		rent = 0
		mortgage_left = 0
		summary["lines"].append("You lost your home. You are homeless.")
		add_moment("You lost your home because of debt.")
		add_log_line("You lost your home. You live on the street.")

# ---------------------------------------------------------------- health and death

func _illness_chance() -> float:
	var chance := 0.03
	if get_stat("health") < 50.0:
		chance += 0.05
	if age > 60:
		chance += 0.03
	return chance

func _accident_chance() -> float:
	if age >= 80:
		return 0.05
	if age >= 60:
		return 0.02
	return 0.004

func _health_year(rng: RandomNumberGenerator, summary: Dictionary) -> void:
	if not is_ill and rng.randf() < _illness_chance():
		is_ill = true
		summary["lines"].append("You are ill. Go to the hospital.")
	if is_ill:
		money -= ILL_COST
		summary["expenses"] += ILL_COST
		add_stat("health", -4.0)
		summary["lines"].append("Doctor and medicine $%d." % ILL_COST)
	if age > 60:
		add_stat("health", -2.0)
	if rng.randf() < _accident_chance():
		die("A sudden accident ended your life.")

func die(cause: String) -> void:
	if dead:
		return
	dead = true
	death_cause = cause
	add_log_line(cause)
	add_moment(cause)

## Pays for a doctor. Returns {ok, reason}.
func treat_illness() -> Dictionary:
	if get_stat("health") >= 100.0 and not is_ill:
		return {"ok": false, "reason": "You are already healthy."}
	if money < HOSPITAL_FEE:
		return {"ok": false, "reason": "You need $%d for the doctor." % HOSPITAL_FEE}
	money -= HOSPITAL_FEE
	is_ill = false
	add_stat("health", HOSPITAL_GAIN)
	add_log_line("You went to the hospital.")
	return {"ok": true, "reason": "The doctor helped you. Health is now %d." % int(get_stat("health"))}

func _drift_stats(rng: RandomNumberGenerator) -> void:
	add_stat("happiness", rng.randf_range(-3.0, 3.0))
	add_stat("smarts", 1.5 if age <= 22 else -0.4)
	add_stat("fitness", 0.5 if age <= 25 else -0.8)
	if age > 35:
		add_stat("looks", -0.5)
	if age > 45:
		add_stat("health", -0.8)
	if age > 60:
		add_stat("health", -2.0)
	if age > 75:
		add_stat("health", -2.0)

func _retire(summary: Dictionary) -> void:
	retired = true
	employed = false
	var pension := int(maxf(PENSION_MIN, salary * 0.4))
	salary = pension
	job = "Retired"
	job_difficulty = "none"
	summary["lines"].append("You retired. Your pension is $%d a year." % pension)
	add_log_line("You retired.")
	add_moment("You retired after a long working life.")

# ---------------------------------------------------------------- small places

func visit_gym() -> Dictionary:
	if gym_year == age:
		return {"ok": false, "reason": "You already trained this year."}
	if money < GYM_FEE:
		return {"ok": false, "reason": "You need $%d for the gym." % GYM_FEE}
	money -= GYM_FEE
	gym_year = age
	add_stat("fitness", GYM_GAIN)
	return {"ok": true, "reason": "You trained. Fitness is now %d." % int(get_stat("fitness"))}

func visit_bar(rng: RandomNumberGenerator = null) -> Dictionary:
	if money < BAR_FEE:
		return {"ok": false, "reason": "You need $%d for a drink." % BAR_FEE}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	money -= BAR_FEE
	add_stat("happiness", BAR_GAIN)
	var text := "You had a good drink. Happiness is now %d." % int(get_stat("happiness"))
	if rng.randf() < 0.25:
		if rng.randf() < 0.5:
			add_stat("health", -8.0)
			text = "A fight broke out. You lost some Health."
		else:
			money -= 100
			text = "A fight broke out. You lost $100."
		add_log_line("A fight at the bar.")
	return {"ok": true, "reason": text}

func visit_park() -> Dictionary:
	if park_year == age:
		return {"ok": false, "reason": "You already walked in the park this year."}
	park_year = age
	add_stat("happiness", PARK_GAIN)
	return {"ok": true, "reason": "You had a quiet walk. Happiness is now %d." % int(get_stat("happiness"))}

func buy_item(item_id: String) -> Dictionary:
	var item: Dictionary = ShopItems.get_item(item_id)
	if item.is_empty():
		return {"ok": false, "reason": "There is no such item."}
	if age < int(item["min_age"]):
		return {"ok": false, "reason": "You must be %d for this." % int(item["min_age"])}
	if money < int(item["price"]):
		return {"ok": false, "reason": "You need $%d." % int(item["price"])}
	money -= int(item["price"])
	var item_stats: Dictionary = item["stats"]
	for key in item_stats:
		add_stat(key, float(item_stats[key]))
	return {"ok": true, "reason": str(item["text"])}

# ---------------------------------------------------------------- the year

## Moves the life forward by one year. Returns info about the new year.
func advance_year(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var summary := {
		"income": 0,
		"expenses": 0,
		"left": money,
		"lines": [],
		"report": "",
		"job": job,
		"home": home,
	}
	if dead:
		return {"age": age, "line": "", "summary": summary, "died": true, "report": ""}

	age += 1
	summary["lines"].append("You are now %d." % age)
	if age >= SCHOOL_AGE and age <= SCHOOL_END:
		_school_year(rng, summary)
	if in_college:
		_college_year(summary)
	_work_year(rng, summary)
	_home_year(summary)
	_drift_stats(rng)
	_health_year(rng, summary)
	if age >= RETIRE_AGE and not retired:
		_retire(summary)

	money += int(summary["income"]) - int(summary["expenses"])
	summary["left"] = money
	summary["job"] = job
	summary["home"] = home
	_debt_check(summary)

	if get_stat("health") <= 0.0 and not dead:
		die("Your health failed. You died.")

	var line: String = LifeEvents.pick(rng, age)
	add_log_line(line)
	summary["report"] = summary["report"] if summary["report"] != "" else grade
	last_year = summary
	return {
		"age": age,
		"line": line,
		"summary": summary,
		"died": dead,
		"report": summary["report"],
	}

# ---------------------------------------------------------------- log and moments

func add_log_line(text: String) -> void:
	log_lines.append(text)
	while log_lines.size() > MAX_LOG:
		log_lines.remove_at(0)

func add_moment(text: String) -> void:
	moments.append(text)
	while moments.size() > MAX_MOMENTS:
		moments.remove_at(0)

func recent_log(count: int = 10) -> Array[String]:
	var out: Array[String] = []
	var start: int = maxi(0, log_lines.size() - count)
	for i in range(start, log_lines.size()):
		out.append(log_lines[i])
	return out

## The last three big moments, newest first.
func top_moments() -> Array[String]:
	var out: Array[String] = []
	for i in range(moments.size() - 1, maxi(-1, moments.size() - 4), -1):
		out.append(moments[i])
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
		"moments": moments.duplicate(),
		"grade": grade,
		"grade_points": grade_points,
		"school_choice": school_choice,
		"in_college": in_college,
		"college_years": college_years,
		"has_degree": has_degree,
		"salary": salary,
		"job_difficulty": job_difficulty,
		"employed": employed,
		"worked_hard": worked_hard,
		"asked_raise_year": asked_raise_year,
		"promotions": promotions,
		"retired": retired,
		"home_kind": home_kind,
		"rent": rent,
		"mortgage_left": mortgage_left,
		"is_ill": is_ill,
		"debt_years": debt_years,
		"gym_year": gym_year,
		"park_year": park_year,
		"dead": dead,
		"death_cause": death_cause,
		"last_year": last_year.duplicate(),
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
	moments.clear()
	for moment in data.get("moments", []):
		add_moment(str(moment))

	grade = str(data.get("grade", "F"))
	grade_points = float(data.get("grade_points", 0.0))
	school_choice = str(data.get("school_choice", "study"))
	in_college = bool(data.get("in_college", false))
	college_years = int(data.get("college_years", 0))
	has_degree = bool(data.get("has_degree", false))
	salary = int(data.get("salary", 0))
	job_difficulty = str(data.get("job_difficulty", "none"))
	employed = bool(data.get("employed", false))
	worked_hard = bool(data.get("worked_hard", false))
	asked_raise_year = int(data.get("asked_raise_year", -1))
	promotions = int(data.get("promotions", 0))
	retired = bool(data.get("retired", false))
	home_kind = str(data.get("home_kind", "family"))
	rent = int(data.get("rent", 0))
	mortgage_left = int(data.get("mortgage_left", 0))
	is_ill = bool(data.get("is_ill", false))
	debt_years = int(data.get("debt_years", 0))
	gym_year = int(data.get("gym_year", -1))
	park_year = int(data.get("park_year", -1))
	dead = bool(data.get("dead", false))
	death_cause = str(data.get("death_cause", ""))
	last_year = _clean_summary(data.get("last_year", {}))

## Reads a saved year summary and keeps the number types whole.
func _clean_summary(data: Variant) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	var lines: Array = []
	for line in data.get("lines", []):
		lines.append(str(line))
	return {
		"income": int(data.get("income", 0)),
		"expenses": int(data.get("expenses", 0)),
		"left": int(data.get("left", 0)),
		"lines": lines,
		"report": str(data.get("report", "")),
		"job": str(data.get("job", "")),
		"home": str(data.get("home", "")),
	}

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
