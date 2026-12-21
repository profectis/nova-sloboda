extends RefCounted
## One settlement and its economy. Runs without graphics: the game calls build() and
## advance_day(), everything else is read from here.

const Calendar := preload("res://core/calendar.gd")
const Contentment := preload("res://core/contentment.gd")
const Flow := preload("res://core/flow.gd")
const Placement := preload("res://core/placement.gd")
const Stores := preload("res://core/stores.gd")
const TileGrid := preload("res://core/tile_grid.gd")
const DataReader := preload("res://core/data_reader.gd")

## The content of to_save(). Everything else follows from it.
const SAVE_SCHEMA := {
	"elapsed_days": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"families": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"contentment": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"free_until_year": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"stock": { "type": DataReader.AMOUNTS },
	"buildings": { "type": DataReader.RECORDS, "schema": {
		"type": { "type": DataReader.TEXT },
		"x": { "type": DataReader.WHOLE_NUMBER },
		"y": { "type": DataReader.WHOLE_NUMBER },
		"sown": { "type": DataReader.FLAG },
	} },
	"flows": { "type": DataReader.AMOUNTS },
	"trouble_checks": { "type": DataReader.AMOUNTS },
	"trouble_seen": { "type": DataReader.TEXTS },
	"troubles_today": { "type": DataReader.TEXTS },
	"moods": { "type": DataReader.RECORDS, "default": [], "schema": {
		"points": { "type": DataReader.WHOLE_NUMBER },
		"days": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	} },
	"permits": { "type": DataReader.TEXTS, "default": [] },
}

## Refusals in addition to those of Placement.
const NO_FAMILY := "no_family"
const COST := "cost"
const LIMIT := "limit"
const PERMIT := "permit"

## What bonus_percent can change.
const BONUS_COST := "cost"
const BONUS_DEFENCE := "defence"
const BONUS_DUES := "dues"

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
const EVENT_ARRIVED := "arrived"
const EVENT_DUES := "dues"
const EVENT_FREEDOM_OVER := "freedom_over"

var calendar: Calendar
var stores: Stores
var grid: TileGrid
var families: int
## From 0 to 100. Moves by one point per day.
var contentment: int
## Until the end of the year before, the settlement pays no dues.
var free_until_year: int
## Records with "type", "area", "yield_share" and "sown", in the order they were built.
var buildings: Array[Dictionary] = []
## Troubles that occurred on the last day.
var troubles_today: Array[String] = []
## Passing joys and worries: records with "points" of contentment and the "days" they still last.
var moods: Array[Dictionary] = []
## Buildings with a "permit" can only be built once it is in here.
var permits: Array[String] = []
## Changes in percent from outside, such as { BONUS_COST: -25 }. Not saved.
var bonus_percent := {}

var _definitions: Dictionary
var _rules: Dictionary
var _flows := {}
## Per trouble: did it occur since the last check, and in how many checks in a row.
var _trouble_seen := {}
var _trouble_checks := {}


## `rules` needs the content of economy.json, `contentment` with its own rules and
## `unlimited`, the resources that need no storage.
func _init(new_calendar: Calendar, new_grid: TileGrid, definitions: Dictionary, rules: Dictionary) -> void:
	calendar = new_calendar
	grid = new_grid
	_definitions = definitions
	_rules = rules
	stores = Stores.new(rules.base_storage, rules.unlimited)
	contentment = rules.contentment.start


# --- Building ---

## Returns Placement.OK or the first reason why this cannot be built here now.
func check_build(type: String, position: Vector2i) -> String:
	var definition: Dictionary = _definitions[type]
	if not is_permitted(type):
		return PERMIT
	if definition.limit > 0 and count_of(type) >= definition.limit:
		return LIMIT
	var reason := Placement.check_site(grid, buildings, definition, position)
	if reason != Placement.OK:
		return reason
	if definition.workers > free_families():
		return NO_FAMILY
	return Placement.OK if stores.can_pay(cost_of(type)) else COST


func build(type: String, position: Vector2i) -> String:
	var reason := check_build(type, position)
	if reason == Placement.OK:
		stores.pay(cost_of(type))
		add_building(type, position)
	return reason


func is_permitted(type: String) -> bool:
	return _definitions[type].permit.is_empty() or _definitions[type].permit in permits


## The cost with the current bonus, rounded up.
func cost_of(type: String) -> Dictionary:
	var cost := {}
	for resource: String in _definitions[type].cost:
		cost[resource] = ceili(_with_bonus(_definitions[type].cost[resource], BONUS_COST))
	return cost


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
	remove(building)
	var back := refund(building.type)
	for resource: String in back:
		stores.add(resource, back[resource])


## Takes a building away without giving anything back.
func remove(building: Dictionary) -> void:
	buildings.erase(building)
	stores.capacity -= _definitions[building.type].storage


func refund(type: String) -> Dictionary:
	var back := {}
	for resource: String in _definitions[type].cost:
		@warning_ignore("integer_division")
		back[resource] = _definitions[type].cost[resource] / 2
	return back


func count_of(type: String) -> int:
	var count := 0
	for building in buildings:
		if building.type == type:
			count += 1
	return count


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


func free_homes() -> int:
	return maxi(0, housing() - families)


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


# --- Contentment and freedom ---

## The points of each need, see Contentment.
func contentment_points() -> Dictionary:
	var points := Contentment.points({
		Contentment.HOME: homeless_families() == 0,
		Contentment.FOOD: not _is_troubled(HUNGER),
		Contentment.WARMTH: not _is_troubled(COLD),
		Contentment.COMMUNITY: _sum_of("community") > 0,
		Contentment.FREEDOM: is_free(),
	}, families, _rules.contentment)
	points[Contentment.MOOD] = 0
	for mood in moods:
		points[Contentment.MOOD] += mood.points
	return points


func contentment_target() -> int:
	return Contentment.target(contentment_points(), _rules.contentment)


## Something that pleases or worries the families for some days.
func add_mood(points: int, days: int) -> void:
	if points != 0:
		moods.append({ "points": points, "days": days })


## How many families would come at the start of a season if there were homes for them.
## Nobody moves to a place where people are hungry or cold.
func willing_newcomers() -> int:
	if contentment < _rules.contentment_for_newcomers or _is_troubled(HUNGER) or _is_troubled(COLD):
		return 0
	var most: int = _rules.newcomers_in_freedom if is_free() else _rules.newcomers_with_dues
	return most if contentment >= _rules.contentment_for_all_newcomers else mini(1, most)


func is_free() -> bool:
	return calendar.year < free_until_year


## Ends the freedom from dues for good.
func end_freedom() -> void:
	free_until_year = mini(free_until_year, calendar.year)


func yearly_dues() -> int:
	return roundi(_with_bonus(families * _rules.dues_per_family, BONUS_DUES))


# --- Protection ---

## Buildings that protect the settlement, and the families who help to defend it.
func defence() -> int:
	@warning_ignore("integer_division")
	var militia: int = families / _rules.families_per_defender
	return roundi(_with_bonus(_sum_of("defence") + militia, BONUS_DEFENCE))


## Takes a share of all goods that lie in the stores and returns them.
func lose_share(percent: int) -> Dictionary:
	var lost := {}
	for resource: String in stores.all_amounts():
		var count := roundi(stores.amount(resource) * percent / 100.0)
		if count > 0:
			lost[resource] = stores.take(resource, count)
	return lost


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
	contentment = int(move_toward(contentment, contentment_target(), 1))
	for mood in moods:
		mood.days -= 1
	moods.assign(moods.filter(func(mood: Dictionary) -> bool: return mood.days > 0))
	calendar.advance_day()
	if calendar.day_of_season == 1:
		_start_season(events)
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
	other.contentment = contentment
	other.free_until_year = free_until_year
	other.buildings = buildings.duplicate(true)
	other.moods = moods.duplicate(true)
	other.permits = permits.duplicate()
	other.bonus_percent = bonus_percent.duplicate()
	for id: String in _flows:
		other._flows[id] = _flows[id].copy()
	other._trouble_seen = _trouble_seen.duplicate()
	other._trouble_checks = _trouble_checks.duplicate()
	return other


# --- Saving ---

## Everything that changes during the game, as plain values for JSON.
func to_save() -> Dictionary:
	var flows := {}
	for id: String in _flows:
		flows[id] = _flows[id].rest
	return {
		"elapsed_days": calendar.elapsed_days,
		"families": families,
		"contentment": contentment,
		"free_until_year": free_until_year,
		"stock": stores.all_amounts(),
		"buildings": buildings.map(func(building: Dictionary) -> Dictionary: return {
			"type": building.type, "x": building.area.position.x, "y": building.area.position.y, "sown": building.sown }),
		"flows": flows,
		"trouble_checks": _trouble_checks.duplicate(),
		"trouble_seen": TROUBLES.filter(func(trouble: String) -> bool: return _trouble_seen.get(trouble, false)),
		"troubles_today": troubles_today.duplicate(),
		"moods": moods.duplicate(true),
		"permits": permits.duplicate(),
	}


## Restores a checked record from to_save() into a new settlement.
func restore(save: Dictionary) -> void:
	calendar.elapsed_days = save.elapsed_days
	families = save.families
	contentment = save.contentment
	free_until_year = save.free_until_year
	buildings.clear()
	stores.capacity = _rules.base_storage
	for building: Dictionary in save.buildings:
		add_building(building.type, Vector2i(building.x, building.y))
		buildings[-1].sown = building.sown
	stores.set_amounts(save.stock)
	_flows.clear()
	for id: String in save.flows:
		_flows[id] = Flow.new()
		_flows[id].rest = save.flows[id]
	_trouble_checks = save.trouble_checks.duplicate()
	_trouble_seen.clear()
	for trouble: String in save.trouble_seen:
		_trouble_seen[trouble] = true
	troubles_today.assign(save.troubles_today)
	moods.assign(save.moods.duplicate(true))
	permits.assign(save.permits)


func _start_season(events: Array[Dictionary]) -> void:
	events.append({ "kind": EVENT_SEASON, "season": calendar.season })
	if is_sowing_time():
		for building in buildings:
			building.sown = not _definitions[building.type].harvest.is_empty()
		if calendar.year == free_until_year:
			events.append({ "kind": EVENT_FREEDOM_OVER })
	if calendar.season == Calendar.AUTUMN and not is_free():
		stores.add(_rules.currency, yearly_dues())
		events.append({ "kind": EVENT_DUES, "amount": yearly_dues() })
	if calendar.season != Calendar.WINTER:
		var arriving := mini(willing_newcomers(), free_homes())
		if arriving > 0:
			families += arriving
			for resource: String in _rules.newcomers_bring:
				stores.add(resource, arriving * _rules.newcomers_bring[resource])
			events.append({ "kind": EVENT_ARRIVED, "count": arriving })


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
	var food: int = families * _rules.food_per_family
	if calendar.season == Calendar.WINTER and stores.amount(_rules.preservative) > 0:
		_use(_rules.preservative, _flow("preserve", families * _rules.preservative_per_family))
		food = roundi(food * (100 - _rules.food_saved_percent) / 100.0)
	if not _use(_rules.food, _flow(HUNGER, food)):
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
## A few loyal families never leave, so that a new start is always possible.
func _check_troubles(events: Array[Dictionary]) -> void:
	for trouble in TROUBLES:
		if not _trouble_seen.get(trouble, false):
			_trouble_checks[trouble] = 0
			continue
		_trouble_seen[trouble] = false
		_trouble_checks[trouble] = _trouble_checks.get(trouble, 0) + 1
		if _trouble_checks[trouble] == 1:
			events.append({ "kind": EVENT_WARNING, "trouble": trouble })
		elif families > _rules.loyal_families:
			families -= 1
			events.append({ "kind": EVENT_FAMILY_LEFT, "trouble": trouble })


## True from the day a trouble occurs until a check without it.
func _is_troubled(trouble: String) -> bool:
	return _trouble_seen.get(trouble, false) or _trouble_checks.get(trouble, 0) > 0


func _use(resource: String, count: int) -> bool:
	return stores.take(resource, count) == count


func _flow(id: String, per_season: int) -> int:
	if not _flows.has(id):
		_flows[id] = Flow.new()
	return _flows[id].next_day(per_season, calendar.days_per_season)


func _with_bonus(value: int, bonus: String) -> float:
	return value * (100 + bonus_percent.get(bonus, 0)) / 100.0


func _sum_of(field: String) -> int:
	var sum := 0
	for building in buildings:
		sum += _definitions[building.type][field]
	return sum
