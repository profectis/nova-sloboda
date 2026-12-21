extends RefCounted
## What people do all day: they walk to work, visit each other and go home in the evening.
## New families come along the road with an ox cart, families who give up leave the same way.
## Only for show: this reads the settlement but never changes it, and none of it is saved.

const Calendar := preload("res://core/calendar.gd")
const Daylight := preload("res://game/world/daylight.gd")
const Settlement := preload("res://core/settlement.gd")
const Villager := preload("res://game/world/villager.gd")
const Walker := preload("res://game/world/walker.gd")

const TILE := 16
const START_PHASE := 0.08
const CART_SPEED := 11.0
const UNLOADING := 8.0 ## Seconds a cart stays at the new home
## Where people go in and out, in pixels from the corner. Others: the middle of the lower edge.
const DOORS := { "khata": Vector2(20, 30), "woodcutter": Vector2(12, 30), "church": Vector2(24, 47) }
## How hard it is to walk there. Nothing is impossible, so nobody can ever be locked in.
const EFFORT := { "road": 1.0, "meadow": 1.6, "forest": 4.0, "water": 30.0 }
const EFFORT_OPEN_BUILDING := 3.0
const EFFORT_BUILDING := 60.0

var people: Array[Villager] = []
var carts: Array[Walker] = []
var oxen: Array[Vector2i] = [] ## Tiles where oxen graze
var phase := START_PHASE ## Of the day, 0 is sunrise
var time := 0.0 ## Seconds since the start, stands still while the game is paused

var _settlement: Settlement
var _definitions: Dictionary
var _camp: Vector2i
var _seconds_per_cycle: float
var _families := 0
var _homes: Array[Dictionary] = []
var _road_ends: Array[Vector2i] = []
var _ways := AStarGrid2D.new()
var _known_buildings := -1
var _random := RandomNumberGenerator.new()


## Everybody starts at home.
func _init(settlement: Settlement, definitions: Dictionary, camp: Vector2i, seconds_per_cycle: float) -> void:
	_settlement = settlement
	_definitions = definitions
	_camp = camp
	_seconds_per_cycle = seconds_per_cycle
	_random.seed = 1658
	var size := settlement.grid.size
	for y in size.y:
		for x in size.x:
			var at_edge := x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1
			if at_edge and settlement.grid.terrain_at(Vector2i(x, y)) == "road":
				_road_ends.append(Vector2i(x, y))
	if _road_ends.is_empty():
		_road_ends.append(Vector2i(0, camp.y))
	_ways.region = Rect2i(Vector2i.ZERO, size)
	_look_at_buildings()
	while _families < settlement.families:
		for person in _add_family():
			person.position = _home_of(person)
			person.wait = _random.randf_range(0.0, 5.0)
	_share_work()


## Call this after every change of the settlement.
func update() -> void:
	var has_changed := _look_at_buildings()
	var newcomers := 0
	while _families < _settlement.families:
		_arrive(_add_family(), newcomers * 5.0)
		newcomers += 1
	while _families > _settlement.families:
		_send_last_family_away()
	_share_work()
	if has_changed:
		for person in people:
			if person.errand == Villager.HOME and (person.path.is_empty() or person.wait <= 0.0):
				_send(person, Villager.HOME, _home_of(person))
			elif person.errand != Villager.ROAD:
				person.path.clear()
				person.wait = 0.0


func advance(delta: float) -> void:
	time += delta
	phase = fposmod(phase + delta / _seconds_per_cycle, 1.0)
	for person in people.duplicate():
		var is_late: bool = person.errand in [Villager.WORK, Villager.VISIT] and _is_home_time(person)
		if is_late:
			_send(person, Villager.HOME, _home_of(person))
		elif person.step(delta):
			_choose_errand(person)
	for cart in carts.duplicate():
		if cart.step(delta):
			if cart.is_chumak and cart.position != _middle_of(_road_ends[0]):
				carts.erase(cart) # Back in the yard
			elif cart.position == _middle_of(_road_ends[0]):
				carts.erase(cart)
			else:
				cart.path = _path(cart.position, _middle_of(_road_ends[0]))
				cart.wait = UNLOADING


## The caravan leaves the yard, or comes back to it.
func move_valka(count: int, is_leaving: bool) -> void:
	var yard := _middle_of(_road_ends[0]) + Vector2.LEFT * 2
	for building in _settlement.buildings:
		if building.type == "chumak_yard":
			yard = _door(building)
	var road := _middle_of(_road_ends[0])
	for i in count:
		var cart := Walker.new()
		cart.is_chumak = true
		cart.speed = CART_SPEED
		cart.position = yard if is_leaving else road + Vector2.LEFT
		cart.path = _path(cart.position, road if is_leaving else yard)
		cart.wait = i * 3.0
		carts.append(cart)


func season() -> String:
	return _settlement.calendar.season


## The khaty people live in.
func lived_in() -> Array[Dictionary]:
	return _homes.slice(0, _families)


func _choose_errand(person: Villager) -> void:
	if person.errand == Villager.ROAD:
		people.erase(person)
	elif _is_home_time(person):
		if person.errand != Villager.HOME:
			_send(person, Villager.HOME, _home_of(person))
		else:
			person.wait = 0.5
	elif person.is_worker and not person.workplace.is_empty():
		_send(person, Villager.WORK, _work_spot(person.workplace))
	elif person.errand != Villager.HOME and _random.randf() < (0.8 if season() == Calendar.WINTER else 0.4):
		_send(person, Villager.HOME, _home_of(person))
		person.wait = _random.randf_range(2.0, 4.0)
	else:
		_send(person, Villager.VISIT, _visit_spot(person))
		person.wait = _random.randf_range(3.0, 9.0) * (2.0 if season() == Calendar.WINTER else 1.0)


func _is_home_time(person: Villager) -> bool:
	var evening := Daylight.day_share(season()) - 0.12
	return phase < 0.02 + person.delay or phase > evening + person.delay


## The person sets off once a remaining wait is over.
func _send(person: Villager, errand: String, goal: Vector2) -> void:
	person.wait = 0.0
	person.is_setting_off = person.errand == Villager.HOME and errand != Villager.HOME and person.path.is_empty()
	if errand == Villager.WORK and person.is_working():
		person.wait = _random.randf_range(3.0, 7.0) # Works here for a while, then a few steps further
	person.errand = errand
	person.path = _path(person.position, goal)


## Also notes whether there is a khata to go into.
func _home_of(person: Villager) -> Vector2:
	person.has_roof = person.family < _homes.size()
	if person.has_roof:
		return _door(_homes[person.family])
	var place := (person.family - _homes.size()) * 2 + int(person.is_worker) # Around the fire
	var side := -1 if place % 2 == 0 else 1
	@warning_ignore("integer_division")
	return Vector2(_camp * TILE) + Vector2(8 + side * (8 + place / 2 % 4 * 5), 14 + place / 2 % 3 * 2 + place / 8 * 6)


func _work_spot(building: Dictionary) -> Vector2:
	var definition: Dictionary = _definitions[building.type]
	if not _is_open(building.type) and definition.near_terrain.is_empty():
		return _door(building) + Vector2(_random.randi_range(-9, 9), _random.randi_range(1, 4))
	if definition.near_terrain.is_empty():
		return _spot_in(Rect2(building.area.position * TILE, building.area.size * TILE).grow_individual(-4, -10, -4, -3))
	var area: Rect2i = building.area.grow(definition.near_radius)
	var tiles: Array[Vector2i] = []
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if _settlement.grid.terrain_at(Vector2i(x, y)) == definition.near_terrain:
				tiles.append(Vector2i(x, y))
	if tiles.is_empty() or _random.randf() < 0.25:
		return _door(building)
	return Vector2(tiles[_random.randi_range(0, tiles.size() - 1)] * TILE) + Vector2(3, 15) # Beside the trunk


func _visit_spot(person: Villager) -> Vector2:
	var places := _settlement.buildings.filter(func(building: Dictionary) -> bool:
		return not _is_open(building.type) and _definitions[building.type].defence == 0 and _homes.find(building) != person.family)
	if places.is_empty():
		return _spot_in(Rect2(_camp * TILE, Vector2.ONE * TILE).grow(TILE))
	var place: Dictionary = places[_random.randi_range(0, places.size() - 1)]
	return _door(place) + Vector2(_random.randi_range(-7, 7), _random.randi_range(1, 5))


func _spot_in(area: Rect2) -> Vector2:
	return Vector2(_random.randi_range(int(area.position.x), int(area.end.x)),
			_random.randi_range(int(area.position.y), int(area.end.y)))


func _door(building: Dictionary) -> Vector2:
	var middle := Vector2(building.area.size.x * TILE / 2.0, building.area.size.y * TILE - 2)
	return Vector2(building.area.position * TILE) + DOORS.get(building.type, middle)


## Fields can be walked on, other buildings only entered.
func _is_open(type: String) -> bool:
	return not _definitions[type].harvest.is_empty()


# --- Families ---

func _add_family() -> Array[Villager]:
	var family: Array[Villager] = []
	for is_worker: bool in [true, false]:
		var person := Villager.new()
		person.family = _families
		person.is_worker = is_worker
		person.delay = _random.randf_range(0.0, 0.06)
		family.append(person)
	people.append_array(family)
	_families += 1
	return family


func _arrive(family: Array[Villager], wait: float) -> void:
	var start := _middle_of(_road_ends[0])
	var cart := Walker.new()
	cart.speed = CART_SPEED
	cart.position = start + Vector2.LEFT # Not where carts disappear
	cart.path = _path(start, _home_of(family[0]) + Vector2(-20, 8))
	cart.wait = wait
	carts.append(cart)
	for person in family:
		person.position = start + Vector2(4, 6 if person.is_worker else -5)
		person.speed = CART_SPEED
		_send(person, Villager.HOME, _home_of(person))
		person.wait = wait


func _send_last_family_away() -> void:
	_families -= 1
	for person in people:
		if person.family == _families and person.errand != Villager.ROAD:
			_send(person, Villager.ROAD, _middle_of(_road_ends[0]))


## The nearest family without work takes each workplace.
func _share_work() -> void:
	var free: Array[Villager] = []
	for person in people:
		person.workplace = {}
		if person.is_worker and person.errand != Villager.ROAD:
			free.append(person)
	for building in _settlement.working_buildings():
		if free.is_empty():
			return
		if season() == Calendar.WINTER and _is_open(building.type):
			continue # Nothing to do on the fields
		var nearest := free[0]
		for person in free:
			if _home_of(person).distance_squared_to(_door(building)) < _home_of(nearest).distance_squared_to(_door(building)):
				nearest = person
		nearest.workplace = building
		free.erase(nearest)


# --- Ways ---

## Returns whether anything was built or demolished since the last time.
func _look_at_buildings() -> bool:
	var areas := _settlement.buildings.map(func(building: Dictionary) -> Rect2i: return building.area)
	if hash(areas) == _known_buildings:
		return false
	_known_buildings = hash(areas)
	_homes = _settlement.buildings.filter(func(building: Dictionary) -> bool: return _definitions[building.type].housing > 0)
	_ways.update()
	var grid := _settlement.grid
	for y in grid.size.y:
		for x in grid.size.x:
			_ways.set_point_weight_scale(Vector2i(x, y), EFFORT.get(grid.terrain_at(Vector2i(x, y)), 2.0))
	for building in _settlement.buildings:
		_ways.fill_weight_scale_region(building.area, EFFORT_OPEN_BUILDING if _is_open(building.type) else EFFORT_BUILDING)
	_find_pasture()
	return true


## A few quiet meadow tiles not far from the camp, always the same ones as long as they are free.
func _find_pasture() -> void:
	var tiles: Array[Vector2i] = []
	for y in range(_camp.y - 8, _camp.y + 9):
		for x in range(_camp.x - 13, _camp.x + 12):
			var clearing := Rect2i(x - 1, y - 1, 3, 3)
			if clearing.has_point(_camp) or _settlement.grid.count_near(Rect2i(x, y, 1, 1), "meadow", 1) < 8:
				continue
			if not _settlement.buildings.any(func(building: Dictionary) -> bool: return building.area.intersects(clearing)):
				tiles.append(Vector2i(x, y))
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return hash(a) < hash(b))
	oxen = tiles.slice(0, 4)


func _path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array()
	for tile in _ways.get_id_path(_way_in(from), _way_in(to)):
		path.append(_middle_of(tile))
	path.remove_at(0)
	if not path.is_empty():
		path.remove_at(path.size() - 1)
	path.append(to)
	return path


## The tile below a door, or the tile itself in the open.
func _way_in(at: Vector2) -> Vector2i:
	var size := _settlement.grid.size
	var tile := Vector2i((at / TILE).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	if _ways.get_point_weight_scale(tile) == EFFORT_BUILDING and tile.y < size.y - 1:
		tile.y += 1
	return tile


func _middle_of(tile: Vector2i) -> Vector2:
	return Vector2(tile * TILE) + Vector2(8, 11)
