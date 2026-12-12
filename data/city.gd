extends RefCounted
## The city: 120 x 120 tiles at 32 px, built from code.
## Roads run on a grid, a river cuts the east side, and buildings sit in
## the blocks between the roads.

const SIZE := 120
const TILE := 32
const WORLD_SIZE := SIZE * TILE

enum Tile { GRASS, ROAD, PAVE, WATER, BUILDING, BRIDGE, PLAZA, SAND }

## Every road starts at these tiles and is 2 tiles wide.
const ROAD_LINES := [18, 40, 62, 84, 104]
const RIVER_X := 100
const RIVER_W := 4

const DISTRICTS := [
	{"id": "suburbs", "name": "Suburbs", "rect": [0, 0, 40, 40]},
	{"id": "park", "name": "Park and Lake", "rect": [40, 0, 44, 40]},
	{"id": "hills", "name": "Rich Hills", "rect": [84, 0, 36, 40]},
	{"id": "estate", "name": "Poor Estate", "rect": [0, 40, 40, 44]},
	{"id": "downtown", "name": "Downtown", "rect": [40, 40, 44, 44]},
	{"id": "market", "name": "Market", "rect": [84, 40, 36, 44]},
	{"id": "industrial", "name": "Industrial", "rect": [0, 84, 40, 36]},
	{"id": "docks", "name": "Docks", "rect": [84, 84, 36, 36]},
]

## kind: used by the door screens. open/close are 24 hour clock values.
## close 24 means "open all day". A close below open means it runs past midnight.
const BUILDING_LIST := [
	{"name": "Home", "kind": "home", "district": "suburbs", "w": 5, "h": 4, "open": 0, "close": 24},
	{"name": "Shop", "kind": "shop", "district": "suburbs", "w": 6, "h": 4, "open": 8, "close": 20},
	{"name": "School", "kind": "school", "district": "suburbs", "w": 7, "h": 5, "open": 8, "close": 15},
	{"name": "Gym", "kind": "gym", "district": "suburbs", "w": 5, "h": 4, "open": 6, "close": 22},
	{"name": "Motel", "kind": "motel", "district": "suburbs", "w": 6, "h": 4, "open": 0, "close": 24},

	{"name": "Park", "kind": "park", "district": "park", "w": 8, "h": 6, "open": 0, "close": 24},
	{"name": "Pool", "kind": "pool", "district": "park", "w": 6, "h": 4, "open": 8, "close": 20},
	{"name": "Cemetery", "kind": "cemetery", "district": "park", "w": 6, "h": 5, "open": 0, "close": 24},

	{"name": "Real Estate", "kind": "real_estate", "district": "hills", "w": 6, "h": 4, "open": 9, "close": 18},
	{"name": "Country Club", "kind": "closed", "district": "hills", "w": 7, "h": 5, "open": 7, "close": 21},
	{"name": "Private Clinic", "kind": "clinic", "district": "hills", "w": 6, "h": 4, "open": 8, "close": 19},

	{"name": "Pawn Shop", "kind": "pawn", "district": "estate", "w": 5, "h": 4, "open": 9, "close": 19},
	{"name": "Fast Food", "kind": "fast_food", "district": "estate", "w": 5, "h": 4, "open": 10, "close": 23},
	{"name": "Church", "kind": "church", "district": "estate", "w": 6, "h": 5, "open": 7, "close": 19},
	{"name": "Police Station", "kind": "police", "district": "estate", "w": 6, "h": 4, "open": 0, "close": 24},
	{"name": "Job Office", "kind": "job", "district": "estate", "w": 6, "h": 4, "open": 9, "close": 17},

	{"name": "Office Tower", "kind": "office", "district": "downtown", "w": 7, "h": 6, "open": 8, "close": 19},
	{"name": "Bank", "kind": "bank", "district": "downtown", "w": 6, "h": 4, "open": 9, "close": 16},
	{"name": "Mall", "kind": "mall", "district": "downtown", "w": 8, "h": 5, "open": 9, "close": 21},
	{"name": "Restaurant", "kind": "restaurant", "district": "downtown", "w": 6, "h": 4, "open": 11, "close": 23},
	{"name": "Hospital", "kind": "hospital", "district": "downtown", "w": 7, "h": 5, "open": 0, "close": 24},
	{"name": "College", "kind": "college", "district": "downtown", "w": 7, "h": 5, "open": 8, "close": 17},
	{"name": "University", "kind": "university", "district": "downtown", "w": 8, "h": 5, "open": 8, "close": 18},
	{"name": "Library", "kind": "library", "district": "downtown", "w": 6, "h": 4, "open": 9, "close": 19},
	{"name": "Bar", "kind": "bar", "district": "downtown", "w": 5, "h": 4, "open": 18, "close": 2},
	{"name": "Nightclub", "kind": "nightclub", "district": "downtown", "w": 6, "h": 5, "open": 21, "close": 3},

	{"name": "Car Dealer", "kind": "car_dealer", "district": "market", "w": 6, "h": 4, "open": 9, "close": 18},
	{"name": "Courthouse", "kind": "courthouse", "district": "market", "w": 7, "h": 5, "open": 9, "close": 16},
	{"name": "Casino", "kind": "casino", "district": "market", "w": 6, "h": 5, "open": 20, "close": 4},

	{"name": "Factory", "kind": "factory", "district": "industrial", "w": 8, "h": 5, "open": 6, "close": 22},
	{"name": "Prison", "kind": "prison", "district": "industrial", "w": 7, "h": 5, "open": 0, "close": 24},
	{"name": "Warehouse", "kind": "closed", "district": "industrial", "w": 7, "h": 4, "open": 6, "close": 20},

	{"name": "Docks", "kind": "closed", "district": "docks", "w": 8, "h": 4, "open": 6, "close": 22},
	{"name": "Airport", "kind": "airport", "district": "docks", "w": 9, "h": 5, "open": 0, "close": 24},
]

## Finds free ground in a district and returns the building rect.
static func _find_spot(tiles: PackedByteArray, district_rect: Rect2i, w: int, h: int,
		used: PackedByteArray, rng: RandomNumberGenerator) -> Rect2i:
	var offset_x := rng.randi_range(0, 3)
	var offset_y := rng.randi_range(0, 3)
	for y in range(district_rect.position.y + 1 + offset_y, district_rect.end.y - h - 1, h + 2):
		for x in range(district_rect.position.x + 1 + offset_x, district_rect.end.x - w - 1, w + 3):
			var free := true
			for ty in range(y - 1, y + h + 1):
				for tx in range(x - 1, x + w + 1):
					if tx < 0 or tx >= SIZE or ty < 0 or ty >= SIZE:
						free = false
						break
					if used[ty * SIZE + tx] != 0:
						free = false
						break
					var kind := tiles[ty * SIZE + tx]
					if kind != Tile.GRASS and kind != Tile.PLAZA:
						free = false
						break
				if not free:
					break
			if free:
				for ty in range(y - 1, y + h + 1):
					for tx in range(x - 1, x + w + 1):
						used[ty * SIZE + tx] = 1
				return Rect2i(x, y, w, h)
	return Rect2i(0, 0, 0, 0)

## Builds the whole city. The seed moves the streets, district sizes, the river
## and every building, so no two lives share one city.
static func build(seed_value: int = 0) -> Dictionary:
	var city_seed: int = seed_value if seed_value != 0 else 12345
	var rng := RandomNumberGenerator.new()
	rng.seed = city_seed
	var roads: Array = _make_roads(rng)
	var districts: Array = _make_districts(rng)
	var river_x: int = RIVER_X + rng.randi_range(-1, 1)

	var tiles := PackedByteArray()
	tiles.resize(SIZE * SIZE)
	tiles.fill(Tile.GRASS)

	# District ground: concrete downtown, sand at the docks, dirt in the estate.
	for district in districts:
		var r: Array = district["rect"]
		var rect := Rect2i(r[0], r[1], r[2], r[3])
		var ground := Tile.GRASS
		match district["id"]:
			"downtown", "market":
				ground = Tile.PLAZA
			"industrial", "docks":
				ground = Tile.SAND
		_fill(tiles, rect, ground)

	# Roads on the grid.
	for value in roads:
		var line: int = int(value)
		_fill(tiles, Rect2i(0, line, SIZE, 2), Tile.ROAD)
		_fill(tiles, Rect2i(line, 0, 2, SIZE), Tile.ROAD)
	# Pavements beside every road.
	for value in roads:
		var line: int = int(value)
		for offset in [-1, 2]:
			_soft_fill(tiles, Rect2i(0, line + offset, SIZE, 1), Tile.PAVE)
			_soft_fill(tiles, Rect2i(line + offset, 0, 1, SIZE), Tile.PAVE)

	# The river, with a lake in the park.
	_fill(tiles, Rect2i(river_x, 0, RIVER_W, SIZE), Tile.WATER)
	var lake_x := 60 + rng.randi_range(-3, 3)
	var lake_y := 20 + rng.randi_range(-2, 2)
	for y in range(lake_y - 8, lake_y + 8):
		for x in range(lake_x - 11, lake_x + 11):
			var dx: float = (x - lake_x) / 10.0
			var dy: float = (y - lake_y) / 7.0
			if dx * dx + dy * dy < 1.0:
				tiles[y * SIZE + x] = Tile.WATER # lake in the park

	# Two bridges where the roads cross the river.
	for index in [1, 3]:
		var line: int = int(roads[index])
		_fill(tiles, Rect2i(river_x, line, RIVER_W, 2), Tile.BRIDGE)
		_fill(tiles, Rect2i(river_x, line - 1, RIVER_W, 1), Tile.PAVE)
		_fill(tiles, Rect2i(river_x, line + 2, RIVER_W, 1), Tile.PAVE)

	# Buildings.
	var buildings: Array = []
	var used := PackedByteArray()
	used.resize(SIZE * SIZE)
	for def in BUILDING_LIST:
		var district := _district_in(districts, str(def["district"]))
		var r2: Array = district["rect"]
		var district_rect := Rect2i(r2[0], r2[1], r2[2], r2[3])
		var rect := _find_spot(tiles, district_rect, int(def["w"]), int(def["h"]), used, rng)
		if rect.size.x == 0:
			# The district is full: use any free ground in the city.
			rect = _find_spot(tiles, Rect2i(1, 1, SIZE - 2, SIZE - 2),
					int(def["w"]), int(def["h"]), used, rng)
		if rect.size.x == 0:
			continue
		_fill(tiles, rect, Tile.BUILDING)
		var door := Vector2i(rect.position.x + rect.size.x / 2, rect.end.y - 1)
		tiles[door.y * SIZE + door.x] = Tile.BUILDING
		_fill(tiles, Rect2i(rect.position.x - 1, rect.end.y, rect.size.x + 2, 2), Tile.PAVE)
		buildings.append({
			"name": def["name"],
			"kind": def["kind"],
			"rect": rect,
			"door": door,
			"open": int(def["open"]),
			"close": int(def["close"]),
			"district": def["district"],
		})

	return {
		"tiles": tiles,
		"buildings": buildings,
		"props": _make_props(tiles, roads, rng),
		"puddles": _make_puddles(tiles, rng),
		"districts": districts,
		"roads": roads,
		"seed": city_seed,
	}

## Jitters the street grid from the seed, but keeps the lines in order.
static func _make_roads(rng: RandomNumberGenerator) -> Array:
	var roads: Array = []
	for base in ROAD_LINES:
		var line: int = int(base) + rng.randi_range(-1, 1)
		if not roads.is_empty() and line <= int(roads[roads.size() - 1]) + 8:
			line = int(roads[roads.size() - 1]) + 8
		roads.append(mini(line, SIZE - 14))
	return roads

## Moves and resizes each district a little, so the map is never the same.
static func _make_districts(rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for base in DISTRICTS:
		var r: Array = base["rect"]
		var x: int = clampi(int(r[0]) + rng.randi_range(-1, 1), 0, SIZE - 26)
		var y: int = clampi(int(r[1]) + rng.randi_range(-1, 1), 0, SIZE - 26)
		var w: int = clampi(int(r[2]) + rng.randi_range(-2, 2), 26, SIZE - x)
		var h: int = clampi(int(r[3]) + rng.randi_range(-2, 2), 26, SIZE - y)
		out.append({"id": str(base["id"]), "name": str(base["name"]), "rect": [x, y, w, h]})
	return out

static func _district_in(list: Array, district_id: String) -> Dictionary:
	for district in list:
		if str(district["id"]) == district_id:
			return district
	return {}

static func _make_props(tiles: PackedByteArray, roads: Array, rng: RandomNumberGenerator) -> Array:
	var props: Array = []
	# Street lamps and bins along the pavements.
	for value in roads:
		var line: int = int(value)
		for x in range(2, SIZE - 2, 7):
			_add_prop(props, tiles, x, line - 1, "lamp")
			_add_prop(props, tiles, SIZE - 9 - line, x, "lamp")
		for i in range(4, SIZE - 4, 23):
			_add_prop(props, tiles, i, line + 2, "bin")
	# Trees, benches and bushes on open ground.
	var tries := 0
	while props.size() < 520 and tries < 6000:
		tries += 1
		var tx := rng.randi_range(1, SIZE - 2)
		var ty := rng.randi_range(1, SIZE - 2)
		if tiles[ty * SIZE + tx] != Tile.GRASS:
			continue
		var roll := rng.randf()
		if roll < 0.58:
			props.append({"kind": "tree", "tile": Vector2i(tx, ty)})
		elif roll < 0.69:
			props.append({"kind": "bush", "tile": Vector2i(tx, ty)})
		elif roll < 0.77:
			props.append({"kind": "bench", "tile": Vector2i(tx, ty)})
		elif roll < 0.83:
			props.append({"kind": "flowerbed", "tile": Vector2i(tx, ty)})
		elif roll < 0.90:
			props.append({"kind": "fence", "tile": Vector2i(tx, ty)})
		elif roll < 0.94:
			props.append({"kind": "tall_tree", "tile": Vector2i(tx, ty)})
		elif roll < 0.965:
			props.append({"kind": "litter", "tile": Vector2i(tx, ty)})
		else:
			props.append({"kind": "busstop", "tile": Vector2i(tx, ty)})
	# Parked cars along a few roads.
	for value in roads:
		var line: int = int(value)
		for x in range(6, SIZE - 6, 19):
			props.append({"kind": "parked_car","tile": Vector2i(x, line)})
	return props

## Wet places on the ground. Rain fills them and feet splash through them.
static func _make_puddles(tiles: PackedByteArray, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var tries := 0
	while out.size() < 70 and tries < 3000:
		tries += 1
		var tx := rng.randi_range(1, SIZE - 2)
		var ty := rng.randi_range(1, SIZE - 2)
		var kind := tiles[ty * SIZE + tx]
		if kind == Tile.PAVE or kind == Tile.GRASS:
			out.append(Vector2i(tx, ty))
	return out

static func _add_prop(props: Array, tiles: PackedByteArray, x: int, y: int, kind: String) -> void:
	if x < 0 or x >= SIZE or y < 0 or y >= SIZE:
		return
	if tiles[y * SIZE + x] != Tile.PAVE:
		return
	props.append({"kind": kind, "tile": Vector2i(x, y)})

static func _fill(tiles: PackedByteArray, rect: Rect2i, tile: int) -> void:
	for x in range(maxi(0, rect.position.x), mini(SIZE, rect.end.x)):
		for y in range(maxi(0, rect.position.y), mini(SIZE, rect.end.y)):
			tiles[y * SIZE + x] = tile

static func _soft_fill(tiles: PackedByteArray, rect: Rect2i, tile: int) -> void:
	for x in range(maxi(0, rect.position.x), mini(SIZE, rect.end.x)):
		for y in range(maxi(0, rect.position.y), mini(SIZE, rect.end.y)):
			var kind := tiles[y * SIZE + x]
			if kind == Tile.GRASS or kind == Tile.PLAZA or kind == Tile.SAND:
				tiles[y * SIZE + x] = tile

static func get_district(district_id: String) -> Dictionary:
	for district in DISTRICTS:
		if district["id"] == district_id:
			return district
	return {}

static func district_at(tile: Vector2i) -> Dictionary:
	for district in DISTRICTS:
		var r: Array = district["rect"]
		if tile.x >= int(r[0]) and tile.x < int(r[0]) + int(r[2]) \
				and tile.y >= int(r[1]) and tile.y < int(r[1]) + int(r[3]):
			return district
	return {}

## True when the hour is inside the open range. A close hour below the open
## hour means the place runs past midnight.
static func is_open(open_hour: int, close_hour: int, hour_value: int) -> bool:
	if open_hour == close_hour:
		return true
	if open_hour < close_hour:
		return hour_value >= open_hour and hour_value < close_hour
	return hour_value >= open_hour or hour_value < close_hour

static func district_center(district_id: String) -> Vector2:
	var district := get_district(district_id)
	var r: Array = district["rect"]
	return Vector2((int(r[0]) + int(r[2]) * 0.5) * TILE, (int(r[1]) + int(r[3]) * 0.5) * TILE)

## Names of people who live and work in the city.
const FIRST_NAMES := [
	"Anna", "Ben", "Cara", "Dan", "Ella", "Finn", "Gina", "Hugo",
	"Iris", "Jon", "Kate", "Liam", "Mia", "Ned", "Olga", "Pete",
	"Quinn", "Rosa", "Sam", "Tina", "Uma", "Vic", "Wendy", "Xavi",
	"Yara", "Zane", "Ada", "Bo", "Cleo", "Dirk", "Eve", "Fran",
	"Gil", "Hana", "Ivan", "Jo", "Kai", "Lena", "Max", "Nora",
]

const LAST_NAMES := [
	"Smith", "Brown", "Lee", "Diaz", "Novak", "Klein", "Moore", "Rossi",
	"Park", "Jones",
]

const LOOKS := [
	Color("e8b98a"), Color("c98d5a"), Color("8a5a3b"), Color("f0c49a"),
]
const SHIRTS := [
	Color("4a90d9"), Color("d96a6a"), Color("5aa86a"), Color("c9a24a"),
	Color("8a6ad9"), Color("d97aa8"), Color("4ac9c0"), Color("a0a0a8"),
]
