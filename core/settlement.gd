extends RefCounted
## One settlement and its economy. Runs without graphics: the game calls build() and
## advance_day(), everything else is read from here.

const Calendar := preload("res://core/calendar.gd")
const Flow := preload("res://core/flow.gd")
const Placement := preload("res://core/placement.gd")
const Stores := preload("res://core/stores.gd")
const TileGrid := preload("res://core/tile_grid.gd")

## Refusals in addition to those of Placement.
const NO_FAMILY := "no_family"
const COST := "cost"

## Troubles that make families leave.
const HOMELESS := "homeless"
const COLD := "cold"
const HUNGER := "hunger"
const TROUBLES: Array[String] = [HOMELESS, COLD, HUNGER]

## Kinds of events returned by advance_day().
const EVENT_SEASON := "season"
const EVENT_HARVEST := "harvest"
const EVENT_WARNING := "warning"
const EVENT_FAMILY_LEFT := "family_left"

var calendar: Calendar
var stores: Stores
var grid: TileGrid
var families: int
## Records with "type", "area", "yield_share" and "sown", in the order they were built.
var buildings: Array[Dictionary] = []
## Troubles that occurred on the last day.
var troubles_today: Array[String] = []

var _definitions: Dictionary
var _rules: Dictionary
var _flows := {}
## Per trouble: did it occur since the last check, and in how many checks in a row.
var _trouble_seen := {}
var _trouble_checks := {}


func _init(new_calendar: Calendar, new_grid: TileGrid, definitions: Dictionary, rules: Dictionary) -> void:
	calendar = new_calendar
	grid = new_grid
	_definitions = definitions
	_rules = rules
	stores = Stores.new(rules.base_storage)


# --- Building ---

## Returns Placement.OK or the first reason why this cannot be built here now.
func check_build(type: String, position: Vector2i) -> String:
	var definition: Dictionary = _definitions[type]
	var reason := Placement.check_site(grid, buildings, definition, position)
	if reason != Placement.OK:
		return reason
	if definition.workers > free_families():
		return NO_FAMILY
	return Placement.OK if stores.can_pay(definition.cost) else COST


func build(type: String, position: Vector2i) -> String:
	var reason := check_build(type, position)
	if reason == Placement.OK:
		stores.pay(_definitions[type].cost)
		add_building(type, position)
	return reason


## How well a building would work at this place, from 0 to 1.
func yield_share_at(type: String, position: Vector2i) -> float:
	return Placement.yield_share(grid, _definitions[type], position)


## Adds a building without checks and cost, for the start of a game.
func add_building(type: String, position: Vector2i) -> void:
	var definition: Dictionary = _definitions[type]
	buildings.append({
		"type": type,
		"area": Placement.area_of(definition, position),
		"yield_share": yield_share_at(type, position),
		"sown": is_sowing_time() and not definition.harvest.is_empty(),
	})
	stores.capacity += definition.storage


## Gives back half of the cost, rounded down. What no longer fits into the stores stays there.
func demolish(building: Dictionary) -> void:
	var definition: Dictionary = _definitions[building.type]
	buildings.erase(building)
	stores.capacity -= definition.storage
	var back := refund(building.type)
	for resource: String in back:
		stores.add(resource, back[resource])


func refund(type: String) -> Dictionary:
	var back := {}
	for resource: String in _definitions[type].cost:
		@warning_ignore("integer_division")
		back[resource] = _definitions[type].cost[resource] / 2
	return back


## The building on this tile, or an empty record.
func building_at(tile: Vector2i) -> Dictionary:
	for building in buildings:
		if building.area.has_point(tile):
			return building
	return {}


## Fields built in spring are sown at once, later ones have to wait for the next spring.
func is_sowing_time() -> bool:
	return calendar.season == Calendar.SPRING


# --- Families ---

func housing() -> int:
	return _sum_of("housing")


func homeless_families() -> int:
	return maxi(0, families - housing())


func free_families() -> int:
	return maxi(0, families - _sum_of("workers"))


## Buildings that have their workers. If families are missing, the newest stand still.
func working_buildings() -> Array[Dictionary]:
	var working: Array[Dictionary] = []
	var left := families
	for building in buildings:
		var workers: int = _definitions[building.type].workers
		if workers > 0 and workers <= left:
			left -= workers
			working.append(building)
	return working


# --- Time ---

## Runs one day and returns what happened, as records with a "kind".
func advance_day() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_produce()
	if calendar.season == Calendar.SUMMER and calendar.day_of_season == _rules.harvest_day:
		events.append(_harvest())
	_eat_and_heat()
	if (calendar.elapsed_days + 1) % _rules.trouble_check_days == 0:
		_check_troubles(events)
	calendar.advance_day()
	if calendar.day_of_season == 1:
		events.append({ "kind": EVENT_SEASON, "season": calendar.season })
		if is_sowing_time():
			for building in buildings:
				building.sown = not _definitions[building.type].harvest.is_empty()
	return events


## Looks one year ahead, as if nothing more was built and all families stayed.
## Otherwise a hunger in autumn would hide that homes are missing in winter. Returns the
## first day of each coming trouble as { trouble: { "season", "day" } }.
func forecast() -> Dictionary:
	var future := copy()
	var first_days := {}
	for i in calendar.days_per_season * Calendar.SEASONS.size():
		var today := { "season": future.calendar.season, "day": future.calendar.day_of_season }
		future.advance_day()
		future.families = families
		for trouble: String in future.troubles_today:
			if not first_days.has(trouble):
				first_days[trouble] = today
	return first_days


func copy() -> RefCounted:
	var other: RefCounted = get_script().new(calendar.copy(), grid, _definitions, _rules)
	other.stores = stores.copy()
	other.families = families
	other.buildings = buildings.duplicate(true)
	for id: String in _flows:
		other._flows[id] = _flows[id].copy()
	other._trouble_seen = _trouble_seen.duplicate()
	other._trouble_checks = _trouble_checks.duplicate()
	return other


func _produce() -> void:
	var per_season := {}
	for building in working_buildings():
		var produces: Dictionary = _definitions[building.type].produces
		for resource: String in produces:
			per_season[resource] = per_season.get(resource, 0) + roundi(produces[resource] * building.yield_share)
	for resource: String in per_season:
		stores.add(resource, _flow("make " + resource, per_season[resource]))


func _harvest() -> Dictionary:
	var event := { "kind": EVENT_HARVEST, "stored": {}, "spoiled": {} }
	var harvested := {}
	for building in working_buildings():
		if building.sown:
			var harvest: Dictionary = _definitions[building.type].harvest
			for resource: String in harvest:
				harvested[resource] = harvested.get(resource, 0) + harvest[resource]
	for building in buildings:
		building.sown = false
	for resource: String in harvested:
		event.stored[resource] = stores.add(resource, harvested[resource])
		event.spoiled[resource] = harvested[resource] - event.stored[resource]
	return event


func _eat_and_heat() -> void:
	troubles_today.clear()
	if not _use(_rules.food, _flow(HUNGER, families * _rules.food_per_family)):
		troubles_today.append(HUNGER)
	if calendar.season == Calendar.WINTER:
		var homes := families - homeless_families()
		if not _use(_rules.fuel, _flow(COLD, homes * _rules.fuel_per_home)):
			troubles_today.append(COLD)
		if homeless_families() > 0:
			troubles_today.append(HOMELESS)
	for trouble in troubles_today:
		_trouble_seen[trouble] = true


## The first check with a trouble only warns. Each further one in a row costs a family.
func _check_troubles(events: Array[Dictionary]) -> void:
	for trouble in TROUBLES:
		if not _trouble_seen.get(trouble, false):
			_trouble_checks[trouble] = 0
			continue
		_trouble_seen[trouble] = false
		_trouble_checks[trouble] = _trouble_checks.get(trouble, 0) + 1
		if _trouble_checks[trouble] == 1:
			events.append({ "kind": EVENT_WARNING, "trouble": trouble })
		elif families > 0:
			families -= 1
			events.append({ "kind": EVENT_FAMILY_LEFT, "trouble": trouble })


func _use(resource: String, count: int) -> bool:
	return stores.take(resource, count) == count


func _flow(id: String, per_season: int) -> int:
	if not _flows.has(id):
		_flows[id] = Flow.new()
	return _flows[id].next_day(per_season, calendar.days_per_season)


func _sum_of(field: String) -> int:
	var sum := 0
	for building in buildings:
		sum += _definitions[building.type][field]
	return sum
