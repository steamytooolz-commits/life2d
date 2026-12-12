extends RefCounted
## Six small work tasks. Every job in the catalog maps to exactly one task.

const SERVE := "serve"
const SORT := "sort"
const DEAL := "deal"
const ROUTE := "route"
const READ := "read"
const STEPS := "steps"
const TASKS := [SERVE, SORT, DEAL, ROUTE, READ, STEPS]
const TASK_NAMES := {
	"serve": "Serve customers",
	"sort": "Sort the boxes",
	"deal": "Close the deal",
	"route": "Drive the route",
	"read": "Read the customer",
	"steps": "Do the steps in order",
}

const JOB_TASK := {
	"dishwasher": SERVE, "barista": SERVE, "cashier": SERVE, "shelf_stacker": SORT,
	"waiter": SERVE, "bartender": READ, "cook": SERVE, "baker": SERVE,
	"pizza_driver": ROUTE, "mover": SORT, "cleaner": STEPS, "gardener": STEPS,
	"janitor": STEPS, "security_guard": STEPS, "factory_worker": SORT, "welder": SORT,
	"mechanic": STEPS, "electrician": STEPS, "plumber": STEPS, "builder": STEPS,
	"truck_driver": ROUTE, "bus_driver": ROUTE, "taxi_driver": ROUTE, "delivery_rider": ROUTE,
	"warehouse_picker": SORT, "receptionist": DEAL, "nurse": STEPS, "teacher": STEPS,
	"tutor": DEAL, "hairdresser": READ, "personal_trainer": STEPS, "lifeguard": STEPS,
	"actor": READ, "musician": READ, "dj": READ, "streamer": READ,
	"influencer": READ, "photographer": READ, "programmer": DEAL, "designer": DEAL,
	"accountant": DEAL, "lawyer": DEAL, "realtor": DEAL, "banker": DEAL,
	"stockbroker": DEAL, "police_officer": STEPS, "firefighter": STEPS, "soldier": STEPS,
	"politician": DEAL, "woodworker": SORT,
}

const FOODS := ["burger", "fries", "drink", "coffee", "cake", "salad"]
const BOXES := ["food", "tools", "clothes"]
const DEALS := [
	{"ask": "The bill is $42 and the client pays $50.", "options": ["$8 change", "$42 change", "$50 change"], "answer": 0},
	{"ask": "Which number is the account total?", "options": ["$120", "$210", "$1,020"], "answer": 1},
	{"ask": "The client wants the cheaper plan.", "options": ["$30 plan", "$45 plan", "$60 plan"], "answer": 0},
	{"ask": "Which word closes the contract?", "options": ["Maybe", "Agreed", "Later"], "answer": 1},
]
const MOODS := [
	{"look": "The customer smiles and waits calmly.", "options": ["Take your time.", "Hurry up!", "What do you want?"], "answer": 0},
	{"look": "The customer taps the counter and frowns.", "options": ["Ignore them.", "I am sorry for the wait. Let me help now.", "Calm down."], "answer": 1},
	{"look": "The customer looks at the door, ready to leave.", "options": ["Goodbye.", "I can help you right now.", "Next!"], "answer": 1},
	{"look": "The customer laughs at your joke.", "options": ["Thanks. What can I get you?", "No talking.", "Pay first."], "answer": 0},
]
const STEP_SETS := [
	["Wash hands", "Check the list", "Do the task", "Write it down"],
	["Read the note", "Get the tools", "Fix the problem", "Test it"],
	["Greet the client", "Ask what is wrong", "Give the care", "Say the next step"],
]
const DOORS := ["Home", "Shop", "Office", "Hospital"]

static func task_for_job(job_id: String) -> String:
	return str(JOB_TASK.get(job_id, SERVE))

static func task_name(task: String) -> String:
	return str(TASK_NAMES.get(task, task))

static func all_jobs_mapped(jobs: Array) -> bool:
	for job in jobs:
		if not JOB_TASK.has(str(job.get("id", ""))):
			return false
	return true

## A short round list. Every task has six rounds and clear answers.
static func make_session(job_id: String, seed_value: int) -> Dictionary:
	var task := task_for_job(job_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 71 + absi(job_id.hash()) % 997
	var rounds: Array = []
	for i in range(6):
		match task:
			SERVE:
				var order: Array = []
				for k in range(2 + i % 2):
					order.append(FOODS[rng.randi_range(0, FOODS.size() - 1)])
				rounds.append({"order": order, "options": FOODS.duplicate(), "answer": FOODS.find(str(order[0]))})
			SORT:
				var box: String = str(BOXES[rng.randi_range(0, BOXES.size() - 1)])
				rounds.append({"box": box, "options": BOXES.duplicate(), "answer": BOXES.find(box)})
			DEAL:
				var deal: Dictionary = DEALS[rng.randi_range(0, DEALS.size() - 1)]
				rounds.append(deal.duplicate(true))
			ROUTE:
				var door: String = str(DOORS[rng.randi_range(0, DOORS.size() - 1)])
				rounds.append({"stop": door, "options": DOORS.duplicate(), "answer": DOORS.find(door)})
			READ:
				var mood: Dictionary = MOODS[rng.randi_range(0, MOODS.size() - 1)]
				rounds.append(mood.duplicate(true))
			STEPS:
				var steps: Array = STEP_SETS[rng.randi_range(0, STEP_SETS.size() - 1)]
				rounds.append({"step": str(steps[0]), "options": steps.duplicate(), "answer": 0})
	return {"job_id": job_id, "task": task, "rounds": rounds, "index": 0,
		"score": 0, "correct": 0, "wrong": 0, "time_limit": 60.0}

## Submit one answer. A wrong answer costs three points.
static func submit(session: Dictionary, choice: int) -> Dictionary:
	var index := int(session.get("index", 0))
	var rounds: Array = session.get("rounds", [])
	if index >= rounds.size():
		return {"ok": false, "correct": false, "done": true, "score": int(session.get("score", 0))}
	var round_data: Dictionary = rounds[index]
	var correct := choice == int(round_data.get("answer", -1))
	var score := int(session.get("score", 0)) + (10 if correct else -3)
	session["score"] = maxi(0, score)
	session["index"] = index + 1
	session["correct"] = int(session.get("correct", 0)) + (1 if correct else 0)
	session["wrong"] = int(session.get("wrong", 0)) + (0 if correct else 1)
	return {"ok": true, "correct": correct, "done": index + 1 >= rounds.size(),
		"score": int(session["score"]), "answer": int(round_data.get("answer", -1))}

static func grade(score: int, rounds: int = 6) -> int:
	return clampi(int(round(float(score) / float(maxi(1, rounds) * 10) * 100.0)), 0, 100)

static func pay_for(job: Dictionary, score: int, rounds: int = 6) -> int:
	var base := int(round(float(JobCatalog.shift_pay(job, int(job.get("start", 9))))))
	var value := grade(score, rounds)
	var factor := 0.35
	if value >= 85:
		factor = 1.2
	elif value >= 65:
		factor = 1.0
	elif value >= 45:
		factor = 0.8
	elif value >= 25:
		factor = 0.6
	return maxi(1, int(round(float(base) * factor)))

## Headless play helper used by the checks. Accuracy is 0.0 to 1.0.
static func play(job_id: String, accuracy: float, seed_value: int = 1) -> Dictionary:
	var session := make_session(job_id, seed_value)
	var total := (session["rounds"] as Array).size()
	var good := clampi(int(round(accuracy * total)), 0, total)
	for i in range(total):
		var round_data: Dictionary = session["rounds"][i]
		if i < good:
			submit(session, int(round_data["answer"]))
		else:
			submit(session, (int(round_data["answer"]) + 1) % (round_data["options"] as Array).size())
	return session

const JobCatalog = preload("res://data/job_catalog.gd")
