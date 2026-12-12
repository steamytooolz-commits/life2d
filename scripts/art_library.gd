extends RefCounted
## One place for every pixel-art file. Textures load once and stay loaded.

const TILESET := preload("res://assets/tileset.png")
const SIGN_BOARD := preload("res://assets/buildings/sign_board.png")
const PANEL := preload("res://assets/ui/panel.png")
const BUTTON_NORMAL := preload("res://assets/ui/button_normal.png")
const BUTTON_HOVER := preload("res://assets/ui/button_hover.png")
const BUTTON_PRESSED := preload("res://assets/ui/button_pressed.png")
const RAIN := preload("res://assets/weather/rain_streak.png")
const SPLASH := preload("res://assets/weather/splash.png")
const LEAVES := [
	preload("res://assets/weather/leaf_1.png"),
	preload("res://assets/weather/leaf_2.png"),
	preload("res://assets/weather/leaf_3.png"),
]
const LAMP_GLOW := preload("res://assets/weather/lamp_glow.png")
const LIGHTNING := preload("res://assets/weather/lightning.png")
const FLAG := preload("res://assets/props/flag.png")

const PEOPLE: Array = [
	preload("res://assets/people/person_01.png"), preload("res://assets/people/person_02.png"),
	preload("res://assets/people/person_03.png"), preload("res://assets/people/person_04.png"),
	preload("res://assets/people/person_05.png"), preload("res://assets/people/person_06.png"),
	preload("res://assets/people/person_07.png"), preload("res://assets/people/person_08.png"),
	preload("res://assets/people/person_09.png"), preload("res://assets/people/person_10.png"),
	preload("res://assets/people/person_11.png"), preload("res://assets/people/person_12.png"),
	preload("res://assets/people/person_13.png"), preload("res://assets/people/person_14.png"),
]

const BUILDINGS := {
	"house": preload("res://assets/buildings/house.png"),
	"flat": preload("res://assets/buildings/flat.png"),
	"shop": preload("res://assets/buildings/shop.png"),
	"office": preload("res://assets/buildings/office.png"),
	"factory": preload("res://assets/buildings/factory.png"),
	"mall": preload("res://assets/buildings/mall.png"),
	"church": preload("res://assets/buildings/church.png"),
	"station": preload("res://assets/buildings/station.png"),
}

const PROPS := {
	"bench": preload("res://assets/props/bench.png"),
	"bin": preload("res://assets/props/bin.png"),
	"lamp": preload("res://assets/props/lamp.png"),
	"tree": preload("res://assets/props/tree_small.png"),
	"tall_tree": preload("res://assets/props/tree_large.png"),
	"bush": preload("res://assets/props/bush.png"),
	"flowerbed": preload("res://assets/props/flowerbed.png"),
	"puddle": preload("res://assets/props/puddle.png"),
	"litter": preload("res://assets/props/litter.png"),
	"boxes": preload("res://assets/props/boxes.png"),
	"crate": preload("res://assets/props/crate.png"),
	"ball": preload("res://assets/props/ball.png"),
	"bike": preload("res://assets/props/bike.png"),
	"cat": preload("res://assets/props/cat.png"),
	"bird": preload("res://assets/props/bird.png"),
	"van": preload("res://assets/cars/van.png"),
	"bus": preload("res://assets/cars/bus.png"),
}

const CARS: Array = [
	preload("res://assets/cars/sedan_1.png"), preload("res://assets/cars/sedan_2.png"),
	preload("res://assets/cars/sedan_3.png"), preload("res://assets/cars/sedan_4.png"),
	preload("res://assets/cars/sedan_5.png"), preload("res://assets/cars/sedan_6.png"),
	preload("res://assets/cars/hatch_1.png"), preload("res://assets/cars/hatch_2.png"),
	preload("res://assets/cars/hatch_3.png"), preload("res://assets/cars/hatch_4.png"),
	preload("res://assets/cars/hatch_5.png"), preload("res://assets/cars/hatch_6.png"),
	preload("res://assets/cars/pickup_1.png"), preload("res://assets/cars/pickup_2.png"),
	preload("res://assets/cars/pickup_3.png"), preload("res://assets/cars/pickup_4.png"),
	preload("res://assets/cars/pickup_5.png"), preload("res://assets/cars/pickup_6.png"),
	preload("res://assets/cars/sport_1.png"), preload("res://assets/cars/sport_2.png"),
	preload("res://assets/cars/sport_3.png"), preload("res://assets/cars/sport_4.png"),
	preload("res://assets/cars/sport_5.png"), preload("res://assets/cars/sport_6.png"),
]

const ICONS := {
	"money": preload("res://assets/ui/icons/money.png"),
	"health": preload("res://assets/ui/icons/health.png"),
	"mood": preload("res://assets/ui/icons/mood.png"),
	"energy": preload("res://assets/ui/icons/energy.png"),
	"hunger": preload("res://assets/ui/icons/hunger.png"),
	"hygiene": preload("res://assets/ui/icons/hygiene.png"),
	"fun": preload("res://assets/ui/icons/fun.png"),
	"phone": preload("res://assets/ui/icons/phone.png"),
	"map": preload("res://assets/ui/icons/map.png"),
	"job": preload("res://assets/ui/icons/job.png"),
	"home": preload("res://assets/ui/icons/home.png"),
	"crime": preload("res://assets/ui/icons/crime.png"),
	"star": preload("res://assets/ui/icons/star.png"),
}

## Tile atlas order, row by row.
const TILE := {
	"grass1": 0, "grass2": 1, "grass3": 2, "dirt": 3, "sand": 4,
	"water1": 5, "water2": 6, "road": 7, "lane": 8, "crossing": 9,
	"pave1": 10, "pave2": 11, "pave3": 12, "kerb": 13, "wall": 14,
	"fence": 15, "hedge": 16, "roof": 17, "brick": 18, "glass": 19,
	"shopfront": 20, "door_closed": 21, "door_open": 22,
	"window_lit": 23, "window_dark": 24, "shadow": 25,
}

static func tile_region(index: int) -> Rect2:
	return Rect2((index % 13) * 32, (index / 13) * 32, 32, 32)

static func building_style(kind: String) -> String:
	match kind:
		"home", "motel", "cemetery":
			return "house"
		"office", "school", "college", "university", "library", "bank", "hospital", "clinic":
			return "office"
		"factory", "prison", "police", "courthouse", "real_estate", "job", "gym":
			return "factory"
		"mall", "casino", "car_dealer":
			return "mall"
		"church":
			return "church"
		"airport", "pool", "park":
			return "station"
		_:
			return "shop"

static func person_texture(index: int) -> Texture2D:
	return PEOPLE[index % PEOPLE.size()]

static func car_texture(index: int) -> Texture2D:
	return CARS[index % CARS.size()]

static func icon(name: String) -> Texture2D:
	return ICONS.get(name, ICONS["star"])
