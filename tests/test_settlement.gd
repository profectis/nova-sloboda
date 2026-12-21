extends "res://tests/support/test_case.gd"
## Uses its own small values, so balancing data/ does not break these tests.

const Calendar := preload("res://core/calendar.gd")
const DataReader := preload("res://core/data_reader.gd")
const Placement := preload("res://core/placement.gd")
const Settlement := preload("res://core/settlement.gd")
const TileGrid := preload("res://core/tile_grid.gd")

const RULES := {
	"food": "grain", "food_per_family": 10, "fuel": "wood", "fuel_per_home": 10,
	"base_storage": 100, "harvest_day": 5, "trouble_check_days": 2, "loyal_families": 1, "unlimited": ["silver"],
	"preservative": "salt", "preservative_per_family": 2, "food_saved_percent": 50, "families_per_defender": 3,
	"currency": "silver", "dues_per_family": 3, "newcomers_in_freedom": 2, "newcomers_with_dues": 1, "newcomers_bring": { "grain": 4 },
	"contentment_for_newcomers": 40, "contentment_for_all_newcomers": 60,
	"contentment": {
		"start": 50, "base": 30, "home_met": 10, "home_missing": 15, "food_met": 10, "food_missing": 30,
		"warmth_met": 10, "warmth_missing": 30, "community_met": 20, "community_missing_per_family": 4,
		"community_missing_max": 40, "community_expected_above": 10, "freedom_met": 10, "freedom_missing": 10,
	},
}
const BASE := {
	"width": 1, "height": 1, "cost": {}, "housing": 0, "workers": 0, "storage": 0,
	"produces": {}, "harvest": {}, "near_terrain": "", "near_radius": 1, "near_tiles_needed": 1,
	"limit": 0, "community": 0, "defence": 0, "permit": "",
}

var _definitions := {
	"home": BASE.merged({ "housing": 1, "cost": { "wood": 5 } }, true),
	"cutter": BASE.merged({ "workers": 1, "produces": { "wood": 20 }, "near_terrain": "forest", "near_tiles_needed": 2 }, true),
	"field": BASE.merged({ "workers": 1, "harvest": { "grain": 60 } }, true),
	"church": BASE.merged({ "community": 1, "limit": 1, "cost": { "silver": 5 } }, true),
	"barn": BASE.merged({ "storage": 50 }, true),
	"tower": BASE.merged({ "defence": 4, "cost": { "wood": 5 }, "permit": "towers" }, true),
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
	var settlement := _settlement(3, 100, 15)
	for x in 3:
		settlement.build("home", Vector2i(x, 2))
	_run(settlement, 39)
	check_eq(settlement.families, 1, "families")


func test_families_leave_when_hungry_in_any_season_but_never_all() -> void:
	var settlement := _settlement(3, 0, 0)
	var events := _run(settlement, 20)
	check_eq(_of_kind(events, Settlement.EVENT_FAMILY_LEFT).size(), 2, "events")
	check_eq(settlement.families, 1, "the loyal family stays")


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


func test_newcomers_need_a_free_home() -> void:
	var settlement := _settlement(1, 100, 100)
	settlement.build("home", Vector2i(0, 2))
	_run(settlement, 10)
	check_eq(settlement.families, 1, "families without a free home")
	for x in range(1, 5):
		settlement.build("home", Vector2i(x, 2))
	var events := _run(settlement, 10)
	check_eq(settlement.families, 3, "two families arrive in autumn")
	check_eq(_of_kind(events, Settlement.EVENT_ARRIVED),
			[{ "kind": "arrived", "count": 2 }] as Array[Dictionary], "event")
	_run(settlement, 10)
	check_eq(settlement.families, 3, "nobody arrives in winter")


func test_newcomers_bring_provisions() -> void:
	var settlement := _settlement(1, 40, 100)
	for x in 3:
		settlement.build("home", Vector2i(x, 2))
	_run(settlement, 10)
	check_eq(settlement.families, 3, "families in summer")
	check_eq(settlement.stores.amount("grain"), 40 - 10 + 2 * 4, "grain")


func test_fewer_newcomers_when_discontent_or_with_dues() -> void:
	var settlement := _settlement(1, 0, 0)
	settlement.contentment = 60
	check_eq(settlement.willing_newcomers(), 2, "content and free")
	settlement.contentment = 59
	check_eq(settlement.willing_newcomers(), 1, "less content")
	settlement.contentment = 39
	check_eq(settlement.willing_newcomers(), 0, "discontent")
	settlement.contentment = 100
	settlement.end_freedom()
	check_eq(settlement.willing_newcomers(), 1, "content, but with dues")
	_run(settlement, 1)
	check_eq(settlement.willing_newcomers(), 0, "content, but hungry today")


func test_every_need_changes_the_contentment() -> void:
	var settlement := _settlement(1, 100, 100)
	check_eq(settlement.contentment_target(), 45, "homeless")
	settlement.build("home", Vector2i(0, 2))
	check_eq(settlement.contentment_target(), 70, "all is well")
	settlement.stores.add("silver", 5)
	settlement.build("church", Vector2i(1, 2))
	check_eq(settlement.contentment_target(), 90, "with a church")
	settlement.end_freedom()
	check_eq(settlement.contentment_target(), 70, "with dues")
	settlement.stores.take("grain", 100)
	_run(settlement, 1)
	check_eq(settlement.contentment_target(), 30, "hungry")
	settlement.stores.add("grain", 100)
	_run(settlement, 4)
	check_eq(settlement.contentment_target(), 70, "fed again")


func test_contentment_moves_one_point_a_day() -> void:
	var settlement := _settlement(1, 100, 100)
	settlement.build("home", Vector2i(0, 2))
	_run(settlement, 5)
	check_eq(settlement.contentment, 55, "after 5 days")


func test_only_a_larger_settlement_misses_a_church() -> void:
	var settlement := _settlement(10, 0, 0)
	check_eq(settlement.contentment_points().community, 0, "10 families")
	settlement.families = 13
	check_eq(settlement.contentment_points().community, -12, "13 families")
	settlement.families = 50
	check_eq(settlement.contentment_points().community, -40, "never more than the limit")


func test_only_one_church() -> void:
	var settlement := _settlement(1, 0, 0)
	settlement.stores.add("silver", 500)
	check_eq(settlement.stores.amount("silver"), 500, "silver needs no storage")
	settlement.build("church", Vector2i(0, 2))
	check_eq(settlement.build("church", Vector2i(1, 2)), Settlement.LIMIT, "second church")


func test_dues_are_paid_in_autumn_after_the_freedom() -> void:
	var settlement := _settlement(1, 100, 100)
	settlement.build("home", Vector2i(0, 2))
	_run(settlement, 25)
	check_eq(settlement.stores.amount("silver"), 0, "silver while free")
	settlement.end_freedom()
	settlement.stores.add("grain", 100)
	_run(settlement, 25)
	check_eq(settlement.stores.amount("silver"), 0, "silver before the next autumn")
	settlement.stores.add("grain", 100)
	check_eq(_of_kind(_run(settlement, 10), Settlement.EVENT_DUES),
			[{ "kind": "dues", "amount": 3 }] as Array[Dictionary], "event")
	check_eq(settlement.stores.amount("silver"), 3, "silver")


func test_freedom_runs_out() -> void:
	var settlement := _settlement(1, 100, 100)
	settlement.build("home", Vector2i(0, 2))
	settlement.free_until_year = 1659
	check_eq(_of_kind(_run(settlement, 39), Settlement.EVENT_FREEDOM_OVER).size(), 0, "events before")
	check_eq(settlement.is_free(), true, "free on the last winter day")
	check_eq(_of_kind(_run(settlement, 1), Settlement.EVENT_FREEDOM_OVER).size(), 1, "events")
	check_eq(settlement.is_free(), false, "free in 1659")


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
	settlement.free_until_year = 1700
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


func test_moods_pass() -> void:
	var settlement := _settlement(1, 0, 0)
	var before := settlement.contentment_target()
	settlement.add_mood(8, 2)
	settlement.add_mood(-3, 1)
	check_eq(settlement.contentment_target(), before + 5, "target with both")
	settlement.advance_day()
	check_eq(settlement.contentment_points().mood, 8, "mood after a day")
	settlement.advance_day()
	check_eq(settlement.contentment_points().mood, 0, "mood after two days")


func test_protection_comes_from_buildings_and_families() -> void:
	var settlement := _settlement(7, 0, 10)
	check_eq(settlement.defence(), 2, "families alone")
	check_eq(settlement.build("tower", Vector2i(0, 2)), Settlement.PERMIT, "tower without permit")
	settlement.permits.append("towers")
	check_eq(settlement.build("tower", Vector2i(0, 2)), Placement.OK, "tower with permit")
	check_eq(settlement.defence(), 6, "with a tower")
	settlement.bonus_percent = { Settlement.BONUS_DEFENCE: 50, Settlement.BONUS_COST: -25, Settlement.BONUS_DUES: -20 }
	check_eq(settlement.defence(), 9, "with a bonus")
	check_eq(settlement.cost_of("tower"), { "wood": 4 }, "cheaper, rounded up")
	check_eq(settlement.yearly_dues(), 17, "lower dues")


func test_goods_can_be_lost() -> void:
	var settlement := _settlement(1, 40, 10)
	check_eq(settlement.lose_share(25), { "grain": 10, "wood": 3 }, "lost")
	check_eq(settlement.stores.amount("grain"), 30, "grain left")


func test_salt_saves_food_in_winter() -> void:
	var eaten := {}
	for salt: int in [0, 10]:
		var settlement := _settlement(2, 100, 100)
		settlement.add_building("home", Vector2i(3, 0))
		settlement.add_building("home", Vector2i(4, 0))
		while settlement.calendar.season != Calendar.WINTER:
			settlement.advance_day()
		settlement.stores.set_amounts({ "grain": 100, "wood": 100, "salt": salt })
		while settlement.calendar.season == Calendar.WINTER:
			settlement.advance_day()
		eaten[salt] = 100 - settlement.stores.amount("grain")
		check_eq(settlement.stores.amount("salt"), maxi(0, salt - 4), "salt left of %d" % salt)
	check_eq(eaten, { 0: 20, 10: 10 }, "grain eaten")
