extends RefCounted
## Furniture for the home room. Prices use the city furniture market.

const GRID_W := 8
const GRID_H := 6

const ITEMS := [
	{"id": "bed", "name": "Bed", "units": 2.0, "w": 2, "h": 1, "effect": "sleep_energy", "amount": 20.0},
	{"id": "sofa", "name": "Sofa", "units": 1.2, "w": 2, "h": 1, "effect": "fun_daily", "amount": 3.0},
	{"id": "tv", "name": "TV", "units": 1.0, "w": 1, "h": 1, "effect": "fun_daily", "amount": 5.0},
	{"id": "desk", "name": "Desk", "units": 0.9, "w": 2, "h": 1, "effect": "smarts_study", "amount": 3.0},
	{"id": "bookshelf", "name": "Bookshelf", "units": 0.8, "w": 2, "h": 1, "effect": "smarts_study", "amount": 2.0},
	{"id": "plant", "name": "Plant", "units": 0.3, "w": 1, "h": 1, "effect": "happiness_daily", "amount": 2.0},
	{"id": "lamp", "name": "Lamp", "units": 0.25, "w": 1, "h": 1, "effect": "happiness_daily", "amount": 1.0},
	{"id": "rug", "name": "Rug", "units": 0.4, "w": 2, "h": 2, "effect": "happiness_daily", "amount": 2.0},
	{"id": "treadmill", "name": "Treadmill", "units": 1.4, "w": 2, "h": 1, "effect": "fitness_home", "amount": 5.0},
	{"id": "shower", "name": "Shower", "units": 1.1, "w": 1, "h": 2, "effect": "hygiene_home", "amount": 20.0},
	{"id": "kitchen", "name": "Kitchen", "units": 1.6, "w": 2, "h": 2, "effect": "hunger_home", "amount": 15.0},
	{"id": "poster", "name": "Poster", "units": 0.2, "w": 1, "h": 1, "effect": "happiness_daily", "amount": 1.0},
	{"id": "pet_bed", "name": "Pet bed", "units": 0.35, "w": 1, "h": 1, "effect": "happiness_daily", "amount": 2.0},
	{"id": "console", "name": "Gaming console", "units": 1.1, "w": 1, "h": 1, "effect": "fun_daily", "amount": 6.0},
]

const BY_ID := {
	"bed": 0, "sofa": 1, "tv": 2, "desk": 3, "bookshelf": 4, "plant": 5,
	"lamp": 6, "rug": 7, "treadmill": 8, "shower": 9, "kitchen": 10,
	"poster": 11, "pet_bed": 12, "console": 13,
}

static func all() -> Array:
	return ITEMS

static func count() -> int:
	return ITEMS.size()

static func get_item(item_id: String) -> Dictionary:
	for item in ITEMS:
		if str(item["id"]) == item_id:
			return item
	return {}

static func has(item_id: String) -> bool:
	return not get_item(item_id).is_empty()

## The price follows the furniture market in the city economy.
static func buy_price(city: Dictionary, item_id: String) -> int:
	var item: Dictionary = get_item(item_id)
	if item.is_empty():
		return 0
	var base := float(Economy.price(city, "furniture")) * float(item["units"])
	return maxi(8, int(round(base)))

## Shop and mall add a small markup. The home shop uses the plain price.
static func shop_price(city: Dictionary, item_id: String, mall: bool = false) -> int:
	var price := buy_price(city, item_id)
	if mall:
		return int(round(float(price) * 1.08))
	return price

## A sale always returns less than the item cost when it was bought.
static func sell_value(current_price: int, paid: int) -> int:
	return maxi(1, int(round(minf(float(current_price) * 0.6, float(paid) * 0.6))))

static func footprint(item: Dictionary, rotation: int) -> Vector2i:
	var w := int(item.get("w", 1))
	var h := int(item.get("h", 1))
	if rotation % 2 == 1:
		return Vector2i(h, w)
	return Vector2i(w, h)

static func fits(item: Dictionary, x: int, y: int, rotation: int) -> bool:
	var size := footprint(item, rotation)
	return x >= 0 and y >= 0 and x + size.x <= GRID_W and y + size.y <= GRID_H

static func overlaps(a_pos: Vector2i, a_size: Vector2i, b_pos: Vector2i, b_size: Vector2i) -> bool:
	return a_pos.x < b_pos.x + b_size.x and a_pos.x + a_size.x > b_pos.x \
		and a_pos.y < b_pos.y + b_size.y and a_pos.y + a_size.y > b_pos.y

static func empty_layout() -> Array:
	return []

static func starter_layout() -> Array:
	return [{"uid": 1, "id": "bed", "x": 0, "y": 0, "rot": 0, "paid": 0}]

const Economy = preload("res://data/economy.gd")
