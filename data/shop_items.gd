extends RefCounted
## Small things to buy in the shop. The price comes from the city market.

const Economy = preload("res://data/economy.gd")

const LIST := [
	{
		"id": "bread",
		"name": "Loaf of bread",
		"good": "bread",
		"price": 8,
		"min_age": 0,
		"stats": {"hunger": 18.0, "happiness": 1.0},
		"text": "You ate fresh bread.",
	},
	{
		"id": "food",
		"name": "Good food",
		"good": "fast_food",
		"price": 40,
		"min_age": 0,
		"stats": {"health": 4.0, "happiness": 2.0},
		"text": "You ate a good meal.",
	},
	{
		"id": "eggs",
		"name": "Box of eggs",
		"good": "eggs",
		"price": 7,
		"min_age": 0,
		"stats": {"hunger": 12.0, "health": 1.0},
		"text": "You cooked eggs at home.",
	},
	{
		"id": "coffee",
		"name": "Coffee",
		"good": "coffee",
		"price": 9,
		"min_age": 0,
		"stats": {"energy": 8.0, "happiness": 2.0},
		"text": "You drank a hot coffee.",
	},
	{
		"id": "gym_bar",
		"name": "Gym bar",
		"good": "milk",
		"price": 25,
		"min_age": 0,
		"stats": {"fitness": 5.0},
		"text": "You ate a gym bar. You feel stronger.",
	},
	{
		"id": "clothes",
		"name": "Nice clothes",
		"good": "clothes",
		"price": 120,
		"min_age": 0,
		"stats": {"looks": 6.0},
		"text": "You look good in your new clothes.",
	},
	{
		"id": "phone",
		"name": "New phone",
		"good": "phone",
		"price": 300,
		"min_age": 0,
		"stats": {"happiness": 8.0},
		"text": "You love your new phone.",
	},
	{
		"id": "coat",
		"name": "Rain coat",
		"good": "clothes",
		"price": 60,
		"min_age": 0,
		"coat": true,
		"stats": {"happiness": 1.0},
		"text": "You have a rain coat now. Rain keeps you drier.",
	},
	{
		"id": "car",
		"name": "Used car",
		"good": "car",
		"price": 1200,
		"min_age": 18,
		"stats": {"happiness": 6.0, "looks": 3.0},
		"text": "You drive your own car now.",
	},
]

static func get_item(item_id: String) -> Dictionary:
	for item in LIST:
		if item["id"] == item_id:
			return item
	return {}

## The shelf price and the checkout price are one number.
static func price_for(item: Dictionary, city: Dictionary) -> int:
	return Economy.price_int(city, str(item.get("good", "bread")))
