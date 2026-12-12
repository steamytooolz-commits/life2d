extends RefCounted
## The full job catalog: 50 jobs across every district. Pay is for one shift.
## hours: Morning, Evening, Night or Weekend. skill: what the job tests and raises.

const JOBS := [
	{"id": "dishwasher", "name": "Dishwasher", "pay": 52, "hours": "Evening", "start": 17, "len": 5, "skill": "fitness", "need": 5, "education": "none", "age": 16, "district": "estate", "place": "fast_food", "physical": true},
	{"id": "barista", "name": "Barista", "pay": 62, "hours": "Morning", "start": 7, "len": 6, "skill": "charm", "need": 10, "education": "none", "age": 16, "district": "downtown", "place": "restaurant", "physical": false},
	{"id": "cashier", "name": "Cashier", "pay": 58, "hours": "Morning", "start": 8, "len": 7, "skill": "charm", "need": 8, "education": "none", "age": 16, "district": "downtown", "place": "mall", "physical": false},
	{"id": "shelf_stacker", "name": "Shelf stacker", "pay": 55, "hours": "Night", "start": 22, "len": 6, "skill": "fitness", "need": 8, "education": "none", "age": 16, "district": "suburbs", "place": "shop", "physical": true},
	{"id": "waiter", "name": "Waiter", "pay": 60, "hours": "Evening", "start": 17, "len": 6, "skill": "charm", "need": 15, "education": "none", "age": 16, "district": "downtown", "place": "restaurant", "physical": false},
	{"id": "bartender", "name": "Bartender", "pay": 78, "hours": "Night", "start": 20, "len": 6, "skill": "charm", "need": 20, "education": "none", "age": 18, "district": "downtown", "place": "bar", "physical": false},
	{"id": "cook", "name": "Cook", "pay": 82, "hours": "Evening", "start": 16, "len": 7, "skill": "cooking", "need": 15, "education": "none", "age": 18, "district": "downtown", "place": "restaurant", "physical": true},
	{"id": "baker", "name": "Baker", "pay": 74, "hours": "Morning", "start": 5, "len": 6, "skill": "cooking", "need": 10, "education": "none", "age": 18, "district": "estate", "place": "shop", "physical": true},
	{"id": "pizza_driver", "name": "Pizza driver", "pay": 66, "hours": "Evening", "start": 18, "len": 5, "skill": "driving", "need": 10, "education": "none", "age": 18, "district": "downtown", "place": "fast_food", "physical": false},
	{"id": "mover", "name": "Mover", "pay": 70, "hours": "Morning", "start": 8, "len": 7, "skill": "fitness", "need": 25, "education": "none", "age": 18, "district": "market", "place": "real_estate", "physical": true},
	{"id": "cleaner", "name": "Cleaner", "pay": 48, "hours": "Evening", "start": 18, "len": 4, "skill": "fitness", "need": 5, "education": "none", "age": 16, "district": "downtown", "place": "office", "physical": true},
	{"id": "gardener", "name": "Gardener", "pay": 56, "hours": "Morning", "start": 7, "len": 6, "skill": "fitness", "need": 12, "education": "none", "age": 16, "district": "park", "place": "park", "physical": true},
	{"id": "janitor", "name": "Janitor", "pay": 50, "hours": "Night", "start": 21, "len": 6, "skill": "fitness", "need": 8, "education": "none", "age": 16, "district": "suburbs", "place": "school", "physical": true},
	{"id": "security_guard", "name": "Security guard", "pay": 72, "hours": "Night", "start": 22, "len": 7, "skill": "fitness", "need": 20, "education": "none", "age": 18, "district": "market", "place": "bank", "physical": false},
	{"id": "factory_worker", "name": "Factory worker", "pay": 84, "hours": "Morning", "start": 6, "len": 8, "skill": "fitness", "need": 18, "education": "none", "age": 18, "district": "industrial", "place": "factory", "physical": true},
	{"id": "welder", "name": "Welder", "pay": 104, "hours": "Evening", "start": 14, "len": 7, "skill": "fitness", "need": 30, "education": "school", "age": 18, "district": "industrial", "place": "factory", "physical": true},
	{"id": "mechanic", "name": "Mechanic", "pay": 96, "hours": "Morning", "start": 8, "len": 7, "skill": "driving", "need": 25, "education": "school", "age": 18, "district": "market", "place": "car_dealer", "physical": true},
	{"id": "electrician", "name": "Electrician", "pay": 112, "hours": "Morning", "start": 8, "len": 7, "skill": "smarts", "need": 30, "education": "school", "age": 18, "district": "industrial", "place": "factory", "physical": true},
	{"id": "plumber", "name": "Plumber", "pay": 108, "hours": "Morning", "start": 8, "len": 7, "skill": "fitness", "need": 28, "education": "school", "age": 18, "district": "suburbs", "place": "real_estate", "physical": true},
	{"id": "builder", "name": "Builder", "pay": 100, "hours": "Morning", "start": 7, "len": 8, "skill": "fitness", "need": 30, "education": "none", "age": 18, "district": "industrial", "place": "factory", "physical": true},
	{"id": "truck_driver", "name": "Truck driver", "pay": 118, "hours": "Night", "start": 23, "len": 8, "skill": "driving", "need": 35, "education": "school", "age": 21, "district": "industrial", "place": "factory", "physical": false},
	{"id": "bus_driver", "name": "Bus driver", "pay": 102, "hours": "Morning", "start": 6, "len": 7, "skill": "driving", "need": 30, "education": "school", "age": 21, "district": "downtown", "place": "job", "physical": false},
	{"id": "taxi_driver", "name": "Taxi driver", "pay": 90, "hours": "Evening", "start": 17, "len": 7, "skill": "driving", "need": 25, "education": "none", "age": 18, "district": "downtown", "place": "job", "physical": false},
	{"id": "delivery_rider", "name": "Delivery rider", "pay": 64, "hours": "Evening", "start": 17, "len": 5, "skill": "driving", "need": 15, "education": "none", "age": 16, "district": "market", "place": "car_dealer", "physical": true},
	{"id": "warehouse_picker", "name": "Warehouse picker", "pay": 68, "hours": "Morning", "start": 6, "len": 8, "skill": "fitness", "need": 15, "education": "none", "age": 18, "district": "industrial", "place": "factory", "physical": true},
	{"id": "receptionist", "name": "Receptionist", "pay": 88, "hours": "Morning", "start": 9, "len": 7, "skill": "charm", "need": 30, "education": "school", "age": 18, "district": "downtown", "place": "office", "physical": false},
	{"id": "nurse", "name": "Nurse", "pay": 146, "hours": "Night", "start": 22, "len": 8, "skill": "smarts", "need": 45, "education": "college", "age": 21, "district": "downtown", "place": "hospital", "physical": false, "trusted": true},
	{"id": "teacher", "name": "Teacher", "pay": 132, "hours": "Morning", "start": 8, "len": 7, "skill": "smarts", "need": 45, "education": "college", "age": 22, "district": "suburbs", "place": "school", "physical": false, "trusted": true},
	{"id": "tutor", "name": "Tutor", "pay": 76, "hours": "Evening", "start": 16, "len": 4, "skill": "smarts", "need": 35, "education": "school", "age": 18, "district": "suburbs", "place": "library", "physical": false},
	{"id": "hairdresser", "name": "Hairdresser", "pay": 72, "hours": "Morning", "start": 9, "len": 7, "skill": "charm", "need": 25, "education": "none", "age": 18, "district": "estate", "place": "shop", "physical": false},
	{"id": "personal_trainer", "name": "Personal trainer", "pay": 86, "hours": "Morning", "start": 7, "len": 6, "skill": "fitness", "need": 40, "education": "none", "age": 18, "district": "suburbs", "place": "gym", "physical": true},
	{"id": "lifeguard", "name": "Lifeguard", "pay": 58, "hours": "Weekend", "start": 9, "len": 7, "skill": "fitness", "need": 30, "education": "none", "age": 18, "district": "park", "place": "pool", "physical": true},
	{"id": "actor", "name": "Actor", "pay": 160, "hours": "Evening", "start": 18, "len": 5, "skill": "charm", "need": 55, "education": "none", "age": 18, "district": "market", "place": "casino", "physical": false},
	{"id": "musician", "name": "Musician", "pay": 96, "hours": "Night", "start": 21, "len": 5, "skill": "charm", "need": 40, "education": "none", "age": 18, "district": "downtown", "place": "nightclub", "physical": false},
	{"id": "dj", "name": "DJ", "pay": 120, "hours": "Night", "start": 22, "len": 6, "skill": "charm", "need": 45, "education": "none", "age": 18, "district": "downtown", "place": "nightclub", "physical": false},
	{"id": "streamer", "name": "Streamer", "pay": 70, "hours": "Evening", "start": 19, "len": 5, "skill": "smarts", "need": 35, "education": "none", "age": 16, "district": "suburbs", "place": "home", "physical": false},
	{"id": "influencer", "name": "Influencer", "pay": 110, "hours": "Morning", "start": 10, "len": 4, "skill": "looks", "need": 55, "education": "none", "age": 18, "district": "hills", "place": "mall", "physical": false},
	{"id": "photographer", "name": "Photographer", "pay": 94, "hours": "Weekend", "start": 10, "len": 6, "skill": "looks", "need": 35, "education": "none", "age": 18, "district": "park", "place": "park", "physical": false},
	{"id": "programmer", "name": "Programmer", "pay": 210, "hours": "Morning", "start": 9, "len": 8, "skill": "smarts", "need": 60, "education": "college", "age": 21, "district": "downtown", "place": "office", "physical": false, "trusted": true},
	{"id": "designer", "name": "Designer", "pay": 150, "hours": "Morning", "start": 9, "len": 7, "skill": "smarts", "need": 50, "education": "school", "age": 18, "district": "downtown", "place": "office", "physical": false},
	{"id": "accountant", "name": "Accountant", "pay": 168, "hours": "Morning", "start": 8, "len": 8, "skill": "smarts", "need": 55, "education": "college", "age": 21, "district": "downtown", "place": "bank", "physical": false, "trusted": true},
	{"id": "lawyer", "name": "Lawyer", "pay": 280, "hours": "Morning", "start": 9, "len": 7, "skill": "smarts", "need": 70, "education": "college", "age": 22, "district": "market", "place": "courthouse", "physical": false, "trusted": true},
	{"id": "realtor", "name": "Realtor", "pay": 156, "hours": "Evening", "start": 16, "len": 5, "skill": "charm", "need": 45, "education": "school", "age": 21, "district": "hills", "place": "real_estate", "physical": false},
	{"id": "banker", "name": "Banker", "pay": 230, "hours": "Morning", "start": 9, "len": 8, "skill": "smarts", "need": 60, "education": "college", "age": 22, "district": "downtown", "place": "bank", "physical": false, "trusted": true},
	{"id": "stockbroker", "name": "Stockbroker", "pay": 320, "hours": "Morning", "start": 7, "len": 8, "skill": "smarts", "need": 75, "education": "college", "age": 23, "district": "downtown", "place": "bank", "physical": false, "trusted": true},
	{"id": "police_officer", "name": "Police officer", "pay": 140, "hours": "Night", "start": 22, "len": 8, "skill": "fitness", "need": 40, "education": "school", "age": 21, "district": "estate", "place": "police", "physical": true, "trusted": true},
	{"id": "firefighter", "name": "Firefighter", "pay": 136, "hours": "Night", "start": 20, "len": 8, "skill": "fitness", "need": 45, "education": "school", "age": 21, "district": "estate", "place": "police", "physical": true, "trusted": true},
	{"id": "soldier", "name": "Soldier", "pay": 128, "hours": "Morning", "start": 6, "len": 8, "skill": "fitness", "need": 50, "education": "school", "age": 18, "district": "industrial", "place": "prison", "physical": true},
	{"id": "politician", "name": "Politician", "pay": 300, "hours": "Morning", "start": 9, "len": 6, "skill": "charm", "need": 70, "education": "college", "age": 25, "district": "market", "place": "courthouse", "physical": false, "trusted": true},
	{"id": "woodworker", "name": "Woodworker", "pay": 80, "hours": "Morning", "start": 8, "len": 7, "skill": "fitness", "need": 20, "education": "none", "age": 18, "district": "industrial", "place": "factory", "physical": true},
]

const DAY_NAMES := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]

static func all() -> Array:
	return JOBS

static func count() -> int:
	return JOBS.size()

static func get_job(job_id: String) -> Dictionary:
	for job in JOBS:
		if str(job["id"]) == job_id:
			return job
	return {}

static func is_weekend_job(job: Dictionary) -> bool:
	return str(job.get("hours", "")) == "Weekend"

static func works_on_day(job: Dictionary, weekday: int) -> bool:
	if is_weekend_job(job):
		return weekday >= 5
	return weekday <= 4

static func hours_label(job: Dictionary) -> String:
	return str(job.get("hours", "Morning"))

static func shift_pay(job: Dictionary, hour_value: int) -> int:
	var pay := float(job.get("pay", 40))
	if str(job.get("hours", "")) == "Night":
		pay *= 1.15
	if hour_value >= 22 or hour_value < 5:
		pay *= 1.08
	return int(round(pay))

## Deterministic weekly list: a rotating slice, so every job returns within weeks.
static func weekly_ids(seed_value: int, week: int, count: int = 12) -> Array:
	var out: Array = []
	var start := (week * 7) % JOBS.size()
	for i in range(count):
		out.append(str(JOBS[(start + i * 3) % JOBS.size()]["id"]))
	return out

static func listing_for(job: Dictionary, seed_value: int, week: int) -> Dictionary:
	var copy: Dictionary = job.duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 131 + week * 17 + absi(str(job["id"]).hash()) % 977
	copy["pay"] = int(round(float(job["pay"]) * rng.randf_range(0.9, 1.15)))
	copy["week"] = week
	return copy
