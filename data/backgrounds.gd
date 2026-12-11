extends RefCounted
## Family backgrounds: starting money, stats, home and family text.

const TABLE := {
	"Poor": {
		"money": 0,
		"home": "Small flat",
		"family": "Mother, father and two brothers",
		"stats": {"health": 70.0, "happiness": 55.0, "smarts": 62.0, "looks": 50.0, "fitness": 66.0},
		"line": "You were born in a poor family. Money is tight at home.",
	},
	"Normal": {
		"money": 200,
		"home": "Small house",
		"family": "Mother and father",
		"stats": {"health": 80.0, "happiness": 70.0, "smarts": 55.0, "looks": 55.0, "fitness": 55.0},
		"line": "You were born in a normal family. Life is steady.",
	},
	"Rich": {
		"money": 2000,
		"home": "Big house",
		"family": "Mother, father and a sister",
		"stats": {"health": 82.0, "happiness": 80.0, "smarts": 58.0, "looks": 70.0, "fitness": 50.0},
		"line": "You were born in a rich family. You want for nothing.",
	},
}

const ORDER := ["Poor", "Normal", "Rich"]

static func get_data(background: String) -> Dictionary:
	if TABLE.has(background):
		return TABLE[background]
	return TABLE["Normal"]
