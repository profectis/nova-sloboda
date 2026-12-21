extends "res://tests/support/test_case.gd"
## Uses its own small values, so balancing data/ does not break these tests.

const Calendar := preload("res://core/calendar.gd")
const DataReader := preload("res://core/data_reader.gd")
const Placement := preload("res://core/placement.gd")
const Settlement := preload("res://core/settlement.gd")
const TileGrid := preload("res://core/tile_grid.gd")

const RULES := {
	"food": "grain", "food_per_family": 10, "fuel": "wood", "fuel_per_home": 10,
	"base_storage": 100, "harvest_day": 5, "trouble_check_days": 2,
}
const BASE := {
	"width": 1, "height": 1, "cost": {}, "housing": 0, "workers": 0, "storage": 0,
	"produces": {}, "harvest": {}, "near_terrain": "", "near_radius": 1, "near_tiles_needed": 1,
}

var _definitions := {
	"home": BASE.merged({ "housing": 1, "cost": { "wood": 5 } }, true),
	"cutter": BASE.merged({ "workers": 1, "produces": { "wood": 20 }, "near_terrain": "forest", "near_tiles_needed": 2 }, true),
	"field": BASE.merged({ "workers": 1, "harvest": { "grain": 60 } }, true),
	"barn": BASE.merged({ "storage": 50 }, true),
}


func test_homes_take_in_families() -> void:
	var settlement := _settlement(3, 0, 10)
	check_eq(settlement.homeless_families(), 3, "homeless at the start")
	check_eq(settlement.build("home", Vector2i(0, 2)), Placement.OK, "first home")
	check_eq(settlement.homeless_families(), 2, "homeless with one home")
	check_eq(settlement.stores.amount("wood"), 5, "wood left")


func test_building_needs_wood_and_a_free_family() -> void:
	var settlement := _settlement(1, 0, 4)
	check_eq(settlement.build("home", Vector2i(0, 2)), Settlement.COST, "home without enough wood")
	check_eq(settlement.build("field", Vector2i(0, 2)), Placement.OK, "field for the only family")
	check_eq(settlement.build("field", Vector2i(1, 2)), Settlement.NO_FAMILY, "field without a family")
	check_eq(settlement.build("home", Vector2i(0, 2)), Placement.OCCUPIED, "home on the field")
	check_eq(settlement.buildings.size(), 1, "buildings")


func test_woodcutter_yield_depends_on_the_forest() -> void:
	var good := _settlement(1, 100, 0)
	good.build("cutter", Vector2i(1, 1))
	_run(good, 10)
	check_eq(good.stores.amount("wood"), 20, "wood next to two forest tiles")
	var poor := _settlement(1, 100, 0)
	poor.build("cutter", Vector2i(2, 1))
	_run(poor, 10)
	check_eq(poor.stores.amount("wood"), 10, "wood next to one forest tile")
	check_eq(poor.check_build("cutter", Vector2i(5, 1)), Placement.NEAR_TERRAIN, "far away from the forest")


func test_only_fields_sown_in_spring_bring_a_harvest() -> void:
	var settlement := _settlement(2, 100, 0)
	settlement.build("field", Vector2i(0, 2))
	_run(settlement, 10)
	check_eq(settlement.build("field", Vector2i(1, 2)), Placement.OK, "field built in summer")
	check_eq(settlement.buildings[1].sown, false, "late field is not sown")
	var harvest := _of_kind(_run(settlement, 5), Settlement.EVENT_HARVEST)
	check_eq(harvest.size(), 1, "harvests")
	check_eq(harvest[0].stored.grain + harvest[0].spoiled.grain, 60, "only one field is harvested")
	_run(settlement, 25)
	check_eq(settlement.calendar.season, Calendar.SPRING, "season")
	check_eq(settlement.buildings[1].sown, true, "late field is sown in the next spring")


func test_fields_without_workers_bring_nothing() -> void:
	var settlement := _settlement(2, 100, 0)
	settlement.build("field", Vector2i(0, 2))
	settlement.build("field", Vector2i(1, 2))
	settlement.families = 1
	check_eq(settlement.working_buildings().size(), 1, "working fields")
	var harvest := _of_kind(_run(settlement, 15), Settlement.EVENT_HARVEST)
	check_eq(harvest[0].stored.grain + harvest[0].spoiled.grain, 60, "harvest")


func test_large_harvest_needs_storage() -> void:
	for barns: int in [0, 1]:
		var settlement := _settlement(2, 60, 0)
		settlement.build("field", Vector2i(0, 2))
		settlement.build("field", Vector2i(1, 2))
		if barns:
			settlement.build("barn", Vector2i(2, 2))
		_run(settlement, 14)
		var stored_before := settlement.stores.amount("grain")
		var harvest := _of_kind(settlement.advance_day(), Settlement.EVENT_HARVEST)
		check_eq(harvest[0].stored.grain, 150 - stored_before if barns else 100 - stored_before, "stored")
		check_eq(harvest[0].stored.grain + harvest[0].spoiled.grain, 120, "stored and spoiled")


func test_homeless_families_leave_only_in_winter() -> void:
	var settlement := _settlement(2, 100, 100)
	settlement.build("home", Vector2i(0, 2))
	_run(settlement, 30)
	check_eq(settlement.families, 2, "families before winter")
	var events := _run(settlement, 2)
	check_eq(_of_kind(events, Settlement.EVENT_WARNING),
			[{ "kind": "warning", "trouble": "homeless" }] as Array[Dictionary], "warning first")
	events = _run(settlement, 2)
	check_eq(_of_kind(events, Settlement.EVENT_FAMILY_LEFT),
			[{ "kind": "family_left", "trouble": "homeless" }] as Array[Dictionary], "then a family leaves")
	_run(settlement, 6)
	check_eq(settlement.families, 1, "the housed family stays")


func test_a_home_built_after_the_warning_saves_the_family() -> void:
	var settlement := _settlement(1, 100, 100)
	_run(settlement, 32)
	settlement.build("home", Vector2i(0, 2))
	_run(settlement, 8)
	check_eq(settlement.families, 1, "families")


func test_homes_use_wood_only_in_winter() -> void:
	var settlement := _settlement(1, 100, 15)
	settlement.build("home", Vector2i(0, 2))
	_run(settlement, 30)
	check_eq(settlement.stores.amount("wood"), 10, "wood before winter")
	_run(settlement, 10)
	check_eq(settlement.stores.amount("wood"), 0, "wood after winter")
	check_eq(settlement.families, 1, "families")


func test_families_leave_cold_homes() -> void:
	var settlement := _settlement(1, 100, 5)
	settlement.build("home", Vector2i(0, 2))
	_run(settlement, 40)
	check_eq(settlement.families, 0, "families")


func test_families_leave_when_hungry_in_any_season() -> void:
	var settlement := _settlement(2, 0, 0)
	var events := _run(settlement, 6)
	check_eq(settlement.families, 0, "families")
	check_eq(_of_kind(events, Settlement.EVENT_FAMILY_LEFT).size(), 2, "events")
	_run(settlement, 4)
	check_eq(settlement.families, 0, "never below 0")


func test_forecast_matches_what_really_happens() -> void:
	var settlement := _settlement(1, 100, 8)
	settlement.build("home", Vector2i(0, 2))
	var forecast := settlement.forecast()
	check_eq(settlement.calendar.elapsed_days, 0, "forecast does not change the settlement")
	check_eq(settlement.stores.amount("grain"), 100, "grain after the forecast")
	check_eq(forecast.keys(), ["cold"], "only the wood runs out")
	while settlement.troubles_today.is_empty():
		var today := { "season": settlement.calendar.season, "day": settlement.calendar.day_of_season }
		settlement.advance_day()
		if settlement.troubles_today.has("cold"):
			check_eq(forecast.cold, today, "first cold day")


func test_forecast_reaches_into_the_next_year() -> void:
	var settlement := _settlement(1, 100, 100)
	settlement.build("home", Vector2i(0, 2))
	settlement.stores.capacity = 1000
	settlement.stores.add("grain", 300)
	_run(settlement, 32)
	settlement.stores.take("grain", 1000)
	settlement.stores.add("grain", 15)
	check_eq(settlement.forecast().hunger, { "season": "spring", "day": 8 }, "hunger after the winter")


func test_demolishing_gives_back_half_and_frees_the_site() -> void:
	var settlement := _settlement(1, 0, 5)
	settlement.build("home", Vector2i(0, 2))
	settlement.demolish(settlement.building_at(Vector2i(0, 2)))
	check_eq(settlement.stores.amount("wood"), 2, "half of 5 wood, rounded down")
	check_eq(settlement.homeless_families(), 1, "homeless families")
	check_eq(settlement.building_at(Vector2i(0, 2)), {}, "building on the site")
	settlement.build("barn", Vector2i(0, 2))
	settlement.stores.add("grain", 150)
	settlement.demolish(settlement.buildings[0])
	check_eq(settlement.stores.capacity, 100, "capacity without the barn")
	check_eq(settlement.stores.amount("grain"), 150, "goods stay")


func test_forecast_shows_all_troubles_even_if_hunger_comes_first() -> void:
	var forecast := _settlement(2, 10, 0).forecast()
	check_eq(forecast.hunger.season, "spring", "hunger")
	check_eq(forecast.homeless, { "season": "winter", "day": 1 }, "homeless")


## Seasons have 10 days. Forest is in the top left corner.
func _settlement(families: int, grain: int, wood: int) -> Settlement:
	var grid: TileGrid = TileGrid.from_record({
		"legend": { ".": "meadow", "T": "forest" }, "rows": ["TT....", "T.....", "......"],
	}, { "meadow": { "buildable": true }, "forest": { "buildable": false } }, DataReader.new(), "x")
	var settlement := Settlement.new(Calendar.new(1658, 10), grid, _definitions, RULES)
	settlement.families = families
	settlement.stores.add("grain", grain)
	settlement.stores.add("wood", wood)
	return settlement


func _run(settlement: Settlement, days: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for i in days:
		events.append_array(settlement.advance_day())
	return events


func _of_kind(events: Array[Dictionary], kind: String) -> Array[Dictionary]:
	return events.filter(func(event: Dictionary) -> bool: return event.kind == kind)
