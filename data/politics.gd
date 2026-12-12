extends RefCounted
## The political ladder: parties, campaigns, elections, laws and the risks.

const STAGES := [
	"Private citizen",
	"Volunteer",
	"Council member",
	"Mayor",
	"Member of Parliament",
	"Minister",
	"President",
]

const STAGE_RULES := [
	"You can join a party at 18.",
	"Campaign for your party. Win a council seat.",
	"Pass laws for the city. Win the mayor election.",
	"Run the city. Win a seat in parliament.",
	"Vote on national laws. Your party can make you a minister.",
	"Run a ministry. Win the national election.",
	"You lead the country. The next election is in four years.",
]

const PARTIES := [
	{"id": "business", "name": "Business Party", "idea": "Low taxes and new shops.",
		"support": 28.0, "rival": "Dana Reed", "colour": "4e6fa8"},
	{"id": "workers", "name": "Workers Party", "idea": "Fair pay and strong services.",
		"support": 34.0, "rival": "Milo Hart", "colour": "c85448"},
	{"id": "family", "name": "Family Party", "idea": "Safe streets and stable homes.",
		"support": 26.0, "rival": "Ruth Bell", "colour": "6f9e55"},
]

const PROMISES := [
	{"id": "bread", "text": "Cheap bread for every home", "support": 3.0, "approval": 2.0},
	{"id": "homes", "text": "A home for every family", "support": 4.0, "approval": 3.0},
	{"id": "police", "text": "More police on the streets", "support": 2.0, "approval": 2.0},
	{"id": "jobs", "text": "A job for everyone who wants one", "support": 4.0, "approval": 2.0},
]

const SPEECH_SPOTS := [
	{"id": "park", "name": "Park", "support": 4.0, "crowd": "Families and dog walkers"},
	{"id": "mall", "name": "Mall", "support": 3.0, "crowd": "Shoppers and shop workers"},
	{"id": "factory", "name": "Factory gate", "support": 5.0, "crowd": "Factory workers"},
	{"id": "church", "name": "Church steps", "support": 3.0, "crowd": "Older residents"},
]

const LAWS := [
	{"id": "tax_cut", "name": "Cut taxes", "approval": 6.0, "cost": 0,
		"text": "People keep more of their pay, but the city has less to spend.",
		"winners": "Workers and shop owners", "losers": "The city budget"},
	{"id": "tax_up", "name": "Raise taxes", "approval": -8.0, "cost": 0,
		"text": "The city has more money, but pay feels smaller.",
		"winners": "The city budget", "losers": "Workers and shop owners"},
	{"id": "fund_hospital", "name": "Fund the hospital", "approval": 5.0, "cost": 120,
		"text": "The hospital gets more beds and faster care.",
		"winners": "The sick and the old", "losers": "Tax payers"},
	{"id": "build_homes", "name": "Build homes", "approval": 4.0, "cost": 150,
		"text": "New homes push rent down and give builders work.",
		"winners": "Renters and builders", "losers": "Land owners"},
	{"id": "hire_police", "name": "Hire police", "approval": 3.0, "cost": 100,
		"text": "More officers walk the streets and crime falls.",
		"winners": "Shop owners and families", "losers": "People who fear the police"},
	{"id": "fix_roads", "name": "Fix the roads", "approval": 4.0, "cost": 90,
		"text": "Buses run on time and the shops get more customers.",
		"winners": "Drivers and shops", "losers": "No one much"},
	{"id": "legalise", "name": "Legalise the small trade", "approval": 2.0, "cost": 60,
		"text": "The small street trade is legal and taxed. Crime falls a little.",
		"winners": "Small traders", "losers": "Strict families"},
	{"id": "ban", "name": "Ban the small trade", "approval": -2.0, "cost": 60,
		"text": "The small street trade is banned. Some crime moves out of sight.",
		"winners": "Strict families", "losers": "Small traders"},
	{"id": "food_subsidy", "name": "Subsidise food", "approval": 7.0, "cost": 160,
		"text": "The city pays shops to keep bread and milk cheap.",
		"winners": "Every family", "losers": "The city budget"},
	{"id": "close_factory", "name": "Close the old factory", "approval": -10.0, "cost": 0,
		"text": "The old factory closes. The air is cleaner, but jobs go.",
		"winners": "People who want clean air", "losers": "Factory workers"},
]

const SCANDAL_CHOICES := ["deny", "admit", "cover"]

static func new_state() -> Dictionary:
	return {
		"stage": 0,
		"party": "",
		"support": 20.0,
		"approval": 50.0,
		"election_day": 0,
		"campaign_actions": 0,
		"promises": [],
		"ads": 0,
		"doors": 0,
		"scandal_heat": 0.0,
		"scandal_day": 0,
		"last_result": {},
		"seats": 0,
		"laws": [],
		"donors": 0,
		"bribe_offer": 0,
		"donor_offer": 0,
		"rival_leak_day": 0,
		"record": [],
	}

static func stage_name(stage: int) -> String:
	return str(STAGES[clampi(stage, 0, STAGES.size() - 1)])

static func party(party_id: String) -> Dictionary:
	for item in PARTIES:
		if str(item["id"]) == party_id:
			return item
	return {}

static func law(law_id: String) -> Dictionary:
	for item in LAWS:
		if str(item["id"]) == law_id:
			return item
	return {}

static func promise(promise_id: String) -> Dictionary:
	for item in PROMISES:
		if str(item["id"]) == promise_id:
			return item
	return {}

## A real vote count. Support, approval, the weather, the news and a scandal
## all move the result. The rival is a real candidate with a real share.
static func election_result(state: Dictionary, city: Dictionary, rng: RandomNumberGenerator,
		weather: String = "clear") -> Dictionary:
	var support := float(state.get("support", 20.0))
	var approval := float(state.get("approval", 50.0))
	var heat := float(state.get("scandal_heat", 0.0))
	var mood := float(city.get("public_mood", 50.0))
	var party_id := str(state.get("party", ""))
	var party_data := party(party_id)
	var base := float(party_data.get("support", 25.0))
	var weather_effect := 0.0
	match weather:
		"storm":
			weather_effect = -7.0
		"rain":
			weather_effect = -3.0
		"fog":
			weather_effect = -2.0
		_:
			weather_effect = 1.0
	var own := clampf(support * 0.72 + approval * 0.16 + base * 0.12 + mood * 0.08 + weather_effect - heat * 0.55, 3.0, 97.0)
	var rival := clampf(52.0 - (own - 50.0) * 0.45 + rng.randf_range(-7.0, 7.0), 5.0, 92.0)
	var total_support: float = own + rival
	var share: float = own / maxf(1.0, total_support)
	var turnout := clampf(0.50 + approval / 500.0 + mood / 1000.0 + rng.randf_range(-0.06, 0.06), 0.30, 0.88)
	var votes := int(round(100000.0 * turnout))
	var own_votes := int(round(float(votes) * share))
	var rival_votes: int = votes - own_votes
	var won: bool = share > 0.5
	var seats: int = int(round(share * 100.0))
	var lines: Array = []
	lines.append("Turnout %d%%. %s %d votes, rival %d votes." % [int(round(turnout * 100.0)), party_data.get("name", "You"), own_votes, rival_votes])
	if won:
		lines.append("You won with %d%% of the vote." % int(round(share * 100.0)))
	else:
		lines.append("You lost with %d%% of the vote." % int(round(share * 100.0)))
	return {
		"won": won,
		"own_votes": own_votes,
		"rival_votes": rival_votes,
		"total_votes": votes,
		"turnout": snappedf(turnout, 0.001),
		"share": snappedf(share, 0.001),
		"seats": seats,
		"rival_name": str(party_data.get("rival", "The rival")),
		"weather": weather,
		"lines": lines,
	}

## Ten city areas, ten seats each. The player sees where the seats came from.
static func seat_lines(share: float, party_name: String) -> Array:
	var out: Array = []
	var own_total := 0
	var areas := ["North", "South", "East", "West", "Market", "Docks", "Estate", "Hills", "Park", "Old Town"]
	for i in range(areas.size()):
		var local_share := clampf(share + (float((i * 7) % 5) - 2.0) * 0.018, 0.0, 1.0)
		var local_own := int(round(local_share * 10.0))
		own_total += local_own
		out.append("%s: %s %d, others %d." % [str(areas[i]), party_name, local_own, 10 - local_own])
	out.append("Total: %s %d seats of 100." % [party_name, own_total])
	return out
