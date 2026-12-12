extends RefCounted
## Gig apps: a ride, food delivery, moving and cleaning. A request comes in,
## you accept it, go to the pin, and get paid with a rating.

const KINDS := [
	{"id": "ride", "name": "Ride", "short": "Take a passenger", "base": 14, "per_km": 2.6, "limit": 7.0},
	{"id": "food", "name": "Food", "short": "Deliver hot food", "base": 8, "per_km": 1.8, "limit": 5.0},
	{"id": "moving", "name": "Moving", "short": "Move boxes", "base": 26, "per_km": 1.2, "limit": 12.0},
	{"id": "cleaning", "name": "Cleaning", "short": "Clean a home", "base": 22, "per_km": 0.8, "limit": 10.0},
]

static func all() -> Array:
	return KINDS

static func get_kind(kind_id: String) -> Dictionary:
	for kind in KINDS:
		if str(kind["id"]) == kind_id:
			return kind
	return {}

## A new request with a distance in km and the pay it can earn.
static func request(kind_id: String, rng: RandomNumberGenerator, rating: float = 5.0) -> Dictionary:
	var kind := get_kind(kind_id)
	if kind.is_empty():
		return {}
	var distance := rng.randf_range(0.6, 4.5)
	return {
		"kind": kind_id,
		"name": str(kind["name"]),
		"distance": snappedf(distance, 0.1),
		"limit": float(kind["limit"]) + distance * 0.8,
		"rating_at_start": snappedf(rating, 0.1),
	}

## Hour, weather, rating and a tip all move the pay. A late job loses money.
static func earnings(kind_id: String, distance: float, hour_value: int, weather: String,
		rating: float, tip: int = 0) -> int:
	var kind := get_kind(kind_id)
	if kind.is_empty():
		return 0
	var pay := float(kind["base"]) + float(kind["per_km"]) * distance * 4.0
	# Busy hours pay more.
	if hour_value >= 7 and hour_value < 10:
		pay *= 1.15
	elif hour_value >= 17 and hour_value < 20:
		pay *= 1.25
	elif hour_value >= 22 or hour_value < 5:
		pay *= 1.35
	# Bad weather pays more, because fewer people go out.
	match weather:
		"rain":
			pay *= 1.12
		"storm":
			pay *= 1.3
		"fog":
			pay *= 1.06
		"heat":
			pay *= 1.08
		"cold":
			pay *= 1.1
	# A good rating earns better requests.
	pay *= clampf(0.65 + rating * 0.07, 0.7, 1.15)
	return int(round(pay)) + tip

## A real roll for the tip. Better ratings get better tips.
static func roll_tip(rating: float, rng: RandomNumberGenerator) -> int:
	if rng.randf() > clampf(0.18 + rating * 0.09, 0.2, 0.7):
		return 0
	return int(round(rng.randf_range(2.0, 6.0) + rating * 1.5))

static func rating_after(rating: float, late: bool, crashed: bool) -> float:
	var value := rating
	if crashed:
		value -= 1.2
	elif late:
		value -= 0.45
	else:
		value += 0.08
	return snappedf(clampf(value, 1.0, 5.0), 0.1)
