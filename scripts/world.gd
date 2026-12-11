extends Node2D
## Draws the town, holds the buildings, and answers "can I walk here?".

const Town = preload("res://data/town.gd")

const GRASS := Color("5f9e52")
const GRASS_DARK := Color("568f4a")
const GRASS_LIGHT := Color("6fb35f")
const ROAD := Color("4b5058")
const ROAD_DARK := Color("41464e")
const ROAD_LINE := Color("d8c98a")
const PAVE := Color("c2c3b5")
const PAVE_LINE := Color("adaea1")
const WATER := Color("3b7dd8")
const WATER_LIGHT := Color("5b9bf0")
const WATER_EDGE := Color("2f66b3")
const FENCE := Color("7a5230")
const FENCE_DARK := Color("5d3e24")
const TREE_DARK := Color("2f6b3a")
const TREE := Color("3f8846")

const KIND_COLORS := {
	"home": Color("e6d5b8"),
	"school": Color("d9a05b"),
	"gym": Color("6fb3a8"),
	"shop": Color("e08b6a"),
	"hospital": Color("f2f1ea"),
	"bar": Color("8d6fa8"),
	"job": Color("9fb3c8"),
	"park": Color("5f9e52"),
}

var tiles := PackedByteArray()
var buildings: Array = []
var decorations: Array = []
var world_size := Vector2(Town.SIZE * Town.TILE, Town.SIZE * Town.TILE)

func _ready() -> void:
	var data := Town.build()
	tiles = data["tiles"]
	buildings = data["buildings"]
	decorations = data["decorations"]
	queue_redraw()

# ---------------------------------------------------------------- queries

func tile_at(world_pos: Vector2) -> Vector2i:
	return Vector2i(floori(world_pos.x / Town.TILE), floori(world_pos.y / Town.TILE))

func tile_type(tile_pos: Vector2i) -> int:
	if tile_pos.x < 0 or tile_pos.x >= Town.SIZE or tile_pos.y < 0 or tile_pos.y >= Town.SIZE:
		return Town.Tile.BUILDING
	return tiles[tile_pos.y * Town.SIZE + tile_pos.x]

func is_solid(world_pos: Vector2) -> bool:
	var kind := tile_type(tile_at(world_pos))
	return kind == Town.Tile.WATER or kind == Town.Tile.BUILDING or kind == Town.Tile.FENCE

func start_position() -> Vector2:
	return Town.start_position()

func door_position(building: Dictionary) -> Vector2:
	var door: Vector2i = building["door"]
	return Vector2(door.x * Town.TILE + Town.TILE / 2, door.y * Town.TILE + Town.TILE - 6)

## The closest door within the given distance, or an empty Dictionary.
func nearest_door(world_pos: Vector2, max_distance: float) -> Dictionary:
	var best := {}
	var best_distance := max_distance
	for building in buildings:
		var distance: float = world_pos.distance_to(door_position(building))
		if distance < best_distance:
			best_distance = distance
			best = building
	return best

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	_draw_tiles()
	for building in buildings:
		_draw_building(building)
	for item in decorations:
		_draw_decoration(item)

func _draw_tiles() -> void:
	for y in range(Town.SIZE):
		for x in range(Town.SIZE):
			var pos := Vector2(x * Town.TILE, y * Town.TILE)
			var kind := tiles[y * Town.SIZE + x]
			match kind:
				Town.Tile.GRASS:
					_draw_grass(pos, x, y)
				Town.Tile.ROAD:
					_draw_road(pos, x, y)
				Town.Tile.PAVE:
					_draw_pave(pos, x, y)
				Town.Tile.WATER:
					_draw_water(pos, x, y)
				Town.Tile.FENCE:
					draw_rect(Rect2(pos, Vector2(Town.TILE, Town.TILE)), GRASS)
					_draw_fence(pos, x, y)
				_:
					draw_rect(Rect2(pos, Vector2(Town.TILE, Town.TILE)), GRASS)

func _draw_grass(pos: Vector2, x: int, y: int) -> void:
	draw_rect(Rect2(pos, Vector2(Town.TILE, Town.TILE)), GRASS)
	var h := _hash(x, y)
	if h % 3 == 0:
		draw_rect(Rect2(pos + Vector2(6 + h % 12, 8 + (h / 3) % 12), Vector2(4, 2)), GRASS_LIGHT)
	elif h % 3 == 1:
		draw_rect(Rect2(pos + Vector2(18 + h % 8, 20 + (h / 5) % 6), Vector2(3, 2)), GRASS_DARK)

func _draw_road(pos: Vector2, x: int, y: int) -> void:
	draw_rect(Rect2(pos, Vector2(Town.TILE, Town.TILE)), ROAD)
	draw_rect(Rect2(pos + Vector2(0, Town.TILE - 2), Vector2(Town.TILE, 2)), ROAD_DARK)
	# Yellow dashes in the middle of each road.
	if y == 19 and x % 2 == 0:
		draw_rect(Rect2(pos + Vector2(4, Town.TILE - 4), Vector2(12, 2)), ROAD_LINE)
	if x == 19 and y % 2 == 0:
		draw_rect(Rect2(pos + Vector2(Town.TILE - 4, 4), Vector2(2, 12)), ROAD_LINE)
	if x == 20 and y % 2 == 1 and y > 23:
		draw_rect(Rect2(pos + Vector2(2, 4), Vector2(2, 12)), ROAD_LINE)

func _draw_pave(pos: Vector2, x: int, y: int) -> void:
	draw_rect(Rect2(pos, Vector2(Town.TILE, Town.TILE)), PAVE)
	draw_rect(Rect2(pos, Vector2(Town.TILE, 1)), PAVE_LINE)
	draw_rect(Rect2(pos, Vector2(1, Town.TILE)), PAVE_LINE)
	if (x + y) % 2 == 0:
		draw_rect(Rect2(pos + Vector2(0, 16), Vector2(Town.TILE, 1)), PAVE_LINE)

func _draw_water(pos: Vector2, x: int, y: int) -> void:
	draw_rect(Rect2(pos, Vector2(Town.TILE, Town.TILE)), WATER)
	var h := _hash(x, y)
	draw_rect(Rect2(pos + Vector2(4, 8 + h % 3 * 6), Vector2(14, 2)), WATER_LIGHT)
	draw_rect(Rect2(pos + Vector2(18, 20 + h % 2 * 4), Vector2(9, 2)), WATER_LIGHT)
	if tile_type(Vector2i(x, y - 1)) != Town.Tile.WATER:
		draw_rect(Rect2(pos, Vector2(Town.TILE, 2)), WATER_EDGE)

func _draw_fence(pos: Vector2, x: int, y: int) -> void:
	draw_rect(Rect2(pos + Vector2(2, 6), Vector2(4, 22)), FENCE_DARK)
	draw_rect(Rect2(pos + Vector2(24, 6), Vector2(4, 22)), FENCE_DARK)
	draw_rect(Rect2(pos + Vector2(2, 10), Vector2(26, 3)), FENCE)
	draw_rect(Rect2(pos + Vector2(2, 20), Vector2(26, 3)), FENCE)

func _draw_decoration(item: Dictionary) -> void:
	var tile: Vector2i = item["tile"]
	var pos := Vector2(tile.x * Town.TILE, tile.y * Town.TILE)
	if item["kind"] == "tree":
		draw_rect(Rect2(pos + Vector2(13, 16), Vector2(6, 16)), FENCE_DARK)
		draw_circle(pos + Vector2(16, 18), 14.0, TREE_DARK)
		draw_circle(pos + Vector2(16, 14), 12.0, TREE)
		draw_circle(pos + Vector2(12, 15), 5.0, GRASS_LIGHT)
	else:
		draw_circle(pos + Vector2(16, 22), 9.0, TREE_DARK)
		draw_circle(pos + Vector2(16, 19), 7.0, TREE)

func _draw_building(building: Dictionary) -> void:
	var rect: Rect2i = building["rect"]
	var px := Rect2(rect.position.x * Town.TILE, rect.position.y * Town.TILE,
			rect.size.x * Town.TILE, rect.size.y * Town.TILE)
	if building["kind"] == "park":
		_draw_park(px, building)
		return

	var wall: Color = KIND_COLORS.get(building["kind"], Color("d8d8d8"))
	# Shadow on the ground.
	draw_rect(Rect2(px.position + Vector2(5, 7), px.size), Color(0, 0, 0, 0.20))
	# Wall.
	draw_rect(px, wall)
	# Roof band with the sign.
	draw_rect(Rect2(px.position, Vector2(px.size.x, 34)), wall.darkened(0.28))
	draw_rect(Rect2(px.position + Vector2(0, 32), Vector2(px.size.x, 2)), wall.darkened(0.45))
	# Windows.
	var window_y := px.position.y + 48.0
	var count := int(px.size.x / 64.0)
	for i in range(count):
		var wx: float = px.position.x + 22.0 + i * (px.size.x - 44.0) / maxf(1.0, float(count - 1))
		draw_rect(Rect2(Vector2(wx, window_y), Vector2(22, 22)), wall.darkened(0.12))
		draw_rect(Rect2(Vector2(wx + 2, window_y + 2), Vector2(18, 18)), Color("9fd0f0"))
		draw_rect(Rect2(Vector2(wx + 10, window_y + 2), Vector2(2, 18)), wall.darkened(0.12))
	# Door.
	var door: Vector2i = building["door"]
	var door_center_x := door.x * Town.TILE + Town.TILE / 2.0
	var door_top := px.end.y - 40.0
	draw_rect(Rect2(Vector2(door_center_x - 15, door_top), Vector2(30, 40)), Color("5a3b22"))
	draw_rect(Rect2(Vector2(door_center_x - 12, door_top + 3), Vector2(24, 37)), Color("8a5a33"))
	draw_circle(Vector2(door_center_x + 7, door_top + 24), 2.5, Color("f0d58a"))
	# A small step in front of the door.
	draw_rect(Rect2(Vector2(door_center_x - 18, px.end.y), Vector2(36, 5)), wall.darkened(0.35))
	# The sign board over the door, in the roof band.
	var font := ThemeDB.fallback_font
	var board := Rect2(Vector2(px.position.x + px.size.x * 0.5 - 80, px.position.y + 5), Vector2(160, 24))
	draw_rect(board, Color("2a2320"))
	draw_rect(board.grow(-2), Color("4a3b32"))
	draw_string(font, Vector2(board.position.x, board.position.y + 17), building["name"],
			HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 14, Color("f6e7c8"))

func _draw_park(px: Rect2, _building: Dictionary) -> void:
	draw_rect(Rect2(px.position + Vector2(4, 5), px.size), Color(0, 0, 0, 0.12))
	# A small gate and a name post by the entrance.
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(px.position + Vector2(px.size.x * 0.5 - 44, px.end.y - 30), Vector2(88, 20)), Color("5d3e24"))
	draw_string(font, Vector2(px.position.x + px.size.x * 0.5 - 44, px.end.y - 15), "Park",
			HORIZONTAL_ALIGNMENT_CENTER, 88, 13, Color("f6e7c8"))

static func _hash(x: int, y: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663)) % 97
