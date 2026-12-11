extends RefCounted
## Jobs that the player can find at the Job Office.
## "grade" is the lowest school grade the job accepts.
## "degree" means a college degree is needed.

const LIST := [
	{
		"id": "paperboy",
		"name": "Paper boy",
		"pay": 1200,
		"difficulty": "easy",
		"age": 16,
		"smarts": 20,
		"looks": 10,
		"grade": "F",
		"degree": false,
	},
	{
		"id": "shop_helper",
		"name": "Shop helper",
		"pay": 1800,
		"difficulty": "easy",
		"age": 16,
		"smarts": 28,
		"looks": 25,
		"grade": "E",
		"degree": false,
	},
	{
		"id": "waiter",
		"name": "Waiter",
		"pay": 2400,
		"difficulty": "normal",
		"age": 16,
		"smarts": 35,
		"looks": 50,
		"grade": "D",
		"degree": false,
	},
	{
		"id": "factory",
		"name": "Factory worker",
		"pay": 3200,
		"difficulty": "normal",
		"age": 18,
		"smarts": 30,
		"looks": 10,
		"grade": "E",
		"degree": false,
	},
	{
		"id": "clerk",
		"name": "Office clerk",
		"pay": 4200,
		"difficulty": "normal",
		"age": 18,
		"smarts": 55,
		"looks": 40,
		"grade": "C",
		"degree": false,
	},
	{
		"id": "sales",
		"name": "Sales person",
		"pay": 5000,
		"difficulty": "normal",
		"age": 18,
		"smarts": 45,
		"looks": 65,
		"grade": "C",
		"degree": false,
	},
	{
		"id": "nurse",
		"name": "Nurse",
		"pay": 6500,
		"difficulty": "hard",
		"age": 18,
		"smarts": 70,
		"looks": 30,
		"grade": "B",
		"degree": false,
	},
	{
		"id": "engineer",
		"name": "Engineer",
		"pay": 12000,
		"difficulty": "hard",
		"age": 21,
		"smarts": 80,
		"looks": 30,
		"grade": "B",
		"degree": true,
	},
	{
		"id": "lawyer",
		"name": "Lawyer",
		"pay": 18000,
		"difficulty": "hard",
		"age": 22,
		"smarts": 85,
		"looks": 50,
		"grade": "A",
		"degree": true,
	},
	{
		"id": "doctor",
		"name": "Doctor",
		"pay": 24000,
		"difficulty": "hard",
		"age": 23,
		"smarts": 90,
		"looks": 40,
		"grade": "A",
		"degree": true,
	},
]

const GRADE_ORDER := ["F", "E", "D", "C", "B", "A"]

static func all() -> Array:
	return LIST

static func get_job(job_id: String) -> Dictionary:
	for job in LIST:
		if job["id"] == job_id:
			return job
	return {}

static func grade_rank(letter: String) -> int:
	var index := GRADE_ORDER.find(letter)
	return index if index >= 0 else 0
