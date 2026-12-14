extends RefCounted
## One person's life: age, money, stats, school, job, home, health and death.
## This file holds the rules only. It does not touch the scene tree, so the
## tests can use it directly.

const Backgrounds = preload("res://data/backgrounds.gd")
const LifeEvents = preload("res://data/life_events.gd")
const LifeScenarios = preload("res://data/life_scenarios.gd")
const Weather = preload("res://data/weather.gd")
const Crime = preload("res://data/crime.gd")
const Jobs = preload("res://data/jobs.gd")
const JobCatalog = preload("res://data/job_catalog.gd")
const Gigs = preload("res://data/gigs.gd")
const Economy = preload("res://data/economy.gd")
const Politics = preload("res://data/politics.gd")
const Homes = preload("res://data/homes.gd")
const ShopItems = preload("res://data/shop_items.gd")
const Furniture = preload("res://data/furniture.gd")
const WorkTasks = preload("res://data/work_tasks.gd")
const Combat = preload("res://data/combat.gd")
const CityState = preload("res://scripts/city_state.gd")

const START_AGE := 8
const MIN_STAT := 0.0
const MAX_STAT := 100.0
const MAX_LOG := 10
const MAX_MOMENTS := 10
const SAVE_VERSION := 8
const PARENT_JOBS := ["Shop helper", "Factory worker", "Nurse", "Teacher", "Office clerk",
	"Driver", "Cook", "Cleaner", "Guard", "Bank clerk"]
const PARENT_TRAITS := ["kind", "greedy", "shy", "loud", "honest", "sneaky", "funny", "strict"]
const PARENT_NAMES := ["Mara", "Dora", "Ines", "Ruth", "Hana", "Nora", "Ella", "Tina",
	"Jonas", "Milo", "Oskar", "Rafael", "Tomas", "Viktor", "Andre", "Felix"]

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

const NEED_KEYS := ["energy", "hunger", "hygiene", "fun", "thirst"]
const NEED_LABELS := {
	"energy": "Energy",
	"hunger": "Hunger",
	"hygiene": "Hygiene",
	"fun": "Fun",
	"thirst": "Thirst",
}
const HOUR_THIRST := 3.0
const INJURY_TABLE := {
	"broken_legs": {"name": "Broken legs", "days": 30, "cost": 250, "walk": 0.35, "physical": true},
	"sprain": {"name": "Sprained ankle", "days": 7, "cost": 40, "walk": 0.6, "physical": false},
	"cut": {"name": "Cut from a bottle", "days": 4, "cost": 30, "walk": 0.9, "physical": false},
	"burn": {"name": "Burn from hot oil", "days": 5, "cost": 45, "walk": 0.85, "physical": false},
}
const INJURY_ODDS := {"cut": 12, "burn": 8, "sprain": 15}
const PHYSICAL_JOBS := ["paperboy", "shop_helper", "waiter", "factory"]
const TRUSTED_JOBS := ["clerk", "sales", "nurse", "engineer", "lawyer", "doctor"]
const BROKEN_LEGS_ODDS := 5.5
const LAWYER_FEE := 300
const PopulationTraits := ["kind", "greedy", "shy", "loud", "honest", "sneaky", "funny", "strict"]
const DAY_FOOD := 2
const DAY_TRANSPORT := 1
const HOUR_ENERGY := 3.0
const HOUR_HUNGER := 2.5
const HOUR_HYGIENE := 1.5
const HOUR_FUN := 2.0
const BILLS_MONTH := 300
const LOAN_MAX := 3000
const LOAN_INTEREST := 1.1
const SKILL_KEYS := ["cooking", "driving", "fitness", "charm"]
const DAY_LENGTHS := {"short": 90.0, "normal": 5400.0, "long": 10800.0}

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
# Piece 4E: the room layout and the furniture waiting to be placed.
var home_layout: Array = []
var home_storage: Array = []
var home_next_uid := 1
var home_layout_saved := true
var home_rest_bonus := 0.0
var home_visits: Array[String] = []

# Piece 4E: interactive work results.
var boss_standing := 50
var career_raises := 0
var work_scores: Array[int] = []
var last_work_score := 0
var last_work_pay := 0

# Health and money trouble.
var is_ill := false
var debt_years := 0
var gym_year := -1
var park_year := -1

# Death and the year summary.
var dead := false
var death_cause := ""
var last_year := {}
var loaded_version := 0

# Clock and needs.
var day := 1
var minutes: float = 7.0 * 60.0
var next_birthday_day := 21
var needs := {"energy": 100.0, "hunger": 100.0, "hygiene": 100.0, "fun": 70.0}
var day_length := "normal"
var last_day := {}
var weather := "clear"
var weather_days := 0

# Money beyond the wallet.
var bank := 0
var loan := 0
var loan_days := 0

# Things the player owns and people the player knows.
var inventory: Array[String] = []
var contacts: Array[Dictionary] = []
var skills := {"cooking": 0.0, "driving": 0.0, "fitness": 0.0, "charm": 0.0}
var messages: Array[Dictionary] = []
var tasks: Array[Dictionary] = []
var achievements: Array[String] = []
var visited_districts: Array[String] = []

# The seed, the themes and the city of this life.
var seed := 0
var themes: Array[String] = []
var parents: Array[Dictionary] = []
var reputation := 50
var current_district := "suburbs"
var city := {}
var pending_event: Dictionary = {}
var event_seen: Array[String] = []
var population_data: Dictionary = {}
var job_market: Array[Dictionary] = []

# Career jobs, shifts and gig work.
var career_id := ""
var job_week := -1
var job_listings: Array[Dictionary] = []
var shift_day := 0
var shift_done := true
var shift_warnings := 0
var shift_strikes := 0
var shifts_worked := 0
var gig_rating := 5.0
var gig_done := 0
var gig_active: Dictionary = {}
var gig_kind_counts := {"ride": 0, "food": 0, "moving": 0, "cleaning": 0}

# Politics. Campaign money is separate from the wallet.
var goods_stock := {"bread": 0, "milk": 0, "coffee": 0, "tools": 0, "food": 0}
var political: Dictionary = Politics.new_state()
var political_funds := 0
var political_record: Array[String] = []
var town_citizens := 200

# Piece 5: family, rivals, the town paper and market power.
var dynasty: Dictionary = {}
var rivals: Array[Dictionary] = []
var paper: Dictionary = {}
var shift_stolen_day := 0
var shift_stolen_by := ""

# Crime, the law and the body.
var traits: Array = []
var stolen_goods: Array = []
var record: Array = []
var convictions := 0
var wanted := 0
var chase_active := false
var chase_time := 0.0
var chase_crime := ""
var last_crime := ""
var in_prison := false
var prison_days := 0
var prison_reason := ""
var going_straight := false
var injuries: Array[Dictionary] = []
var physical_locked_until := 0
var illness := ""
var sick_days := 0
var wetness := 0.0
var has_coat := false
var outside := true
var forecast: Array = []
var crime_context: Dictionary = {}

# Piece 6: the weapon in the hand and the rounds in the pocket.
var weapon_id := "fist"
var ammo := {"bullet": 12, "shell": 6}
var last_attack: Dictionary = {}

# Piece 6: the full prison system. A sentence runs in real game days.
var arrest_pending := false
var arrest_charge := ""
var arrest_witnesses := 0
var arrest_resisted := false
var bail_amount := 0
var prison_total := 0
var prison_served := 0
var prison_behavior := 50
var prison_parole := 0
var prison_gang := ""
var prison_visits: Array[String] = []
var prison_last_visit_day := 0
var prison_rival_took_job := false
var prison_rival_took_home := false
var prison_paroled := false
var parole_until_day := 0
var release_info: Dictionary = {}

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
	day = 1
	minutes = 7.0 * 60.0
	next_birthday_day = 21
	needs = {"energy": 100.0, "hunger": 100.0, "hygiene": 100.0, "fun": 70.0, "thirst": 100.0}
	day_length = "normal"
	last_day = {}
	weather = "sun"
	weather_days = 0
	forecast = Weather.forecast(seed, day, weather)
	bank = 0
	loan = 0
	loan_days = 0
	inventory.clear()
	contacts.clear()
	skills = {"cooking": 0.0, "driving": 0.0, "fitness": 0.0, "charm": 0.0}
	messages.clear()
	tasks.clear()
	for task in _default_tasks():
		tasks.append(task.duplicate())
	achievements.clear()
	visited_districts.clear()
	visited_districts.append("suburbs")
	seed = randi() % 900000 + 1000
	themes.clear()
	parents.clear()
	reputation = 50
	current_district = "suburbs"
	pending_event = {}
	event_seen.clear()
	population_data = {}
	job_market.clear()
	career_id = ""
	job_week = -1
	job_listings.clear()
	shift_day = 0
	shift_done = true
	shift_warnings = 0
	shift_strikes = 0
	shifts_worked = 0
	home_layout.clear()
	home_storage.clear()
	home_next_uid = 1
	home_layout_saved = true
	home_rest_bonus = 0.0
	home_visits.clear()
	boss_standing = 50
	career_raises = 0
	work_scores.clear()
	last_work_score = 0
	last_work_pay = 0
	gig_rating = 5.0
	gig_done = 0
	gig_active = {}
	gig_kind_counts = {"ride": 0, "food": 0, "moving": 0, "cleaning": 0}
	political = Politics.new_state()
	political_funds = 0
	political_record.clear()
	town_citizens = 200
	_reset_dynasty()
	_reset_rivals()
	_reset_paper()
	shift_stolen_day = 0
	shift_stolen_by = ""
	goods_stock = {"bread": 0, "milk": 0, "coffee": 0, "tools": 0, "food": 0}
	traits.clear()
	stolen_goods.clear()
	record.clear()
	convictions = 0
	wanted = 0
	chase_active = false
	chase_time = 0.0
	chase_crime = ""
	last_crime = ""
	in_prison = false
	prison_days = 0
	prison_reason = ""
	going_straight = false
	injuries.clear()
	physical_locked_until = 0
	illness = ""
	sick_days = 0
	wetness = 0.0
	has_coat = false
	outside = true
	forecast = Weather.forecast(seed, day, weather)
	crime_context = {}
	weapon_id = "fist"
	ammo = {"bullet": 12, "shell": 6}
	last_attack = {}
	_clear_arrest()
	prison_total = 0
	prison_served = 0
	prison_behavior = 50
	prison_parole = 0
	prison_gang = ""
	prison_visits.clear()
	prison_last_visit_day = 0
	prison_rival_took_job = false
	prison_rival_took_home = false
	prison_paroled = false
	parole_until_day = 0
	release_info = {}
	city = {}
	CityState.ensure(city)
	Economy.ensure(city)
	moments.clear()
	log_lines.clear()
	grade_points = clampf(get_stat("smarts") * 0.8, 0.0, 100.0)
	grade = grade_letter(grade_points)
	add_log_line(data["line"])
	add_log_line("You are %d years old. You live in a %s." % [age, home.to_lower()])
	add_moment("You were born in a %s family." % background.to_lower())

## Starts a life from a seed. The seed sets the family, the themes and the
## small starting differences. The same seed gives the same start.
func start_seeded(player_name: String, family_background: String, seed_value: int) -> void:
	start(player_name, family_background)
	seed = seed_value if seed_value != 0 else seed
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	themes.clear()
	for theme_id in LifeScenarios.pick_themes(rng, 2 + rng.randi_range(0, 1)):
		themes.append(str(theme_id))
	traits.clear()
	var trait_pool: Array = PopulationTraits.duplicate()
	for i in range(2):
		var index := rng.randi_range(0, trait_pool.size() - 1)
		traits.append(str(trait_pool[index]))
		trait_pool.remove_at(index)
	forecast = Weather.forecast(seed, day, weather)
	parents.clear()
	for i in range(2):
		var parent_name: String = str(PARENT_NAMES[rng.randi_range(0, PARENT_NAMES.size() - 1)])
		if parents.size() > 0 and str(parents[0]["name"]) == parent_name:
			parent_name = str(PARENT_NAMES[(PARENT_NAMES.find(parent_name) + 1) % PARENT_NAMES.size()])
		var traits: Array = []
		for k in range(2):
			var trait_id: String = str(PARENT_TRAITS[rng.randi_range(0, PARENT_TRAITS.size() - 1)])
			if not traits.has(trait_id):
				traits.append(trait_id)
		parents.append({
			"name": parent_name,
			"job": str(PARENT_JOBS[rng.randi_range(0, PARENT_JOBS.size() - 1)]),
			"money": rng.randi_range(0, 20) * 100,
			"traits": traits,
		})
	# The job list and the pay of every job come from the seed.
	job_market.clear()
	var all_jobs: Array = Jobs.all()
	for def in all_jobs:
		var copy: Dictionary = (def as Dictionary).duplicate(true)
		copy["pay"] = int(round(float(def["pay"]) * rng.randf_range(0.85, 1.20)))
		job_market.append(copy)
	for i in range(job_market.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Dictionary = job_market[i]
		job_market[i] = job_market[j]
		job_market[j] = swap
	for key in STAT_KEYS:
		set_stat(key, get_stat(key) + rng.randf_range(-5.0, 5.0))
	refresh_job_list(true)
	_begin_shift_day()
	money += rng.randi_range(-40, 160)
	if themes.has("rags_to_riches"):
		money = maxi(20, money - 120)
	if themes.has("famous_life"):
		add_stat("looks", 6.0)
		reputation = 58
	if themes.has("life_of_crime"):
		reputation = 44
	if themes.has("quiet_life"):
		set_need("fun", get_need("fun") - 10.0)
	if themes.has("family_life"):
		add_stat("happiness", 5.0)
	family = "%s (%s) and %s (%s)" % [parents[0]["name"], parents[0]["job"],
		parents[1]["name"], parents[1]["job"]]
	add_log_line("Life themes: %s." % theme_text())

func theme_text() -> String:
	var names: Array[String] = []
	for theme_id in themes:
		names.append(LifeScenarios.theme_name(theme_id))
	return ", ".join(names)

func add_reputation(amount: int) -> void:
	reputation = clampi(reputation + amount, 0, 100)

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

func _job_list() -> Array:
	return job_market if not job_market.is_empty() else Jobs.all()

func _job_by_id(job_id: String) -> Dictionary:
	for job in _job_list():
		if str(job["id"]) == job_id:
			return job
	return {}

## Jobs that fit the age, grade and degree of the player.
func available_jobs() -> Array:
	var out: Array = []
	for def in _job_list():
		if age < int(def["age"]):
			continue
		if bool(def["degree"]) and not has_degree:
			continue
		if grade_rank(grade) < grade_rank(str(def["grade"])):
			continue
		if convictions > 0 and str(def["id"]) in TRUSTED_JOBS:
			continue
		if day < physical_locked_until and str(def["id"]) in PHYSICAL_JOBS:
			continue
		out.append(def)
	# A new shop in the Market opens a job for a few days.
	if CityState.has_job_opening(city, day) and age >= 16:
		out.append({"id": "new_shop", "name": "New shop helper", "pay": 2400,
			"difficulty": "easy", "age": 16, "smarts": 20, "looks": 20,
			"grade": "F", "degree": false})
	return out

## Tries to get a job. Returns {ok, reason}.
func apply_for_job(job_id: String) -> Dictionary:
	var def: Dictionary = _job_by_id(job_id)
	if def.is_empty():
		return {"ok": false, "reason": "There is no such job."}
	if age < int(def["age"]):
		return {"ok": false, "reason": "You must be %d years old." % int(def["age"])}
	if convictions > 0 and job_id in TRUSTED_JOBS:
		return {"ok": false, "reason": "Your record is a problem for this job."}
	if day < physical_locked_until and job_id in PHYSICAL_JOBS:
		return {"ok": false, "reason": "Your legs are not healed. No physical work yet."}
	if bool(def["degree"]) and not has_degree:
		return {"ok": false, "reason": "You need a college degree."}
	if grade_rank(grade) < grade_rank(str(def["grade"])):
		return {"ok": false, "reason": "Your grade %s is too low. You need %s." % [grade, def["grade"]]}
	if get_stat("smarts") < float(def["smarts"]):
		return {"ok": false, "reason": "Your Smarts are too low. You need %d." % int(def["smarts"])}
	if get_stat("looks") < float(def["looks"]):
		return {"ok": false, "reason": "Your Looks are too low. You need %d." % int(def["looks"])}
	employed = true
	career_id = ""
	shift_done = true
	salary = CityState.pay_for(city, int(def["pay"]))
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

func current_week() -> int:
	return int((day - 1) / 7)

## The weekly job list changes every week. True when it changed.
func refresh_job_list(force: bool = false) -> bool:
	var week := current_week()
	if not force and week == job_week and not job_listings.is_empty():
		return false
	job_week = week
	job_listings.clear()
	var base_ids: Array = JobCatalog.weekly_ids(seed, week)
	for job_id in base_ids:
		var job: Dictionary = JobCatalog.get_job(str(job_id))
		if not job.is_empty():
			job_listings.append(JobCatalog.listing_for(job, seed, week))
	# A boom opens two extra jobs. A recession marks some jobs as closed in the UI.
	if Economy.cycle(city) == "boom":
		var added := 0
		for job in JobCatalog.all():
			if added >= 2:
				break
			if base_ids.has(str(job["id"])):
				continue
			var extra: Dictionary = JobCatalog.listing_for(job, seed, week)
			extra["boom"] = true
			job_listings.append(extra)
			added += 1
	return true

func weekly_jobs() -> Array:
	if job_listings.is_empty():
		refresh_job_list(true)
	return job_listings

func job_listing(job_id: String) -> Dictionary:
	for job in weekly_jobs():
		if str(job["id"]) == job_id:
			return job
	return {}

func career_job() -> Dictionary:
	return JobCatalog.get_job(career_id)

func skill_value(key: String) -> float:
	if key == "smarts":
		return get_stat("smarts")
	if key == "looks":
		return get_stat("looks")
	return get_skill(key)

func raise_job_skill(key: String, amount: float) -> void:
	if key == "smarts" or key == "looks":
		add_stat(key, amount)
	else:
		add_skill(key, amount)

## Why this job is out of reach now, or "" when the player can apply.
func job_gate_reason(job_id: String) -> String:
	var job: Dictionary = JobCatalog.get_job(job_id)
	if job.is_empty():
		return "There is no such job."
	if age < int(job["age"]):
		return "You must be %d." % int(job["age"])
	if str(job["education"]) == "school" and age < 18 and not has_degree:
		return "You need a school diploma."
	if str(job["education"]) == "college" and not has_degree:
		return "You need a college degree."
	if bool(job.get("trusted", false)) and convictions > 0:
		return "Your record is a problem for this job."
	if bool(job.get("physical", false)) and (day < physical_locked_until or has_injury("broken_legs")):
		return "Your legs are not healed. No physical work yet."
	var need := float(job["need"])
	var have := skill_value(str(job["skill"]))
	if have < need:
		return "You need %s %d. You have %d." % [str(job["skill"]).capitalize(), int(need), int(have)]
	return ""

## A short interview with a real roll. A pass hires the player for a shift job.
func interview_for_job(job_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var listing := job_listing(job_id)
	if listing.is_empty():
		return {"ok": false, "passed": false, "reason": "This job is not hiring this week."}
	var gate := job_gate_reason(job_id)
	if gate != "":
		return {"ok": false, "passed": false, "reason": gate}
	var job: Dictionary = JobCatalog.get_job(job_id)
	var margin := skill_value(str(job["skill"])) - float(job["need"])
	var chance := 45.0 + margin * 0.8 + get_skill("charm") * 0.15 + get_stat("looks") * 0.1
	chance = clampf(chance, 10.0, 95.0)
	var roll := rng.randf() * 100.0
	if roll > chance:
		add_log_line("You failed the interview for %s." % str(job["name"]))
		return {"ok": false, "passed": false, "chance": int(chance), "roll": int(roll),
			"reason": "The interview did not go well. Try again next week."}
	var job_name := str(job["name"])
	employed = true
	career_id = job_id
	self.job = job_name
	job_difficulty = "normal" if float(job["need"]) < 45.0 else "hard"
	salary = 0
	shift_warnings = 0
	shift_strikes = 0
	shift_done = true
	_begin_shift_day()
	add_log_line("You got the job: %s." % job_name)
	add_moment("You started work as a %s." % job_name)
	return {"ok": true, "passed": true, "chance": int(chance), "roll": int(roll),
		"reason": "You passed the interview. You got the job: %s." % job_name}

func quit_career() -> void:
	if career_id == "":
		return
	add_log_line("You quit your job as a %s." % job)
	career_id = ""
	employed = false
	salary = 0
	job = "Unemployed"
	job_difficulty = "none"
	shift_done = true

## The shift for today, or {} when there is none.
func shift_today() -> Dictionary:
	if career_id == "":
		return {}
	var job: Dictionary = career_job()
	if job.is_empty():
		return {}
	if not JobCatalog.works_on_day(job, (day - 1) % 7):
		return {}
	return job

func shift_status() -> String:
	if career_id == "":
		return "No shift job."
	var job: Dictionary = shift_today()
	if job.is_empty():
		return "No shift today."
	if shift_stolen_day == day:
		return "Your rival took this shift."
	if shift_done:
		return "Shift done for today."
	return "Shift today at %02d:00 (%s)." % [int(job["start"]), JobCatalog.hours_label(job)]

func _begin_shift_day() -> void:
	shift_day = day
	var job: Dictionary = shift_today()
	shift_done = job.is_empty()

## Missing a scheduled shift is a strike. Three strikes lose the job.
func _end_shift_day(summary: Dictionary) -> void:
	if career_id == "" or shift_day != day:
		return
	var job: Dictionary = shift_today()
	if job.is_empty() or shift_done:
		return
	shift_strikes += 1
	add_log_line("You missed a shift as a %s. Strike %d." % [job["name"], shift_strikes])
	summary["lines"].append("You missed your shift. Strike %d of 3." % shift_strikes)
	if shift_strikes >= 3:
		summary["lines"].append("You lost your job: too many missed shifts.")
		add_moment("You were fired for missing shifts.")
		career_id = ""
		employed = false
		self.job = "Unemployed"
		salary = 0
		shift_done = true

# ---------------------------------------------------------------- home room

func furniture_price(item_id: String, mall: bool = false) -> int:
	return Furniture.shop_price(city, item_id, mall)

func buy_furniture(item_id: String, mall: bool = false) -> Dictionary:
	if home_kind == "homeless":
		return {"ok": false, "reason": "You need a home first."}
	var item: Dictionary = Furniture.get_item(item_id)
	if item.is_empty():
		return {"ok": false, "reason": "There is no such furniture."}
	var price := furniture_price(item_id, mall)
	if money < price:
		return {"ok": false, "reason": "You need $%d for the %s." % [price, str(item["name"])]}
	money -= price
	home_storage.append({"id": item_id, "paid": price})
	home_layout_saved = false
	add_log_line("You bought a %s for $%d." % [str(item["name"]), price])
	return {"ok": true, "price": price, "reason": "You bought a %s. Place it in the room." % str(item["name"])}

func furniture_fits(item_id: String, x: int, y: int, rot: int, ignore_uid: int = -1) -> bool:
	var item: Dictionary = Furniture.get_item(item_id)
	if item.is_empty() or not Furniture.fits(item, x, y, rot):
		return false
	var size := Furniture.footprint(item, rot)
	for placed in home_layout:
		if int(placed.get("uid", -1)) == ignore_uid:
			continue
		var other: Dictionary = Furniture.get_item(str(placed.get("id", "")))
		if other.is_empty():
			continue
		var other_pos := Vector2i(int(placed.get("x", 0)), int(placed.get("y", 0)))
		var other_size := Furniture.footprint(other, int(placed.get("rot", 0)))
		if Furniture.overlaps(Vector2i(x, y), size, other_pos, other_size):
			return false
	return true

func place_furniture(storage_index: int, x: int, y: int, rot: int = 0) -> Dictionary:
	if storage_index < 0 or storage_index >= home_storage.size():
		return {"ok": false, "reason": "Choose a furniture item first."}
	var stored: Dictionary = home_storage[storage_index]
	var item_id := str(stored.get("id", ""))
	if not furniture_fits(item_id, x, y, rot):
		return {"ok": false, "reason": "That spot is full or outside the room."}
	home_storage.remove_at(storage_index)
	home_layout.append({"uid": home_next_uid, "id": item_id, "x": x, "y": y, "rot": rot,
		"paid": int(stored.get("paid", 0))})
	home_next_uid += 1
	home_layout_saved = false
	return {"ok": true, "uid": home_next_uid - 1, "reason": "Placed. Tap the tick to save the room."}

func furniture_index(uid: int) -> int:
	for i in range(home_layout.size()):
		if int(home_layout[i].get("uid", -1)) == uid:
			return i
	return -1

func move_furniture(uid: int, x: int, y: int) -> Dictionary:
	var index := furniture_index(uid)
	if index < 0:
		return {"ok": false, "reason": "That item is not in the room."}
	var placed: Dictionary = home_layout[index]
	if not furniture_fits(str(placed["id"]), x, y, int(placed.get("rot", 0)), uid):
		return {"ok": false, "reason": "That spot is full or outside the room."}
	placed["x"] = x
	placed["y"] = y
	home_layout_saved = false
	return {"ok": true, "reason": "Moved. Tap the tick to save."}

func rotate_furniture(uid: int) -> Dictionary:
	var index := furniture_index(uid)
	if index < 0:
		return {"ok": false, "reason": "That item is not in the room."}
	var placed: Dictionary = home_layout[index]
	var next_rot := (int(placed.get("rot", 0)) + 1) % 2
	if not furniture_fits(str(placed["id"]), int(placed["x"]), int(placed["y"]), next_rot, uid):
		return {"ok": false, "reason": "There is no room to turn it here."}
	placed["rot"] = next_rot
	home_layout_saved = false
	return {"ok": true, "reason": "Turned. Tap the tick to save."}

func sell_furniture(uid: int) -> Dictionary:
	var index := furniture_index(uid)
	if index < 0:
		return {"ok": false, "reason": "That item is not in the room."}
	var placed: Dictionary = home_layout[index]
	var item_id := str(placed["id"])
	var refund := Furniture.sell_value(furniture_price(item_id), int(placed.get("paid", 0)))
	home_layout.remove_at(index)
	money += refund
	home_layout_saved = false
	add_log_line("You sold a %s for $%d." % [str(Furniture.get_item(item_id).get("name", item_id)), refund])
	return {"ok": true, "refund": refund, "reason": "Sold. You get back $%d, less than you paid." % refund}

func sell_stored_furniture(storage_index: int) -> Dictionary:
	if storage_index < 0 or storage_index >= home_storage.size():
		return {"ok": false, "reason": "Choose an item to sell."}
	var stored: Dictionary = home_storage[storage_index]
	var item_id := str(stored.get("id", ""))
	var refund := Furniture.sell_value(furniture_price(item_id), int(stored.get("paid", 0)))
	home_storage.remove_at(storage_index)
	money += refund
	return {"ok": true, "refund": refund, "reason": "Sold for $%d." % refund}

func confirm_home_layout() -> void:
	home_layout_saved = true
	add_log_line("You saved your room layout.")

func home_effects() -> Dictionary:
	var out := {"sleep_energy": 0.0, "fun_daily": 0.0, "smarts_study": 0.0,
		"fitness_home": 0.0, "happiness_daily": 0.0, "hygiene_home": 0.0, "hunger_home": 0.0}
	if home_kind == "homeless":
		return out
	for placed in home_layout:
		var item: Dictionary = Furniture.get_item(str(placed.get("id", "")))
		if item.is_empty():
			continue
		var key := str(item.get("effect", ""))
		if out.has(key):
			out[key] = float(out[key]) + float(item.get("amount", 0.0))
	return out

## A score for the room. More and better items make a nicer home.
func home_score() -> int:
	if home_kind == "homeless":
		return 0
	var total := 0.0
	var kinds: Array[String] = []
	for placed in home_layout:
		var item: Dictionary = Furniture.get_item(str(placed.get("id", "")))
		if item.is_empty():
			continue
		total += float(item.get("units", 0.2)) * 12.0
		if not kinds.has(str(item["id"])):
			kinds.append(str(item["id"]))
	total += float(kinds.size()) * 3.0
	return clampi(int(round(total)), 0, 100)

func guest_reaction() -> Dictionary:
	var score := home_score()
	if score >= 70:
		return {"score": score, "text": "This home feels warm and rich. What a place!", "mood": 3}
	if score >= 40:
		return {"score": score, "text": "This is a nice, comfortable home.", "mood": 2}
	if score >= 15:
		return {"score": score, "text": "It is simple, but it is clean and yours.", "mood": 1}
	return {"score": score, "text": "The room is bare. There is nowhere to sit.", "mood": 0}

func host_guest(guest_name: String = "Neighbour") -> Dictionary:
	if home_kind == "homeless":
		return {"ok": false, "reason": "You have no home to invite anyone to."}
	var reaction := guest_reaction()
	var mood := int(reaction["mood"])
	add_stat("happiness", 2.0 + float(mood) * 2.0)
	add_skill("charm", 0.5 + float(mood) * 0.5)
	if not home_visits.has(guest_name):
		home_visits.append(guest_name)
	add_log_line("%s visited your home: %s" % [guest_name, str(reaction["text"])])
	return {"ok": true, "name": guest_name, "score": int(reaction["score"]),
		"reaction": str(reaction["text"]), "mood": mood}

func study_at_home() -> Dictionary:
	if home_kind == "homeless":
		return {"ok": false, "reason": "You need a home to study in."}
	var gain := 1.0 + float(home_effects().get("smarts_study", 0.0))
	add_stat("smarts", gain)
	advance_clock(60.0)
	add_need("energy", -4.0)
	return {"ok": true, "gain": gain, "reason": "You studied at home. Smarts +%d." % int(round(gain))}

func exercise_at_home() -> Dictionary:
	if home_kind == "homeless":
		return {"ok": false, "reason": "You need a home to exercise in."}
	var gain := 1.0 + float(home_effects().get("fitness_home", 0.0))
	add_stat("fitness", gain)
	add_skill("fitness", 0.5)
	advance_clock(60.0)
	add_need("energy", -8.0)
	return {"ok": true, "gain": gain, "reason": "You trained at home. Fitness +%d." % int(round(gain))}

func rest_at_home() -> Dictionary:
	if home_kind == "homeless":
		return {"ok": false, "reason": "You need a home to rest in."}
	var fx := home_effects()
	add_need("energy", 12.0 + float(fx.get("sleep_energy", 0.0)) * 0.5)
	add_need("fun", float(fx.get("fun_daily", 0.0)))
	add_stat("happiness", float(fx.get("happiness_daily", 0.0)))
	advance_clock(60.0)
	return {"ok": true, "reason": "You rested at home."}

## Start the interactive task for today's shift. The UI plays it for up to one minute.
func start_work_task(seed_value: int = 1) -> Dictionary:
	if career_id == "":
		return {"ok": false, "reason": "You have no shift job."}
	var job: Dictionary = career_job()
	if job.is_empty():
		return {"ok": false, "reason": "Your old job is gone."}
	if shift_today().is_empty():
		return {"ok": false, "reason": "You are not on the rota today."}
	if shift_stolen_day == day:
		return {"ok": false, "reason": "%s took your shift today." % shift_stolen_by}
	if shift_done:
		return {"ok": false, "reason": "You already worked today."}
	if not Economy.job_open(city, str(job["id"])):
		return {"ok": false, "reason": "This workplace is closed in the recession."}
	var now: float = minutes / 60.0
	var start := float(job["start"])
	if now < start - 0.5:
		return {"ok": false, "reason": "Your shift starts at %02d:00." % int(start)}
	if now > start + 4.0:
		return {"ok": false, "reason": "You came too late for this shift."}
	var session: Dictionary = WorkTasks.make_session(str(job["id"]), seed_value + day * 31 + int(minutes))
	return {"ok": true, "session": session, "job": job, "late": now > start + 0.25,
		"task": str(session["task"]), "reason": "Task started: %s." % WorkTasks.task_name(str(session["task"]))}

func finish_work_task(session: Dictionary, late: bool = false) -> Dictionary:
	if career_id == "" or shift_done:
		return {"ok": false, "reason": "You cannot work this shift now."}
	var job: Dictionary = career_job()
	var rounds: Array = session.get("rounds", [])
	if job.is_empty() or rounds.is_empty():
		return {"ok": false, "reason": "The task is not ready."}
	if int(session.get("index", 0)) < rounds.size():
		return {"ok": false, "reason": "Finish the task first."}
	if late:
		shift_warnings += 1
	var score := int(session.get("score", 0))
	var value := WorkTasks.grade(score, rounds.size())
	var pay := WorkTasks.pay_for(job, score, rounds.size())
	pay = int(round(float(pay) * (1.0 + 0.08 * float(career_raises)) * Economy.wage_index(city)))
	shift_done = true
	shifts_worked += 1
	last_work_score = score
	last_work_pay = pay
	money += pay
	advance_clock(float(job["len"]) * 60.0)
	add_need("energy", -12.0 - float(job["len"]))
	add_need("hunger", -6.0)
	raise_job_skill(str(job["skill"]), 1.0 + float(value) / 50.0)
	if bool(job.get("physical", false)):
		add_stat("fitness", 0.5)
	work_scores.append(score)
	if work_scores.size() > 30:
		work_scores.remove_at(0)
	var note := ""
	if value >= 85:
		boss_standing = mini(100, boss_standing + 8)
		if career_raises < 5:
			career_raises += 1
			if career_raises % 2 == 0:
				promotions += 1
			note = "The boss is pleased. You got a raise and now earn 8%% more."
		else:
			note = "The boss is very pleased with your work."
	elif value >= 45:
		boss_standing = mini(100, boss_standing + 2)
		note = "The boss is happy enough with the shift."
	else:
		boss_standing = maxi(0, boss_standing - 12)
		shift_warnings += 1
		note = "The boss is not happy. Warning %d of 3." % shift_warnings
		if shift_warnings >= 3:
			note = "The boss sacked you after three warnings."
			add_moment("You lost your job after poor work.")
			career_id = ""
			employed = false
			self.job = "Unemployed"
			salary = 0
	add_log_line("Work task: %d points, $%d. %s" % [score, pay, note])
	return {"ok": true, "score": score, "grade": value, "pay": pay, "note": note,
		"standing": boss_standing, "raise": value >= 85, "sacked": career_id == "",
		"warnings": shift_warnings, "reason": "Score %d. Pay $%d. %s" % [score, pay, note]}

## Work the shift at the right workplace. Late means a warning.
func work_shift_at(place_kind: String, rng: RandomNumberGenerator) -> Dictionary:
	if career_id == "":
		return {"ok": false, "reason": "You have no shift job."}
	var job: Dictionary = career_job()
	if job.is_empty():
		return {"ok": false, "reason": "Your old job is gone."}
	if shift_today().is_empty():
		return {"ok": false, "reason": "You are not on the rota today."}
	if place_kind != str(job["place"]):
		return {"ok": false, "reason": "This is not your workplace."}
	if shift_stolen_day == day:
		return {"ok": false, "reason": "%s took your shift today. You get no pay for it." % shift_stolen_by}
	if shift_done:
		return {"ok": false, "reason": "You already worked today."}
	if not Economy.job_open(city, str(job["id"])):
		return {"ok": false, "reason": "This workplace is closed in the recession."}
	var now: float = minutes / 60.0
	var start := float(job["start"])
	if now < start - 0.5:
		return {"ok": false, "reason": "Your shift starts at %02d:00." % int(start)}
	if now > start + 4.0:
		return {"ok": false, "reason": "You came too late for this shift."}
	var late := now > start + 0.25
	if late:
		shift_warnings += 1
	shift_done = true
	shifts_worked += 1
	var pay := int(round(float(JobCatalog.shift_pay(job, int(now))) * Economy.wage_index(city)))
	money += pay
	advance_clock(float(job["len"]) * 60.0)
	add_need("energy", -12.0 - float(job["len"]))
	add_need("hunger", -6.0)
	raise_job_skill(str(job["skill"]), 1.5)
	if bool(job.get("physical", false)):
		add_stat("fitness", 0.5)
	add_log_line("You worked a shift as a %s. +$%d." % [job["name"], pay])
	return {"ok": true, "pay": pay, "late": late, "warning": late,
		"warnings": shift_warnings, "strikes": shift_strikes,
		"reason": "%sYour shift is done. +$%d." % ["You were late. " if late else "", pay]}

func can_work_shift_at(place_kind: String) -> bool:
	if career_id == "" or shift_done:
		return false
	var job: Dictionary = career_job()
	return not job.is_empty() and str(job["place"]) == place_kind and not shift_today().is_empty()

# ---------------------------------------------------------------- gig work

func accept_gig(request: Dictionary) -> Dictionary:
	if request.is_empty():
		return {"ok": false, "reason": "No request."}
	if not gig_active.is_empty():
		return {"ok": false, "reason": "Finish your current gig first."}
	gig_active = request.duplicate(true)
	return {"ok": true, "reason": "Gig accepted. Go to the pin."}

func finish_gig(rng: RandomNumberGenerator, elapsed_minutes: float = 0.0, crashed: bool = false) -> Dictionary:
	if gig_active.is_empty():
		return {"ok": false, "reason": "You have no gig."}
	var request: Dictionary = gig_active
	var kind := str(request.get("kind", "ride"))
	var late: bool = elapsed_minutes > float(request.get("limit", 8.0))
	var tip: int = 0 if (late or crashed) else int(request.get("tip", 0))
	var pay := Gigs.earnings(kind, float(request.get("distance", 1.0)), hour(), weather, gig_rating, tip)
	if late:
		pay = int(pay * 0.7)
	if crashed:
		pay = int(pay * 0.4)
	money += pay
	gig_done += 1
	if gig_kind_counts.has(kind):
		gig_kind_counts[kind] += 1
	var old_rating := gig_rating
	gig_rating = Gigs.rating_after(gig_rating, late, crashed)
	gig_active = {}
	add_log_line("Gig done: %s. +$%d." % [str(request.get("name", kind)), pay])
	return {"ok": true, "pay": pay, "tip": tip, "late": late, "crashed": crashed,
		"rating_before": old_rating, "rating": gig_rating,
		"reason": "Gig done. +$%d. Rating %.1f." % [pay, gig_rating]}

func cancel_gig() -> void:
	gig_active = {}

func gig_tip_roll(rng: RandomNumberGenerator) -> int:
	return Gigs.roll_tip(gig_rating, rng)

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
	if illness != "":
		return treat_cold()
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
	add_skill("fitness", 3.0)
	complete_task("gym")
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
	var price: int = ShopItems.price_for(item, city)
	if money < price:
		return {"ok": false, "reason": "You need $%d." % price}
	money -= price
	var item_stats: Dictionary = item["stats"]
	for key in item_stats:
		if needs.has(key):
			add_need(key, float(item_stats[key]))
		else:
			add_stat(key, float(item_stats[key]))
	if not inventory.has(str(item["name"])):
		inventory.append(str(item["name"]))
	if bool(item.get("coat", false)):
		has_coat = true
	return {"ok": true, "reason": str(item["text"])}

# ---------------------------------------------------------------- needs and the clock

func get_need(key: String) -> float:
	if not needs.has(key):
		return 0.0
	return clampf(float(needs[key]), 0.0, 100.0)

func set_need(key: String, value: float) -> void:
	if not needs.has(key):
		return
	needs[key] = snappedf(clampf(value, 0.0, 100.0), 0.1)

func add_need(key: String, amount: float) -> void:
	set_need(key, get_need(key) + amount)

func need_label(key: String) -> String:
	return NEED_LABELS.get(key, key)

func weekday_name() -> String:
	return ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][(day - 1) % 7]

func clock_text() -> String:
	return "%s %02d:%02d" % [weekday_name(), int(minutes) / 60, int(minutes) % 60]

func hour() -> int:
	return int(minutes) / 60

func is_night() -> bool:
	var h := hour()
	return h >= 20 or h < 6

func birthday_in_days() -> int:
	return maxi(0, next_birthday_day - day)

## Walking gets slower when the player is tired, hurt, wet or the weather is bad.
func walk_factor() -> float:
	var tired := 0.55 + 0.45 * get_need("energy") / 100.0
	var factor := tired * Weather.walk_factor(weather)
	var injury_factor := 1.0
	for injury in injuries:
		var data: Dictionary = INJURY_TABLE.get(str(injury["id"]), {})
		injury_factor = minf(injury_factor, float(data.get("walk", 1.0)))
	factor *= injury_factor
	if wetness > 60.0:
		factor *= 0.93
	if stolen_goods.size() >= 3:
		factor *= 0.9
	return clampf(factor, 0.2, 1.0)

func can_run() -> bool:
	return get_need("energy") > 8.0 and not has_injury("broken_legs") and not has_injury("sprain")

func can_jump() -> bool:
	return not has_injury("broken_legs") and not has_injury("sprain")

func has_injury(injury_id: String) -> bool:
	for injury in injuries:
		if str(injury["id"]) == injury_id:
			return true
	return false

func injury_name(injury_id: String) -> String:
	return str(INJURY_TABLE.get(injury_id, {}).get("name", injury_id))

func add_injury(injury_id: String) -> void:
	if has_injury(injury_id):
		return
	var data: Dictionary = INJURY_TABLE.get(injury_id, {})
	if data.is_empty():
		return
	injuries.append({"id": injury_id, "days_left": int(data["days"])})
	add_log_line("Injury: %s." % str(data["name"]))
	add_moment("You got a %s." % str(data["name"]).to_lower())
	add_stat("health", -6.0)
	if bool(data.get("physical", false)):
		physical_locked_until = maxi(physical_locked_until, day + 30)

## True when a fall from this height breaks the legs. A real roll.
func did_break_legs(high_place: bool, rng: RandomNumberGenerator) -> bool:
	return rng.randf() * 100.0 < break_legs_odds(high_place)

func break_legs_odds(high_place: bool) -> float:
	return BROKEN_LEGS_ODDS if high_place else 1.5

## Jumping down from a tree branch or a roof edge.
func fall(high_place: bool, rng: RandomNumberGenerator) -> Dictionary:
	var odds := break_legs_odds(high_place)
	var roll := rng.randf() * 100.0
	if roll < odds:
		add_injury("broken_legs")
		return {"broke_legs": true, "odds": odds, "roll": roll}
	if high_place and rng.randf() < 0.35:
		add_injury("sprain")
		return {"broke_legs": false, "odds": odds, "roll": roll, "sprain": true}
	return {"broke_legs": false, "odds": odds, "roll": roll}

func injury_odds(injury_id: String) -> int:
	return int(INJURY_ODDS.get(injury_id, 0))

## A cut, a burn or a wet pavement roll. Returns true when it happens.
func try_injury(injury_id: String, rng: RandomNumberGenerator) -> bool:
	var odds := injury_odds(injury_id)
	if odds <= 0:
		return false
	if rng.randf() * 100.0 < odds:
		add_injury(injury_id)
		return true
	return false

## Pays the hospital to fix one injury now.
func treat_injury(injury_id: String) -> Dictionary:
	var data: Dictionary = INJURY_TABLE.get(injury_id, {})
	if data.is_empty() or not has_injury(injury_id):
		return {"ok": false, "reason": "You do not have that injury."}
	var cost := int(data["cost"])
	if money < cost:
		return {"ok": false, "reason": "You need $%d. Rest instead." % cost}
	money -= cost
	_remove_injury(injury_id)
	return {"ok": true, "reason": "The doctor fixed your %s for $%d." % [str(data["name"]).to_lower(), cost]}

## Free healing: rest days pass and the body mends.
func heal_injury(injury_id: String) -> Dictionary:
	if not has_injury(injury_id):
		return {"ok": false, "reason": "You do not have that injury."}
	for injury in injuries:
		if str(injury["id"]) == injury_id:
			injury["days_left"] = maxi(0, int(injury["days_left"]) - 3)
	_clean_injuries()
	return {"ok": true, "reason": "You rested and the injury is healing."}

func _remove_injury(injury_id: String) -> void:
	var kept: Array[Dictionary] = []
	for injury in injuries:
		if str(injury["id"]) != injury_id:
			kept.append(injury)
	injuries = kept

func _clean_injuries() -> void:
	var kept: Array[Dictionary] = []
	for injury in injuries:
		if int(injury["days_left"]) > 0:
			kept.append(injury)
		else:
			add_log_line("Your %s healed." % injury_name(str(injury["id"])).to_lower())
	injuries = kept

## Rain and wet clothes. Returns true when a new cold starts.
func add_wetness(minutes: float, rng: RandomNumberGenerator = null) -> bool:
	if not Weather.is_wet(weather):
		return false
	var rate := 0.3 if has_coat else 1.2
	wetness = clampf(wetness + minutes * rate, 0.0, 120.0)
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	if wetness >= 100.0 and illness == "" and rng.randf() < 0.7:
		illness = "cold"
		sick_days = 3
		add_log_line("You caught a cold in the rain.")
		add_moment("You caught a cold from the rain.")
		return true
	return false

## Dry off at home. This stops wet clothes from hurting Health.
func dry_off() -> Dictionary:
	var was_wet := wetness > 20.0
	wetness = 0.0
	if illness == "cold" and sick_days > 1:
		sick_days -= 1
	add_stat("health", 2.0)
	return {"ok": true, "reason": "You dried off and warmed up." if was_wet else "You are already dry."}

func is_sick() -> bool:
	return illness != ""

## A doctor clears a cold or the flu for $80.
func treat_cold() -> Dictionary:
	if illness == "":
		return {"ok": false, "reason": "You are not ill."}
	if money < 80:
		return {"ok": false, "reason": "You need $80 for the doctor."}
	money -= 80
	illness = ""
	sick_days = 0
	wetness = 0.0
	add_stat("health", 5.0)
	add_log_line("The doctor cleared your illness.")
	return {"ok": true, "reason": "The doctor cleared it for $80."}

func drink_water() -> Dictionary:
	add_need("thirst", 35.0)
	return {"ok": true, "reason": "You drank some water."}

## Drains the needs for the minutes that passed in the game clock.
func apply_minutes(amount: float) -> void:
	var hours := amount / 60.0
	var energy_drain := HOUR_ENERGY * Weather.energy_drain(weather) * hours
	if home_rest_bonus > 0.0:
		var used := minf(home_rest_bonus, energy_drain)
		home_rest_bonus -= used
		energy_drain -= used
	add_need("energy", -energy_drain)
	add_need("hunger", -HOUR_HUNGER * hours)
	add_need("hygiene", -HOUR_HYGIENE * hours)
	add_need("fun", -HOUR_FUN * hours)
	add_need("thirst", -HOUR_THIRST * Weather.thirst_drain(weather) * hours)
	if outside and Weather.is_wet(weather):
		add_wetness(amount)
	if wetness > 80.0:
		add_stat("health", -0.2 * hours)
	if illness == "cold":
		add_stat("health", -0.2 * hours)
	elif illness == "flu":
		add_stat("health", -0.5 * hours)
		add_need("energy", -1.0 * hours)
	if get_need("hunger") < 20.0:
		add_stat("health", -0.2 * hours)
		add_stat("happiness", -0.3 * hours)
	if get_need("thirst") < 15.0:
		add_stat("health", -0.15 * hours)
		add_stat("happiness", -0.2 * hours)
	if get_need("energy") < 15.0:
		add_stat("health", -0.15 * hours)

## A cheap meal. Returns {ok, reason}.
func eat_meal() -> Dictionary:
	if money < 5:
		return {"ok": false, "reason": "You need $5 for a meal."}
	money -= 5
	add_need("hunger", 30.0 + float(home_effects().get("hunger_home", 0.0)))
	add_stat("health", 1.0)
	add_skill("cooking", 1.0)
	return {"ok": true, "reason": "You ate a meal."}

func cook_meal() -> Dictionary:
	if money < 2:
		return {"ok": false, "reason": "You need $2 for food."}
	money -= 2
	add_need("hunger", 25.0 + float(home_effects().get("hunger_home", 0.0)))
	add_stat("happiness", 2.0)
	add_skill("cooking", 3.0)
	return {"ok": true, "reason": "You cooked a meal at home."}

func take_shower() -> Dictionary:
	add_need("hygiene", 45.0 + float(home_effects().get("hygiene_home", 0.0)))
	add_stat("happiness", 1.0)
	return {"ok": true, "reason": "You feel clean again."}

func _default_tasks() -> Array:
	return [
		{"id": "gym", "text": "Train at the gym", "money": 50, "done": false},
		{"id": "greet", "text": "Greet three people", "money": 40, "done": false},
		{"id": "restaurant", "text": "Eat at a restaurant", "money": 30, "done": false},
		{"id": "bank", "text": "Deposit money in the bank", "money": 60, "done": false},
		{"id": "sleep", "text": "Sleep at home", "money": 20, "done": false},
	]

func complete_task(task_id: String) -> bool:
	for task in tasks:
		if str(task["id"]) == task_id and not bool(task["done"]):
			task["done"] = true
			money += int(task["money"])
			add_log_line("Task done: %s. You got $%d." % [task["text"], int(task["money"])])
			return true
	return false

func task_done(task_id: String) -> bool:
	for task in tasks:
		if str(task["id"]) == task_id:
			return bool(task["done"])
	return false

func unlock(achievement: String) -> void:
	if not achievements.has(achievement):
		achievements.append(achievement)
		add_log_line("Achievement: %s" % achievement)

func add_skill(key: String, amount: float) -> void:
	if not skills.has(key):
		return
	skills[key] = snappedf(clampf(float(skills[key]) + amount, 0.0, 100.0), 0.1)

func get_skill(key: String) -> float:
	return float(skills.get(key, 0.0))

# ---------------------------------------------------------------- bank and loan

func bank_deposit(amount: int) -> Dictionary:
	if amount <= 0:
		return {"ok": false, "reason": "Choose an amount."}
	if money < amount:
		return {"ok": false, "reason": "You do not have that much money."}
	money -= amount
	bank += amount
	complete_task("bank")
	unlock("First bank deposit")
	return {"ok": true, "reason": "You put $%d in the bank." % amount}

func bank_withdraw(amount: int) -> Dictionary:
	if amount <= 0:
		return {"ok": false, "reason": "Choose an amount."}
	if bank < amount:
		return {"ok": false, "reason": "The bank has no more of your money."}
	bank -= amount
	money += amount
	return {"ok": true, "reason": "You took $%d from the bank." % amount}

func take_loan() -> Dictionary:
	if loan > 0:
		return {"ok": false, "reason": "You must pay back your loan first."}
	var amount := 2000
	loan = amount
	loan_days = 0
	money += amount
	add_log_line("You took a loan of $%d." % amount)
	return {"ok": true, "reason": "You got a loan of $%d. Pay it back with interest." % amount}

func repay_loan(amount: int) -> Dictionary:
	if loan <= 0:
		return {"ok": false, "reason": "You have no loan."}
	if money < amount:
		return {"ok": false, "reason": "You need $%d." % amount}
	var paid := mini(amount, loan)
	money -= paid
	loan -= paid
	if loan <= 0:
		loan = 0
		loan_days = 0
		add_log_line("You paid back your loan.")
		unlock("Free of debt")
	return {"ok": true, "reason": "You paid $%d. You still owe $%d." % [paid, loan]}

# ---------------------------------------------------------------- politics

func political_stage() -> int:
	return int(political.get("stage", 0))

func political_stage_name() -> String:
	return Politics.stage_name(political_stage())

func political_party() -> Dictionary:
	return Politics.party(str(political.get("party", "")))

func political_party_name() -> String:
	var data := political_party()
	return str(data.get("name", "No party"))

func political_days_to_election() -> int:
	return maxi(0, int(political.get("election_day", day)) - day)

func in_campaign() -> bool:
	return political_stage() >= 1 and political_days_to_election() <= 28

## One duty for the current office, once a day. Each office has its own work.
func do_political_duty() -> Dictionary:
	if political_stage() <= 0:
		return {"ok": false, "reason": "Join a party first."}
	if int(political.get("duty_day", 0)) == day:
		return {"ok": false, "reason": "You already did your duty today."}
	var stage := political_stage()
	if get_need("energy") < 5.0:
		return {"ok": false, "reason": "You are too tired for your duty."}
	add_need("energy", -5.0)
	political["duty_day"] = day
	var approval_gain := 1.0 + float(stage) * 0.4
	var support_gain := 0.5 if stage >= 2 else 0.0
	political["approval"] = clampf(political_approval() + approval_gain, 0.0, 100.0)
	political["support"] = clampf(political_support() + support_gain, 0.0, 100.0)
	var text := "You did your duty: %s" % Politics.stage_duty(stage).to_lower()
	add_log_line(text)
	return {"ok": true, "reason": "%s Approval +%.0f." % [text, approval_gain]}

func political_approval() -> float:
	return float(political.get("approval", 50.0))

func political_support() -> float:
	return float(political.get("support", 20.0))

func political_heat() -> float:
	return float(political.get("scandal_heat", 0.0))

func join_party(party_id: String) -> Dictionary:
	if age < 18:
		return {"ok": false, "reason": "You must be 18 to enter politics."}
	if political_stage() != 0:
		return {"ok": false, "reason": "You are already in politics."}
	var data := Politics.party(party_id)
	if data.is_empty():
		return {"ok": false, "reason": "Choose a party first."}
	political["stage"] = 1
	political["party"] = party_id
	political["support"] = float(data["support"])
	political["approval"] = 50.0
	political["election_day"] = day + 28
	political["last_result"] = {}
	political_funds = 250
	add_log_line("You joined the %s." % str(data["name"]))
	add_moment("You joined the %s as a volunteer." % str(data["name"]))
	return {"ok": true, "reason": "You joined the %s as a volunteer. The first election is on day %d." % [str(data["name"]), day + 28]}

## A campaign action: speech, ad, door knocking, promise or fund raising.
func do_campaign_action(action: String, extra: String = "") -> Dictionary:
	if political_stage() < 1:
		return {"ok": false, "reason": "Join a party first."}
	if not in_campaign():
		return {"ok": false, "reason": "The campaign period is closed."}
	if dead:
		return {"ok": false, "reason": "You are dead."}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + day * 17 + int(political.get("campaign_actions", 0))
	match action:
		"speech":
			var spot := Politics.SPEECH_SPOTS[0]
			for item in Politics.SPEECH_SPOTS:
				if str(item["id"]) == extra:
					spot = item
			if get_need("energy") < 10.0:
				return {"ok": false, "reason": "You are too tired to speak."}
			add_need("energy", -10.0)
			advance_clock(90.0)
			var gain := float(spot["support"]) + rng.randf_range(-1.0, 2.0) + political_approval() / 100.0
			if weather == "storm":
				gain -= 3.0
			political["support"] = clampf(political_support() + gain, 0.0, 100.0)
			political["campaign_actions"] = int(political.get("campaign_actions", 0)) + 1
			add_log_line("You spoke at the %s. Support %+.1f." % [str(spot["name"]), gain])
			return {"ok": true, "support": snappedf(gain, 0.1), "reason": "You spoke to %s at the %s. Support %+.1f." % [str(spot["crowd"]), str(spot["name"]), gain]}
		"ad":
			if political_funds < 80:
				return {"ok": false, "reason": "You need $80 in campaign money."}
			political_funds -= 80
			political["ads"] = int(political.get("ads", 0)) + 1
			political["support"] = clampf(political_support() + 4.0 + rng.randf_range(-1.0, 2.0), 0.0, 100.0)
			political["campaign_actions"] = int(political.get("campaign_actions", 0)) + 1
			return {"ok": true, "reason": "Your ad ran on the city radio. Support rose. Campaign money left: $%d." % political_funds}
		"door":
			if get_need("energy") < 8.0:
				return {"ok": false, "reason": "You are too tired to knock on doors."}
			add_need("energy", -8.0)
			advance_clock(70.0)
			political["doors"] = int(political.get("doors", 0)) + 1
			political["campaign_actions"] = int(political.get("campaign_actions", 0)) + 1
			political["support"] = clampf(political_support() + 3.0 + rng.randf_range(-1.0, 1.0), 0.0, 100.0)
			return {"ok": true, "reason": "You knocked on doors and met real voters. Support rose."}
		"fundraise":
			var gift := 120 + rng.randi_range(0, 80)
			political_funds += gift
			political["donors"] = int(political.get("donors", 0)) + 1
			political["donor_offer"] = 1
			return {"ok": true, "reason": "A donor gave $%d to your campaign. A favour may be asked later." % gift}
		_:
			return {"ok": false, "reason": "There is no such campaign action."}

func make_promise(promise_id: String) -> Dictionary:
	if political_stage() < 1:
		return {"ok": false, "reason": "Join a party first."}
	var data := Politics.promise(promise_id)
	if data.is_empty():
		return {"ok": false, "reason": "There is no such promise."}
	var promises: Array = political.get("promises", [])
	if promises.has(promise_id):
		return {"ok": false, "reason": "You already made that promise."}
	promises.append(promise_id)
	political["promises"] = promises
	political["support"] = clampf(political_support() + float(data["support"]), 0.0, 100.0)
	political["approval"] = clampf(political_approval() + float(data["approval"]), 0.0, 100.0)
	return {"ok": true, "reason": "You promised: %s." % str(data["text"])}

func accept_donor() -> Dictionary:
	if political_stage() < 1:
		return {"ok": false, "reason": "You have no campaign."}
	political_funds += 200
	political["donor_offer"] = 0
	political["scandal_heat"] = minf(100.0, political_heat() + 8.0)
	political["approval"] = clampf(political_approval() - 1.0, 0.0, 100.0)
	add_log_line("You took a donor's money. People will remember.")
	return {"ok": true, "reason": "You took $200 of campaign money. The donor wants a favour later."}

func refuse_donor() -> Dictionary:
	political["donor_offer"] = 0
	political["support"] = clampf(political_support() - 1.0, 0.0, 100.0)
	return {"ok": true, "reason": "You refused the donor. Your campaign is clean, but poorer."}

## A donor asks for a favour and offers your own money, not campaign money.
func take_bribe(amount: int = 300) -> Dictionary:
	if political_stage() < 2:
		return {"ok": false, "reason": "No one bribes a volunteer."}
	money += amount
	political["bribe_offer"] = 0
	political["scandal_heat"] = minf(100.0, political_heat() + 18.0)
	political["approval"] = clampf(political_approval() - 3.0, 0.0, 100.0)
	political_funds = maxi(0, political_funds)
	add_log_line("You took a bribe of $%d." % amount)
	return {"ok": true, "reason": "You took $%d for yourself. Campaign money did not change. The risk rose." % amount}

func refuse_bribe() -> Dictionary:
	political["bribe_offer"] = 0
	political["support"] = clampf(political_support() + 1.0, 0.0, 100.0)
	return {"ok": true, "reason": "You refused the bribe. Your name stays clean."}

func trigger_scandal(source: String = "A reporter found a payment") -> Dictionary:
	political["scandal_heat"] = maxf(political_heat(), 78.0)
	political["scandal_day"] = day
	political["approval"] = clampf(political_approval() - 12.0, 0.0, 100.0)
	political["support"] = clampf(political_support() - 6.0, 0.0, 100.0)
	add_log_line("Scandal: %s." % source)
	add_moment("A scandal hit your career: %s." % source)
	return {"ok": true, "reason": "%s. Your approval fell." % source}

## The player answers the press. A high heat can end the career.
func answer_scandal(choice: String) -> Dictionary:
	var heat := political_heat()
	var reason := "You denied it. The story stays alive."
	match choice:
		"admit":
			political["approval"] = clampf(political_approval() - 8.0, 0.0, 100.0)
			political["support"] = clampf(political_support() - 5.0, 0.0, 100.0)
			political["scandal_heat"] = maxf(0.0, heat - 25.0)
			reason = "You admitted it. People respect honesty, but they are angry."
		"cover":
			money = maxi(0, money - 100)
			political["scandal_heat"] = minf(100.0, heat + 12.0)
			political["approval"] = clampf(political_approval() - 4.0, 0.0, 100.0)
			reason = "You paid to cover it up. The risk rose."
		_:
			political["approval"] = clampf(political_approval() - 3.0, 0.0, 100.0)
			political["scandal_heat"] = minf(100.0, heat + 5.0)
	if political_heat() >= 70.0 and political_stage() >= 3:
		fall_from_power("The scandal forced you out.")
		return {"ok": true, "fell": true, "reason": reason + " You fell from power."}
	return {"ok": true, "fell": false, "reason": reason}

func rival_leak() -> Dictionary:
	political["support"] = clampf(political_support() - 8.0, 0.0, 100.0)
	political["approval"] = clampf(political_approval() - 4.0, 0.0, 100.0)
	political["scandal_heat"] = minf(100.0, political_heat() + 10.0)
	political["rival_leak_day"] = day
	add_log_line("Your rival leaked a story about you.")
	return {"ok": true, "reason": "Your rival leaked a story. Support and approval fell."}

func hold_political_election(rng: RandomNumberGenerator = null, force: bool = false) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = seed + day * 31
	var stage := political_stage()
	if stage < 1:
		return {"ok": false, "reason": "Join a party first."}
	if not force and day < int(political.get("election_day", 0)):
		return {"ok": false, "reason": "Election day is day %d." % int(political["election_day"])}
	var rival_data := _top_rival()
	var result: Dictionary = Politics.election_result(political, city, rng, weather, town_citizens, rival_data)
	var old_stage := stage
	political["last_result"] = result
	if bool(result["won"]):
		var next_stage := mini(8, stage + 1)
		political["stage"] = next_stage
		political["approval"] = 55.0
		political["support"] = 45.0
		political["seats"] = int(result["seats"]) if next_stage >= 4 else 0
		political["scandal_heat"] = maxf(0.0, political_heat() - 15.0)
		political["election_day"] = day + 1460
		political_record.append("Won the %s election on day %d with %d of %d votes." % [Politics.stage_name(next_stage), day, int(result["own_votes"]), int(result["total_votes"])])
		add_moment("You became %s with %d votes of %d citizens." % [Politics.stage_name(next_stage), int(result["own_votes"]), int(result["total_votes"])])
		_add_dynasty_office(Politics.stage_name(next_stage))
	else:
		political["election_day"] = day + 1460
		political_record.append("Lost the election on day %d." % day)
		if stage > 1:
			political["stage"] = stage - 1
		political["approval"] = clampf(political_approval() - 10.0, 0.0, 100.0)
	var word := "won"
	if not bool(result["won"]):
		word = "lost"
	if not bool(result["won"]):
		var rival_name := str(result.get("rival_name", "A rival"))
		political_record.append("Lost to %s on day %d: %d votes to %d." % [rival_name, day, int(result["own_votes"]), int(result["rival_votes"])])
	CityState.add_news(city, day, "%s %s the election for %s. %d votes of %d citizens." % [first_name, word, Politics.stage_name(political_stage()).to_lower(), int(result["own_votes"]), int(result["total_votes"])])
	result["ok"] = true
	result["old_stage"] = old_stage
	result["new_stage"] = political_stage()
	result["new_stage_name"] = political_stage_name()
	if old_stage == 4:
		result["seat_lines"] = Politics.seat_lines(float(result["share"]), political_party_name())
	else:
		result["seat_lines"] = []
	return result

## Drops one step. A mayor can become a council member again.
func step_down(reason: String = "You lost your place.") -> Dictionary:
	var stage := political_stage()
	if stage <= 0:
		return {"ok": false, "reason": "You are not in politics."}
	political["stage"] = maxi(1, stage - 1)
	political["approval"] = clampf(political_approval() - 8.0, 0.0, 100.0)
	political_record.append("Stepped down from %s on day %d. %s" % [Politics.stage_name(stage), day, reason])
	add_log_line(reason)
	return {"ok": true, "reason": reason, "stage": political_stage()}

func fall_from_power(reason: String) -> Dictionary:
	var old_stage := political_stage()
	political["stage"] = 0
	political["approval"] = 35.0
	political["support"] = 20.0
	political["seats"] = 0
	political["last_result"] = {}
	political_funds = 0
	political_record.append("Fell from %s on day %d. %s" % [Politics.stage_name(old_stage), day, reason])
	add_moment("You fell from power: %s" % reason)
	add_log_line("You fell from power. Your money and your record stay with you.")
	return {"ok": true, "reason": "You fell from power. Your money and your record stay with you."}

func pass_law(law_id: String) -> Dictionary:
	if political_stage() < 3:
		return {"ok": false, "reason": "You need a council seat to pass a law."}
	var data := Politics.law(law_id)
	if data.is_empty():
		return {"ok": false, "reason": "There is no such law."}
	var laws: Array = political.get("laws", [])
	if laws.has(law_id):
		return {"ok": false, "reason": "That law is already in force."}
	var cost := int(data["cost"])
	if political_funds < cost:
		return {"ok": false, "reason": "You need $%d in campaign money." % cost}
	political_funds -= cost
	laws.append(law_id)
	political["laws"] = laws
	political["approval"] = clampf(political_approval() + float(data["approval"]), 0.0, 100.0)
	city["laws_active"] = laws.duplicate()
	_apply_law_to_city(law_id)
	political_record.append("Passed the law: %s." % str(data["name"]))
	add_log_line("You passed the law: %s." % str(data["name"]))
	return {"ok": true, "reason": "The law passed: %s" % str(data["text"]), "law": data}

func _apply_law_to_city(law_id: String) -> void:
	CityState.ensure(city)
	match law_id:
		"tax_cut":
			city["tax_rate"] = 0.18
			city["public_mood"] = clampf(float(city["public_mood"]) + 3.0, 0.0, 100.0)
		"tax_up":
			city["tax_rate"] = 0.24
			city["public_mood"] = clampf(float(city["public_mood"]) - 4.0, 0.0, 100.0)
		"fund_hospital":
			city["hospital_funded"] = true
			city["public_mood"] = clampf(float(city["public_mood"]) + 4.0, 0.0, 100.0)
		"build_homes":
			city["homes_built"] = true
			city["public_mood"] = clampf(float(city["public_mood"]) + 3.0, 0.0, 100.0)
		"hire_police":
			city["police_bonus"] = int(city.get("police_bonus", 0)) + 2
			city["public_mood"] = clampf(float(city["public_mood"]) + 3.0, 0.0, 100.0)
		"fix_roads":
			city["roads_fixed"] = true
			city["demand"] = clampf(float(city["demand"]) + 6.0, 10.0, 90.0)
		"legalise":
			city["crime_law"] = "legal"
			city["public_mood"] = clampf(float(city["public_mood"]) + 2.0, 0.0, 100.0)
		"ban":
			city["crime_law"] = "ban"
			city["public_mood"] = clampf(float(city["public_mood"]) - 2.0, 0.0, 100.0)
		"food_subsidy":
			city["food_subsidy"] = true
			city["public_mood"] = clampf(float(city["public_mood"]) + 5.0, 0.0, 100.0)
		"close_factory":
			city["factory_closed"] = true
			city["public_mood"] = clampf(float(city["public_mood"]) - 8.0, 0.0, 100.0)
	Economy.ensure(city)
	Economy._refresh_rates(city)

func political_tick(rng: RandomNumberGenerator) -> Array:
	var lines: Array = []
	if political_stage() <= 0:
		return lines
	var stage := political_stage()
	var mood := float(city.get("public_mood", 50.0)) if not city.is_empty() else 50.0
	var approval := political_approval()
	approval += (mood - approval) * 0.025
	# A job lifts approval. Joblessness and dear food pull it down.
	if age >= ADULT_AGE:
		approval += 0.20 if employed else -0.15
	var bread_ratio := Economy.price(city, "bread") / maxf(0.01, Economy.base_price("bread"))
	if bread_ratio > 1.3:
		approval -= (bread_ratio - 1.3) * 1.8
	elif bread_ratio < 0.9:
		approval += 0.25
	# The town paper already carried its own effect. A scandal is separate.
	political["approval"] = clampf(approval, 0.0, 100.0)
	political["scandal_heat"] = maxf(0.0, political_heat() - 0.7)
	for line in _rival_tick(rng):
		lines.append(line)
	if political_days_to_election() == 28:
		lines.append("The campaign period started. Election day is day %d." % int(political["election_day"]))
	if political_days_to_election() == 0:
		lines.append("Election day. Open Politics on your phone to vote.")
	if stage >= 3 and int(political.get("bribe_offer", 0)) == 0 and rng.randf() < 0.012:
		political["bribe_offer"] = 1
		lines.append("A donor offered you $300 for a favour. Open Politics to answer.")
	if stage >= 1 and int(political.get("donor_offer", 0)) == 0 and rng.randf() < 0.02:
		political["donor_offer"] = 1
		lines.append("A donor wants to help your campaign. Open Politics to answer.")
	if stage >= 3 and political_heat() > 20.0 and int(political.get("rival_leak_day", 0)) != day and rng.randf() < 0.02:
		rival_leak()
		lines.append("Your rival leaked a story about you.")
	if stage >= 3 and political_heat() > 35.0 and rng.randf() < 0.01:
		trigger_scandal("A reporter found an old payment")
		lines.append("A scandal broke. Open Politics to answer the press.")
	if stage >= 3 and political_approval() <= 4.0:
		fall_from_power("Your approval fell to almost nothing.")
		lines.append("You fell from power.")
	return lines

func political_snapshot() -> Dictionary:
	var top_rival := _top_rival()
	return {
		"stage": political_stage(),
		"stage_name": political_stage_name(),
		"stage_duty": Politics.stage_duty(political_stage()),
		"party": political_party_name(),
		"party_id": str(political.get("party", "")),
		"support": snappedf(political_support(), 0.1),
		"approval": snappedf(political_approval(), 0.1),
		"funds": political_funds,
		"election_day": int(political.get("election_day", 0)),
		"days_to_election": political_days_to_election(),
		"campaign": in_campaign(),
		"heat": snappedf(political_heat(), 0.1),
		"seats": int(political.get("seats", 0)),
		"laws": (political.get("laws", []) as Array).duplicate(),
		"laws_count": (political.get("laws", []) as Array).size(),
		"duty_done": int(political.get("duty_day", 0)) == day,
		"town_citizens": town_citizens,
		"rival_name": str(top_rival.get("name", "No rival")),
		"rival_spend": int(top_rival.get("spend", 0)),
		"rival_respect": int(top_rival.get("respect", 0)),
		"rival_anger": int(top_rival.get("anger", 0)),
		"bribe_offer": int(political.get("bribe_offer", 0)) == 1,
		"donor_offer": int(political.get("donor_offer", 0)) == 1,
		"next_stage": Politics.stage_name(mini(8, political_stage() + 1)),
		"last_result": (political.get("last_result", {}) as Dictionary).duplicate(true),
	}

func economy_snapshot() -> Dictionary:
	return {
		"rows": Economy.page_rows(city),
		"cycle": Economy.cycle(city),
		"cycle_name": Economy.cycle_name(city),
		"inflation": Economy.inflation_percent(city),
		"inflation_index": Economy.inflation_index(city),
		"wage_index": Economy.wage_index(city),
		"rent_index": Economy.rent_index(city),
		"loan_rate": Economy.loan_rate(city),
		"savings_rate": Economy.savings_rate(city),
		"history": Economy.history(city).duplicate(true),
		"drivers": Economy.driver_text(city),
		"stock": goods_stock.duplicate(),
		"paper": (paper.get("stories", []) as Array).duplicate(true),
	}

func economy_good_price(good_id: String) -> int:
	return Economy.price_int(city, good_id)

## Keeps the market aware of what the player stores at home.
func _sync_stock_holding() -> void:
	Economy.ensure(city)
	var economy: Dictionary = city["economy"]
	var held := {}
	for key in goods_stock:
		held[key] = int(goods_stock[key])
	economy["player_stock"] = held

## Buy at today's price and keep it at home. Sell when the price is higher.
func buy_good_stock(good_id: String, count: int = 1) -> Dictionary:
	if not goods_stock.has(good_id):
		return {"ok": false, "reason": "That good cannot be stored."}
	var price := Economy.price_int(city, good_id)
	var cost := price * count
	if money < cost:
		return {"ok": false, "reason": "You need $%d." % cost}
	if int(goods_stock[good_id]) + count > 50:
		return {"ok": false, "reason": "You have no room for more."}
	money -= cost
	goods_stock[good_id] = int(goods_stock[good_id]) + count
	_move_market_with_stock(good_id, count, true)
	add_log_line("You stored %d %s for $%d." % [count, good_id, cost])
	return {"ok": true, "reason": "You bought %d %s at $%d each. Your stock moves the market." % [count, good_id, price]}

func sell_good_stock(good_id: String, count: int = 1) -> Dictionary:
	if not goods_stock.has(good_id) or int(goods_stock[good_id]) < count:
		return {"ok": false, "reason": "You do not have that many."}
	var price := Economy.price_int(city, good_id)
	goods_stock[good_id] = int(goods_stock[good_id]) - count
	var earned := price * count
	money += earned
	_move_market_with_stock(good_id, count, false)
	add_log_line("You sold %d %s for $%d." % [count, good_id, earned])
	return {"ok": true, "reason": "You sold %d %s at $%d each." % [count, good_id, price]}

## The player is a real buyer. A big holding takes goods off the market.
func _move_market_with_stock(good_id: String, count: int, bought: bool) -> void:
	Economy.ensure(city)
	var economy: Dictionary = city["economy"]
	var goods: Dictionary = economy["goods"]
	if not goods.has(good_id):
		return
	var state: Dictionary = goods[good_id]
	if bought:
		state["demand"] = clampf(float(state["demand"]) + float(count) * 1.2, 1.0, 120.0)
		state["price"] = float(state["price"]) * (1.0 + 0.012 * float(count))
	else:
		state["supply"] = clampf(float(state["supply"]) + float(count) * 1.2, 1.0, 120.0)
		state["price"] = float(state["price"]) * maxf(0.60, 1.0 - 0.012 * float(count))
	var held := {}
	for key in goods_stock:
		held[key] = int(goods_stock[key])
	economy["player_stock"] = held
	Economy._refresh_rates(city)

# ---------------------------------------------------------------- dynasty, rivals and the paper

func _reset_dynasty() -> void:
	dynasty = {
		"family_name": "Bell",
		"generation": 2,
		"members": [
			{"name": "Mara Bell", "gen": 0, "relation": "Grandparent", "born_day": -25550,
				"died_day": -3650, "job": "Retired teacher", "office": "", "money": 0,
				"reputation": 55, "alive": false},
			{"name": "Dora Bell", "gen": 1, "relation": "Parent", "born_day": -14600,
				"died_day": 0, "job": "Nurse", "office": "Council member", "money": 2400,
				"reputation": 61, "alive": true},
			{"name": first_name + " Bell", "gen": 2, "relation": "You", "born_day": 0,
				"died_day": 0, "job": job, "office": "", "money": money,
				"reputation": reputation, "alive": true},
		],
	}

func _current_member() -> Dictionary:
	var members: Array = dynasty.get("members", [])
	var generation := int(dynasty.get("generation", 0))
	for i in range(members.size() - 1, -1, -1):
		var member: Dictionary = members[i]
		if int(member.get("gen", -1)) == generation:
			return member
	if not members.is_empty():
		return members[members.size() - 1]
	return {}

func _add_dynasty_office(office: String) -> void:
	var member := _current_member()
	if member.is_empty():
		return
	member["office"] = office
	member["reputation"] = reputation
	member["money"] = money

func family_tree() -> Array:
	return (dynasty.get("members", []) as Array).duplicate(true)

func dynasty_generation() -> int:
	return int(dynasty.get("generation", 0))

func has_heir() -> bool:
	return dead and not dynasty.is_empty() and dynasty_generation() >= 0

func _heir_name() -> String:
	var names := ["Sam", "Nora", "Leo", "Ada", "Finn", "Iris", "Owen", "June"]
	var index := maxi(0, dynasty_generation() - 1) % names.size()
	return str(names[index])

## The child takes the money, the home, the job level and the reputation.
func continue_as_heir() -> Dictionary:
	if not dead:
		return {"ok": false, "reason": "You are still alive."}
	if dynasty.is_empty():
		_reset_dynasty()
	var parent := _current_member()
	if not parent.is_empty():
		parent["alive"] = false
		parent["died_day"] = day
		parent["job"] = job
		parent["money"] = money
		parent["reputation"] = reputation
		parent["office"] = political_stage_name() if political_stage() > 0 else str(parent.get("office", ""))
	var inherited_money := money
	var inherited_home := home
	var inherited_home_kind := home_kind
	var inherited_rent := rent
	var inherited_mortgage := mortgage_left
	var inherited_job := job
	var inherited_employed := employed
	var inherited_career := career_id
	var inherited_salary := salary
	var inherited_promotions := promotions
	var inherited_job_difficulty := job_difficulty
	var inherited_rep := reputation
	var inherited_bank := bank
	var generation := dynasty_generation() + 1
	var child_name := _heir_name()
	dynasty["generation"] = generation
	var members: Array = dynasty["members"]
	members.append({"name": child_name + " " + str(dynasty.get("family_name", "Bell")),
		"gen": generation, "relation": "Child", "born_day": -18 * 365, "died_day": 0,
		"job": inherited_job, "office": "", "money": inherited_money,
		"reputation": inherited_rep, "alive": true})
	dynasty["members"] = members
	first_name = child_name
	age = 18
	dead = false
	death_cause = ""
	money = inherited_money
	bank = inherited_bank
	home = inherited_home
	home_kind = inherited_home_kind
	rent = inherited_rent
	mortgage_left = inherited_mortgage
	job = inherited_job
	employed = inherited_employed
	career_id = inherited_career
	salary = inherited_salary
	promotions = inherited_promotions
	job_difficulty = inherited_job_difficulty
	reputation = inherited_rep
	_reset_stats()
	stats["health"] = 88.0
	stats["happiness"] = 65.0
	stats["smarts"] = 55.0
	set_need("energy", 100.0)
	set_need("hunger", 90.0)
	set_need("hygiene", 100.0)
	set_need("fun", 70.0)
	set_need("thirst", 100.0)
	political = Politics.new_state()
	political_funds = 0
	political_record.clear()
	next_birthday_day = day + 365
	shift_day = day
	shift_done = true
	_begin_shift_day()
	add_log_line("You are %s. You inherited your family's money, home and work." % first_name)
	add_moment("A new generation began: %s." % first_name)
	return {"ok": true, "reason": "You play as %s, generation %d. Money $%d, home %s, job %s, reputation %d." % [first_name, generation, money, home, job, reputation]}

func _reset_rivals() -> void:
	rivals.clear()
	for item in Politics.RIVALS:
		rivals.append({
			"name": str(item["name"]),
			"party": str(item["party"]),
			"respect": int(item["respect"]),
			"anger": int(item["anger"]),
			"spend": int(item["spend"]),
			"last_day": 0,
			"wins": 0,
			"exposed": false,
			"story": "Waiting for a chance.",
		})

func rival_snapshot() -> Array:
	return rivals.duplicate(true)

func rival_by_name(rival_name: String) -> Dictionary:
	for rival in rivals:
		if str(rival["name"]) == rival_name:
			return rival
	return {}

func _top_rival() -> Dictionary:
	var best := {}
	var best_score := -9999.0
	for rival in rivals:
		var score := float(rival.get("respect", 0)) + float(rival.get("spend", 0)) / 180.0
		if score > best_score:
			best_score = score
			best = rival
	return best

## Rivals act on their own. They spread rumours, take a shift or spend on a campaign.
func _rival_tick(rng: RandomNumberGenerator) -> Array:
	var lines: Array = []
	for rival in rivals:
		if day - int(rival.get("last_day", 0)) < 3:
			continue
		if rng.randf() > 0.35:
			continue
		rival["last_day"] = day
		var rival_name := str(rival["name"])
		var roll := rng.randi_range(0, 2)
		if roll == 0:
			rival["anger"] = mini(100, int(rival["anger"]) + 2)
			rival["respect"] = maxi(0, int(rival["respect"]) - 1)
			political["approval"] = clampf(political_approval() - 2.0, 0.0, 100.0)
			reputation = maxi(0, reputation - 2)
			rival["story"] = "Spread a rumour about %s." % first_name
			CityState.add_news(city, day, "%s spread a rumour about %s." % [rival_name, first_name])
			lines.append("%s spread a rumour about you. Approval fell." % rival_name)
		elif roll == 1 and employed and shift_day == day and not shift_done:
			shift_done = true
			shift_stolen_day = day
			shift_stolen_by = rival_name
			rival["anger"] = mini(100, int(rival["anger"]) + 1)
			rival["story"] = "Took %s's work shift." % first_name
			CityState.add_news(city, day, "%s took %s's work shift today." % [rival_name, first_name])
			lines.append("%s took your shift today. No pay for that shift." % rival_name)
		else:
			rival["spend"] = int(rival["spend"]) + 120
			rival["respect"] = mini(100, int(rival["respect"]) + 1)
			rival["story"] = "Campaigning with $%d." % int(rival["spend"])
			lines.append("%s is campaigning and spending money." % rival_name)
	return lines

func help_rival(rival_name: String) -> Dictionary:
	var rival := rival_by_name(rival_name)
	if rival.is_empty():
		return {"ok": false, "reason": "There is no such rival."}
	if money < 200:
		return {"ok": false, "reason": "You need $200 to help."}
	money -= 200
	rival["respect"] = mini(100, int(rival["respect"]) + 10)
	rival["anger"] = maxi(0, int(rival["anger"]) - 8)
	rival["story"] = "%s helped me with $200." % first_name
	political["approval"] = clampf(political_approval() + 1.0, 0.0, 100.0)
	add_log_line("You helped %s. Respect rose." % rival_name)
	return {"ok": true, "reason": "You gave %s $200. Respect %d, anger %d." % [rival_name, int(rival["respect"]), int(rival["anger"])]}

func expose_rival(rival_name: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var rival := rival_by_name(rival_name)
	if rival.is_empty():
		return {"ok": false, "reason": "There is no such rival."}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = seed + day * 41 + rival_name.length()
	if money < 150:
		return {"ok": false, "reason": "You need $150 to dig for a story."}
	money -= 150
	var chance := 0.55 + float(rival.get("anger", 0)) / 400.0
	if rng.randf() < chance:
		rival["respect"] = maxi(0, int(rival["respect"]) - 15)
		rival["anger"] = mini(100, int(rival["anger"]) + 20)
		rival["exposed"] = true
		rival["story"] = "%s exposed something about me." % first_name
		political["approval"] = clampf(political_approval() + 3.0, 0.0, 100.0)
		reputation = mini(100, reputation + 2)
		add_log_line("You exposed %s." % rival_name)
		return {"ok": true, "success": true, "reason": "The story held. %s lost respect. Approval rose." % rival_name}
	rival["anger"] = mini(100, int(rival["anger"]) + 10)
	political["approval"] = clampf(political_approval() - 2.0, 0.0, 100.0)
	rival["story"] = "%s tried to expose me and failed." % first_name
	return {"ok": true, "success": false, "reason": "The story failed. %s is angry now." % rival_name}

func _reset_paper() -> void:
	paper = {"stories": [], "last_day": 0, "suppressed_until": 0}

func paper_snapshot() -> Array:
	return (paper.get("stories", []) as Array).duplicate(true)

func _add_paper_story(headline: String, text: String, tone: int) -> void:
	var stories: Array = paper.get("stories", [])
	stories.append({"day": day, "headline": headline, "text": text, "tone": tone})
	while stories.size() > 12:
		stories.remove_at(0)
	paper["stories"] = stories

## One weekly paper built from real events. It names the player.
func _paper_tick(rng: RandomNumberGenerator) -> void:
	if int(paper.get("last_day", 0)) == day:
		return
	if day % 7 != 0:
		return
	paper["last_day"] = day
	if int(paper.get("suppressed_until", 0)) >= day:
		_add_paper_story("A quiet week for %s" % first_name,
			"The editor held a story about %s. No new story ran this week." % first_name, 0)
		return
	var tone := 1
	var headline := "%s lives a quiet week" % first_name
	var text := "%s went to work, came home and met neighbours. The town has little news." % first_name
	var bread := Economy.price(city, "bread")
	var bread_base := Economy.base_price("bread")
	if political.get("scandal_heat", 0.0) > 25.0:
		tone = -6
		headline = "Questions follow %s" % first_name
		text = "The town paper asked %s about a payment. The story is not closed." % first_name
	elif last_crime != "" and wanted > 0:
		tone = -5
		headline = "%s named in a crime report" % first_name
		text = "People saw %s near a %s. The police want a word." % [first_name, last_crime]
	elif bread > bread_base * 1.35:
		tone = -4
		headline = "Bread at $%d: %s under pressure" % [int(round(bread)), first_name]
		text = "A loaf costs $%d today. Shoppers blame the people in charge, including %s." % [int(round(bread)), first_name]
	elif political_days_to_election() <= 28 and political_stage() > 0:
		tone = 2
		headline = "%s takes the campaign to the streets" % first_name
		text = "%s spoke to voters this week. The election is on day %d." % [first_name, int(political.get("election_day", day))]
	elif not political_record.is_empty():
		var last_line := str(political_record[political_record.size() - 1])
		tone = 3 if last_line.begins_with("Won") else -2
		headline = "%s: %s" % [first_name, last_line]
		text = "The town paper reports: %s" % last_line
	elif int(_top_rival().get("anger", 0)) > 40:
		tone = -3
		var rival_name := str(_top_rival().get("name", "A rival"))
		headline = "%s and %s clash in the street" % [first_name, rival_name]
		text = "%s said hard words about %s. People took sides." % [rival_name, first_name]
	elif bread < bread_base * 0.85:
		tone = 3
		headline = "Cheap bread, good week for %s" % first_name
		text = "Bread costs $%d. Families have more left in the purse." % int(round(bread))
	_add_paper_story(headline, text, tone)
	political["approval"] = clampf(political_approval() + float(tone), 0.0, 100.0)
	reputation = clampi(reputation + int(sign(float(tone))) * 2, 0, 100)
	CityState.add_news(city, day, "Town paper: %s" % headline)
	add_log_line("The town paper wrote: %s" % headline)

## Pay to hold one story. The payment can fail and become a bigger story.
func pay_journalist(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = seed + day * 53 + int(political_heat())
	if money < 300:
		return {"ok": false, "reason": "You need $300 for the journalist."}
	money -= 300
	var chance := 0.72 - political_heat() / 200.0
	if rng.randf() < chance:
		paper["suppressed_until"] = day + 7
		add_log_line("You paid a journalist to hold a story.")
		return {"ok": true, "success": true, "reason": "The journalist held the story for one week."}
	trigger_scandal("The journalist took your $300 and printed a bigger story")
	_add_paper_story("%s tried to bury a story" % first_name,
		"The payment became the story. %s has questions to answer." % first_name, -8)
	political["approval"] = clampf(political_approval() - 6.0, 0.0, 100.0)
	return {"ok": true, "success": false, "reason": "The payment failed. The story is bigger now."}

# ---------------------------------------------------------------- people

func add_contact(person_name: String, job_name: String, home_name: String) -> void:
	for contact in contacts:
		if str(contact["name"]) == person_name:
			return
	contacts.append({
		"name": person_name,
		"job": job_name,
		"home": home_name,
		"friendship": 0,
		"birthday_in": 10 + contacts.size() * 7,
	})

func friendship_of(person_name: String) -> int:
	for contact in contacts:
		if str(contact["name"]) == person_name:
			return int(contact["friendship"])
	return 0

## Greets a person and raises the friendship value.
func greet(person_name: String) -> Dictionary:
	for contact in contacts:
		if str(contact["name"]) == person_name:
			var gain := 3 + int(get_stat("looks") / 40.0) + int(get_skill("charm") / 25.0)
			contact["friendship"] = mini(100, int(contact["friendship"]) + gain)
			add_stat("happiness", 1.0)
			add_skill("charm", 0.5)
			if int(contact["friendship"]) >= 20:
				unlock("Made a friend")
			var friends := 0
			for person in contacts:
				if int(person["friendship"]) > 0:
					friends += 1
			if friends >= 3:
				complete_task("greet")
			return {
				"ok": true,
				"name": person_name,
				"friendship": int(contact["friendship"]),
			}
	return {"ok": false, "name": person_name, "friendship": 0}

func add_message(from_name: String, text: String) -> void:
	messages.append({"from": from_name, "text": text, "day": day})
	while messages.size() > 20:
		messages.remove_at(0)

# ---------------------------------------------------------------- crime

func crime_risk(crime_id: String) -> int:
	var risk := Crime.risk(crime_id, self, crime_context)
	risk += int(city.get("police_bonus", 0)) * 4
	if str(city.get("crime_law", "")) == "legal":
		risk -= 5
	elif str(city.get("crime_law", "")) == "ban":
		risk += 3
	return clampi(risk, 1, 95)

func crime_blocked(crime_id: String) -> String:
	return Crime.blocked_reason(crime_id, self, crime_context)

func has_record() -> bool:
	return convictions > 0

## Commits a crime with a real roll. The risk is the percent of trouble.
func commit_crime(crime_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var def: Dictionary = Crime.get_crime(crime_id)
	if def.is_empty():
		return {"ok": false, "reason": "There is no such crime."}
	var block := Crime.blocked_reason(crime_id, self, crime_context)
	if block != "":
		return {"ok": false, "reason": block}
	var risk := Crime.risk(crime_id, self, crime_context)
	var roll := rng.randi_range(1, 100)
	var caught := roll <= risk
	var witnesses := int(crime_context.get("witnesses", 0))
	var pay := 0
	var reported := false
	if not caught:
		pay = Crime.pay_for(crime_id, rng)
		money += pay
		if crime_id in ["shoplift", "burgle", "mug", "car"]:
			stolen_goods.append("Stolen goods")
		elif crime_id == "pawn":
			stolen_goods.clear()
	if witnesses > 0 and rng.randf() < 0.22 + float(witnesses) * 0.12:
		reported = true
	if caught:
		wanted = clampi(maxi(2, wanted + 1), 0, 5)
	elif reported:
		wanted = clampi(wanted + 1, 1, 5)
	last_crime = crime_id
	if caught or reported:
		start_chase(crime_id)
	if witnesses > 0:
		add_reputation(-4)
	var result := {
		"ok": true,
		"name": str(def["name"]),
		"success": not caught,
		"caught": caught,
		"reported": reported,
		"risk": risk,
		"roll": roll,
		"money": pay,
		"wanted": wanted,
		"chase": chase_active,
		"witnesses": witnesses,
	}
	if caught:
		add_log_line("You were caught during a crime.")
	elif reported:
		add_log_line("A witness reported you.")
	else:
		add_log_line("You got away with: %s. +$%d." % [str(def["name"]).to_lower(), pay])
	return result

func start_chase(crime_id: String) -> void:
	chase_active = true
	chase_time = 18.0
	chase_crime = crime_id
	wanted = maxi(wanted, 1)

## One step of a police chase. Returns "chasing", "escaped" or "caught".
func chase_tick(delta: float, near_safe_door: bool) -> String:
	if not chase_active:
		return "none"
	if near_safe_door:
		chase_active = false
		wanted = maxi(0, wanted - 1)
		add_log_line("You lost the police and reached a safe door.")
		return "escaped"
	chase_time -= delta
	if chase_time <= 0.0:
		chase_active = false
		add_log_line("The police caught you.")
		return "caught"
	return "chasing"

## The court. A lawyer costs money and raises the odds of going free.
func go_to_court(rng: RandomNumberGenerator, use_lawyer: bool) -> Dictionary:
	if last_crime == "":
		return {"ok": false, "reason": "There is no charge."}
	if use_lawyer:
		if money < LAWYER_FEE:
			return {"ok": false, "reason": "You need $%d for a lawyer." % LAWYER_FEE}
		money -= LAWYER_FEE
	var chance := Crime.verdict_base(last_crime, convictions)
	if use_lawyer:
		chance += 25
	chance = clampi(chance, 5, 95)
	var roll := rng.randi_range(1, 100)
	var innocent := roll <= chance
	wanted = 0
	chase_active = false
	if innocent:
		add_log_line("The court found you not guilty.")
		return {"ok": true, "verdict": "not guilty", "chance": chance, "roll": roll, "lawyer": use_lawyer}
	var fine := Crime.fine(last_crime)
	money -= fine
	var days := Crime.sentence_days(last_crime) + convictions
	in_prison = true
	prison_days = days
	prison_reason = last_crime
	if not record.has(last_crime):
		record.append(last_crime)
	convictions += 1
	add_log_line("The court found you guilty. %d days in prison." % days)
	add_moment("You went to prison for %d days." % days)
	add_reputation(-8)
	return {"ok": true, "verdict": "guilty", "days": days, "fine": fine,
		"chance": chance, "roll": roll, "lawyer": use_lawyer}

func prison_work_day() -> Dictionary:
	if not in_prison:
		return {"ok": false, "reason": "You are not in prison."}
	prison_days -= 1
	prison_served += 1
	money += 25
	add_stat("health", -1.0)
	prison_behavior = clampi(prison_behavior + 6, 0, 100)
	prison_parole = parole_chance()
	if prison_days <= 0:
		_release()
		return {"ok": true, "released": true, "reason": "You worked your last day. You are free."}
	return {"ok": true, "released": false, "reason": "You worked in the prison workshop. +$25."}

func prison_rest_day() -> Dictionary:
	if not in_prison:
		return {"ok": false, "reason": "You are not in prison."}
	prison_days -= 1
	prison_served += 1
	add_stat("health", 1.0)
	prison_behavior = clampi(prison_behavior + 2, 0, 100)
	prison_parole = parole_chance()
	if prison_days <= 0:
		_release()
		return {"ok": true, "released": true, "reason": "You served your time. You are free."}
	return {"ok": true, "released": false, "reason": "You rested in your cell."}

# ---------------------------------------------------------------- arrest and court

## The chance that the police make the stop. The wanted level and the
## number of people who saw the crime both push it up.
func arrest_chance() -> int:
	return clampi(18 + wanted * 14 + arrest_witnesses * 8, 5, 95)

func _clear_arrest() -> void:
	arrest_pending = false
	arrest_charge = ""
	arrest_witnesses = 0
	arrest_resisted = false
	bail_amount = 0

## A police officer stops you. Returns the stop with a real roll.
func begin_arrest(crime_id: String = "", witnesses: int = 0,
		rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var charge := crime_id if crime_id != "" else last_crime
	if charge == "":
		charge = "mug"
	arrest_charge = charge
	arrest_witnesses = maxi(0, witnesses)
	arrest_resisted = false
	chase_active = false
	arrest_pending = true
	bail_amount = 300 + 250 * Crime.severity(charge) + 200 * convictions
	var chance := arrest_chance()
	var roll := rng.randi_range(1, 100)
	var stopped := roll <= chance
	var crime := Crime.get_crime(charge)
	add_log_line("The police stopped you for %s." % str(crime.get("name", "a crime")).to_lower())
	return {
		"ok": true, "stopped": stopped, "chance": chance, "roll": roll,
		"charge": charge, "charge_name": str(crime.get("name", "A crime")),
		"witnesses": arrest_witnesses, "bail": bail_amount,
		"fine": Crime.fine(charge), "severity": Crime.severity(charge),
	}

## Resist the officer. A real roll against the arrest chance.
func resist_arrest(rng: RandomNumberGenerator = null) -> Dictionary:
	if not arrest_pending:
		return {"ok": false, "reason": "No officer is holding you."}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var chance := clampi(62 - wanted * 8 - arrest_witnesses * 5, 10, 70)
	var roll := rng.randi_range(1, 100)
	if roll <= chance:
		_clear_arrest()
		wanted = clampi(wanted + 1, 1, 5)
		start_chase("resist")
		add_log_line("You pushed past the officer and ran.")
		return {"ok": true, "escaped": true, "chance": chance, "roll": roll,
			"reason": "You broke free. The chase is on."}
	arrest_resisted = true
	add_log_line("You tried to resist arrest. It went badly.")
	return {"ok": true, "escaped": false, "chance": chance, "roll": roll,
		"reason": "The officer held you. This will cost you in court."}

## Pay the fine at the roadside and walk away with no court.
func pay_arrest_fine() -> Dictionary:
	if not arrest_pending:
		return {"ok": false, "reason": "No officer is holding you."}
	var fine := Crime.fine(arrest_charge) * 2
	if money < fine:
		return {"ok": false, "reason": "You need $%d for the fine." % fine}
	money -= fine
	wanted = 0
	last_crime = ""
	_clear_arrest()
	add_log_line("You paid a $%d fine at the roadside." % fine)
	return {"ok": true, "fine": fine, "reason": "You paid $%d. No court today." % fine}

## Go quietly to the court. The court screen comes next.
func go_quietly() -> Dictionary:
	if not arrest_pending:
		return {"ok": false, "reason": "No officer is holding you."}
	return {"ok": true, "reason": "You go with the officer to the court."}

func lawyer_options() -> Array:
	return [
		{"id": "none", "name": "No lawyer", "fee": 0, "bonus": 0},
		{"id": "cheap", "name": "Cheap lawyer", "fee": 150, "bonus": 10},
		{"id": "good", "name": "Good lawyer", "fee": 400, "bonus": 25},
	]

func bail_available() -> bool:
	return arrest_pending and bail_amount > 0 and money >= bail_amount

## Pay bail before the trial and go home tonight.
func pay_bail() -> Dictionary:
	if not arrest_pending:
		return {"ok": false, "reason": "You have no bail to pay."}
	if bail_amount <= 0:
		return {"ok": false, "reason": "The court set no bail."}
	if money < bail_amount:
		return {"ok": false, "reason": "You need $%d for bail." % bail_amount}
	money -= bail_amount
	wanted = 0
	last_crime = ""
	_clear_arrest()
	add_log_line("You paid $%d bail and went home." % bail_amount)
	return {"ok": true, "paid": bail_amount, "reason": "Bail paid. You are free until the trial date."}

## The trial. The lawyer, the record and the resists all move the odds.
func stand_trial(lawyer_id: String = "none", rng: RandomNumberGenerator = null) -> Dictionary:
	if not arrest_pending and last_crime == "":
		return {"ok": false, "reason": "There is no charge."}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var charge := arrest_charge if arrest_charge != "" else last_crime
	var option := {"fee": 0, "bonus": 0, "name": "No lawyer"}
	for item in lawyer_options():
		if str(item["id"]) == lawyer_id:
			option = item
	var fee := int(option["fee"])
	if fee > 0 and money < fee:
		return {"ok": false, "reason": "You need $%d for that lawyer." % fee}
	money -= fee
	var chance := Crime.verdict_base(charge, convictions) + int(option["bonus"])
	if arrest_resisted:
		chance -= 10
	chance = clampi(chance, 5, 95)
	var roll := rng.randi_range(1, 100)
	var innocent := roll <= chance
	wanted = 0
	chase_active = false
	if innocent:
		_clear_arrest()
		last_crime = ""
		add_log_line("The court found you not guilty.")
		return {"ok": true, "verdict": "not guilty", "chance": chance, "roll": roll,
			"lawyer": lawyer_id, "fee": fee}
	var fine := Crime.fine(charge)
	money -= fine
	var days := Crime.sentence_days(charge) + convictions + (2 if arrest_resisted else 0)
	if record.has(charge):
		days += 1
	in_prison = true
	prison_days = maxi(1, days)
	prison_total = prison_days
	prison_served = 0
	prison_reason = charge
	prison_behavior = 50
	prison_gang = ""
	prison_visits.clear()
	prison_last_visit_day = 0
	prison_rival_took_job = false
	prison_rival_took_home = false
	prison_paroled = false
	prison_parole = parole_chance()
	release_info = {}
	if not record.has(charge):
		record.append(charge)
	convictions += 1
	last_crime = charge
	_clear_arrest()
	arrest_charge = charge
	add_reputation(-8)
	add_log_line("The court found you guilty. %d days in prison." % prison_days)
	add_moment("You went to prison for %d days." % prison_days)
	return {"ok": true, "verdict": "guilty", "days": prison_days, "fine": fine,
		"chance": chance, "roll": roll, "lawyer": lawyer_id, "fee": fee,
		"charge": charge}

func parole_chance() -> int:
	var value := prison_behavior + prison_served * 2 - convictions * 5
	if prison_gang != "":
		value -= 15
	return clampi(value, 0, 95)

## One day of the sentence. Actions use this through advance_day.
func _prison_day(rng: RandomNumberGenerator) -> Dictionary:
	var summary := {"day": day, "earned": 0, "spent": 0, "lines": [], "prison": true}
	day += 1
	minutes = 7.0 * 60.0
	prison_days = maxi(0, prison_days - 1)
	prison_served += 1
	set_need("energy", 90.0)
	add_need("hunger", -8.0)
	prison_behavior = clampi(prison_behavior + rng.randi_range(-2, 3), 0, 100)
	_prison_rivals(rng, summary)
	prison_parole = parole_chance()
	summary["lines"].append("Prison day %d. %d days left." % [prison_served, prison_days])
	summary["behavior"] = prison_behavior
	summary["parole"] = prison_parole
	if prison_days > 0 and prison_served >= 2 and prison_behavior >= 70 and rng.randf() * 100.0 < prison_parole / 3.0:
		prison_paroled = true
		prison_days = 0
		summary["lines"].append("The parole board let you out early.")
	if prison_days <= 0:
		_release()
		summary["released"] = true
		summary["left"] = money
	last_day = summary
	return summary

## A rival may use your absence to take your job or your home.
func _prison_rivals(rng: RandomNumberGenerator, summary: Dictionary) -> void:
	if not prison_rival_took_job and rng.randf() < 0.10:
		prison_rival_took_job = true
		if employed:
			var old := job
			employed = false
			career_id = ""
			salary = 0
			job = "Unemployed"
			shift_done = true
			summary["lines"].append("A rival took your job as a %s." % old.to_lower())
			add_log_line("You lost your job while you were inside.")
	if not prison_rival_took_home and home_kind in ["flat", "house"] and rng.randf() < 0.05:
		prison_rival_took_home = true
		home_kind = "homeless"
		home = "Homeless"
		rent = 0
		mortgage_left = 0
		summary["lines"].append("You lost your home while you were inside.")
		add_moment("You came out of prison with no home.")

## Everything you can do inside: work, weights, study, eat, sleep, gang,
## trade, or a chance to escape. Each action costs one day.
func prison_action(kind: String, rng: RandomNumberGenerator = null) -> Dictionary:
	if not in_prison:
		return {"ok": false, "reason": "You are not in prison."}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var text := ""
	var special := ""
	match kind:
		"work":
			money += 18
			prison_behavior = mini(100, prison_behavior + 6)
			text = "You worked in the workshop. +$18. Behaviour up."
		"weights":
			add_stat("fitness", 3.0)
			prison_behavior = mini(100, prison_behavior + 2)
			text = "You lifted weights in the yard. Fitness up."
		"study":
			add_stat("smarts", 2.5)
			prison_behavior = mini(100, prison_behavior + 4)
			text = "You studied in your cell. Smarts up."
		"eat":
			add_need("hunger", 30.0)
			prison_behavior = mini(100, prison_behavior + 1)
			text = "You ate in the canteen."
		"sleep":
			add_need("energy", 35.0)
			text = "You slept on your bunk."
		"gang_join":
			if prison_gang != "":
				return {"ok": false, "reason": "You are already with the %s gang." % prison_gang}
			prison_gang = "yard"
			prison_behavior = maxi(0, prison_behavior - 20)
			text = "You joined the yard gang. The guards watch you now."
		"gang_avoid":
			if prison_gang == "":
				text = "You kept to yourself."
			else:
				prison_gang = ""
				text = "You left the gang and kept to yourself."
			prison_behavior = mini(100, prison_behavior + 6)
		"trade":
			if stolen_goods.is_empty():
				return {"ok": false, "reason": "You have nothing to trade."}
			stolen_goods.pop_back()
			money += 40
			prison_behavior = maxi(0, prison_behavior - 4)
			text = "You traded goods in the yard. +$40."
		"escape":
			var chance := clampi(12 + int(get_stat("fitness") / 10.0) - convictions * 3, 5, 60)
			var roll := rng.randi_range(1, 100)
			if roll <= chance:
				wanted = 4
				prison_paroled = false
				prison_days = 0
				_resisted_release()
				return {"ok": true, "escaped": true, "chance": chance, "roll": roll,
					"reason": "You climbed the fence and ran. The police want you.",
					"days_left": 0, "behavior": prison_behavior}
			prison_days += 6
			prison_behavior = maxi(0, prison_behavior - 25)
			special = "Caught at the fence. Five more days."
			text = special
		_:
			return {"ok": false, "reason": "There is no such prison action."}
	var summary: Dictionary = _prison_day(rng)
	var result := {
		"ok": true, "action": kind, "text": text, "reason": text,
		"days_left": prison_days, "behavior": prison_behavior,
		"parole": prison_parole, "released": bool(summary.get("released", false)),
		"summary": summary,
	}
	return result

## A partner or the family comes to visit. This keeps the bonds alive.
func prison_visit(who: String = "") -> Dictionary:
	if not in_prison:
		return {"ok": false, "reason": "You are not in prison."}
	if prison_last_visit_day == day:
		return {"ok": false, "reason": "A visit already came today."}
	var visitor := who
	if visitor == "":
		if not contacts.is_empty():
			visitor = str(contacts[0]["name"])
		else:
			visitor = "Family"
	prison_last_visit_day = day
	if not prison_visits.has(visitor):
		prison_visits.append(visitor)
	add_stat("happiness", 6.0)
	prison_behavior = mini(100, prison_behavior + 3)
	for contact in contacts:
		if str(contact["name"]) == visitor:
			contact["friendship"] = mini(100, int(contact["friendship"]) + 4)
	add_log_line("%s visited you in prison." % visitor)
	return {"ok": true, "visitor": visitor, "friends": prison_visits.size(),
		"reason": "%s visited you. You feel less alone." % visitor}

func prison_summary() -> Dictionary:
	return {
		"days_left": prison_days, "days_served": prison_served,
		"sentence": prison_total, "behavior": prison_behavior,
		"parole": prison_parole, "gang": prison_gang,
		"visits": prison_visits.duplicate(), "charge": prison_reason,
	}

func _resisted_release() -> void:
	in_prison = false
	chase_active = true
	chase_time = 25.0
	chase_crime = "escape"
	prison_paroled = false
	release_info = {
		"escaped": true, "served": prison_served, "sentence": prison_total,
		"money": money, "record": convictions, "paroled": false, "parole_days": 0,
		"lost": _lost_while_inside(),
	}
	add_reputation(-12)
	add_log_line("You escaped from prison.")
	add_moment("You escaped from prison.")

func _lost_while_inside() -> Array:
	var lost: Array = []
	if prison_rival_took_job:
		lost.append("Your job")
	if prison_rival_took_home:
		lost.append("Your home")
	if not lost.is_empty() and lost.size() == 1:
		lost.append("Some savings")
	return lost

func _release() -> void:
	in_prison = false
	prison_days = 0
	wanted = 0
	chase_active = false
	release_info = {
		"escaped": false, "served": prison_served, "sentence": prison_total,
		"money": money, "record": convictions, "paroled": prison_paroled,
		"parole_days": 90 if prison_paroled else 0, "lost": _lost_while_inside(),
	}
	if prison_paroled:
		parole_until_day = day + 90
	add_reputation(-10)
	add_log_line("You were released with a record.")
	add_moment("You left prison with a record.")

## A record makes trusted work and public office harder. This is the number.
func record_penalty() -> int:
	return convictions * 5

# ---------------------------------------------------------------- combat

func equip_assault(assault_id: String) -> Dictionary:
	if not Combat.has(assault_id):
		return {"ok": false, "reason": "There is no such weapon."}
	weapon_id = assault_id
	return {"ok": true, "weapon": assault_id, "name": Combat.name_of(assault_id)}

func ammo_left(kind: String) -> int:
	return int(ammo.get(kind, 0))

func buy_ammo(kind: String, rounds: int = 6) -> Dictionary:
	if not Combat.AMMO_PRICE.has(kind):
		return {"ok": false, "reason": "There is no such ammo."}
	var price := Combat.ammo_price(kind) * rounds
	if money < price:
		return {"ok": false, "reason": "You need $%d for %d %s." % [price, rounds, Combat.ammo_name(kind).to_lower()]}
	money -= price
	ammo[kind] = int(ammo.get(kind, 0)) + rounds
	return {"ok": true, "price": price, "left": ammo_left(kind),
		"reason": "You bought %d %s. You have %d." % [rounds, Combat.ammo_name(kind).to_lower(), ammo_left(kind)]}

func can_strike(assault_id: String) -> String:
	var assault := Combat.get_assault(assault_id)
	if assault.is_empty():
		return "There is no such weapon."
	if in_prison:
		return "You are in prison."
	var kind := Combat.ammo_kind(assault_id)
	if kind != "" and ammo_left(kind) <= 0:
		return "No %s left. Buy more first." % Combat.ammo_name(kind).to_lower()
	var cost := Combat.stamina_cost(assault_id)
	if cost > 0.0 and get_need("energy") < cost:
		return "You are too tired for this. It needs %d stamina." % int(cost)
	return ""

## One strike. The damage comes from the weapon at this distance only.
func strike(assault_id: String, distance_px: float, target_name: String,
		target_health: float, witnesses: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var block := can_strike(assault_id)
	if block != "":
		return {"ok": false, "reason": block}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var assault := Combat.get_assault(assault_id)
	var kind := Combat.ammo_kind(assault_id)
	if kind != "" and ammo_left(kind) > 0:
		ammo[kind] = ammo_left(kind) - 1
	var cost := Combat.stamina_cost(assault_id)
	if cost > 0.0:
		add_need("energy", -cost)
	var damage := Combat.damage_at(assault_id, distance_px)
	var killed := target_health - damage <= 0.0
	var noise := int(assault.get("noise", 2))
	var crime_id := Combat.crime_for(assault_id)
	last_crime = crime_id
	var seen := witnesses > 0 or noise >= 9
	var new_wanted := wanted
	if seen:
		new_wanted = clampi(wanted + (3 if killed else 1), 1, 5)
		if killed:
			add_reputation(-12)
			city["public_mood"] = clampf(float(city.get("public_mood", 50.0)) - 6.0, 0.0, 100.0)
			CityState.add_news(city, day, "%s was found dead. The police look for %s." % [target_name, first_name])
		elif noise >= 9:
			add_reputation(-4)
			CityState.add_news(city, day, "Shots were heard near %s." % target_name)
		wanted = new_wanted
		chase_active = true
		chase_time = 22.0 if killed else 14.0
		chase_crime = crime_id
	var result := {
		"ok": true, "weapon": assault_id, "name": Combat.name_of(assault_id),
		"damage": damage, "killed": killed, "target": target_name,
		"noise": noise, "loud": bool(assault.get("loud", false)),
		"crime": crime_id, "wanted": wanted, "seen": seen,
		"witnesses": witnesses, "chase": chase_active,
		"ammo_left": ammo_left(kind) if kind != "" else -1,
		"stun": float(assault.get("stun", 0.0)), "roll": rng.randi_range(1, 100),
	}
	last_attack = result
	if killed:
		add_log_line("You killed %s with a %s." % [target_name, Combat.name_of(assault_id).to_lower()])
		add_moment("You killed someone.")
	else:
		add_log_line("You hit %s for %d with a %s." % [target_name, int(round(damage)), Combat.name_of(assault_id).to_lower()])
	return result

## The player can be hurt too. Health is the same stat the HUD shows.
func take_damage(amount: float, reason: String = "") -> void:
	add_stat("health", -absf(amount))
	if reason != "":
		add_log_line(reason)
	if get_stat("health") <= 0.0 and not dead:
		die("Your injuries killed you.")

## The choice to leave crime behind.
func go_straight() -> Dictionary:
	going_straight = true
	wanted = 0
	chase_active = false
	add_log_line("You chose to go straight.")
	add_moment("You chose to go straight.")
	return {"ok": true, "reason": "You chose to go straight. No more crime."}

# ---------------------------------------------------------------- one day

## Moves the in-game clock forward by a number of minutes.
func advance_clock(amount: float) -> void:
	minutes = fposmod(float(minutes) + amount, 1440.0)
	apply_minutes(amount)

## Ends the day: sleep, costs, pay, the birthday, and the day summary.
func advance_day(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var summary := {"day": day, "earned": 0, "spent": 0, "lines": []}
	if dead:
		return summary
	if in_prison:
		return _prison_day(rng)
	_end_shift_day(summary)
	day += 1
	minutes = 7.0 * 60.0
	refresh_job_list()
	_begin_shift_day()
	_sync_stock_holding()
	var market_news: Array = CityState.tick_day(city, day, rng, reputation, null, weather)
	for line in market_news:
		summary["lines"].append(str(line))
	# Politics and the paper use their own dice, so the market keeps its path.
	var social_rng := RandomNumberGenerator.new()
	social_rng.seed = seed + day * 97 + 5
	for line in political_tick(social_rng):
		summary["lines"].append(str(line))
	_paper_tick(social_rng)
	set_need("energy", 100.0)
	var home_fx := home_effects()
	home_rest_bonus = float(home_fx.get("sleep_energy", 0.0))
	if home_kind != "homeless":
		add_need("fun", float(home_fx.get("fun_daily", 0.0)))
		add_stat("happiness", float(home_fx.get("happiness_daily", 0.0)))
	add_need("hunger", -12.0)
	add_need("hygiene", -8.0)
	add_need("fun", -2.0)
	add_need("thirst", 15.0)
	add_stat("health", 1.0)
	add_stat("happiness", 0.5)
	complete_task("sleep")

	# Food and transport every day. Prices follow the city market.
	var daily := CityState.price_for(city, DAY_FOOD + DAY_TRANSPORT)
	money -= daily
	summary["spent"] += daily
	summary["lines"].append("Food and transport $%d." % daily)
	if home_kind == "homeless":
		add_stat("health", -2.0)
		add_stat("happiness", -3.0)
		summary["lines"].append("You slept outside.")

	# Pay every week.
	if day % 7 == 0:
		if employed and career_id == "":
			var pay := int(float(salary) / 52.0 * Economy.wage_index(city))
			money += pay
			summary["earned"] += pay
			var tax := int(pay * float(city.get("tax_rate", 0.2)))
			money -= tax
			summary["spent"] += tax
			summary["lines"].append("Pay $%d, tax $%d." % [pay, tax])
		elif retired:
			var pension := int(float(salary) / 52.0 * Economy.wage_index(city))
			money += pension
			summary["earned"] += pension
			summary["lines"].append("Pension $%d." % pension)

	# Rent, mortgage and bills every month.
	if day % 30 == 0:
		if home_kind == "flat":
			var flat_rent := int(round(float(rent) / 12.0 * Economy.rent_index(city)))
			money -= flat_rent
			summary["spent"] += flat_rent
			summary["lines"].append("Rent $%d." % flat_rent)
		elif home_kind == "house" and mortgage_left > 0:
			var payment := int(round(int(Homes.get_home("house")["mortgage"]) / 12.0))
			money -= payment
			summary["spent"] += payment
			mortgage_left -= 1
			summary["lines"].append("Mortgage $%d. %d months left." % [payment, mortgage_left])
		money -= BILLS_MONTH
		summary["spent"] += BILLS_MONTH
		summary["lines"].append("Bills $%d." % BILLS_MONTH)

	# The loan grows with interest.
	if loan > 0:
		loan_days += 1
		if loan_days >= 30:
			loan_days = 0
			var interest := int(round(float(loan) * Economy.loan_rate(city)))
			loan += interest
			summary["lines"].append("Loan interest $%d. You owe $%d." % [interest, loan])
		if bank > 0:
			var savings := int(round(float(bank) * Economy.savings_rate(city)))
			bank += savings
			summary["lines"].append("Savings interest $%d. Bank $%d." % [savings, bank])

	# The birthday.
	if day >= next_birthday_day:
		age += 1
		next_birthday_day += 365
		_drift_stats(rng)
		summary["lines"].append("Happy birthday! You are %d." % age)
		add_log_line("You turned %d." % age)
		if age >= 70:
			var old_age_chance := clampf(float(age - 65) * 0.02, 0.0, 1.0)
			if age >= 100 or rng.randf() < old_age_chance:
				die("Old age ended your life at %d." % age)
				summary["lines"].append("You died at %d. Your family can carry on." % age)
				summary["left"] = money
				last_day = summary
				return summary
		if age == ADULT_AGE:
			summary["lines"].append("You are an adult now.")
			unlock("Adult life")
		if age >= RETIRE_AGE and not retired:
			_retire(summary)

	# A report card every 60 days at school.
	if day % 60 == 0 and age <= SCHOOL_END:
		var bonus := 12.0 if school_choice == "study" else (-8.0 if school_choice == "skip" else 2.0)
		grade_points = clampf(get_stat("smarts") * 0.8 + bonus + rng.randf_range(-6.0, 6.0), 0.0, 100.0)
		grade = grade_letter(grade_points)
		summary["lines"].append("Report card: grade %s." % grade)

	# Illness now and then.
	if not is_ill and rng.randf() < 0.02:
		is_ill = true
		summary["lines"].append("You got ill. Go to the hospital.")
	if is_ill:
		var medicine := 5 if bool(city.get("hospital_funded", false)) else 10
		money -= medicine
		summary["spent"] += medicine
		add_stat("health", -1.0 if bool(city.get("hospital_funded", false)) else -1.5)
		summary["lines"].append("Medicine $%d." % medicine)

	# Too much debt loses the home.
	if money < -3000 and home_kind != "homeless" and home_kind != "family":
		home_kind = "homeless"
		home = "Homeless"
		rent = 0
		mortgage_left = 0
		summary["lines"].append("You lost your home. You are homeless.")
		add_moment("You lost your home because of debt.")

	# The weather changes every few days. The forecast follows the real sky.
	weather_days += 1
	if weather_days >= 2 and rng.randf() < 0.55:
		weather_days = 0
		weather = Weather.next_weather(weather, rng)
		summary["lines"].append("The weather is %s today." % Weather.label(weather).to_lower())
	forecast = Weather.forecast(seed, day, weather)
	if wetness > 65.0 and illness == "cold":
		illness = "flu"
		sick_days = 5
		summary["lines"].append("Your cold turned into the flu.")
	if illness != "":
		sick_days -= 1
		add_stat("health", -2.0 if illness == "flu" else -1.0)
		if sick_days <= 0:
			summary["lines"].append("The %s passed. You feel better." % illness)
			illness = ""
			sick_days = 0
	# Injuries heal a little each day.
	for injury in injuries:
		injury["days_left"] = maxi(0, int(injury["days_left"]) - 1)
	_clean_injuries()

	# A small event now and then.
	if rng.randf() < 0.5:
		var events := [
			"You found $5 on the street.",
			"A street seller gave you an apple.",
			"You watched the birds by the lake.",
			"You helped a neighbour carry a bag.",
			"A dog followed you for a while.",
		]
		var event: String = events[rng.randi_range(0, events.size() - 1)]
		summary["lines"].append(event)
		if event.begins_with("You found"):
			money += 5
			summary["earned"] += 5

	# A message from a friend now and then.
	if rng.randf() < 0.25 and not contacts.is_empty():
		var contact: Dictionary = contacts[rng.randi_range(0, contacts.size() - 1)]
		var texts := ["How are you?", "Do you want to meet?", "Good luck today!", "I saw you in town."]
		add_message(str(contact["name"]), texts[rng.randi_range(0, texts.size() - 1)])

	if get_stat("health") <= 0.0 and not dead:
		die("Your health failed. You died.")
	elif not dead and rng.randf() < 0.002:
		die("A sudden accident ended your life.")

	# A new event waits for a choice on the phone.
	if pending_event.is_empty() and not dead and rng.randf() < 0.8:
		var scene := "street"
		var roll := rng.randf()
		if roll < 0.3:
			scene = "home"
		elif roll < 0.45 and current_district == "park":
			scene = "park"
		elif roll < 0.65 and employed:
			scene = "work"
		elif roll < 0.72 and age <= SCHOOL_END:
			scene = "school"
		elif roll < 0.85:
			scene = "city"
		var contact_name := ""
		if not contacts.is_empty():
			contact_name = str(contacts[rng.randi_range(0, contacts.size() - 1)]["name"])
		# The event pool follows the seed, so a seed can be played again.
		var event_rng := RandomNumberGenerator.new()
		event_rng.seed = seed * 1000 + day
		pending_event = LifeScenarios.pick(event_rng, self, scene, contact_name, event_seen)
		summary["lines"].append("A new moment waits on your phone.")

	summary["left"] = money
	if last_work_score > 0 or last_work_pay > 0:
		summary["work_score"] = last_work_score
		summary["work_pay"] = last_work_pay
		summary["lines"].append("Work task score %d. Shift pay $%d." % [last_work_score, last_work_pay])
	last_day = summary
	return summary

## Applies a choice for the waiting event. Returns the outcome text.
func choose_event(choice_index: int) -> Dictionary:
	if pending_event.is_empty():
		return {"text": "There is no event now."}
	var event: Dictionary = pending_event
	var result: Dictionary = LifeScenarios.apply(self, event, choice_index)
	if not event_seen.has(str(event.get("id", ""))):
		event_seen.append(str(event.get("id", "")))
		while event_seen.size() > 60:
			event_seen.remove_at(0)
	pending_event = {}
	return result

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
	_sync_stock_holding()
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
		"grade_points": snappedf(grade_points, 0.0001),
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
		"home_layout": home_layout.duplicate(true),
		"home_storage": home_storage.duplicate(true),
		"home_next_uid": home_next_uid,
		"home_layout_saved": home_layout_saved,
		"home_rest_bonus": snappedf(home_rest_bonus, 0.1),
		"home_visits": home_visits.duplicate(),
		"boss_standing": boss_standing,
		"career_raises": career_raises,
		"work_scores": work_scores.duplicate(),
		"last_work_score": last_work_score,
		"last_work_pay": last_work_pay,
		"rent": rent,
		"mortgage_left": mortgage_left,
		"is_ill": is_ill,
		"debt_years": debt_years,
		"gym_year": gym_year,
		"park_year": park_year,
		"dead": dead,
		"death_cause": death_cause,
		"last_year": last_year.duplicate(),
		"day": day,
		"minutes": minutes,
		"next_birthday_day": next_birthday_day,
		"needs": needs.duplicate(),
		"day_length": day_length,
		"last_day": last_day.duplicate(true),
		"weather": weather,
		"weather_days": weather_days,
		"bank": bank,
		"loan": loan,
		"loan_days": loan_days,
		"inventory": inventory.duplicate(),
		"contacts": contacts.duplicate(true),
		"skills": skills.duplicate(),
		"messages": messages.duplicate(true),
		"tasks": tasks.duplicate(true),
		"achievements": achievements.duplicate(),
		"visited_districts": visited_districts.duplicate(),
		"seed": seed,
		"themes": themes.duplicate(),
		"parents": parents.duplicate(true),
		"reputation": reputation,
		"current_district": current_district,
		"city": _normalized_city(),
		"pending_event": _normalized_event(pending_event.duplicate(true)),
		"event_seen": event_seen.duplicate(),
		"population_data": population_data.duplicate(true),
		"job_market": job_market.duplicate(true),
		"career_id": career_id,
		"job_week": job_week,
		"job_listings": job_listings.duplicate(true),
		"shift_day": shift_day,
		"shift_done": shift_done,
		"shift_warnings": shift_warnings,
		"shift_strikes": shift_strikes,
		"shifts_worked": shifts_worked,
		"gig_rating": snappedf(gig_rating, 0.1),
		"gig_done": gig_done,
		"gig_active": gig_active.duplicate(true),
		"gig_kind_counts": gig_kind_counts.duplicate(),
		"goods_stock": goods_stock.duplicate(),
		"political": political.duplicate(true),
		"political_funds": political_funds,
		"political_record": political_record.duplicate(),
		"town_citizens": town_citizens,
		"dynasty": dynasty.duplicate(true),
		"rivals": rivals.duplicate(true),
		"paper": paper.duplicate(true),
		"shift_stolen_day": shift_stolen_day,
		"shift_stolen_by": shift_stolen_by,
		"traits": traits.duplicate(),
		"stolen_goods": stolen_goods.duplicate(),
		"record": record.duplicate(),
		"convictions": convictions,
		"wanted": wanted,
		"chase_active": chase_active,
		"chase_time": chase_time,
		"chase_crime": chase_crime,
		"last_crime": last_crime,
		"in_prison": in_prison,
		"prison_days": prison_days,
		"prison_reason": prison_reason,
		"going_straight": going_straight,
		"injuries": injuries.duplicate(true),
		"physical_locked_until": physical_locked_until,
		"illness": illness,
		"sick_days": sick_days,
		"wetness": snappedf(wetness, 0.1),
		"has_coat": has_coat,
		"forecast": forecast.duplicate(),
		"weapon_id": weapon_id,
		"ammo": ammo.duplicate(),
		"last_attack": last_attack.duplicate(true),
		"arrest_pending": arrest_pending,
		"arrest_charge": arrest_charge,
		"arrest_witnesses": arrest_witnesses,
		"arrest_resisted": arrest_resisted,
		"bail_amount": bail_amount,
		"prison_total": prison_total,
		"prison_served": prison_served,
		"prison_behavior": prison_behavior,
		"prison_parole": prison_parole,
		"prison_gang": prison_gang,
		"prison_visits": prison_visits.duplicate(),
		"prison_last_visit_day": prison_last_visit_day,
		"prison_rival_took_job": prison_rival_took_job,
		"prison_rival_took_home": prison_rival_took_home,
		"prison_paroled": prison_paroled,
		"parole_until_day": parole_until_day,
		"release_info": release_info.duplicate(true),
	}

func from_dict(data: Dictionary) -> void:
	loaded_version = int(data.get("version", 1))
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
	home_layout.clear()
	for saved_item in data.get("home_layout", []):
		if typeof(saved_item) != TYPE_DICTIONARY:
			continue
		var placed: Dictionary = saved_item
		if not Furniture.has(str(placed.get("id", ""))):
			continue
		home_layout.append({"uid": int(placed.get("uid", home_layout.size() + 1)),
			"id": str(placed["id"]), "x": clampi(int(placed.get("x", 0)), 0, Furniture.GRID_W - 1),
			"y": clampi(int(placed.get("y", 0)), 0, Furniture.GRID_H - 1),
			"rot": int(placed.get("rot", 0)) % 2, "paid": int(placed.get("paid", 0))})
	home_storage.clear()
	for saved_store in data.get("home_storage", []):
		if typeof(saved_store) != TYPE_DICTIONARY:
			continue
		if Furniture.has(str(saved_store.get("id", ""))):
			home_storage.append({"id": str(saved_store["id"]), "paid": int(saved_store.get("paid", 0))})
	home_next_uid = int(data.get("home_next_uid", home_layout.size() + 1))
	home_layout_saved = bool(data.get("home_layout_saved", true))
	home_rest_bonus = float(data.get("home_rest_bonus", 0.0))
	home_visits.clear()
	for guest in data.get("home_visits", []):
		home_visits.append(str(guest))
	boss_standing = clampi(int(data.get("boss_standing", 50)), 0, 100)
	career_raises = clampi(int(data.get("career_raises", 0)), 0, 5)
	work_scores.clear()
	for saved_score in data.get("work_scores", []):
		work_scores.append(int(saved_score))
	last_work_score = int(data.get("last_work_score", 0))
	last_work_pay = int(data.get("last_work_pay", 0))
	rent = int(data.get("rent", 0))
	mortgage_left = int(data.get("mortgage_left", 0))
	is_ill = bool(data.get("is_ill", false))
	debt_years = int(data.get("debt_years", 0))
	gym_year = int(data.get("gym_year", -1))
	park_year = int(data.get("park_year", -1))
	dead = bool(data.get("dead", false))
	death_cause = str(data.get("death_cause", ""))
	last_year = _clean_summary(data.get("last_year", {}))

	day = int(data.get("day", 1))
	minutes = float(data.get("minutes", 7 * 60))
	next_birthday_day = int(data.get("next_birthday_day", day + 20))
	needs = {"energy": 100.0, "hunger": 100.0, "hygiene": 100.0, "fun": 70.0, "thirst": 100.0}
	var saved_needs: Dictionary = data.get("needs", {})
	for key in NEED_KEYS:
		if saved_needs.has(key):
			needs[key] = snappedf(clampf(float(saved_needs[key]), 0.0, 100.0), 0.1)
	day_length = str(data.get("day_length", "normal"))
	if not DAY_LENGTHS.has(day_length):
		day_length = "normal"
	last_day = _clean_day_summary(data.get("last_day", {}))
	weather = str(data.get("weather", "sun"))
	if weather == "clear":
		weather = "sun"
	if not Weather.TYPES.has(weather):
		weather = "sun"
	weather_days = int(data.get("weather_days", 0))
	bank = int(data.get("bank", 0))
	loan = int(data.get("loan", 0))
	loan_days = int(data.get("loan_days", 0))
	inventory.clear()
	for item in data.get("inventory", []):
		inventory.append(str(item))
	skills = {"cooking": 0.0, "driving": 0.0, "fitness": 0.0, "charm": 0.0}
	var saved_skills: Dictionary = data.get("skills", {})
	for key in SKILL_KEYS:
		if saved_skills.has(key):
			skills[key] = snappedf(clampf(float(saved_skills[key]), 0.0, 100.0), 0.1)
	contacts.clear()
	for contact in data.get("contacts", []):
		if typeof(contact) != TYPE_DICTIONARY:
			continue
		contacts.append({
			"name": str(contact.get("name", "")),
			"job": str(contact.get("job", "")),
			"home": str(contact.get("home", "")),
			"friendship": int(contact.get("friendship", 0)),
			"birthday_in": int(contact.get("birthday_in", 0)),
		})
	messages.clear()
	for message in data.get("messages", []):
		if typeof(message) != TYPE_DICTIONARY:
			continue
		messages.append({
			"from": str(message.get("from", "")),
			"text": str(message.get("text", "")),
			"day": int(message.get("day", 0)),
		})
	tasks.clear()
	for task in data.get("tasks", []):
		if typeof(task) != TYPE_DICTIONARY:
			continue
		tasks.append({
			"id": str(task.get("id", "")),
			"text": str(task.get("text", "")),
			"money": int(task.get("money", 0)),
			"done": bool(task.get("done", false)),
		})
	achievements.clear()
	for achievement in data.get("achievements", []):
		achievements.append(str(achievement))
	visited_districts.clear()
	for district in data.get("visited_districts", []):
		visited_districts.append(str(district))
	if visited_districts.is_empty():
		visited_districts.append("suburbs")
	seed = int(data.get("seed", 0))
	if seed == 0:
		seed = randi() % 900000 + 1000
	themes.clear()
	for theme_id in data.get("themes", []):
		themes.append(str(theme_id))
	parents.clear()
	for parent in data.get("parents", []):
		if typeof(parent) != TYPE_DICTIONARY:
			continue
		var parent_traits: Array = []
		for trait_item in parent.get("traits", []):
			parent_traits.append(str(trait_item))
		parents.append({
			"name": str(parent.get("name", "")),
			"job": str(parent.get("job", "")),
			"money": int(parent.get("money", 0)),
			"traits": parent_traits,
		})
	reputation = int(data.get("reputation", 50))
	current_district = str(data.get("current_district", "suburbs"))
	city = {}
	var saved_city: Variant = data.get("city", {})
	if typeof(saved_city) == TYPE_DICTIONARY:
		city = (saved_city as Dictionary).duplicate(true)
	CityState.ensure(city)
	Economy.ensure(city)
	pending_event = {}
	var saved_event: Variant = data.get("pending_event", {})
	if typeof(saved_event) == TYPE_DICTIONARY:
		pending_event = (saved_event as Dictionary).duplicate(true)
	event_seen.clear()
	for event_id in data.get("event_seen", []):
		event_seen.append(str(event_id))
	population_data = {}
	var saved_population: Variant = data.get("population_data", {})
	if typeof(saved_population) == TYPE_DICTIONARY:
		population_data = (saved_population as Dictionary).duplicate(true)
	job_market.clear()
	for job in data.get("job_market", []):
		if typeof(job) != TYPE_DICTIONARY:
			continue
		var job_copy: Dictionary = (job as Dictionary).duplicate(true)
		for number_key in ["pay", "age", "smarts", "looks", "reports"]:
			if job_copy.has(number_key):
				job_copy[number_key] = int(job_copy[number_key])
		job_market.append(job_copy)
	career_id = str(data.get("career_id", ""))
	job_week = int(data.get("job_week", -1))
	job_listings.clear()
	for listing in data.get("job_listings", []):
		if typeof(listing) != TYPE_DICTIONARY:
			continue
		var copy: Dictionary = (listing as Dictionary).duplicate(true)
		for number_key in ["pay", "need", "age", "start", "len", "week"]:
			if copy.has(number_key):
				copy[number_key] = int(copy[number_key])
		job_listings.append(copy)
	shift_day = int(data.get("shift_day", day))
	shift_done = bool(data.get("shift_done", true))
	shift_warnings = int(data.get("shift_warnings", 0))
	shift_strikes = int(data.get("shift_strikes", 0))
	shifts_worked = int(data.get("shifts_worked", 0))
	gig_rating = snappedf(clampf(float(data.get("gig_rating", 5.0)), 1.0, 5.0), 0.1)
	gig_done = int(data.get("gig_done", 0))
	var saved_gig: Variant = data.get("gig_active", {})
	if typeof(saved_gig) == TYPE_DICTIONARY:
		gig_active = (saved_gig as Dictionary).duplicate(true)
	var saved_counts: Variant = data.get("gig_kind_counts", {})
	for key in gig_kind_counts.keys():
		if typeof(saved_counts) == TYPE_DICTIONARY and (saved_counts as Dictionary).has(key):
			gig_kind_counts[key] = int((saved_counts as Dictionary)[key])
	traits.clear()
	for trait_item in data.get("traits", []):
		traits.append(str(trait_item))
	stolen_goods.clear()
	for item in data.get("stolen_goods", []):
		stolen_goods.append(str(item))
	record.clear()
	for crime_id in data.get("record", []):
		record.append(str(crime_id))
	convictions = int(data.get("convictions", 0))
	wanted = int(data.get("wanted", 0))
	chase_active = bool(data.get("chase_active", false))
	chase_time = float(data.get("chase_time", 0.0))
	chase_crime = str(data.get("chase_crime", ""))
	last_crime = str(data.get("last_crime", ""))
	in_prison = bool(data.get("in_prison", false))
	prison_days = int(data.get("prison_days", 0))
	prison_reason = str(data.get("prison_reason", ""))
	going_straight = bool(data.get("going_straight", false))
	injuries.clear()
	for injury in data.get("injuries", []):
		if typeof(injury) != TYPE_DICTIONARY:
			continue
		injuries.append({
			"id": str(injury.get("id", "")),
			"days_left": int(injury.get("days_left", 0)),
		})
	physical_locked_until = int(data.get("physical_locked_until", 0))
	illness = str(data.get("illness", ""))
	sick_days = int(data.get("sick_days", 0))
	wetness = snappedf(float(data.get("wetness", 0.0)), 0.1)
	has_coat = bool(data.get("has_coat", false))
	forecast.clear()
	for kind in data.get("forecast", []):
		forecast.append(str(kind))
	if forecast.is_empty():
		forecast = Weather.forecast(seed, day, weather)
	# Piece 6: the weapon, the ammo, the arrest and the prison.
	weapon_id = str(data.get("weapon_id", "fist"))
	if not Combat.has(weapon_id):
		weapon_id = "fist"
	ammo = {"bullet": 0, "shell": 0}
	var saved_ammo: Variant = data.get("ammo", {})
	if typeof(saved_ammo) == TYPE_DICTIONARY:
		for ammo_key in ammo.keys():
			if (saved_ammo as Dictionary).has(ammo_key):
				ammo[ammo_key] = maxi(0, int((saved_ammo as Dictionary)[ammo_key]))
	last_attack = {}
	var saved_attack: Variant = data.get("last_attack", {})
	if typeof(saved_attack) == TYPE_DICTIONARY:
		last_attack = (saved_attack as Dictionary).duplicate(true)
	_clear_arrest()
	arrest_pending = bool(data.get("arrest_pending", false))
	arrest_charge = str(data.get("arrest_charge", ""))
	arrest_witnesses = int(data.get("arrest_witnesses", 0))
	arrest_resisted = bool(data.get("arrest_resisted", false))
	bail_amount = int(data.get("bail_amount", 0))
	prison_total = int(data.get("prison_total", prison_days))
	prison_served = int(data.get("prison_served", 0))
	prison_behavior = clampi(int(data.get("prison_behavior", 50)), 0, 100)
	prison_parole = clampi(int(data.get("prison_parole", 0)), 0, 95)
	prison_gang = str(data.get("prison_gang", ""))
	prison_visits.clear()
	for visitor in data.get("prison_visits", []):
		prison_visits.append(str(visitor))
	prison_last_visit_day = int(data.get("prison_last_visit_day", 0))
	prison_rival_took_job = bool(data.get("prison_rival_took_job", false))
	prison_rival_took_home = bool(data.get("prison_rival_took_home", false))
	prison_paroled = bool(data.get("prison_paroled", false))
	parole_until_day = int(data.get("parole_until_day", 0))
	release_info = {}
	var saved_release: Variant = data.get("release_info", {})
	if typeof(saved_release) == TYPE_DICTIONARY:
		release_info = (saved_release as Dictionary).duplicate(true)
	# Politics and the free market arrived in version 7.
	goods_stock = {"bread": 0, "milk": 0, "coffee": 0, "tools": 0, "food": 0}
	var saved_stock: Variant = data.get("goods_stock", {})
	if typeof(saved_stock) == TYPE_DICTIONARY:
		for stock_key in goods_stock.keys():
			if (saved_stock as Dictionary).has(stock_key):
				goods_stock[stock_key] = int((saved_stock as Dictionary)[stock_key])
	political = Politics.new_state()
	var saved_politics: Variant = data.get("political", {})
	if typeof(saved_politics) == TYPE_DICTIONARY:
		for key in political.keys():
			if (saved_politics as Dictionary).has(key):
				political[key] = (saved_politics as Dictionary)[key]
	for int_key in ["stage", "election_day", "campaign_actions", "ads", "doors", "seats", "donors", "bribe_offer", "donor_offer", "rival_leak_day", "scandal_day", "duty_day"]:
		if political.has(int_key):
			political[int_key] = int(political[int_key])
	for float_key in ["support", "approval", "scandal_heat"]:
		if political.has(float_key):
			political[float_key] = float(political[float_key])
	political_funds = int(data.get("political_funds", 0))
	political_record.clear()
	for record_line in data.get("political_record", []):
		political_record.append(str(record_line))
	town_citizens = maxi(1, int(data.get("town_citizens", 200)))
	shift_stolen_day = int(data.get("shift_stolen_day", 0))
	shift_stolen_by = str(data.get("shift_stolen_by", ""))
	_reset_dynasty()
	var saved_dynasty: Variant = data.get("dynasty", {})
	if typeof(saved_dynasty) == TYPE_DICTIONARY and not (saved_dynasty as Dictionary).is_empty():
		dynasty = (saved_dynasty as Dictionary).duplicate(true)
		dynasty["generation"] = int(dynasty.get("generation", 2))
		var saved_members: Array = dynasty.get("members", [])
		for i in range(saved_members.size()):
			if typeof(saved_members[i]) != TYPE_DICTIONARY:
				continue
			var member: Dictionary = saved_members[i]
			for number_key in ["gen", "born_day", "died_day", "money", "reputation"]:
				if member.has(number_key):
					member[number_key] = int(member[number_key])
			member["alive"] = bool(member.get("alive", false))
		dynasty["members"] = saved_members
	_reset_rivals()
	var saved_rivals: Variant = data.get("rivals", [])
	if typeof(saved_rivals) == TYPE_ARRAY and not (saved_rivals as Array).is_empty():
		rivals.clear()
		for raw_rival in saved_rivals:
			if typeof(raw_rival) != TYPE_DICTIONARY:
				continue
			var rival: Dictionary = (raw_rival as Dictionary).duplicate(true)
			for key in ["respect", "anger", "spend", "last_day", "wins"]:
				if rival.has(key):
					rival[key] = int(rival[key])
			rival["exposed"] = bool(rival.get("exposed", false))
			rivals.append(rival)
	_reset_paper()
	var saved_paper: Variant = data.get("paper", {})
	if typeof(saved_paper) == TYPE_DICTIONARY:
		paper = (saved_paper as Dictionary).duplicate(true)
		paper["last_day"] = int(paper.get("last_day", 0))
		paper["suppressed_until"] = int(paper.get("suppressed_until", 0))
		var stories: Array = paper.get("stories", [])
		for i in range(stories.size()):
			if typeof(stories[i]) != TYPE_DICTIONARY:
				continue
			var story: Dictionary = stories[i]
			story["day"] = int(story.get("day", 0))
			story["tone"] = int(story.get("tone", 0))
		paper["stories"] = stories
	_sync_stock_holding()
	if loaded_version < 7:
		political["election_day"] = day + 28 if political_stage() == 1 else int(political.get("election_day", 0))
		Economy.ensure(city)
		Economy._refresh_rates(city)
	# Version 5 had an old yearly job and no career, shift or gig fields.
	if loaded_version < 6:
		refresh_job_list(true)
		if employed and career_id == "":
			var wanted := job.strip_edges().to_lower()
			for entry in JobCatalog.all():
				if str(entry["name"]).to_lower() == wanted:
					career_id = str(entry["id"])
					salary = 0
					shift_day = day
					_begin_shift_day()
					break

## Rounds the market numbers, so a save and a load give the same numbers.
func _normalized_city() -> Dictionary:
	var copy: Dictionary = city.duplicate(true)
	copy["demand"] = snappedf(float(copy.get("demand", 50.0)), 0.01)
	copy["pay_index"] = snappedf(float(copy.get("pay_index", 1.0)), 0.01)
	copy["price_index"] = snappedf(float(copy.get("price_index", 1.0)), 0.01)
	copy["public_mood"] = snappedf(float(copy.get("public_mood", 50.0)), 0.01)
	var events: Array = copy.get("events", [])
	for event in events:
		if event is Dictionary:
			event["until"] = int(event.get("until", 0))
	copy["events"] = events
	if copy.has("economy"):
		copy["economy"] = _normalized_numbers(copy["economy"])
	return copy

## Keeps a saved market stable when JSON reads every number back as a float.
func _normalized_numbers(value: Variant) -> Variant:
	if value is Dictionary:
		var out: Dictionary = {}
		for key in value:
			out[key] = _normalized_numbers(value[key])
		return out
	if value is Array:
		var list: Array = []
		for item in value:
			list.append(_normalized_numbers(item))
		return list
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return snappedf(float(value), 0.0001)
	return value

## JSON reads every number back as a float. This keeps an event stable through
## a save and a load without changing what the player sees.
func _normalized_event(value: Variant) -> Variant:
	if value is Dictionary:
		var out: Dictionary = {}
		for key in value:
			out[key] = _normalized_event(value[key])
		return out
	if value is Array:
		var list: Array = []
		for item in value:
			list.append(_normalized_event(item))
		return list
	if typeof(value) == TYPE_INT:
		return float(value)
	return value

## Reads a saved year summary and keeps the number types whole.
func _clean_summary(data: Variant) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY or data.is_empty():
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

## Reads a saved day summary and keeps the number types whole.
func _clean_day_summary(data: Variant) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY or data.is_empty():
		return {}
	var lines: Array = []
	for line in data.get("lines", []):
		lines.append(str(line))
	return {
		"day": int(data.get("day", 1)),
		"earned": int(data.get("earned", 0)),
		"spent": int(data.get("spent", 0)),
		"left": int(data.get("left", 0)),
		"lines": lines,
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
