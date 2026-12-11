extends RefCounted
## The town map. Tiles and buildings are built from code, so the game
## needs no art files.

const SIZE := 40
const TILE := 32

enum Tile { GRASS, ROAD, PAVE, WATER, BUILDING, FENCE }

## Every building on the map. "rect" is [x, y, width, height] in tiles.
const BUILDING_LIST := [
	{
		"name": "Home",
		"kind": "home",
		"rect": [3, 3, 6, 5],
		"message": "This is your home. Next update: sleep here and rest.",
	},
	{
		"name": "School",
		"kind": "school",
		"rect": [11, 3, 7, 6],
		"message": "This is the school. Next update: study here to raise Smarts.",
	},
	{
		"name": "Gym",
		"kind": "gym",
		"rect": [3, 11, 5, 5],
		"message": "This is the gym. Next update: train here to raise Fitness.",
	},
	{
		"name": "Shop",
		"kind": "shop",
		"rect": [11, 11, 6, 5],
		"message": "This is the shop. Next update: buy food and things here.",
	},
	{
		"name": "Hospital",
		"kind": "hospital",
		"rect": [24, 3, 7, 6],
		"message": "This is the hospital. Next update: pay a doctor to heal you.",
	},
	{
		"name": "Park",
		"kind": "park",
		"rect": [23, 12, 7, 6],
		"message": "This is the park. Next update: walk here to feel happier.",
	},
	{
		"name": "Job Office",
		"kind": "job",
		"rect": [3, 23, 7, 6],
		"message": "This is the job office. Next update: find work here.",
	},
	{
		"name": "Bar",
		"kind": "bar",
		"rect": [33, 12, 6, 5],
		"message": "This is the bar. Next update: meet people here at night.",
	},
]

## Builds the whole map. Returns tiles, buildings and decorations.
static func build() -> Dictionary:
	var tiles := PackedByteArray()
	tiles.resize(SIZE * SIZE)
	tiles.fill(Tile.GRASS)

	# Pavement strips along the two main roads.
	_fill(tiles, Rect2i(0, 18, SIZE, 1), Tile.PAVE)
	_fill(tiles, Rect2i(0, 21, SIZE, 1), Tile.PAVE)
	_fill(tiles, Rect2i(18, 0, 1, SIZE), Tile.PAVE)
	_fill(tiles, Rect2i(21, 0, 1, SIZE), Tile.PAVE)

	# Two main roads that cross in the middle of the town.
	_fill(tiles, Rect2i(0, 19, SIZE, 2), Tile.ROAD)
	_fill(tiles, Rect2i(19, 0, 2, SIZE), Tile.ROAD)

	# A small pond in the top right corner.
	for x in range(33, 39):
		for y in range(4, 9):
			var corner: bool = (x == 33 or x == 38) and (y == 4 or y == 8)
			if not corner:
				tiles[y * SIZE + x] = Tile.WATER

	var buildings: Array = []
	for def in BUILDING_LIST:
		var r: Array = def["rect"]
		var rect := Rect2i(r[0], r[1], r[2], r[3])
		if def["kind"] == "park":
			_paint_park(tiles, rect)
		else:
			_fill(tiles, rect, Tile.BUILDING)

		var door := Vector2i(rect.position.x + rect.size.x / 2, rect.end.y - 1)
		if def["kind"] == "park":
			# The park fence has a gap at the door.
			tiles[door.y * SIZE + door.x] = Tile.GRASS

		# A pavement patch in front of the door.
		_soft_fill(tiles, Rect2i(rect.position.x - 1, rect.end.y, rect.size.x + 2, 2), Tile.PAVE)

		buildings.append({
			"name": def["name"],
			"kind": def["kind"],
			"rect": rect,
			"door": door,
			"message": def["message"],
		})

	return {
		"tiles": tiles,
		"buildings": buildings,
		"decorations": _make_decorations(tiles),
	}

## Where the player stands at the start: on the pavement below the home door.
static func start_position() -> Vector2:
	var home_rect := Rect2i(3, 3, 6, 5)
	return Vector2((home_rect.position.x + home_rect.size.x / 2) * TILE + TILE / 2,
			(home_rect.end.y + 1) * TILE + TILE / 2)

static func _fill(tiles: PackedByteArray, rect: Rect2i, tile: int) -> void:
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			if x >= 0 and x < SIZE and y >= 0 and y < SIZE:
				tiles[y * SIZE + x] = tile

## Paints a tile only when the ground is still plain grass.
static func _soft_fill(tiles: PackedByteArray, rect: Rect2i, tile: int) -> void:
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			if x < 0 or x >= SIZE or y < 0 or y >= SIZE:
				continue
			if tiles[y * SIZE + x] == Tile.GRASS:
				tiles[y * SIZE + x] = tile

## The park has a fence around it and grass inside.
static func _paint_park(tiles: PackedByteArray, rect: Rect2i) -> void:
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var on_edge: bool = x == rect.position.x or x == rect.end.x - 1 \
					or y == rect.position.y or y == rect.end.y - 1
			tiles[y * SIZE + x] = Tile.FENCE if on_edge else Tile.GRASS

## Trees and bushes. They are only drawn, they do not block the player.
static func _make_decorations(tiles: PackedByteArray) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var list: Array = []
	var park := Rect2i(23, 12, 7, 6)
	var park_spots := [Vector2i(25, 14), Vector2i(28, 15), Vector2i(24, 16)]
	for spot in park_spots:
		list.append({"kind": "tree", "tile": spot})
	var tries := 0
	while list.size() < 30 and tries < 400:
		tries += 1
		var tx := rng.randi_range(1, SIZE - 2)
		var ty := rng.randi_range(1, SIZE - 2)
		var tile: int = tiles[ty * SIZE + tx]
		if tile != Tile.GRASS or park.has_point(Vector2i(tx, ty)):
			continue
		var kind := "tree" if rng.randf() < 0.65 else "bush"
		list.append({"kind": kind, "tile": Vector2i(tx, ty)})
	return list
