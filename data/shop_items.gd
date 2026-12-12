extends RefCounted
## Five small things to buy in the shop.

const LIST := [
	{
		"id": "food",
		"name": "Good food",
		"price": 40,
		"min_age": 0,
		"stats": {"health": 4.0, "happiness": 2.0},
		"text": "You ate a good meal.",
	},
	{
		"id": "gym_bar",
		"name": "Gym bar",
		"price": 25,
		"min_age": 0,
		"stats": {"fitness": 5.0},
		"text": "You ate a gym bar. You feel stronger.",
	},
	{
		"id": "clothes",
		"name": "Nice clothes",
		"price": 120,
		"min_age": 0,
		"stats": {"looks": 6.0},
		"text": "You look good in your new clothes.",
	},
	{
		"id": "phone",
		"name": "New phone",
		"price": 300,
		"min_age": 0,
		"stats": {"happiness": 8.0},
		"text": "You love your new phone.",
	},
	{
		"id": "coat",
		"name": "Rain coat",
		"price": 60,
		"min_age": 0,
		"coat": true,
		"stats": {"happiness": 1.0},
		"text": "You have a rain coat now. Rain keeps you drier.",
	},
	{
		"id": "car",
		"name": "Used car",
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
