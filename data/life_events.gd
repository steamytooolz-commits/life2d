extends RefCounted
## Short life log lines for each age group. Simple English only.

const CHILD := [
	"You played outside all day.",
	"You fell off your bike and got a bruise.",
	"You found a frog near the pond.",
	"You drew a picture of your family.",
	"You ate too much cake at a party.",
	"You learned a new word at school.",
	"You lost a tooth.",
	"You helped your mother carry the shopping.",
]

const TEEN := [
	"You stayed up late with a book.",
	"You made a new friend at school.",
	"You failed a maths test.",
	"You won a small race at school.",
	"You argued with your parents.",
	"You started to like someone in your class.",
	"You spent the day at the park.",
	"You got a good mark in English.",
]

const ADULT := [
	"You worked hard and felt tired.",
	"A friend came to visit you.",
	"You walked home in the rain.",
	"You cooked a good dinner.",
	"You paid your bills on time.",
	"You had a quiet week at home.",
	"You helped a neighbour with a box.",
	"You watched the sun go down from the park.",
]

const ELDER := [
	"You sat in the park and fed the birds.",
	"Your back hurt in the morning.",
	"You told a story about the old days.",
	"You slept in and had a slow day.",
	"You got a letter from an old friend.",
	"You watched the children play in the street.",
]

## Returns one random line for the given age.
static func pick(rng: RandomNumberGenerator, age: int) -> String:
	var pool: Array = ADULT
	if age < 13:
		pool = CHILD
	elif age < 18:
		pool = TEEN
	elif age >= 65:
		pool = ELDER
	return pool[rng.randi_range(0, pool.size() - 1)]
