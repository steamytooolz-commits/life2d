extends RefCounted
## The people of the city. 200 lives with a name, age, job, home, traits,
## mood, money and a small relationship graph. Only a few are drawn.
## The rest live on a cheap hourly simulation.
##
## This file holds the rules only. It does not touch the scene tree, so the
## tests can use it directly.

const City = preload("res://data/city.gd")

const TRAITS := ["kind", "greedy", "shy", "loud", "honest", "sneaky", "funny", "strict"]
const REL_TYPES := ["friend", "rival", "partner", "family"]
const PEOPLE_COUNT := 200
const MAX_MEMORY := 8
const MAX_RELATIONS := 8

const JOBS := [
	{"name": "Shop helper", "pay": 1800, "kind": "shop"},
	{"name": "Office clerk", "pay": 4200, "kind": "office"},
	{"name": "Factory worker", "pay": 3200, "kind": "factory"},
	{"name": "Nurse", "pay": 6500, "kind": "hospital"},
	{"name": "Teacher", "pay": 5000, "kind": "school"},
	{"name": "Waiter", "pay": 2400, "kind": "restaurant"},
	{"name": "Driver", "pay": 3000, "kind": "airport"},
	{"name": "Bank clerk", "pay": 4800, "kind": "bank"},
	{"name": "Library aide", "pay": 2600, "kind": "library"},
	{"name": "Engineer", "pay": 12000, "kind": "office"},
	{"name": "Mechanic", "pay": 3600, "kind": "factory"},
	{"name": "Shop owner", "pay": 9000, "kind": "mall"},
	{"name": "Bar worker", "pay": 2200, "kind": "bar"},
	{"name": "Cleaner", "pay": 2000, "kind": "office"},
	{"name": "Cook", "pay": 2800, "kind": "restaurant"},
	{"name": "Guard", "pay": 3100, "kind": "police"},
]

## Talk lines. Every pool has four versions, and the version is picked from
## the day, the person, the mood and the trait, so a line seldom repeats.
const HAPPY_LINES := [
	"Hello, %s! The sun is out and so am I.",
	"Good day, %s. I feel light today.",
	"Oh, %s! Come and share my good mood.",
	"%s! What a fine day to be alive.",
]
const COLD_LINES := [
	"I saw what you did, %s. Do not talk to me.",
	"You, %s? I heard the story. Keep walking.",
	"We have nothing to say, %s.",
	"I know your name, %s, and I know what you did.",
]
const WARM_LINES := [
	"%s! I told people you are all right.",
	"Good to see you, %s. You helped me once.",
	"There is my friend %s. How are you?",
	"%s, I still remember your kind act.",
]
const LOW_LINES := [
	"Hello, %s. It is a grey day for me.",
	"%s. I am tired. Do not mind me.",
	"Oh. Hello, %s. I have a lot on my mind.",
	"%s, I wish today would end.",
]
const TRAIT_LINES := {
	"kind": [
		"Hello, %s. Are you still a %s? You look well.",
		"%s, do you need help with anything today?",
		"Good to see you, %s. A %s works too hard.",
		"%s! Take care of yourself. Being a %s is hard.",
	],
	"greedy": [
		"%s. Got any spare money for an old friend?",
		"Hello, %s. A %s must earn well, yes?",
		"%s, I know a good deal. Just for you.",
		"Business is business, %s. Even for a %s.",
	],
	"shy": [
		"Um. Hello, %s.",
		"%s... sorry. I did not mean to stare.",
		"Oh. A %s. That is nice.",
		"%s. I should go. But hello.",
	],
	"loud": [
		"%s! Good to see you, friend!",
		"HELLO, %s! Still a %s, I see!",
		"%s! The whole street knows your name!",
		"Hey, %s! A %s like you needs a loud greeting!",
	],
	"honest": [
		"%s, I will say it plain: I am glad to see you.",
		"Hello, %s. A %s keeps promises, I hope.",
		"%s, the truth is I like you.",
		"You are a %s, %s. That is an honest job.",
	],
	"sneaky": [
		"%s. Psst. I heard something about you.",
		"Hello, %s. A %s hears many things.",
		"%s, keep your voice down. People watch.",
		"I know a secret, %s. Maybe I will tell.",
	],
	"funny": [
		"%s! A %s walks into a bar. That is you!",
		"Hello, %s. You look like a joke I know.",
		"%s, if being a %s was easy, I would try it.",
		"Ha! %s! You make this street funny.",
	],
	"strict": [
		"%s. A %s should be at work, not here.",
		"Hello, %s. Be good today.",
		"%s, I expect better from a %s.",
		"You are late, %s. Or early. I forget.",
	],
}

var seed_value := 1
var people: Array = []
var reputation := 50
var player_convictions := 0
var last_tick_usec := 0
var last_tick_ms := 0.0
var _rng := RandomNumberGenerator.new()
var _buildings: Array = []
var _districts: Array = []
var _homes: Array = []
var _works: Dictionary = {}
var _leisure: Array = []
var _deed_count := 0

# ---------------------------------------------------------------- setup

## Builds the 200 people from a seed. The same seed gives the same people.
func setup(new_seed: int, buildings: Array = [], districts: Array = []) -> void:
	seed_value = new_seed if new_seed != 0 else 1
	_rng.seed = seed_value * 7919 + 13
	if buildings.is_empty():
		var data: Dictionary = City.build(seed_value)
		buildings = data["buildings"]
		districts = data["districts"]
	_buildings = buildings
	_districts = districts
	_index_buildings()
	if people.is_empty():
		_generate()

func _index_buildings() -> void:
	_homes.clear()
	_works.clear()
	_leisure.clear()
	for i in range(_buildings.size()):
		var building: Dictionary = _buildings[i]
		var kind := str(building["kind"])
		if kind == "home" or kind == "motel":
			_homes.append(i)
		elif kind == "park" or kind == "bar" or kind == "mall" or kind == "restaurant":
			_leisure.append(i)
			_works[kind] = _works.get(kind, [])
			(_works[kind] as Array).append(i)
		else:
			if not _works.has(kind):
				_works[kind] = []
			(_works[kind] as Array).append(i)
	if _homes.is_empty():
		_homes.append(0)
	if _leisure.is_empty():
		_leisure = _homes.duplicate()

func _generate() -> void:
	people.clear()
	var names := _make_names()
	for i in range(PEOPLE_COUNT):
		var age := 8 + _rng.randi_range(0, 72)
		var job := _job_for_age(age, i)
		var traits: Array = []
		if i < TRAITS.size():
			traits.append(TRAITS[i])
			var second: String = str(TRAITS[_rng.randi_range(0, TRAITS.size() - 1)])
			if second != traits[0]:
				traits.append(second)
		else:
			var a := _rng.randi_range(0, TRAITS.size() - 1)
			var b := _rng.randi_range(0, TRAITS.size() - 1)
			if a == b:
				b = (b + 1) % TRAITS.size()
			traits = [TRAITS[a], TRAITS[b]]
		var home: int = int(_homes[_rng.randi_range(0, _homes.size() - 1)])
		var work := _work_for(str(job["kind"]))
		var fun := int(_leisure[_rng.randi_range(0, _leisure.size() - 1)])
		var mood := 35 + _rng.randi_range(0, 50)
		var money := _rng.randi_range(0, 40) * 25
		people.append({
			"id": i,
			"name": names[i],
			"age": age,
			"job": str(job["name"]),
			"pay": int(job["pay"]),
			"traits": traits,
			"mood": mood,
			"money": money,
			"home": home,
			"work": work,
			"fun": fun,
			"rels": {},
			"memory": [],
			"opinion": 50,
			"activity": "home",
			"last_choice": "",
			"choice_day": 0,
			"skin": i % City.LOOKS.size(),
			"shirt": (i * 3 + 1) % City.SHIRTS.size(),
		})
	_build_relationships()

func _make_names() -> Array:
	var pool: Array = []
	for first in City.FIRST_NAMES:
		for last in City.LAST_NAMES:
			pool.append("%s %s" % [first, last])
	for i in range(pool.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	return pool.slice(0, PEOPLE_COUNT)

func _job_for_age(age: int, index: int) -> Dictionary:
	if age < 16:
		return {"name": "Student", "pay": 0, "kind": "school"}
	if age >= 65:
		return {"name": "Retired", "pay": 6000, "kind": "park"}
	return JOBS[(index * 7 + _rng.randi_range(0, JOBS.size() - 1)) % JOBS.size()]

func _work_for(kind: String) -> int:
	if _works.has(kind) and not (_works[kind] as Array).is_empty():
		var list: Array = _works[kind]
		return int(list[_rng.randi_range(0, list.size() - 1)])
	var keys := _works.keys()
	if keys.is_empty():
		return int(_homes[0])
	var first: Array = _works[keys[0]]
	return int(first[_rng.randi_range(0, first.size() - 1)])

## Family, friends, rivals and partners. Every link is held by both people.
func _build_relationships() -> void:
	for i in range(PEOPLE_COUNT):
		_link(i, (i + 1) % PEOPLE_COUNT, "family", 85)
		_link(i, (i + 7) % PEOPLE_COUNT, "friend", 60)
		_link(i, (i + 13) % PEOPLE_COUNT, "friend", 55)
		_link(i, (i + 29) % PEOPLE_COUNT, "rival", 35)
		if int(people[i]["age"]) >= 18 and int(people[(i + 41) % PEOPLE_COUNT]["age"]) >= 18:
			_link(i, (i + 41) % PEOPLE_COUNT, "partner", 75)

func _link(a: int, b: int, rel_type: String, value: int) -> void:
	if a == b or a < 0 or b < 0 or a >= people.size() or b >= people.size():
		return
	var rels_a: Dictionary = people[a]["rels"]
	var rels_b: Dictionary = people[b]["rels"]
	if rels_a.size() >= MAX_RELATIONS or rels_b.size() >= MAX_RELATIONS:
		return
	var key_b := str(b)
	var key_a := str(a)
	if rels_a.has(key_b):
		return
	rels_a[key_b] = {"type": rel_type, "value": value}
	rels_b[key_a] = {"type": rel_type, "value": value}

# ---------------------------------------------------------------- queries

func person(id: int) -> Dictionary:
	if id < 0 or id >= people.size():
		return {}
	return people[id]

func by_name(person_name: String) -> int:
	for i in range(people.size()):
		if str(people[i]["name"]) == person_name:
			return i
	return -1

func job_of(id: int) -> String:
	return str(person(id).get("job", ""))

func address_of(id: int) -> Dictionary:
	var p := person(id)
	if p.is_empty():
		return {}
	var index := int(p["home"])
	if index < 0 or index >= _buildings.size():
		return {}
	return _buildings[index]

func place_of(id: int) -> Dictionary:
	var p := person(id)
	if p.is_empty() or _buildings.is_empty():
		return {}
	var index := int(p["home"])
	var activity := str(p.get("activity", "home"))
	if activity == "work" or activity == "travel":
		index = int(p["work"])
	elif activity == "leisure" or activity == "out":
		index = int(p["fun"])
	if index < 0 or index >= _buildings.size():
		index = int(p["home"])
	if index < 0 or index >= _buildings.size():
		return {}
	return _buildings[index]

func place_name_of(id: int) -> String:
	var building := place_of(id)
	return str(building.get("name", "the street"))

func traits_of(id: int) -> Array:
	return person(id).get("traits", [])

func has_trait(id: int, trait_id: String) -> bool:
	return traits_of(id).has(trait_id)

func rel_of(a: int, b: int) -> Dictionary:
	var p := person(a)
	if p.is_empty():
		return {}
	var rels: Dictionary = p["rels"]
	return rels.get(str(b), {})

func partner_of(id: int) -> int:
	var p := person(id)
	if p.is_empty():
		return -1
	var rels: Dictionary = p["rels"]
	for key in rels:
		if str(rels[key]["type"]) == "partner":
			return int(key)
	return -1

func player_reputation() -> int:
	if people.is_empty():
		return reputation
	var total := 0
	for p in people:
		total += int(p["opinion"])
	return clampi(int(round(float(total) / float(people.size()))), 0, 100)

# ---------------------------------------------------------------- hourly simulation

## One cheap update for all 200 people. Returns the cost and the notable
## changes that the news can report.
func tick_hour(hour_value: int, day: int, rng: RandomNumberGenerator) -> Dictionary:
	var started := Time.get_ticks_usec()
	var changes: Array = []
	var spend: int = 2 + rng.randi_range(0, 3)
	for i in range(people.size()):
		var p: Dictionary = people[i]
		var mood := int(p["mood"])
		if mood < 50:
			mood += 1 if hour_value % 2 == 0 else 0
		elif mood > 50:
			mood -= 1 if hour_value % 3 == 0 else 0
		if hour_value == 18:
			mood += 2
		if hour_value == 4:
			mood -= 1
		p["mood"] = clampi(mood, 0, 100)
		p["activity"] = _activity_for(p, hour_value)
		if hour_value == 9 or hour_value == 13:
			p["money"] = maxi(0, int(p["money"]) + int(p["pay"]) / 240)
		if hour_value == 12 or hour_value == 19:
			p["money"] = maxi(0, int(p["money"]) - spend)
	# A few people make a small choice of their own.
	for k in range(8):
		var index := rng.randi_range(0, people.size() - 1)
		_choose(index, hour_value, day, rng, changes)
	_gossip(hour_value, day, rng)
	# Relationships cool down or warm up now and then.
	for k in range(6):
		var a := rng.randi_range(0, people.size() - 1)
		var rels: Dictionary = people[a]["rels"]
		if rels.is_empty():
			continue
		var keys := rels.keys()
		var key: String = str(keys[rng.randi_range(0, keys.size() - 1)])
		var rel: Dictionary = rels[key]
		var value := int(rel["value"]) + rng.randi_range(-1, 1)
		rel["value"] = clampi(value, 0, 100)
		people[a]["rels"][key] = rel
	last_tick_usec = Time.get_ticks_usec() - started
	last_tick_ms = last_tick_usec / 1000.0
	return {"usec": last_tick_usec, "changes": changes}

func _activity_for(p: Dictionary, hour_value: int) -> String:
	var choice := str(p.get("last_choice", ""))
	if int(p.get("choice_day", 0)) > 0 and choice == "go out":
		if hour_value >= 18 and hour_value <= 23:
			return "out"
	if int(p.get("choice_day", 0)) > 0 and choice == "stay home":
		if hour_value >= 17 and hour_value <= 23:
			return "home"
	if hour_value < 7 or hour_value >= 22:
		return "home"
	if hour_value < 9:
		return "travel"
	if hour_value < 17:
		return "work"
	if hour_value < 21:
		return "leisure"
	return "home"

func _choose(index: int, hour_value: int, day: int, rng: RandomNumberGenerator, changes: Array) -> void:
	var p: Dictionary = people[index]
	var roll := rng.randf()
	if hour_value >= 18 and hour_value <= 21 and roll < 0.10:
		p["last_choice"] = "go out"
		p["choice_day"] = day
		p["mood"] = mini(100, int(p["mood"]) + 3)
		p["activity"] = "out"
		if rng.randf() < 0.25:
			changes.append({"kind": "choice", "text": "%s went out for the evening." % p["name"]})
	elif hour_value >= 7 and hour_value <= 9 and day % 5 == 0 and roll < 0.02:
		if str(p["job"]) != "Unemployed" and str(p["job"]) != "Retired" and str(p["job"]) != "Student":
			changes.append({"kind": "job", "text": "%s quit the job as a %s." % [p["name"], p["job"]]})
			p["job"] = "Unemployed"
			p["pay"] = 0
			p["mood"] = maxi(0, int(p["mood"]) - 8)
			_add_memory(p, "You quit your job.", "choice", 0)
	elif hour_value >= 19 and hour_value <= 22 and day % 3 == 0 and roll < 0.08:
		if int(p["age"]) >= 18 and partner_of(index) < 0:
			var friend := _first_rel(index, "friend")
			if friend >= 0:
				_link(index, friend, "partner", 60)
				p["mood"] = mini(100, int(p["mood"]) + 10)
				changes.append({"kind": "love", "text": "%s and %s are a couple now." % [
					p["name"], people[friend]["name"]]})
	elif hour_value == 8 and day % 7 == 3 and roll < 0.03:
		var old_home := str(p["home"])
		var new_home := int(_homes[rng.randi_range(0, _homes.size() - 1)])
		if new_home != int(p["home"]):
			p["home"] = new_home
			p["last_choice"] = "moved home"
			p["choice_day"] = day
			changes.append({"kind": "move", "text": "%s moved to a new home (%s to %s)." % [
				p["name"], old_home, str(new_home)]})
	elif hour_value == 20 and roll < 0.04:
		p["last_choice"] = "stay home"
		p["choice_day"] = day

func _first_rel(index: int, rel_type: String) -> int:
	var rels: Dictionary = people[index]["rels"]
	for key in rels:
		if str(rels[key]["type"]) == rel_type:
			return int(key)
	return -1

# ---------------------------------------------------------------- memory and gossip

func remember_player(id: int, text: String, value: int, day: int) -> void:
	var p := person(id)
	if p.is_empty():
		return
	_add_memory(p, text, "player", value, day)
	p["opinion"] = clampi(int(p["opinion"]) + value * 2, 0, 100)
	_deed_count += 1
	reputation = player_reputation()

## A person who saw the crime tells it as a bad story.
func witness_crime(id: int, player_name: String) -> void:
	var p := person(id)
	if p.is_empty():
		return
	_add_memory(p, "I saw %s commit a crime." % player_name, "player", -4, 0)
	p["opinion"] = clampi(int(p["opinion"]) - 8, 0, 100)
	reputation = player_reputation()

func _add_memory(p: Dictionary, text: String, about: String, value: int, day: int = 0) -> void:
	var memory: Array = p["memory"]
	memory.append({"text": text, "about": about, "value": value, "heard": false, "hops": 0, "day": day})
	while memory.size() > MAX_MEMORY:
		memory.remove_at(0)

## The strongest thing this person remembers about you, or {}.
func player_memory_of(id: int) -> Dictionary:
	var p := person(id)
	if p.is_empty():
		return {}
	var best := {}
	var best_value := 0
	for entry in p["memory"]:
		if str(entry.get("about", "")) != "player":
			continue
		var value := absi(int(entry.get("value", 0)))
		if value > best_value:
			best_value = value
			best = entry
	return best

## Carries a story from one person to another. Bad stories travel faster.
func spread_story(from_id: int, to_id: int, hour_value: int, rng: RandomNumberGenerator) -> bool:
	if from_id == to_id:
		return false
	var from_p := person(from_id)
	var to_p := person(to_id)
	if from_p.is_empty() or to_p.is_empty():
		return false
	var story := {}
	for entry in from_p["memory"]:
		if str(entry.get("about", "")) != "player":
			continue
		var value := int(entry.get("value", 0))
		if value < 0:
			story = entry
			break
		if story.is_empty() and value > 0 and hour_value % 3 == 0:
			story = entry
	if story.is_empty():
		return false
	var hops := int(story.get("hops", 0))
	var max_hops := 4 if int(story.get("value", 0)) < 0 else 2
	if hops >= max_hops:
		return false
	var link := rel_of(from_id, to_id)
	if link.is_empty() and rng.randf() > 0.25:
		return false
	var to_memory: Array = to_p["memory"]
	for entry in to_memory:
		if str(entry.get("text", "")) == str(story.get("text", "")):
			return false
	var factor := 1.5 if int(story.get("value", 0)) < 0 else 0.5
	to_memory.append({
		"text": str(story.get("text", "")),
		"about": "player",
		"value": int(story.get("value", 0)),
		"heard": true,
		"hops": hops + 1,
		"day": int(story.get("day", 0)),
	})
	while to_memory.size() > MAX_MEMORY:
		to_memory.remove_at(0)
	to_p["opinion"] = clampi(int(to_p["opinion"]) + int(round(float(story.get("value", 0)) * factor)), 0, 100)
	reputation = player_reputation()
	return true

func _gossip(hour_value: int, day: int, rng: RandomNumberGenerator) -> void:
	for k in range(10):
		var a := rng.randi_range(0, people.size() - 1)
		var rels: Dictionary = people[a]["rels"]
		if rels.is_empty():
			continue
		var keys := rels.keys()
		var b := int(str(keys[rng.randi_range(0, keys.size() - 1)]))
		spread_story(a, b, hour_value, rng)

## A public round of gossip, for the tests and for a busy street.
func gossip_round(hour_value: int, day: int, rng: RandomNumberGenerator, count: int = 24) -> int:
	var spread := 0
	for k in range(count):
		var a := rng.randi_range(0, people.size() - 1)
		var b := rng.randi_range(0, people.size() - 1)
		if spread_story(a, b, hour_value, rng):
			spread += 1
	return spread

# ---------------------------------------------------------------- talk

## The line a person says to the player. The line uses the traits, the mood
## and the memory of that person.
func talk(id: int, player_name: String, player_job: String, day: int, player_rep: int = 50) -> Dictionary:
	var p := person(id)
	if p.is_empty():
		return {"line": "Hello.", "attitude": "neutral", "opinion": 50, "mood": 50, "memory": ""}
	var mood := int(p["mood"])
	var opinion := clampi(int(p["opinion"]) - player_convictions * 4, 0, 100)
	var trait_id := "kind"
	if not traits_of(id).is_empty():
		trait_id = str(traits_of(id)[0])
	var variant: int = (day * 7 + id * 3 + int(mood / 34) + TRAITS.find(trait_id)) % 4
	var best := player_memory_of(id)
	var attitude := "neutral"
	var line := ""
	# The town paper changes the player's public name. People react to it.
	if best.is_empty() and player_rep <= 25:
		attitude = "cold"
		line = COLD_LINES[variant] % player_name
	elif best.is_empty() and player_rep >= 75:
		attitude = "warm"
		line = WARM_LINES[variant] % player_name
	elif not best.is_empty() and int(best.get("value", 0)) <= -3:
		attitude = "cold"
		line = COLD_LINES[variant] % player_name
	elif player_convictions > 0 and opinion < 55:
		attitude = "cold"
		line = COLD_LINES[variant] % player_name
	elif not best.is_empty() and int(best.get("value", 0)) >= 3:
		attitude = "warm"
		line = WARM_LINES[variant] % player_name
	elif mood < 35:
		attitude = "low"
		line = LOW_LINES[variant] % player_name
	elif mood > 70:
		attitude = "happy"
		line = HAPPY_LINES[variant] % player_name
	else:
		var pool: Array = TRAIT_LINES[trait_id]
		var template := str(pool[variant])
		if template.count("%s") >= 2:
			line = template % [player_name, player_job]
		else:
			line = template % player_name
	var extra := ""
	if not best.is_empty():
		extra = str(best.get("text", ""))
		if bool(best.get("heard", false)):
			extra = "I heard this: " + extra
	return {
		"line": line,
		"extra": extra,
		"attitude": attitude,
		"opinion": opinion,
		"mood": mood,
		"trait": trait_id,
		"memory": str(best.get("text", "")),
	}

# ---------------------------------------------------------------- drawing help

## The people nearest to a point, best first. Only these are drawn.
func nearby(world_pos: Vector2, count: int = 28, radius: float = 900.0) -> Array:
	var scored: Array = []
	for i in range(people.size()):
		var building := place_of(i)
		if building.is_empty():
			continue
		var door: Vector2i = building["door"]
		var point := Vector2(door.x * City.TILE + City.TILE / 2.0,
				(door.y + 1) * City.TILE + City.TILE / 2.0)
		var distance := point.distance_to(world_pos)
		if distance <= radius:
			scored.append({"id": i, "distance": distance})
	scored.sort_custom(func(a, b): return float(a["distance"]) < float(b["distance"]))
	if scored.size() > count:
		scored = scored.slice(0, count)
	return scored

func average_mood() -> int:
	if people.is_empty():
		return 0
	var total := 0
	for p in people:
		total += int(p["mood"])
	return int(round(float(total) / float(people.size())))

func choice_lines() -> Array:
	var out: Array = []
	for p in people:
		if str(p.get("last_choice", "")) != "" and int(p.get("choice_day", 0)) > 0:
			out.append("%s: %s" % [p["name"], str(p["last_choice"])])
	return out

# ---------------------------------------------------------------- save and load

func to_dict() -> Dictionary:
	return {
		"seed": seed_value,
		"people": people.duplicate(true),
		"reputation": player_reputation(),
	}

## Reads a saved population. The people are kept as they were.
func from_dict(data: Dictionary) -> void:
	if data.is_empty():
		return
	seed_value = int(data.get("seed", seed_value))
	var saved: Array = data.get("people", [])
	if saved.is_empty():
		return
	people.clear()
	for raw in saved:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var p: Dictionary = raw
		p["id"] = int(p.get("id", people.size()))
		p["age"] = int(p.get("age", 30))
		p["pay"] = int(p.get("pay", 0))
		p["mood"] = int(p.get("mood", 50))
		p["money"] = int(p.get("money", 0))
		p["home"] = int(p.get("home", 0))
		p["work"] = int(p.get("work", 0))
		p["fun"] = int(p.get("fun", 0))
		p["opinion"] = int(p.get("opinion", 50))
		p["choice_day"] = int(p.get("choice_day", 0))
		if typeof(p.get("traits", [])) != TYPE_ARRAY:
			p["traits"] = ["kind"]
		if typeof(p.get("rels", {})) != TYPE_DICTIONARY:
			p["rels"] = {}
		if typeof(p.get("memory", [])) != TYPE_ARRAY:
			p["memory"] = []
		people.append(p)
	reputation = player_reputation()
