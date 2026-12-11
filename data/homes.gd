extends RefCounted
## The three homes the player can have in this piece.

const LIST := {
	"flat": {
		"name": "Small flat",
		"deposit": 400,
		"rent": 1400,
		"mortgage": 0,
		"years": 0,
		"text": "A small flat. You pay rent each year.",
	},
	"house": {
		"name": "Small house",
		"deposit": 3000,
		"rent": 0,
		"mortgage": 3000,
		"years": 8,
		"text": "A small house. You pay a mortgage each year.",
	},
	"homeless": {
		"name": "Homeless",
		"deposit": 0,
		"rent": 0,
		"mortgage": 0,
		"years": 0,
		"text": "You have no home. Your Health and Happiness fall.",
	},
}

static func get_home(kind: String) -> Dictionary:
	return LIST.get(kind, {})
