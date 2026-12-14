extends RefCounted
## The six assaults of the game. Every number lives in this table only.
## Damage always comes from the weapon, never from a fixed number.

const TILE := 32.0

const ASSAULTS := [
	{
		"id": "fist", "name": "Fist", "damage": 5.0, "reach": 1.0, "ranged": false,
		"ammo": "", "stamina": 0.0, "cooldown": 0.35, "noise": 2, "stun": 0.0,
		"crime": "assault", "loud": false, "falloff": 0.0,
		"text": "A short punch. No cost.",
	},
	{
		"id": "knife", "name": "Knife", "damage": 15.0, "reach": 1.0, "ranged": false,
		"ammo": "", "stamina": 1.0, "cooldown": 0.55, "noise": 3, "stun": 0.0,
		"crime": "assault", "loud": false, "falloff": 0.0,
		"text": "A close stab. Costs 1 stamina.",
	},
	{
		"id": "bat", "name": "Bat", "damage": 12.0, "reach": 1.5, "ranged": false,
		"ammo": "", "stamina": 2.0, "cooldown": 0.85, "noise": 5, "stun": 1.5,
		"crime": "assault", "loud": false, "falloff": 0.0,
		"text": "A swing. Costs 2 stamina and can stun.",
	},
	{
		"id": "pistol", "name": "Pistol", "damage": 25.0, "reach": 6.0, "ranged": true,
		"ammo": "bullet", "stamina": 0.0, "cooldown": 0.7, "noise": 9, "stun": 0.0,
		"crime": "shooting", "loud": true, "falloff": 0.0,
		"text": "One bullet. Loud.",
	},
	{
		"id": "shotgun", "name": "Shotgun", "damage": 40.0, "reach": 3.5, "ranged": true,
		"ammo": "shell", "stamina": 0.0, "cooldown": 1.0, "noise": 10, "stun": 0.0,
		"crime": "shooting", "loud": true, "falloff": 12.0,
		"text": "40 close. The damage drops with distance. Very loud.",
	},
	{
		"id": "rifle", "name": "Rifle", "damage": 35.0, "reach": 10.0, "ranged": true,
		"ammo": "bullet", "stamina": 0.0, "cooldown": 0.9, "noise": 9, "stun": 0.0,
		"crime": "shooting", "loud": true, "falloff": 0.0,
		"text": "35 at up to 10 tiles. Loud.",
	},
]

const AMMO_PRICE := {"bullet": 3, "shell": 6}
const AMMO_NAMES := {"bullet": "Bullets", "shell": "Shells"}

static func all() -> Array:
	return ASSAULTS

static func count() -> int:
	return ASSAULTS.size()

static func get_assault(assault_id: String) -> Dictionary:
	for assault in ASSAULTS:
		if str(assault["id"]) == assault_id:
			return assault
	return {}

static func has(assault_id: String) -> bool:
	return not get_assault(assault_id).is_empty()

static func range_tiles(assault_id: String) -> float:
	return float(get_assault(assault_id).get("reach", 1.0))

static func range_px(assault_id: String) -> float:
	return range_tiles(assault_id) * TILE

static func is_ranged(assault_id: String) -> bool:
	return bool(get_assault(assault_id).get("ranged", false))

static func noise_label(noise: int) -> String:
	if noise >= 9:
		return "very loud"
	if noise >= 5:
		return "loud"
	if noise >= 3:
		return "soft"
	return "quiet"

## The damage of this weapon at this distance. A shotgun loses power far away.
static func damage_at(assault_id: String, distance_px: float) -> float:
	var assault := get_assault(assault_id)
	if assault.is_empty():
		return 0.0
	var base := float(assault["damage"])
	var falloff := float(assault.get("falloff", 0.0))
	if falloff > 0.0 and distance_px > TILE:
		base -= falloff * (distance_px / TILE - 1.0)
	return maxf(1.0, base)

static func stamina_cost(assault_id: String) -> float:
	return float(get_assault(assault_id).get("stamina", 0.0))

static func ammo_kind(assault_id: String) -> String:
	return str(get_assault(assault_id).get("ammo", ""))

static func cooldown(assault_id: String) -> float:
	return float(get_assault(assault_id).get("cooldown", 0.5))

static func crime_for(assault_id: String) -> String:
	return str(get_assault(assault_id).get("crime", "assault"))

static func name_of(assault_id: String) -> String:
	return str(get_assault(assault_id).get("name", assault_id))

static func ammo_price(kind: String) -> int:
	return int(AMMO_PRICE.get(kind, 0))

static func ammo_name(kind: String) -> String:
	return str(AMMO_NAMES.get(kind, kind))
