extends RefCounted
## The event pool of a life. Every event has two or three choices, and the
## pool is filtered by age, place, people and stats. 45 base events with three
## versions each give 135 different events.

const CityState = preload("res://scripts/city_state.gd")

const THEMES := [
	{"id": "rags_to_riches", "name": "Rags to riches", "text": "Start with little and climb."},
	{"id": "family_life", "name": "Family life", "text": "People matter most."},
	{"id": "life_of_crime", "name": "A life of crime", "text": "Easy money has a price."},
	{"id": "quiet_life", "name": "A quiet life", "text": "Keep it small and calm."},
	{"id": "famous_life", "name": "A famous life", "text": "Let the whole city know your name."},
]

## age: [min, max]. scene: "" (any), "street", "home", "work", "school", "park".
## Each choice may change money, stats, needs, reputation, city mood and memory.
const BASE := [
	{"id": "wallet", "age": [14, 90], "scene": "street", "theme": "life_of_crime", "tag": "money",
		"texts": [
			"You find a wallet on the pavement. The name inside is {person}.",
			"A wallet lies by the bus stop. It holds ${amount}.",
			"Nobody sees the purse that fell near {place}. ${amount} is inside.",
		],
		"choices": [
			{"text": "Keep the money", "money": 40, "rep": -6, "stats": {"happiness": 3},
				"log": "You kept money that was not yours."},
			{"text": "Give it back", "rep": 6, "stats": {"happiness": 3},
				"log": "You gave the wallet back."},
			{"text": "Leave it there", "stats": {"smarts": 1}, "log": "You left the wallet alone."},
		]},
	{"id": "lost_child", "age": [12, 90], "scene": "street", "theme": "family_life", "tag": "people",
		"texts": [
			"A small child is crying near {place}. She lost her mother.",
			"A boy cannot find his way home. He asks you for help.",
			"A girl stands alone by the road. She is scared.",
		],
		"choices": [
			{"text": "Help the child", "rep": 7, "stats": {"happiness": 4},
				"log": "You helped a lost child find home."},
			{"text": "Call the police", "rep": 3, "stats": {"smarts": 1},
				"log": "The police took the child home."},
			{"text": "Walk away", "rep": -4, "stats": {"happiness": -2}, "log": "You walked past a lost child."},
		]},
	{"id": "stray_dog", "age": [8, 90], "scene": "street", "theme": "quiet_life", "tag": "animal",
		"texts": [
			"A thin dog follows you down the street.",
			"A dog sleeps in a doorway near {place}. It looks hungry.",
			"A wet dog shakes itself beside you and waits.",
		],
		"choices": [
			{"text": "Feed the dog", "money": -5, "stats": {"happiness": 5}, "log": "You fed a stray dog."},
			{"text": "Take it home", "money": -10, "stats": {"happiness": 6, "health": 1}, "rep": 2,
				"log": "You gave a stray dog a home."},
			{"text": "Ignore it", "stats": {"happiness": -1}, "log": "You left the dog alone."},
		]},
	{"id": "musician", "age": [8, 90], "scene": "street", "theme": "famous_life", "tag": "music",
		"texts": [
			"A street musician plays near {place}. A small crowd listens.",
			"Someone sings by the market. People stop to hear.",
			"Music comes from a corner near {place}. The player looks tired.",
		],
		"choices": [
			{"text": "Give a coin", "money": -5, "stats": {"happiness": 3}, "rep": 1,
				"log": "You paid a street musician."},
			{"text": "Sing along", "stats": {"happiness": 5, "looks": 1}, "rep": 3,
				"log": "You sang in the street with a musician."},
			{"text": "Listen and go", "stats": {"fun": 4}, "log": "You listened to street music."},
		]},
	{"id": "pickpocket", "age": [12, 90], "scene": "street", "theme": "life_of_crime", "tag": "crime",
		"texts": [
			"A man bumps into you near {place}. Your pocket feels lighter.",
			"Someone brushes past you at the market. Then your money is gone.",
			"A hand slips into your bag by the bus stop.",
		],
		"choices": [
			{"text": "Chase him", "stats": {"fitness": 3, "health": -2}, "money": 20, "rep": 4,
				"log": "You chased a pickpocket and got your money back."},
			{"text": "Shout for help", "rep": 2, "stats": {"happiness": -2},
				"log": "People helped you after a theft."},
			{"text": "Let it go", "money": -30, "stats": {"happiness": -3}, "log": "A pickpocket took your money."},
		]},
	{"id": "food_stall", "age": [8, 90], "scene": "street", "theme": "quiet_life", "tag": "food",
		"texts": [
			"A food stall near {place} smells of hot bread.",
			"The noodle cart is open. The cook waves at you.",
			"Fresh soup steams in the cold air near {place}.",
		],
		"choices": [
			{"text": "Buy a meal", "money": -6, "needs": {"hunger": 25}, "stats": {"happiness": 2},
				"log": "You ate at a street stall."},
			{"text": "Share with a stranger", "money": -12, "needs": {"hunger": 20}, "rep": 3,
				"log": "You shared a meal with a stranger."},
			{"text": "Keep walking", "log": "You walked past the food stall."},
		]},
	{"id": "bus_argument", "age": [12, 90], "scene": "street", "theme": "life_of_crime", "tag": "people",
		"texts": [
			"Two people argue loudly at the bus stop.",
			"A man shouts at a woman near {place}. She looks afraid.",
			"An argument on the pavement turns ugly.",
		],
		"choices": [
			{"text": "Step in", "rep": 6, "stats": {"health": -3, "fitness": 2},
				"log": "You stepped into a fight to protect someone."},
			{"text": "Call for help", "rep": 3, "log": "You called for help in an argument."},
			{"text": "Watch quietly", "rep": -2, "log": "You watched an argument and said nothing."},
		]},
	{"id": "job_offer", "age": [16, 64], "scene": "work", "theme": "rags_to_riches", "tag": "work",
		"texts": [
			"Your boss offers extra hours this week.",
			"A manager at {place} asks if you want more work.",
			"Someone needs a hand at work and will pay cash.",
		],
		"choices": [
			{"text": "Take the hours", "money": 60, "stats": {"energy": -6}, "needs": {"energy": -12},
				"log": "You worked extra hours."},
			{"text": "Say no and rest", "needs": {"energy": 10}, "stats": {"happiness": 2},
				"log": "You said no to extra work."},
			{"text": "Ask for more pay", "rep": 1, "stats": {"smarts": 2},
				"log": "You asked for more pay."},
		]},
	{"id": "overtime", "age": [16, 64], "scene": "work", "theme": "rags_to_riches", "tag": "work",
		"texts": [
			"The whole team stays late. The boss watches.",
			"A big order must be finished tonight at {place}.",
			"Everyone is tired, but the work is not done.",
		],
		"choices": [
			{"text": "Stay and work", "money": 90, "needs": {"energy": -20, "fun": -8},
				"log": "You worked late into the night."},
			{"text": "Go home on time", "needs": {"energy": 8}, "stats": {"happiness": 2}, "rep": -1,
				"log": "You went home on time."},
			{"text": "Help one colleague first", "rep": 3, "needs": {"energy": -8},
				"log": "You helped a colleague finish his work."},
		]},
	{"id": "boss_steals", "age": [18, 64], "scene": "work", "theme": "life_of_crime", "tag": "crime",
		"texts": [
			"You see your boss take money from the till.",
			"A manager hides a box of stock at {place}.",
			"Your boss signs a paper with someone else's name.",
		],
		"choices": [
			{"text": "Report it", "rep": 7, "stats": {"happiness": -2}, "log": "You reported a stealing boss."},
			{"text": "Say nothing", "rep": -2, "stats": {"happiness": -1}, "log": "You kept quiet about a theft."},
			{"text": "Ask for a cut", "money": 120, "rep": -10, "log": "You took money from a theft."},
		]},
	{"id": "promotion_test", "age": [18, 64], "scene": "work", "theme": "rags_to_riches", "tag": "work",
		"texts": [
			"The boss needs someone for a harder job.",
			"A test for a better job is open at {place}.",
			"Your name is on the list for a promotion.",
		],
		"choices": [
			{"text": "Study for the test", "needs": {"energy": -10}, "stats": {"smarts": 4, "happiness": -1},
				"log": "You studied for a work test."},
			{"text": "Try without study", "stats": {"happiness": 1}, "log": "You tried a work test with no study."},
			{"text": "Skip it", "stats": {"happiness": 2}, "log": "You skipped a work test."},
		]},
	{"id": "sick_colleague", "age": [16, 64], "scene": "work", "theme": "family_life", "tag": "people",
		"texts": [
			"A colleague at {place} looks very ill today.",
			"Your workmate cannot stand up. Her face is white.",
			"Someone at work is shaking and cold.",
		],
		"choices": [
			{"text": "Take her to a doctor", "money": -20, "rep": 8, "stats": {"happiness": 3},
				"log": "You took a sick colleague to the doctor."},
			{"text": "Tell the boss", "rep": 3, "log": "You told the boss about a sick colleague."},
			{"text": "Keep working", "rep": -3, "log": "You left a sick colleague alone."},
		]},
	{"id": "factory_noise", "age": [16, 64], "scene": "work", "theme": "quiet_life", "tag": "work",
		"texts": [
			"The machines at {place} are louder than ever.",
			"A new machine runs all day and shakes the floor.",
			"The noise gives you a headache.",
		],
		"choices": [
			{"text": "Ask for ear guards", "stats": {"health": 1}, "rep": 1, "log": "You asked for ear guards."},
			{"text": "Work through it", "stats": {"health": -3, "energy": -4}, "log": "You worked through loud noise."},
			{"text": "Complain to the boss", "rep": -1, "stats": {"happiness": 1}, "log": "You complained about the noise."},
		]},
	{"id": "customer", "age": [16, 64], "scene": "work", "theme": "famous_life", "tag": "people",
		"texts": [
			"A customer shouts at you for no reason.",
			"A woman at {place} says the service is bad.",
			"A man throws a receipt at you.",
		],
		"choices": [
			{"text": "Stay calm", "rep": 4, "stats": {"happiness": -1}, "log": "You stayed calm with a rude customer."},
			{"text": "Shout back", "rep": -5, "stats": {"happiness": 2}, "log": "You shouted at a customer."},
			{"text": "Call the manager", "rep": 2, "log": "You called the manager for a rude customer."},
		]},
	{"id": "exam", "age": [8, 18], "scene": "school", "theme": "family_life", "tag": "school",
		"texts": [
			"A big exam is coming at school.",
			"The teacher tells you to study for a test.",
			"Everyone is nervous about the exam.",
		],
		"choices": [
			{"text": "Study all night", "needs": {"energy": -20}, "stats": {"smarts": 5},
				"log": "You studied all night for an exam."},
			{"text": "Sleep and do your best", "needs": {"energy": 5}, "stats": {"smarts": 2},
				"log": "You slept well before an exam."},
			{"text": "Copy from a friend", "rep": -4, "stats": {"smarts": 1}, "log": "You copied answers in an exam."},
		]},
	{"id": "bully", "age": [8, 18], "scene": "school", "theme": "life_of_crime", "tag": "school",
		"texts": [
			"An older child takes your lunch at school.",
			"A boy pushes a smaller girl near the school gate.",
			"Someone calls you names in the hall.",
		],
		"choices": [
			{"text": "Stand up to him", "stats": {"fitness": 2, "health": -2}, "rep": 5,
				"log": "You stood up to a bully."},
			{"text": "Tell a teacher", "rep": 3, "stats": {"smarts": 1}, "log": "You told a teacher about a bully."},
			{"text": "Say nothing", "stats": {"happiness": -4}, "log": "You stayed quiet about a bully."},
		]},
	{"id": "school_club", "age": [8, 18], "scene": "school", "theme": "famous_life", "tag": "school",
		"texts": [
			"A school club needs new members.",
			"The drama club is looking for someone to play a part.",
			"A sports team has one free place.",
		],
		"choices": [
			{"text": "Join the club", "stats": {"happiness": 5, "fitness": 2}, "rep": 2,
				"log": "You joined a school club."},
			{"text": "Join the team", "stats": {"fitness": 5, "energy": -4}, "rep": 3,
				"log": "You joined a school team."},
			{"text": "Go home early", "needs": {"fun": 3}, "log": "You went home after school."},
		]},
	{"id": "skip_school", "age": [8, 17], "scene": "school", "theme": "life_of_crime", "tag": "school",
		"texts": [
			"Your friends want to skip school today.",
			"Someone opens the back gate. Free afternoon?",
			"The class is boring. A friend pulls your arm.",
		],
		"choices": [
			{"text": "Skip with them", "stats": {"happiness": 6, "smarts": -2}, "rep": -3,
				"log": "You skipped school with friends."},
			{"text": "Stay in class", "stats": {"smarts": 3}, "rep": 1, "log": "You stayed in class."},
			{"text": "Tell them to stay", "rep": 3, "stats": {"happiness": -1}, "log": "You told friends to stay in school."},
		]},
	{"id": "homework_help", "age": [8, 18], "scene": "school", "theme": "family_life", "tag": "school",
		"texts": [
			"A classmate asks you for help with homework.",
			"Someone near {place} cannot understand the maths.",
			"A friend fails every test and feels sad.",
		],
		"choices": [
			{"text": "Help them", "stats": {"smarts": 2, "happiness": 3}, "rep": 3,
				"log": "You helped a classmate with homework."},
			{"text": "Help for money", "money": 15, "rep": -1, "log": "You sold homework answers."},
			{"text": "Say you are busy", "log": "You did not help a classmate."},
		]},
	{"id": "new_friend", "age": [8, 18], "scene": "school", "theme": "family_life", "tag": "people",
		"texts": [
			"A new student sits alone at lunch.",
			"A quiet boy waits by the gate after school.",
			"Nobody talks to the new girl.",
		],
		"choices": [
			{"text": "Sit with them", "stats": {"happiness": 4}, "rep": 4, "log": "You made a new friend."},
			{"text": "Invite them to play", "stats": {"fitness": 2, "happiness": 4}, "rep": 3,
				"log": "You invited a new student to play."},
			{"text": "Leave them be", "log": "You left the new student alone."},
		]},
	{"id": "party", "age": [16, 90], "scene": "home", "theme": "family_life", "tag": "people",
		"texts": [
			"A neighbour invites you to a party tonight.",
			"Music and laughter come from a house near {place}.",
			"Someone hands you an invitation to a party.",
		],
		"choices": [
			{"text": "Go and have fun", "needs": {"fun": 18, "energy": -6}, "rep": 2,
				"log": "You went to a party."},
			{"text": "Stay home and rest", "needs": {"energy": 10}, "log": "You stayed home instead of a party."},
			{"text": "Bring a friend", "needs": {"fun": 14}, "rep": 4, "log": "You brought a friend to a party."},
		]},
	{"id": "repair", "age": [16, 90], "scene": "home", "theme": "family_life", "tag": "home",
		"texts": [
			"A pipe leaks under the sink.",
			"The roof leaks when it rains.",
			"The front door will not close.",
		],
		"choices": [
			{"text": "Fix it yourself", "needs": {"energy": -8}, "stats": {"smarts": 2},
				"log": "You fixed a problem at home."},
			{"text": "Pay a repairman", "money": -40, "log": "You paid someone to repair your home."},
			{"text": "Leave it", "stats": {"happiness": -3}, "log": "You left a broken thing at home."},
		]},
	{"id": "neighbour_noise", "age": [16, 90], "scene": "home", "theme": "quiet_life", "tag": "home",
		"texts": [
			"Your neighbour plays loud music late at night.",
			"Someone upstairs walks around all night.",
			"A dog barks next door for hours.",
		],
		"choices": [
			{"text": "Knock and talk", "rep": 2, "stats": {"happiness": 2}, "log": "You talked to a noisy neighbour."},
			{"text": "Bang on the wall", "rep": -2, "stats": {"happiness": -1}, "log": "You banged on the wall."},
			{"text": "Use ear plugs", "money": -5, "needs": {"energy": 4}, "log": "You used ear plugs at night."},
		]},
	{"id": "family_dinner", "age": [8, 90], "scene": "home", "theme": "family_life", "tag": "family",
		"texts": [
			"Your family sits down for dinner together.",
			"A warm meal waits on the table. Everyone is there.",
			"Your parents want to hear about your day.",
		],
		"choices": [
			{"text": "Tell them everything", "stats": {"happiness": 4}, "needs": {"hunger": 20},
				"log": "You had dinner with your family."},
			{"text": "Eat and leave", "needs": {"hunger": 20}, "log": "You ate fast and left the table."},
			{"text": "Cook for everyone", "money": -10, "stats": {"happiness": 5, "cooking": 2},
				"log": "You cooked dinner for your family."},
		]},
	{"id": "old_photo", "age": [8, 90], "scene": "home", "theme": "quiet_life", "tag": "family",
		"texts": [
			"You find an old photo of your family.",
			"A box of letters is in the back of the closet.",
			"An old school photo falls from a book.",
		],
		"choices": [
			{"text": "Look through it", "stats": {"happiness": 3}, "log": "You looked at old family photos."},
			{"text": "Call someone from it", "rep": 2, "stats": {"happiness": 4}, "log": "You called an old friend."},
			{"text": "Put it away", "log": "You put old photos away."},
		]},
	{"id": "rent_due", "age": [18, 90], "scene": "home", "theme": "rags_to_riches", "tag": "money",
		"texts": [
			"The rent is due and your wallet is thin.",
			"A bill waits on the table. The date is today.",
			"Your landlord sends a message about money.",
		],
		"choices": [
			{"text": "Pay in full", "money": -60, "stats": {"happiness": -1}, "log": "You paid the rent on time."},
			{"text": "Ask for more time", "rep": -1, "stats": {"smarts": 1}, "log": "You asked for more time to pay."},
			{"text": "Sell something", "money": 30, "stats": {"happiness": -2}, "log": "You sold something to pay a bill."},
		]},
	{"id": "date_night", "age": [18, 90], "scene": "home", "theme": "family_life", "tag": "love",
		"texts": [
			"{person} asks you to meet tonight.",
			"A message from {person} says: dinner at eight?",
			"Someone you like wants to see you this evening.",
		],
		"choices": [
			{"text": "Go on the date", "money": -20, "needs": {"fun": 15}, "rep": 3,
				"log": "You went on a date."},
			{"text": "Stay home", "needs": {"energy": 6}, "log": "You stayed home instead of a date."},
			{"text": "Invite them home", "money": -10, "needs": {"fun": 12, "hygiene": -4}, "rep": 2,
				"log": "You invited someone home."},
		]},
	{"id": "breakup", "age": [18, 90], "scene": "home", "theme": "family_life", "tag": "love",
		"texts": [
			"{person} wants to talk. The talk does not go well.",
			"A hard message arrives from {person}.",
			"Someone you love says it is over.",
		],
		"choices": [
			{"text": "Talk it through", "stats": {"happiness": 3, "smarts": 1}, "log": "You talked through a hard night."},
			{"text": "Walk away", "stats": {"happiness": -5}, "rep": -1, "log": "You walked away from someone."},
			{"text": "Ask a friend for help", "rep": 2, "stats": {"happiness": 2}, "log": "A friend helped you through a hard night."},
		]},
	{"id": "park_bench", "age": [8, 90], "scene": "park", "theme": "quiet_life", "tag": "rest",
		"texts": [
			"A free bench looks out over the lake.",
			"The park is quiet. Birds sing in the trees.",
			"Sunlight falls through the leaves near {place}.",
		],
		"choices": [
			{"text": "Sit and rest", "needs": {"energy": 10, "fun": 6}, "stats": {"happiness": 3},
				"log": "You rested on a park bench."},
			{"text": "Feed the birds", "money": -2, "stats": {"happiness": 4}, "log": "You fed the birds in the park."},
			{"text": "Go for a run", "needs": {"energy": -8}, "stats": {"fitness": 4}, "log": "You ran through the park."},
		]},
	{"id": "lost_item", "age": [8, 90], "scene": "park", "theme": "quiet_life", "tag": "money",
		"texts": [
			"A phone lies on the grass near the lake.",
			"A set of keys hangs from a bench.",
			"A bag is under a tree. Nobody is near.",
		],
		"choices": [
			{"text": "Hand it in", "rep": 5, "stats": {"happiness": 2}, "log": "You handed in a lost item."},
			{"text": "Keep it", "money": 25, "rep": -5, "log": "You kept a lost item."},
			{"text": "Leave it", "log": "You left a lost item in the park."},
		]},
	{"id": "lake_rescue", "age": [12, 90], "scene": "park", "theme": "famous_life", "tag": "brave",
		"min_stat": ["fitness", 30],
		"texts": [
			"A child falls into the lake. People shout.",
			"Someone is in trouble in the water.",
			"A dog swims out too far and cannot get back.",
		],
		"choices": [
			{"text": "Jump in and help", "stats": {"fitness": 4, "health": -4}, "rep": 12,
				"log": "You jumped into the lake to help."},
			{"text": "Throw a rope", "rep": 6, "stats": {"smarts": 2}, "log": "You threw a rope to help someone."},
			{"text": "Call for help", "rep": 3, "log": "You called for help at the lake."},
		]},
	{"id": "picnic", "age": [8, 90], "scene": "park", "theme": "family_life", "tag": "people",
		"texts": [
			"Friends sit on the grass with a picnic.",
			"A family waves you over to their blanket.",
			"Someone offers you a sandwich in the park.",
		],
		"choices": [
			{"text": "Join them", "needs": {"hunger": 15, "fun": 10}, "rep": 2, "log": "You joined a picnic in the park."},
			{"text": "Bring more food", "money": -10, "stats": {"happiness": 4}, "rep": 4,
				"log": "You brought food to a picnic."},
			{"text": "Say no thanks", "log": "You said no to a picnic."},
		]},
	{"id": "street_match", "age": [12, 90], "scene": "park", "theme": "famous_life", "tag": "sport",
		"texts": [
			"A street football game needs one more player.",
			"Kids kick a ball around near {place}. They call you over.",
			"A small match starts on the grass.",
		],
		"choices": [
			{"text": "Play with them", "needs": {"energy": -10, "fun": 14}, "stats": {"fitness": 4}, "rep": 4,
				"log": "You played football in the park."},
			{"text": "Watch from the side", "needs": {"fun": 5}, "log": "You watched a street match."},
			{"text": "Coach the kids", "rep": 6, "stats": {"smarts": 1}, "log": "You coached a kids' match."},
		]},
	{"id": "stranger_offer", "age": [16, 90], "scene": "city", "theme": "life_of_crime", "tag": "crime",
		"texts": [
			"A stranger offers you easy money for a small job.",
			"A man in a dark coat says he needs a package moved.",
			"Someone whispers about a fast way to get rich.",
		],
		"choices": [
			{"text": "Say yes", "money": 150, "rep": -12, "log": "You took a shady job for easy money."},
			{"text": "Refuse", "rep": 3, "stats": {"happiness": -1}, "log": "You refused easy money."},
			{"text": "Tell the police", "rep": 8, "log": "You told the police about a shady offer."},
		]},
	{"id": "charity", "age": [8, 90], "scene": "city", "theme": "family_life", "tag": "people",
		"texts": [
			"A charity collects food for poor families.",
			"Someone shakes a box for a children's home.",
			"A sign asks for help for the homeless.",
		],
		"choices": [
			{"text": "Give money", "money": -30, "rep": 6, "stats": {"happiness": 4}, "log": "You gave money to charity."},
			{"text": "Give your time", "needs": {"energy": -8}, "rep": 8, "stats": {"happiness": 5},
				"log": "You gave your time to charity."},
			{"text": "Walk past", "log": "You walked past a charity box."},
		]},
	{"id": "election", "age": [18, 90], "scene": "city", "theme": "famous_life", "tag": "politics",
		"texts": [
			"A city election is coming. Someone asks for your vote.",
			"A candidate speaks in the square near {place}.",
			"People argue about who should run the city.",
		],
		"choices": [
			{"text": "Speak for a candidate", "rep": 5, "stats": {"happiness": 2}, "log": "You spoke at a city election."},
			{"text": "Vote quietly", "rep": 1, "log": "You voted quietly."},
			{"text": "Stay out of it", "log": "You stayed out of the election."},
		]},
	{"id": "protest", "age": [16, 90], "scene": "city", "theme": "life_of_crime", "tag": "politics",
		"texts": [
			"People gather in the square to protest.",
			"A crowd blocks the road near {place}.",
			"Shouts come from the market. A protest is growing.",
		],
		"choices": [
			{"text": "Join the crowd", "rep": 2, "stats": {"happiness": 3, "health": -2}, "log": "You joined a protest."},
			{"text": "Watch from far", "log": "You watched a protest from far away."},
			{"text": "Go home", "log": "You went home when a protest started."},
		]},
	{"id": "accident", "age": [16, 90], "scene": "city", "theme": "family_life", "tag": "brave",
		"min_stat": ["fitness", 25],
		"texts": [
			"A car hits a bike at the crossing.",
			"Someone falls on the road near {place}.",
			"A loud crash comes from the street.",
		],
		"choices": [
			{"text": "Help the injured", "rep": 9, "stats": {"happiness": 3}, "log": "You helped at an accident."},
			{"text": "Call an ambulance", "rep": 5, "log": "You called an ambulance."},
			{"text": "Keep walking", "rep": -5, "stats": {"happiness": -3}, "log": "You walked past an accident."},
		]},
	{"id": "old_friend", "age": [16, 90], "scene": "city", "theme": "family_life", "tag": "people",
		"texts": [
			"You meet an old friend by chance.",
			"Someone calls your name near {place}. It is an old friend.",
			"A familiar face waves from across the street.",
		],
		"choices": [
			{"text": "Stop and talk", "stats": {"happiness": 5}, "rep": 2, "log": "You met an old friend."},
			{"text": "Have a coffee", "money": -8, "stats": {"happiness": 6}, "rep": 3, "log": "You had coffee with an old friend."},
			{"text": "Wave and go", "log": "You waved at an old friend and left."},
		]},
	{"id": "news_about_you", "age": [16, 90], "scene": "city", "theme": "famous_life", "tag": "fame",
		"min_stat": ["looks", 35],
		"texts": [
			"A reporter asks about something you did.",
			"Your name is in the city news. People look at you.",
			"Someone stops you and says they heard about you.",
		],
		"choices": [
			{"text": "Tell your story", "rep": 8, "stats": {"happiness": 4}, "log": "You told your story to a reporter."},
			{"text": "Say nothing", "rep": 2, "log": "You said nothing to a reporter."},
			{"text": "Ask them to stop", "rep": -3, "log": "You asked a reporter to stop."},
		]},
	{"id": "illness", "age": [8, 90], "scene": "home", "theme": "family_life", "tag": "health",
		"texts": [
			"You wake up with a bad cough.",
			"Your head hurts and your body is hot.",
			"You feel weak and cannot eat.",
		],
		"choices": [
			{"text": "Go to the hospital", "money": -40, "stats": {"health": 10}, "log": "You went to the hospital."},
			{"text": "Rest at home", "needs": {"energy": -10}, "stats": {"health": 3}, "log": "You rested through an illness."},
			{"text": "Work anyway", "money": 20, "stats": {"health": -8}, "log": "You worked while ill."},
		]},
	{"id": "lottery", "age": [18, 90], "scene": "city", "theme": "rags_to_riches", "tag": "money",
		"texts": [
			"A lottery ticket costs $10. The prize is large.",
			"The shop sells tickets near {place}.",
			"People talk about the big prize tonight.",
		],
		"choices": [
			{"text": "Buy a ticket", "money": -10, "stats": {"happiness": 1}, "log": "You bought a lottery ticket."},
			{"text": "Save the money", "stats": {"smarts": 1}, "log": "You saved your money."},
			{"text": "Split a ticket with a friend", "money": -5, "stats": {"happiness": 2}, "rep": 2,
				"log": "You shared a lottery ticket with a friend."},
		]},
	{"id": "inheritance", "age": [18, 90], "scene": "home", "theme": "rags_to_riches", "tag": "family",
		"texts": [
			"A letter says a relative left you something.",
			"An old family friend has news about money.",
			"A lawyer calls about a small inheritance.",
		],
		"choices": [
			{"text": "Take the money", "money": 200, "stats": {"happiness": 2}, "log": "You received a small inheritance."},
			{"text": "Share it with family", "money": 80, "rep": 6, "stats": {"happiness": 5},
				"log": "You shared an inheritance with family."},
			{"text": "Give it to charity", "money": -20, "rep": 10, "stats": {"happiness": 4},
				"log": "You gave an inheritance to charity."},
		]},
	{"id": "big_decision", "age": [18, 90], "scene": "city", "theme": "rags_to_riches", "tag": "work",
		"texts": [
			"A job in another city pays more.",
			"Someone offers you a business of your own.",
			"A friend wants you to move away and start again.",
		],
		"choices": [
			{"text": "Try it", "money": -60, "stats": {"smarts": 2, "happiness": 3}, "log": "You tried a new path."},
			{"text": "Stay", "stats": {"happiness": 1}, "log": "You stayed where you were."},
			{"text": "Ask for advice", "stats": {"smarts": 3}, "rep": 1, "log": "You asked for advice on a big choice."},
		]},
	{"id": "quiet_evening", "age": [8, 90], "scene": "home", "theme": "quiet_life", "tag": "rest",
		"texts": [
			"The evening is quiet. You have time for yourself.",
			"Rain taps on the window. The house is warm.",
			"A lamp is on and the street is still.",
		],
		"choices": [
			{"text": "Read a book", "needs": {"fun": 8}, "stats": {"smarts": 3}, "log": "You read a book at home."},
			{"text": "Take a long bath", "needs": {"hygiene": 25, "energy": 5}, "log": "You took a long bath."},
			{"text": "Plan tomorrow", "needs": {"fun": 2}, "stats": {"smarts": 2}, "log": "You planned the next day."},
		]},
	{"id": "borrowed_money", "age": [16, 90], "scene": "street", "theme": "family_life", "tag": "people",
		"texts": [
			"{person} asks to borrow $40 and promises to pay back.",
			"A friend is short of money this week.",
			"Someone you trust needs a little help with a bill.",
		],
		"choices": [
			{"text": "Lend the money", "money": -40, "rep": 4, "log": "You lent money to a friend."},
			{"text": "Give what you can", "money": -15, "rep": 3, "stats": {"happiness": 2}, "log": "You helped a friend with money."},
			{"text": "Say no", "rep": -2, "log": "You refused to lend money."},
		]},
	{"id": "shortcut", "age": [12, 90], "scene": "street", "theme": "life_of_crime", "tag": "crime",
		"texts": [
			"A man offers you a ride for free.",
			"Someone says there is a shortcut through the old building.",
			"A stranger points to a dark alley and smiles.",
		],
		"choices": [
			{"text": "Take the shortcut", "stats": {"fitness": 2, "happiness": -3}, "money": 10,
				"log": "You took a dark shortcut."},
			{"text": "Stay on the road", "stats": {"smarts": 1}, "log": "You stayed on the main road."},
			{"text": "Walk with a friend", "rep": 2, "stats": {"happiness": 1}, "log": "You walked home with a friend."},
		]},
	{"id": "street_market", "age": [8, 90], "scene": "city", "theme": "quiet_life", "tag": "food",
		"texts": [
			"The market is full of fresh food.",
			"A seller offers you a basket of fruit.",
			"Market day fills the square with colour and noise.",
		],
		"choices": [
			{"text": "Buy fresh food", "money": -12, "needs": {"hunger": 25}, "stats": {"health": 2},
				"log": "You bought fresh food at the market."},
			{"text": "Haggle for a price", "money": -6, "stats": {"smarts": 2}, "needs": {"hunger": 20},
				"log": "You haggled at the market."},
			{"text": "Just look", "needs": {"fun": 5}, "log": "You walked through the market."},
		]},
	{"id": "night_out", "age": [18, 90], "scene": "city", "theme": "famous_life", "tag": "fun",
		"texts": [
			"The bar is loud and full tonight.",
			"Music pours out of the nightclub near {place}.",
			"Friends call you to come out for a drink.",
		],
		"choices": [
			{"text": "Dance all night", "money": -25, "needs": {"fun": 20, "energy": -12}, "stats": {"happiness": 5},
				"log": "You danced all night."},
			{"text": "Have one drink", "money": -10, "needs": {"fun": 8}, "log": "You had one drink and went home."},
			{"text": "Stay home", "needs": {"energy": 8}, "log": "You stayed home on a night out."},
		]},
	{"id": "city_cleanup", "age": [12, 90], "scene": "city", "theme": "family_life", "tag": "people",
		"texts": [
			"Neighbours are cleaning the street together.",
			"A group picks up rubbish near {place}.",
			"Someone hands you a bag and a pair of gloves.",
		],
		"choices": [
			{"text": "Join the cleanup", "needs": {"energy": -8}, "rep": 6, "stats": {"happiness": 3},
				"log": "You cleaned the street with neighbours."},
			{"text": "Donate bags", "money": -10, "rep": 3, "log": "You donated bags for a street cleanup."},
			{"text": "Walk past", "log": "You walked past a street cleanup."},
		]},
]

## Every event, with its three versions. 45 base events give 135 events.
static func all() -> Array:
	var out: Array = []
	for base in BASE:
		var texts: Array = base["texts"]
		for v in range(texts.size()):
			out.append({
				"id": "%s_%d" % [base["id"], v],
				"age": base["age"],
				"scene": base["scene"],
				"theme": base["theme"],
				"tag": base["tag"],
				"min_stat": base.get("min_stat", []),
				"text": str(texts[v]),
				"choices": (base["choices"] as Array).duplicate(true),
			})
	return out

static func theme_count() -> int:
	return THEMES.size()

## Two or three themes for a new life, from the seed.
static func pick_themes(rng: RandomNumberGenerator, count: int = 2) -> Array:
	var pool: Array = THEMES.duplicate(true)
	var out: Array = []
	for i in range(mini(count, pool.size())):
		var index := rng.randi_range(0, pool.size() - 1)
		out.append(str(pool[index]["id"]))
		pool.remove_at(index)
	return out

static func theme_name(theme_id: String) -> String:
	for theme in THEMES:
		if str(theme["id"]) == theme_id:
			return str(theme["name"])
	return theme_id

## Picks one event that fits the age, the place and the themes of the life.
static func pick(rng: RandomNumberGenerator, life: RefCounted, scene: String,
		person_name: String, seen: Array) -> Dictionary:
	var pool: Array = []
	var themed: Array = []
	for event in all():
		var age: Array = event["age"]
		if int(life.age) < int(age[0]) or int(life.age) > int(age[1]):
			continue
		var event_scene := str(event["scene"])
		if event_scene != "" and event_scene != scene:
			continue
		var min_stat: Array = event.get("min_stat", [])
		if min_stat.size() == 2 and life.get_stat(str(min_stat[0])) < float(min_stat[1]):
			continue
		if seen.has(str(event["id"])):
			continue
		pool.append(event)
		if life.themes.has(str(event["theme"])):
			themed.append(event)
	if pool.is_empty():
		for event in all():
			var age: Array = event["age"]
			if int(life.age) >= int(age[0]) and int(life.age) <= int(age[1]) and not seen.has(str(event["id"])):
				pool.append(event)
	if pool.is_empty():
		pool = all()
	var chosen: Dictionary = {}
	if not themed.is_empty() and rng.randf() < 0.45:
		chosen = themed[rng.randi_range(0, themed.size() - 1)]
	else:
		chosen = pool[rng.randi_range(0, pool.size() - 1)]
	var event: Dictionary = chosen.duplicate(true)
	var amount := 10 + rng.randi_range(0, 12) * 5
	event["text"] = str(event["text"]).format({
		"place": _place_text(life),
		"person": person_name if not person_name.is_empty() else "a neighbour",
		"name": str(life.first_name),
		"amount": str(amount),
	})
	return event

static func _place_text(life: RefCounted) -> String:
	var place := str(life.current_district)
	match place:
		"park":
			return "the lake"
		"downtown":
			return "downtown"
		"market":
			return "the market"
		"docks":
			return "the docks"
		"hills":
			return "the hills"
		"industrial":
			return "the factory road"
		"estate":
			return "the estate"
		_:
			return "your street"

## Applies the choice. Returns the text of the outcome.
static func apply(life: RefCounted, event: Dictionary, choice_index: int) -> Dictionary:
	var choices: Array = event.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return {}
	var choice: Dictionary = choices[choice_index]
	if choice.has("money"):
		life.add_money(int(choice["money"]))
	for key in choice.get("stats", {}):
		life.add_stat(str(key), float(choice["stats"][key]))
	for key in choice.get("needs", {}):
		life.add_need(str(key), float(choice["needs"][key]))
	if choice.has("rep"):
		life.add_reputation(int(choice["rep"]))
	if choice.has("mood"):
		CityState.ensure(life.city)
		life.city["public_mood"] = clampf(float(life.city["public_mood"]) + float(choice["mood"]), 0.0, 100.0)
	var log_text := str(choice.get("log", "You made a choice."))
	life.add_log_line(log_text)
	life.add_moment(log_text)
	return {"text": log_text, "money": int(choice.get("money", 0))}
