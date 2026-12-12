extends RefCounted
## The city market. Every shop, wage, rent and loan reads these numbers.
## Prices move each day from supply, demand, the season, the weather and the law.

const GOODS := [
	{"id": "bread", "name": "Bread", "base": 8, "weight": 4.0, "kind": "food"},
	{"id": "milk", "name": "Milk", "base": 6, "weight": 3.0, "kind": "food"},
	{"id": "eggs", "name": "Eggs", "base": 7, "weight": 3.0, "kind": "food"},
	{"id": "coffee", "name": "Coffee", "base": 9, "weight": 2.0, "kind": "food"},
	{"id": "fast_food", "name": "Fast food meal", "base": 18, "weight": 3.0, "kind": "food"},
	{"id": "fuel", "name": "Fuel", "base": 30, "weight": 3.0, "kind": "fuel"},
	{"id": "bus_fare", "name": "Bus fare", "base": 4, "weight": 2.0, "kind": "travel"},
	{"id": "rent", "name": "Rent", "base": 500, "weight": 4.0, "kind": "home"},
	{"id": "phone", "name": "Phone", "base": 350, "weight": 2.0, "kind": "goods"},
	{"id": "clothes", "name": "Clothes", "base": 140, "weight": 2.0, "kind": "goods"},
	{"id": "furniture", "name": "Furniture", "base": 300, "weight": 2.0, "kind": "goods"},
	{"id": "car", "name": "A car", "base": 1500, "weight": 1.0, "kind": "goods"},
	{"id": "tools", "name": "Tools", "base": 45, "weight": 1.0, "kind": "goods"},
	{"id": "food", "name": "Food basket", "base": 25, "weight": 2.0, "kind": "food"},
]

const CYCLE := ["calm", "growth", "boom", "slowdown", "recession"]
const CYCLE_NAMES := {
	"calm": "Calm",
	"growth": "Growth",
	"boom": "Boom",
	"slowdown": "Slow-down",
	"recession": "Recession",
}
const CYCLE_WAGE := {"calm": 1.0, "growth": 1.03, "boom": 1.08, "slowdown": 0.97, "recession": 0.90}
const CYCLE_RENT := {"calm": 1.0, "growth": 1.01, "boom": 1.04, "slowdown": 0.99, "recession": 0.95}
const CYCLE_DRIFT := {"calm": 0.00005, "growth": 0.0004, "boom": 0.0009, "slowdown": -0.0001, "recession": -0.0003}
const CYCLE_JOBS := {"calm": 1.0, "growth": 1.05, "boom": 1.12, "slowdown": 0.95, "recession": 0.82}

const HISTORY_DAYS := 30
const MIN_FACTOR := 0.35
const MAX_FACTOR := 2.8

## The shocks a player can learn. Each one says what it does to supply and demand.
const SHOCK_POOL := [
	{"id": "storm_docks", "text": "A storm blocks the docks", "days": 3,
		"supply": {"bread": -18, "milk": -14, "eggs": -16, "coffee": -12, "fast_food": -10},
		"demand": {"bread": 12, "milk": 8, "fuel": 10}},
	{"id": "factory_strike", "text": "A strike stops the food factory", "days": 5,
		"supply": {"bread": -28, "fast_food": -18, "furniture": -20},
		"demand": {"bread": 10}},
	{"id": "fuel_shock", "text": "A fuel shock hits the city", "days": 5,
		"supply": {"fuel": -35, "bus_fare": -20},
		"demand": {"fuel": 22, "bus_fare": 18}},
	{"id": "new_shop", "text": "A new shop opens in the Market", "days": 7,
		"supply": {"bread": 30, "milk": 26, "eggs": 24, "coffee": 20},
		"demand": {"bread": -4}},
	{"id": "harvest", "text": "A good harvest fills the food shelves", "days": 10,
		"supply": {"bread": 45, "milk": 30, "eggs": 35, "fast_food": 20},
		"demand": {}},
	{"id": "crime_wave", "text": "A crime wave makes people stay home", "days": 4,
		"supply": {"bread": -8, "clothes": -10},
		"demand": {"phone": 8, "clothes": 6}},
]

static func ensure(city: Dictionary) -> void:
	if city.has("economy") and typeof(city["economy"]) == TYPE_DICTIONARY:
		var old: Dictionary = city["economy"]
		if old.has("goods") and (old["goods"] as Dictionary).size() == GOODS.size():
			return
	city["economy"] = _fresh_state()

static func _fresh_state() -> Dictionary:
	var goods := {}
	for good in GOODS:
		goods[str(good["id"])] = {
			"price": float(good["base"]),
			"yesterday": float(good["base"]),
			"supply": 50.0,
			"demand": 50.0,
		}
	return {
		"goods": goods,
		"core": 1.0,
		"inflation": 1.0,
		"yesterday_inflation": 1.0,
		"cycle": "calm",
		"cycle_index": 0,
		"cycle_day": 0,
		"drivers": [],
		"history": [],
		"wage_index": 1.0,
		"rent_index": 1.0,
		"loan_rate": 0.07,
		"savings_rate": 0.03,
	}

static func good(good_id: String) -> Dictionary:
	for item in GOODS:
		if str(item["id"]) == good_id:
			return item
	return {}

static func base_price(good_id: String) -> float:
	return float(good(good_id).get("base", 1))

static func price(city: Dictionary, good_id: String) -> float:
	ensure(city)
	var economy: Dictionary = city["economy"]
	var goods: Dictionary = economy["goods"]
	if not goods.has(good_id):
		return 1.0
	return maxf(0.5, float(goods[good_id]["price"]))

static func price_int(city: Dictionary, good_id: String) -> int:
	return maxi(1, int(round(price(city, good_id))))

static func yesterday(city: Dictionary, good_id: String) -> float:
	ensure(city)
	var economy: Dictionary = city["economy"]
	var goods: Dictionary = economy["goods"]
	if not goods.has(good_id):
		return 1.0
	return float(goods[good_id]["yesterday"])

static func change(city: Dictionary, good_id: String) -> float:
	return price(city, good_id) - yesterday(city, good_id)

static func change_text(city: Dictionary, good_id: String) -> String:
	var delta := change(city, good_id)
	if absf(delta) < 0.5:
		return "no change"
	return ("+$%d" if delta > 0.0 else "-$%d") % int(round(absf(delta)))

static func arrow(city: Dictionary, good_id: String) -> String:
	var delta := change(city, good_id)
	if delta > 0.4:
		return "^"
	if delta < -0.4:
		return "v"
	return "-"

## The weighted price index. Every price in the list goes into this number.
static func inflation_index(city: Dictionary) -> float:
	ensure(city)
	var economy: Dictionary = city["economy"]
	var goods: Dictionary = economy["goods"]
	var total := 0.0
	var weights := 0.0
	for item in GOODS:
		var good_id := str(item["id"])
		if not goods.has(good_id):
			continue
		var weight := float(item["weight"])
		total += float(goods[good_id]["price"]) / float(item["base"]) * weight
		weights += weight
	if weights <= 0.0:
		return 1.0
	return snappedf(total / weights, 0.001)

static func inflation_percent(city: Dictionary) -> int:
	return int(round((inflation_index(city) - 1.0) * 100.0))

static func cycle(city: Dictionary) -> String:
	ensure(city)
	return str((city["economy"] as Dictionary).get("cycle", "calm"))

static func cycle_name(city: Dictionary) -> String:
	return str(CYCLE_NAMES.get(cycle(city), "Calm"))

static func drivers(city: Dictionary) -> Array:
	ensure(city)
	return (city["economy"] as Dictionary).get("drivers", [])

static func history(city: Dictionary) -> Array:
	ensure(city)
	return (city["economy"] as Dictionary).get("history", [])

static func wage_index(city: Dictionary) -> float:
	ensure(city)
	return float((city["economy"] as Dictionary).get("wage_index", 1.0))

static func rent_index(city: Dictionary) -> float:
	ensure(city)
	return float((city["economy"] as Dictionary).get("rent_index", 1.0))

static func loan_rate(city: Dictionary) -> float:
	ensure(city)
	return float((city["economy"] as Dictionary).get("loan_rate", 0.07))

static func savings_rate(city: Dictionary) -> float:
	ensure(city)
	return float((city["economy"] as Dictionary).get("savings_rate", 0.03))

## A monthly loan payment total: the amount plus simple interest for one month.
static func loan_cost(amount: int, rate: float, months: int = 1) -> int:
	return int(round(float(amount) * (1.0 + maxf(0.0, rate) * float(months))))

## True when the market is open for this job slot.
static func job_open(city: Dictionary, job_id: String) -> bool:
	ensure(city)
	if bool(city.get("factory_closed", false)) and job_id in ["welder", "woodworker", "warehouse_picker"]:
		return false
	var cycle_id := cycle(city)
	if cycle_id == "recession":
		var hash_value := 0
		for i in range(job_id.length()):
			hash_value = (hash_value * 31 + job_id.unicode_at(i)) % 997
		return hash_value % 4 != 0
	if cycle_id == "boom":
		return true
	return true

## How many of a set of jobs are open in this market.
static func open_job_count(city: Dictionary, job_ids: Array) -> int:
	var count := 0
	for job_id in job_ids:
		if job_open(city, str(job_id)):
			count += 1
	return count

static func force_cycle(city: Dictionary, cycle_id: String) -> void:
	ensure(city)
	var economy: Dictionary = city["economy"]
	economy["cycle"] = cycle_id if CYCLE.has(cycle_id) else "calm"
	economy["cycle_index"] = CYCLE.find(economy["cycle"])
	economy["cycle_day"] = 0
	_refresh_rates(city)

static func _refresh_rates(city: Dictionary) -> void:
	var economy: Dictionary = city["economy"]
	var cycle_id := str(economy.get("cycle", "calm"))
	var inflation := inflation_index(city)
	economy["inflation"] = inflation
	economy["wage_index"] = snappedf(inflation * float(CYCLE_WAGE.get(cycle_id, 1.0)), 0.001)
	var rent_factor := float(CYCLE_RENT.get(cycle_id, 1.0))
	if (city.get("laws_active", []) as Array).has("build_homes"):
		rent_factor *= 0.90
	economy["rent_index"] = snappedf(inflation * rent_factor, 0.001)
	var loan := 0.065
	var savings := 0.025
	match cycle_id:
		"growth":
			loan += 0.005
			savings += 0.004
		"boom":
			loan += 0.015
			savings += 0.008
		"slowdown":
			loan += 0.010
			savings += 0.002
		"recession":
			loan += 0.025
			savings -= 0.010
	economy["loan_rate"] = snappedf(loan, 0.001)
	economy["savings_rate"] = snappedf(savings, 0.001)
	city["price_index"] = snappedf(inflation, 0.01)
	city["pay_index"] = snappedf(float(economy["wage_index"]), 0.01)

## Moves the city market on by one day. Returns the news lines it made.
static func tick_day(city: Dictionary, day: int, rng: RandomNumberGenerator, weather: String = "clear") -> Array:
	ensure(city)
	var economy: Dictionary = city["economy"]
	var goods: Dictionary = economy["goods"]
	var fresh: Array = []

	# The cycle moves through its five phases. A phase lasts one in-game year.
	economy["cycle_day"] = int(economy.get("cycle_day", 0)) + 1
	if int(economy["cycle_day"]) >= 365:
		economy["cycle_day"] = 0
		economy["cycle_index"] = (int(economy.get("cycle_index", 0)) + 1) % CYCLE.size()
		economy["cycle"] = CYCLE[int(economy["cycle_index"])]
		var line := "%s. The city enters a %s." % ["Day %d" % day, cycle_name(city).to_lower()]
		(city["news"] as Array).append(line)
		fresh.append(line)
	var cycle_id := str(economy["cycle"])

	# Inflation drifts with the cycle and a little noise.
	var core := float(economy["core"])
	core *= 1.0 + float(CYCLE_DRIFT.get(cycle_id, 0.0)) + rng.randf_range(-0.0015, 0.0015)
	economy["core"] = clampf(core, 0.60, 1.90)

	# Drivers last a few days and say what they do.
	var drivers: Array = economy["drivers"]
	var alive: Array = []
	for driver in drivers:
		if int(driver.get("days_left", 0)) > 0:
			alive.append(driver)
	# A real harvest comes around every two months. It fills the food shelves
	# for eight days and makes bread cheap. This is a stated, learnable driver.
	if day % 60 == 10 and not _has_driver(alive, "bread_harvest"):
		alive.append({"id": "bread_harvest", "text": "A bread harvest fills the shops", "days_left": 8,
			"supply": {"bread": 85, "milk": 45, "eggs": 45, "food": 55}, "demand": {"bread": -18, "food": -10}})
	if weather == "storm" and not _has_driver(alive, "storm_today"):
		alive.append({"id": "storm_today", "text": "Storm at the docks", "days_left": 1,
			"supply": {"bread": -12, "milk": -10, "eggs": -10}, "demand": {"bread": 8}})
	if rng.randf() < 0.09 and alive.size() < 3:
		var shock: Dictionary = SHOCK_POOL[rng.randi_range(0, SHOCK_POOL.size() - 1)]
		alive.append({
			"id": str(shock["id"]),
			"text": str(shock["text"]),
			"days_left": int(shock["days"]),
			"supply": (shock["supply"] as Dictionary).duplicate(),
			"demand": (shock["demand"] as Dictionary).duplicate(),
		})
		fresh.append("%s. It changes supply and demand for %d days." % [str(shock["text"]), int(shock["days"])])
	for driver in alive:
		driver["days_left"] = int(driver.get("days_left", 0)) - 1
	economy["drivers"] = alive

	var laws: Array = city.get("laws_active", [])
	for item in GOODS:
		var good_id := str(item["id"])
		var state: Dictionary = goods[good_id]
		state["yesterday"] = float(state["price"])
		# Supply and demand drift, but slowly return to a normal market.
		var supply_now := float(state["supply"])
		var demand_now := float(state["demand"])
		var base_supply := clampf(supply_now + (50.0 - supply_now) * 0.10 + rng.randf_range(-2.0, 2.0), 12.0, 95.0)
		var base_demand := clampf(demand_now + (50.0 - demand_now) * 0.10 + rng.randf_range(-2.0, 2.0), 12.0, 95.0)
		var supply := base_supply
		var demand := base_demand
		# In a recession people stay home and buy less. A boom does the opposite.
		if cycle_id == "recession":
			demand *= 0.90
			supply *= 0.95
		elif cycle_id == "boom":
			demand *= 1.05
		# A small harvest cycle gives food a real cheap season.
		var season := sin((float(day) - 60.0) * TAU / 160.0)
		if str(item["kind"]) == "food":
			supply += season * 32.0
		# Drivers change supply and demand by the stated amount.
		for driver in alive:
			supply += float((driver.get("supply", {}) as Dictionary).get(good_id, 0.0))
			demand += float((driver.get("demand", {}) as Dictionary).get(good_id, 0.0))
		# Laws pull on the same market.
		if laws.has("food_subsidy") and str(item["kind"]) == "food":
			supply += 28.0
		if laws.has("tax_up"):
			demand -= 7.0
		elif laws.has("tax_cut"):
			demand += 7.0
		if laws.has("build_homes") and str(item["kind"]) == "home":
			supply += 30.0
		if laws.has("close_factory") and good_id in ["furniture", "clothes"]:
			supply -= 18.0
		# Goods the player holds at home are off the market. A big holding
		# tightens supply and pushes the price up until the player sells.
		var held := int((economy.get("player_stock", {}) as Dictionary).get(good_id, 0))
		if held > 0:
			supply -= float(held) * 0.9
		state["supply"] = base_supply
		state["demand"] = base_demand
		var pressure: float = pow(demand / maxf(8.0, supply), 1.35)
		var factor: float = clampf(pressure, MIN_FACTOR, MAX_FACTOR)
		var base := float(item["base"])
		var target := base * float(economy["core"]) * factor
		var price_value := float(state["price"])
		price_value += (target - price_value) * 0.38 + rng.randf_range(-0.02, 0.02) * price_value
		price_value = clampf(price_value, base * MIN_FACTOR, base * MAX_FACTOR)
		state["price"] = snappedf(price_value, 0.01)

	# The index is the weighted price of the same goods the shops use.
	var inflation := inflation_index(city)
	economy["yesterday_inflation"] = float(economy.get("inflation", 1.0))
	economy["inflation"] = inflation
	_refresh_rates(city)

	var history: Array = economy["history"]
	history.append({
		"day": day,
		"bread": price(city, "bread"),
		"milk": price(city, "milk"),
		"coffee": price(city, "coffee"),
		"inflation": inflation,
	})
	while history.size() > HISTORY_DAYS:
		history.remove_at(0)
	economy["history"] = history
	return fresh

static func _has_driver(drivers: Array, driver_id: String) -> bool:
	for driver in drivers:
		if str(driver.get("id", "")) == driver_id:
			return true
	return false

## The economy page asks for exactly these rows. The shop uses the same prices.
static func page_rows(city: Dictionary) -> Array:
	ensure(city)
	var rows: Array = []
	for item in GOODS:
		var good_id := str(item["id"])
		rows.append({
			"id": good_id,
			"name": str(item["name"]),
			"price": price_int(city, good_id),
			"yesterday": int(round(yesterday(city, good_id))),
			"change": change_text(city, good_id),
			"arrow": arrow(city, good_id),
			"supply": int(round(float((city["economy"] as Dictionary)["goods"][good_id]["supply"]))),
			"demand": int(round(float((city["economy"] as Dictionary)["goods"][good_id]["demand"]))),
		})
	return rows

static func driver_text(city: Dictionary) -> Array:
	var out: Array = []
	for driver in drivers(city):
		if int(driver.get("days_left", 0)) <= 0:
			continue
		var bits: Array = []
		for good_id in (driver.get("supply", {}) as Dictionary):
			var value := int(driver["supply"][good_id])
			bits.append("%s supply %+d" % [str(good_id).capitalize(), value])
		for good_id in (driver.get("demand", {}) as Dictionary):
			var value := int(driver["demand"][good_id])
			bits.append("%s demand %+d" % [str(good_id).capitalize(), value])
		out.append("%s: %s" % [str(driver.get("text", "Market change")), ", ".join(bits)])
	return out
