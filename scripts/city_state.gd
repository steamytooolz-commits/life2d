extends RefCounted
## The state of the city: demand, pay, prices, the public mood, the news and
## events that have a later effect. Everything here is real state, so the news
## can only report what truly happened.

const Economy = preload("res://data/economy.gd")

const NEWS_MAX := 30

const DEFAULTS := {
	"demand": 50.0,
	"pay_index": 1.0,
	"price_index": 1.0,
	"public_mood": 50.0,
	"news": [],
	"events": [],
	"history": [],
}

## The events that can start. Each one changes the city for a few days.
const EVENT_POOL := [
	{"id": "factory_strike", "kind": "closed", "target": "Factory", "days": 3,
		"text": "The factory workers are on strike. The factory is shut for three days.",
		"mood": -6},
	{"id": "storm_docks", "kind": "closed", "target": "Docks", "days": 2,
		"text": "A storm damaged the docks. The docks are shut for two days.",
		"mood": -4},
	{"id": "new_shop", "kind": "shop", "target": "Market", "days": 5,
		"text": "A new shop opened in the Market. It needs workers.",
		"mood": 5},
	{"id": "match_won", "kind": "mood", "target": "", "days": 1,
		"text": "The city team won a match. The streets are loud tonight.",
		"mood": 8},
	{"id": "bad_news", "kind": "mood", "target": "", "days": 1,
		"text": "A bad accident closed a street. People are quiet today.",
		"mood": -7},
	{"id": "river_festival", "kind": "mood", "target": "", "days": 2,
		"text": "A river festival opened by the park. Music plays all day.",
		"mood": 7},
	{"id": "price_rise", "kind": "price", "target": "", "days": 3,
		"text": "Food prices went up in every shop this week.",
		"mood": -3},
]

static func ensure(city: Dictionary) -> void:
	for key in DEFAULTS:
		if not city.has(key):
			var value: Variant = DEFAULTS[key]
			if value is Array:
				city[key] = (value as Array).duplicate(true)
			else:
				city[key] = value

## Moves the city on by one day. Returns the new news lines.
static func tick_day(city: Dictionary, day: int, rng: RandomNumberGenerator,
		player_rep: int = 50, population: RefCounted = null, weather: String = "clear") -> Array:
	ensure(city)
	var fresh: Array = Economy.tick_day(city, day, rng, weather)
	var demand := float(city["demand"]) + rng.randf_range(-4.0, 4.0)
	city["demand"] = clampf(demand, 10.0, 90.0)

	var mood_target := 50.0
	if population != null:
		mood_target = (float(population.average_mood()) + float(player_rep)) * 0.5
	var mood := float(city["public_mood"])
	mood += (mood_target - mood) * 0.2 + rng.randf_range(-2.0, 2.0)
	city["public_mood"] = snappedf(clampf(mood, 0.0, 100.0), 0.1)

	# Old events end.
	var events: Array = city["events"]
	var active: Array = []
	for event in events:
		if int(event.get("until", 0)) >= day:
			active.append(event)
	city["events"] = active

	# A new event now and then. It changes the city and the news says so.
	if rng.randf() < 0.30:
		var def: Dictionary = EVENT_POOL[rng.randi_range(0, EVENT_POOL.size() - 1)]
		var already := false
		for event in active:
			if str(event.get("id", "")) == str(def["id"]):
				already = true
				break
		if not already:
			var until := day + int(def["days"])
			active.append({
				"id": str(def["id"]),
				"kind": str(def["kind"]),
				"target": str(def["target"]),
				"until": until,
				"text": str(def["text"]),
			})
			city["events"] = active
			var history: Array = city["history"]
			history.append(str(def["id"]))
			var line := add_news(city, day, str(def["text"]))
			fresh.append(line)
			city["public_mood"] = snappedf(clampf(float(city["public_mood"]) + float(def["mood"]), 0.0, 100.0), 0.1)
	return fresh

static func add_news(city: Dictionary, day: int, text: String) -> String:
	ensure(city)
	var news: Array = city["news"]
	var line := "Day %d: %s" % [day, text]
	news.append(line)
	while news.size() > NEWS_MAX:
		news.remove_at(0)
	return line

## True when an event keeps this building shut.
static func is_closed(city: Dictionary, building_name: String, day: int) -> bool:
	ensure(city)
	for event in city["events"]:
		if str(event.get("kind", "")) != "closed":
			continue
		if str(event.get("target", "")) != building_name:
			continue
		if int(event.get("until", 0)) >= day:
			return true
	return false

static func active_events(city: Dictionary) -> Array:
	ensure(city)
	return city["events"]

## True while the new shop in the Market is hiring.
static func has_job_opening(city: Dictionary, day: int) -> bool:
	ensure(city)
	for event in city["events"]:
		if str(event.get("kind", "")) != "shop":
			continue
		if int(event.get("until", 0)) >= day:
			return true
	return false

## Pay follows the market wage and a busy city pays a little more.
static func pay_for(city: Dictionary, base_pay: int) -> int:
	ensure(city)
	var demand_index := 0.82 + float(city["demand"]) / 100.0 * 0.36
	return maxi(1, int(round(float(base_pay) * float(city["pay_index"]) * demand_index)))

## Prices move with the market. The shop and this function use one number.
static func price_for(city: Dictionary, base_price: int) -> int:
	ensure(city)
	return maxi(1, int(round(float(base_price) * float(city["price_index"]))))

## The city's own short report, used by the phone.
static func quote(city: Dictionary, player_rep: int = 50) -> String:
	ensure(city)
	var mood := float(city["public_mood"])
	var text := "The city is quiet."
	if mood >= 65.0:
		text = "The city is in a good mood."
	elif mood <= 35.0:
		text = "The city is in a low mood."
	if player_rep >= 70:
		text += " People speak well of you."
	elif player_rep <= 30:
		text += " People are wary of you."
	return text
