extends RefCounted
## The crimes of the city, their real risk and what they cost.
## The risk is shown as a percent before the act, and the roll is a real one.

const CRIMES := [
	{"id": "shoplift", "name": "Steal from a shelf", "min_age": 10, "risk": 22,
		"pay": [40, 120], "days": 2, "fine": 150, "place": "shop", "night": false,
		"severity": 1, "physical": false},
	{"id": "mug", "name": "Mug a person", "min_age": 16, "risk": 38,
		"pay": [60, 200], "days": 4, "fine": 250, "place": "street", "night": false,
		"severity": 2, "physical": true},
	{"id": "pawn", "name": "Sell stolen goods", "min_age": 12, "risk": 10,
		"pay": [60, 240], "days": 1, "fine": 80, "place": "pawn", "night": false,
		"severity": 1, "physical": false},
	{"id": "burgle", "name": "Burgle a home", "min_age": 16, "risk": 44,
		"pay": [150, 420], "days": 8, "fine": 400, "place": "home", "night": true,
		"severity": 3, "physical": false},
	{"id": "car", "name": "Steal a car", "min_age": 18, "risk": 48,
		"pay": [500, 1200], "days": 12, "fine": 800, "place": "street", "night": false,
		"severity": 4, "physical": false},
	{"id": "drugs", "name": "Take a drug deal", "min_age": 18, "risk": 34,
		"pay": [200, 600], "days": 6, "fine": 500, "place": "street", "night": true,
		"severity": 3, "physical": false},
	{"id": "gang", "name": "Do gang work", "min_age": 18, "risk": 30,
		"pay": [400, 900], "days": 10, "fine": 600, "place": "industrial", "night": true,
		"severity": 4, "physical": true},
	{"id": "fraud", "name": "Commit fraud at work", "min_age": 18, "risk": 28,
		"pay": [300, 800], "days": 7, "fine": 900, "place": "work", "night": false,
		"severity": 3, "physical": false},
]

const TRAIT_RISK := {
	"sneaky": -9,
	"loud": 7,
	"honest": 6,
	"kind": 3,
	"greedy": -2,
	"shy": -1,
	"funny": -3,
	"strict": 2,
}

static func all() -> Array:
	return CRIMES

static func get_crime(crime_id: String) -> Dictionary:
	for crime in CRIMES:
		if str(crime["id"]) == crime_id:
			return crime
	return {}

static func risk(crime_id: String, life: RefCounted, context: Dictionary) -> int:
	var crime := get_crime(crime_id)
	if crime.is_empty():
		return 100
	var value := float(crime["risk"])
	# Traits of the player.
	for trait_id in life.traits:
		value += float(TRAIT_RISK.get(str(trait_id), 0))
	# Place and hour.
	var place := str(context.get("place", "street"))
	if place == str(crime["place"]):
		value -= 5.0
	var hour_value := int(context.get("hour", 12))
	if hour_value < 5 or hour_value >= 22:
		value -= 9.0
	elif hour_value >= 9 and hour_value < 17:
		value += 5.0
	# Who can see you.
	var witnesses := int(context.get("witnesses", 0))
	value += float(witnesses) * 9.0
	# Your record and the police.
	value += float(life.convictions) * 4.0
	value += float(life.wanted) * 6.0
	if life.has_injury("broken_legs"):
		value += 8.0
	return clampi(int(round(value)), 3, 95)

## A short reason when a crime is not possible now, or "" when it is.
static func blocked_reason(crime_id: String, life: RefCounted, context: Dictionary) -> String:
	var crime := get_crime(crime_id)
	if crime.is_empty():
		return "There is no such crime."
	if int(life.age) < int(crime["min_age"]):
		return "You must be %d." % int(crime["min_age"])
	if life.in_prison:
		return "You are in prison."
	if bool(crime["night"]):
		var hour_value := int(context.get("hour", 12))
		if hour_value >= 6 and hour_value < 21:
			return "This works best at night."
	match str(crime["place"]):
		"shop":
			if str(context.get("place", "")) != "shop":
				return "Go to a shop."
		"pawn":
			if str(context.get("place", "")) != "pawn":
				return "Go to the pawn shop."
			if life.stolen_goods.is_empty():
				return "You have nothing to sell."
		"home":
			if str(context.get("place", "")) != "home":
				return "Go to a home at night."
		"industrial":
			if str(context.get("district", "")) != "industrial":
				return "Go to the Industrial district."
		"work":
			if not life.employed:
				return "You need a job first."
			var here := str(context.get("place", ""))
			if not (here in ["office", "factory", "shop", "fast_food", "restaurant", "mall", "hospital", "school", "college", "university", "bank", "job", "gym"]):
				return "Go to your workplace."
		"street":
			if crime_id == "mug" and int(context.get("witnesses", 0)) < 1:
				return "Someone must be near."
			if crime_id == "car" and str(context.get("place", "")) == "water":
				return "No car here."
	return ""

static func pay_for(crime_id: String, rng: RandomNumberGenerator) -> int:
	var crime := get_crime(crime_id)
	if crime.is_empty():
		return 0
	var pay: Array = crime["pay"]
	return rng.randi_range(int(pay[0]), int(pay[1]))

static func sentence_days(crime_id: String) -> int:
	return int(get_crime(crime_id).get("days", 1))

static func fine(crime_id: String) -> int:
	return int(get_crime(crime_id).get("fine", 0))

static func severity(crime_id: String) -> int:
	return int(get_crime(crime_id).get("severity", 1))

## The base chance that the court lets you go, before a lawyer.
static func verdict_base(crime_id: String, convictions: int) -> int:
	var base := 55 - severity(crime_id) * 6 - convictions * 5
	return clampi(base, 15, 85)

## Top pay of the crimes, for the report.
static func top_pay() -> int:
	var best := 0
	for crime in CRIMES:
		var pay: Array = crime["pay"]
		best = maxi(best, int(pay[1]))
	return best
