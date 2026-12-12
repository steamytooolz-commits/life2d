extends RefCounted
## The weather of the city: seven kinds, a forecast and the effects that
## matter. The rules live here, so the tests can use them directly.

const TYPES := ["sun", "cloud", "rain", "storm", "heat", "cold", "fog"]

const LABELS := {
	"sun": "Sun",
	"cloud": "Cloud",
	"rain": "Rain",
	"storm": "Storm",
	"heat": "Heat wave",
	"cold": "Cold snap",
	"fog": "Fog",
}

const TRANSITIONS := {
	"sun": {"sun": 25, "cloud": 50, "heat": 15, "rain": 10},
	"cloud": {"cloud": 25, "rain": 35, "sun": 20, "fog": 10, "storm": 5, "cold": 5},
	"rain": {"rain": 30, "cloud": 30, "storm": 20, "fog": 10, "sun": 10},
	"storm": {"storm": 10, "rain": 40, "cloud": 30, "sun": 20},
	"heat": {"heat": 30, "sun": 50, "cloud": 20},
	"cold": {"cold": 20, "cloud": 40, "fog": 20, "sun": 20},
	"fog": {"fog": 20, "cloud": 50, "sun": 20, "rain": 10},
}

static func label(weather: String) -> String:
	return str(LABELS.get(weather, weather.capitalize()))

static func is_wet(weather: String) -> bool:
	return weather == "rain" or weather == "storm"

static func is_open_sky(weather: String) -> bool:
	return weather == "sun" or weather == "heat" or weather == "cold"

## Picks the next day's weather from the current one, with a real roll.
static func next_weather(current: String, rng: RandomNumberGenerator) -> String:
	var table: Dictionary = TRANSITIONS.get(current, TRANSITIONS["cloud"])
	var total := 0
	for key in table:
		total += int(table[key])
	var roll := rng.randi_range(1, total)
	var sum := 0
	for key in table:
		sum += int(table[key])
		if roll <= sum:
			return str(key)
	return "cloud"

## A stable three day forecast for a seed and a day.
static func forecast(seed_value: int, day: int, current: String, count: int = 3) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 131 + day * 17
	var out: Array = []
	var weather := current
	for i in range(count):
		weather = next_weather(weather, rng)
		out.append(weather)
	return out

## Rain and mud slow the feet.
static func walk_factor(weather: String) -> float:
	match weather:
		"rain":
			return 0.85
		"storm":
			return 0.75
		"fog":
			return 0.95
	return 1.0

## Heat makes people tired faster, cold makes Energy fall faster.
static func energy_drain(weather: String) -> float:
	match weather:
		"heat":
			return 1.35
		"cold":
			return 1.25
	return 1.0

## Heat raises thirst.
static func thirst_drain(weather: String) -> float:
	if weather == "heat":
		return 2.5
	return 1.0

## How far you can see. Fog hides people and buildings.
static func sight_factor(weather: String) -> float:
	match weather:
		"fog":
			return 0.35
		"storm":
			return 0.7
		"rain":
			return 0.85
	return 1.0
