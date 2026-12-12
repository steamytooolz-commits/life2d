extends Node2D
## The city map. The ground is drawn once by this single node as merged
## runs of tiles, so the map does not make thousands of nodes.

const City = preload("res://data/city.gd")
const Art = preload("res://scripts/art_library.gd")

const GRASS := Color("5f9e52")
const GRASS_DARK := Color("568f4a")
const ROAD := Color("4b5058")
const ROAD_LINE := Color("d8c98a")
const PAVE := Color("c2c3b5")
const PAVE_LINE := Color("adaea1")
const WATER := Color("3b7dd8")
const WATER_LIGHT := Color("5b9bf0")
const BUILDING_FLOOR := Color("6b5d4f")
const BRIDGE := Color("8a6a4a")
const PLAZA := Color("9a9a94")
const SAND := Color("d6c49a")
const FENCE := Color("7a5230")
const TREE_DARK := Color("2f6b3a")
const TREE := Color("3f8846")
const LAMP := Color("3a3a40")
const METAL := Color("8a8f98")

const KIND_COLORS := {
	"home": Color("e6d5b8"),
	"shop": Color("e08b6a"),
	"school": Color("d9a05b"),
	"college": Color("c9b06a"),
	"university": Color("b8a76a"),
	"job": Color("9fb3c8"),
	"gym": Color("6fb3a8"),
	"hospital": Color("f2f1ea"),
	"clinic": Color("f6f3ee"),
	"bank": Color("d8cdb4"),
	"bar": Color("8d6fa8"),
	"nightclub": Color("6a4a8a"),
	"casino": Color("c2a04a"),
	"mall": Color("d0c0a8"),
	"office": Color("9aa8b8"),
	"factory": Color("8a8a86"),
	"prison": Color("a8a49a"),
	"police": Color("7a8aa8"),
	"courthouse": Color("c0b8a8"),
	"library": Color("b8a890"),
	"church": Color("c8c0b0"),
	"restaurant": Color("d89a7a"),
	"fast_food": Color("d8b04a"),
	"pawn": Color("a89070"),
	"car_dealer": Color("9ac0c8"),
	"real_estate": Color("b0c0a0"),
	"airport": Color("c8ccd0"),
	"pool": Color("7ac0d8"),
	"motel": Color("d8b8a8"),
	"cemetery": Color("9aa89a"),
	"park": Color("5f9e52"),
}

var tiles: PackedByteArray
var buildings: Array = []
var props: Array = []
var districts: Array = []
var roads: Array = []
var puddles: Array = []
var wet_ground := false
var shaking: Dictionary = {}
var city_seed := 0
var world_size := Vector2(City.WORLD_SIZE, City.WORLD_SIZE)
var minimap_texture: ImageTexture
var build_usec := 0
var home_building: Dictionary = {}
var focus_position := Vector2.ZERO
var night_alpha := 0.0
var factory_closed := false
var _focus_tile := Vector2i(-999, -999)
var _water_clock := 0.0
var _water_frame := 0
var _time := 0.0

func _ready() -> void:
	if buildings.is_empty():
		build()

## Builds the whole map from code. Safe to call from tests.
func build(seed_value: int = 0) -> void:
	var started := Time.get_ticks_usec()
	var data := City.build(seed_value)
	tiles = data["tiles"]
	buildings = data["buildings"]
	props = data["props"]
	districts = data["districts"]
	roads = data["roads"]
	puddles = data.get("puddles", [])
	city_seed = int(data["seed"])
	build_usec = Time.get_ticks_usec() - started
	for building in buildings:
		if str(building["kind"]) == "home":
			home_building = building
			break
	_build_minimap()
	focus_position = start_position()
	queue_redraw()

# ---------------------------------------------------------------- queries

func world_to_tile(world_pos: Vector2) -> Vector2i:
	return Vector2i(floori(world_pos.x / City.TILE), floori(world_pos.y / City.TILE))

func tile_type(tile_pos: Vector2i) -> int:
	if tile_pos.x < 0 or tile_pos.x >= City.SIZE or tile_pos.y < 0 or tile_pos.y >= City.SIZE:
		return City.Tile.BUILDING
	return tiles[tile_pos.y * City.SIZE + tile_pos.x]

func is_solid(world_pos: Vector2) -> bool:
	var kind := tile_type(world_to_tile(world_pos))
	return kind == City.Tile.WATER or kind == City.Tile.BUILDING

func is_water(world_pos: Vector2) -> bool:
	return tile_type(world_to_tile(world_pos)) == City.Tile.WATER

func start_position() -> Vector2:
	if home_building.is_empty():
		return world_size * 0.5
	var door: Vector2i = home_building["door"]
	return Vector2(door.x * City.TILE + City.TILE / 2.0, (door.y + 1) * City.TILE + City.TILE / 2.0)

func door_position(building: Dictionary) -> Vector2:
	if building.is_empty():
		return Vector2.ZERO
	var door: Vector2i = building["door"]
	return Vector2(door.x * City.TILE + City.TILE / 2.0, door.y * City.TILE + City.TILE - 4.0)

func door_front(building: Dictionary) -> Vector2:
	var door: Vector2i = building["door"]
	return Vector2(door.x * City.TILE + City.TILE / 2.0, (door.y + 1) * City.TILE + City.TILE / 2.0)

func nearest_door(world_pos: Vector2, max_distance: float) -> Dictionary:
	var best := {}
	var best_distance := max_distance
	for building in buildings:
		var distance: float = world_pos.distance_to(door_position(building))
		if distance < best_distance:
			best_distance = distance
			best = building
	return best

func nearest_prop(kind: String, world_pos: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_distance := 1.0e20
	for prop in props:
		if str(prop["kind"]) != kind:
			continue
		var tile: Vector2i = prop["tile"]
		var point := Vector2(tile.x * City.TILE + City.TILE / 2.0, tile.y * City.TILE + City.TILE / 2.0)
		var distance := point.distance_squared_to(world_pos)
		if distance < best_distance:
			best_distance = distance
			best = point
	return best

func safe_spot(near: Vector2) -> Vector2:
	var tile := world_to_tile(near)
	for radius in range(0, 14):
		for offset: Vector2i in [Vector2i(0, 0), Vector2i(radius, 0), Vector2i(-radius, 0),
				Vector2i(0, radius), Vector2i(0, -radius)]:
			var probe := tile + offset
			if tile_type(probe) != City.Tile.WATER and tile_type(probe) != City.Tile.BUILDING:
				return Vector2(probe.x * City.TILE + City.TILE / 2.0, probe.y * City.TILE + City.TILE / 2.0)
	return near

func set_wet(value: bool) -> void:
	if wet_ground == value:
		return
	wet_ground = value
	queue_redraw()

func puddle_at(world_pos: Vector2) -> bool:
	var tile := world_to_tile(world_pos)
	for puddle in puddles:
		var point: Vector2i = puddle
		if point == tile:
			return true
	return false

## Low things you can hop over: fences, bushes, benches and bins.
func is_low_obstacle(world_pos: Vector2) -> bool:
	for prop in props:
		var kind := str(prop["kind"])
		if kind != "fence" and kind != "bush" and kind != "bench" and kind != "bin":
			continue
		var point: Vector2i = prop["tile"]
		var center := Vector2(point.x * City.TILE + 16, point.y * City.TILE + 20)
		if center.distance_to(world_pos) < 18.0:
			return true
	return false

## A tall tree branch or a roof edge. Jumping down from here is risky.
func nearest_high_place(world_pos: Vector2) -> Dictionary:
	var best := {}
	var best_distance := 46.0
	for prop in props:
		if str(prop["kind"]) != "tall_tree":
			continue
		var tile: Vector2i = prop["tile"]
		var point := Vector2(tile.x * City.TILE + City.TILE / 2.0, tile.y * City.TILE + City.TILE / 2.0)
		var distance := point.distance_to(world_pos)
		if distance < best_distance:
			best_distance = distance
			best = {"kind": "tree", "point": point}
	return best

func shake_at(world_pos: Vector2) -> void:
	for i in range(props.size()):
		var kind := str(props[i]["kind"])
		if kind != "tree" and kind != "bush" and kind != "tall_tree":
			continue
		var tile: Vector2i = props[i]["tile"]
		var point := Vector2(tile.x * City.TILE + 16, tile.y * City.TILE + 16)
		if point.distance_to(world_pos) < 26.0:
			shaking[i] = 0.45

func _process(delta: float) -> void:
	_time += delta
	_water_clock += delta
	if _water_clock > 0.8:
		_water_clock = 0.0
		_water_frame = 1 - _water_frame
		queue_redraw()
	var tile := world_to_tile(focus_position)
	if tile != _focus_tile:
		_focus_tile = tile
		queue_redraw()
	if shaking.is_empty():
		return
	var keys := shaking.keys()
	for key in keys:
		shaking[key] = float(shaking[key]) - delta
		if float(shaking[key]) <= 0.0:
			shaking.erase(key)
	queue_redraw()

func building_by_kind(kind: String) -> Dictionary:
	for building in buildings:
		if str(building["kind"]) == kind:
			return building
	return {}

func buildings_by_kind(kind: String) -> Array:
	var out: Array = []
	for building in buildings:
		if str(building["kind"]) == kind:
			out.append(building)
	return out

func district_at_world(world_pos: Vector2) -> Dictionary:
	var tile := world_to_tile(world_pos)
	for district in districts:
		var r: Array = district["rect"]
		if tile.x >= int(r[0]) and tile.x < int(r[0]) + int(r[2]) \
				and tile.y >= int(r[1]) and tile.y < int(r[1]) + int(r[3]):
			return district
	return {}

func district_by_id(district_id: String) -> Dictionary:
	for district in districts:
		if str(district["id"]) == district_id:
			return district
	return {}

func is_open_now(building: Dictionary, hour_value: int) -> bool:
	if building.is_empty():
		return true
	return _open_range(int(building["open"]), int(building["close"]), hour_value)

static func _open_range(open_hour: int, close_hour: int, hour_value: int) -> bool:
	if open_hour == close_hour:
		return true
	if open_hour < close_hour:
		return hour_value >= open_hour and hour_value < close_hour
	return hour_value >= open_hour or hour_value < close_hour

# ---------------------------------------------------------------- paths

## Breadth first path on the walkable tiles. Returns world points.
func find_path(from_pos: Vector2, to_pos: Vector2) -> Array:
	var start_tile := world_to_tile(from_pos)
	var goal_tile := world_to_tile(to_pos)
	if start_tile == goal_tile:
		return [to_pos]
	var start_index := start_tile.y * City.SIZE + start_tile.x
	var goal_index := goal_tile.y * City.SIZE + goal_tile.x
	var came := {start_index: -1}
	var queue: Array[int] = [start_index]
	var head := 0
	var found := false
	while head < queue.size():
		var index: int = queue[head]
		head += 1
		if index == goal_index:
			found = true
			break
		var x := index % City.SIZE
		var y := index / City.SIZE
		for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + offset.x
			var ny: int = y + offset.y
			if nx < 0 or nx >= City.SIZE or ny < 0 or ny >= City.SIZE:
				continue
			var nindex := ny * City.SIZE + nx
			if came.has(nindex):
				continue
			var kind := tiles[nindex]
			if kind == City.Tile.BUILDING or kind == City.Tile.WATER:
				continue
			came[nindex] = index
			queue.append(nindex)
	if not found:
		return []
	var points: Array = []
	var current := goal_index
	while current != -1:
		var cx := current % City.SIZE
		var cy := current / City.SIZE
		points.append(Vector2(cx * City.TILE + City.TILE / 2.0, cy * City.TILE + City.TILE / 2.0))
		current = int(came[current])
	points.reverse()
	return _simplify(points)

static func _simplify(points: Array) -> Array:
	if points.size() <= 2:
		return points
	var out: Array = [points[0]]
	for i in range(1, points.size() - 1):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var c: Vector2 = points[i + 1]
		var dir1 := (b - a).normalized()
		var dir2 := (c - b).normalized()
		if not dir1.is_equal_approx(dir2):
			out.append(b)
	out.append(points[points.size() - 1])
	return out

# ---------------------------------------------------------------- minimap

func _build_minimap() -> void:
	var image := Image.create(City.SIZE, City.SIZE, false, Image.FORMAT_RGB8)
	for y in range(City.SIZE):
		for x in range(City.SIZE):
			image.set_pixel(x, y, _tile_color(tiles[y * City.SIZE + x]))
	minimap_texture = ImageTexture.create_from_image(image)

func _tile_color(kind: int) -> Color:
	match kind:
		City.Tile.ROAD:
			return ROAD
		City.Tile.PAVE:
			return PAVE
		City.Tile.WATER:
			return WATER
		City.Tile.BUILDING:
			return Color("8a7a68")
		City.Tile.BRIDGE:
			return BRIDGE
		City.Tile.PLAZA:
			return PLAZA
		City.Tile.SAND:
			return SAND
		_:
			return GRASS_DARK

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	_draw_ground()
	_draw_road_marks()
	_draw_puddles()
	_draw_buildings()
	_draw_props()

func _draw_puddles() -> void:
	if not wet_ground:
		return
	for puddle in puddles:
		var tile: Vector2i = puddle
		var center := Vector2(tile.x * City.TILE + 16, tile.y * City.TILE + 18)
		draw_circle(center, 11.0, Color(0.35, 0.55, 0.75, 0.45))
		draw_circle(center + Vector2(-3, -2), 5.0, Color(0.65, 0.8, 0.95, 0.35))

## Real tiles from the PNG atlas, only around the camera, so a 120x120 city
## costs a few hundred draws and almost no extra memory.
func _draw_ground() -> void:
	var center := world_to_tile(focus_position)
	var left := clampi(center.x - 14, 0, City.SIZE - 1)
	var right := clampi(center.x + 14, 0, City.SIZE - 1)
	var top := clampi(center.y - 9, 0, City.SIZE - 1)
	var bottom := clampi(center.y + 9, 0, City.SIZE - 1)
	for y in range(top, bottom + 1):
		for x in range(left, right + 1):
			var kind := tiles[y * City.SIZE + x]
			var index := _tile_index(kind, x, y)
			var region: Rect2 = Art.tile_region(index)
			draw_texture_rect_region(Art.TILESET, Rect2(x * 32, y * 32, 32, 32), region)

## The art for one map tile, with three grass and pavement variants.
func _tile_index(kind: int, x: int, y: int) -> int:
	var variant := (x * 7 + y * 13 + city_seed) % 3
	match kind:
		City.Tile.ROAD:
			return Art.TILE["lane"] if (x + y) % 9 == 0 else Art.TILE["road"]
		City.Tile.PAVE:
			return Art.TILE["pave1"] + variant
		City.Tile.WATER:
			return Art.TILE["water1"] + _water_frame
		City.Tile.BUILDING:
			return Art.TILE["brick"]
		City.Tile.SAND:
			return Art.TILE["sand"]
		City.Tile.BRIDGE:
			return Art.TILE["dirt"]
		City.Tile.PLAZA:
			return Art.TILE["pave2"]
		_:
			return Art.TILE["grass1"] + variant

func _draw_road_marks() -> void:
	for value in roads:
		var line: int = int(value)
		var py := line * City.TILE + City.TILE + 2
		for x in range(0, City.SIZE, 2):
			draw_rect(Rect2(x * City.TILE + 6, py, City.TILE - 12, 3), ROAD_LINE)
		var px := line * City.TILE + City.TILE + 2
		for y in range(0, City.SIZE, 2):
			draw_rect(Rect2(px, y * City.TILE + 6, 3, City.TILE - 12), ROAD_LINE)
	# Pavement joints along the road edges.
	for value in roads:
		var line: int = int(value)
		for x in range(0, City.SIZE):
			draw_rect(Rect2(x * City.TILE, (line - 1) * City.TILE, City.TILE, 2), PAVE_LINE)

func _draw_buildings() -> void:
	for building in buildings:
		_draw_building(building)

func _draw_building(building: Dictionary) -> void:
	var rect: Rect2i = building["rect"]
	var px := Rect2(rect.position.x * City.TILE, rect.position.y * City.TILE,
			rect.size.x * City.TILE, rect.size.y * City.TILE)
	draw_rect(Rect2(px.position + Vector2(6, 8), px.size), Color(0, 0, 0, 0.22))
	var style := Art.building_style(str(building["kind"]))
	draw_texture_rect(Art.BUILDINGS[style], px, false)
	# A swaying flag on some buildings.
	if (int(rect.position.x) + int(rect.position.y)) % 3 == 0:
		var sway := sin(_time * 2.4 + float(rect.position.x)) * 2.0
		draw_texture_rect(Art.FLAG, Rect2(px.position + Vector2(12 + sway, 2), Vector2(16, 16)), false)
	# The sign board carries the name in clear letters.
	var font := ThemeDB.fallback_font
	var board := Rect2(Vector2(px.position.x + px.size.x * 0.5 - 56, px.position.y + 6), Vector2(112, 16))
	draw_texture_rect(Art.SIGN_BOARD, board, false)
	draw_string(font, Vector2(board.position.x, board.position.y + 13), str(building["name"]),
			HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 13, Color("2a2320"))
	if factory_closed and str(building["kind"]) == "factory":
		var board2 := Rect2(Vector2(px.position.x + px.size.x * 0.5 - 34, px.position.y + 28), Vector2(68, 18))
		draw_rect(board2, Color("2a2320"))
		draw_rect(board2.grow(-2), Color("c85448"))
		draw_string(ThemeDB.fallback_font, Vector2(board2.position.x, board2.position.y + 14), "CLOSED",
			HORIZONTAL_ALIGNMENT_CENTER, board2.size.x, 13, Color("f2e4c4"))
	if night_alpha > 0.1:
		var door: Vector2i = building["door"]
		var glow := 0.22 * night_alpha
		draw_texture_rect(Art.LAMP_GLOW, Rect2(door.x * 32 - 20, door.y * 32 - 30, 72, 72),
			false, Color(1, 1, 1, glow))

func _draw_props() -> void:
	for i in range(props.size()):
		var prop: Dictionary = props[i]
		var tile: Vector2i = prop["tile"]
		var pos := Vector2(tile.x * City.TILE, tile.y * City.TILE)
		var shake := Vector2.ZERO
		if shaking.has(i):
			shake = Vector2(sin(float(shaking[i]) * 55.0) * 3.0, 0.0)
		var kind := str(prop["kind"])
		if kind == "fence":
			draw_texture_rect_region(Art.TILESET, Rect2(pos, Vector2(32, 32)), Art.tile_region(Art.TILE["fence"]))
			continue
		if kind == "busstop":
			draw_rect(Rect2(pos + Vector2(6, 8), Vector2(4, 22)), METAL)
			draw_rect(Rect2(pos + Vector2(6, 6), Vector2(22, 5)), Color("3a6a9a"))
			draw_rect(Rect2(pos + Vector2(9, 14), Vector2(16, 10)), Color("9ac0e0"))
			continue
		if kind == "parked_car":
			draw_texture_rect(Art.CARS[(i * 5) % Art.CARS.size()], Rect2(pos + Vector2(0, 2), Vector2(32, 20)), false)
			continue
		var texture: Texture2D = Art.PROPS.get(kind, null)
		if texture == null:
			continue
	# A soft shadow under trees and street things.
		if kind in ["tree", "tall_tree", "bench", "bin", "lamp", "bush"]:
			draw_circle(pos + Vector2(16, 27), 9.0, Color(0, 0, 0, 0.18))
		var size := texture.get_size()
		var at := pos + Vector2(16 - size.x * 0.5, 32 - size.y)
		if kind in ["tree", "tall_tree"]:
			at.y += 4
		draw_texture(texture, at + shake)
		if kind == "lamp" and night_alpha > 0.05:
			draw_texture_rect(Art.LAMP_GLOW, Rect2(pos + Vector2(-16, -24), Vector2(64, 64)),
				false, Color(1, 1, 1, 0.55 * night_alpha))
