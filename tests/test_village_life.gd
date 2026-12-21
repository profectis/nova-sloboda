extends "res://tests/support/test_case.gd"
## The people of the village, without drawing them.

const Chapter := preload("res://game/chapter.gd")
const Daylight := preload("res://game/world/daylight.gd")
const GameData := preload("res://game/game_data.gd")
const VillageLife := preload("res://game/world/village_life.gd")
const Villager := preload("res://game/world/villager.gd")

const NOON := 0.35
const NIGHT := 0.9

var _data := GameData.new()
var _chapter: Chapter
var _life: VillageLife


func _init() -> void:
	_data.load_all()
	_chapter = Chapter.new(_data, "dykanka")
	_chapter.settlement.stores.add("wood", 40)
	_chapter.settlement.build("woodcutter", Vector2i(16, 4))
	_chapter.settlement.build("field", Vector2i(21, 14))
	_start()


func test_people_work_by_day_and_sleep_at_night() -> void:
	_run_until(NOON)
	check_eq(_life.people.size(), 12, "two people for each family")
	var workers := _life.people.filter(func(person: Villager) -> bool: return not person.workplace.is_empty())
	check_eq(workers.size(), 2, "one worker for each workplace")
	for worker: Villager in workers:
		check_eq(worker.errand, Villager.WORK, "errand at noon")
	var farmer: Villager = workers.filter(func(person: Villager) -> bool: return person.workplace.type == "field")[0]
	check(Rect2(farmer.workplace.area.position * 16, farmer.workplace.area.size * 16).has_point(farmer.position), "farmer is on the field")
	_run_until(NIGHT)
	for person in _life.people:
		check_eq(person.errand, Villager.HOME, "errand at night")
		check(person.path.is_empty(), "everybody has arrived")
		check_eq(person.is_inside(), person.family < 3, "only families with a khata are inside")


func test_nobody_works_on_the_fields_in_winter() -> void:
	while _chapter.settlement.calendar.season != "winter":
		_chapter.advance_day()
	_life.update()
	for person in _life.people:
		check(person.workplace.is_empty() or person.workplace.type != "field", "no work on the field")


func test_new_family_comes_along_the_road_with_a_cart() -> void:
	_chapter.settlement.families += 1
	_life.update()
	check_eq(_life.carts.size(), 1, "carts")
	check(_life.carts[0].position.x < 16, "cart starts at the edge of the map")
	_chapter.settlement.build("khata", Vector2i(12, 8))
	_life.update()
	_run(90.0)
	check_eq(_life.people.size(), 14, "people")
	_run(60.0)
	check_eq(_life.carts.size(), 0, "carts after a while")
	_run_until(NIGHT)
	for person in _life.people:
		check(person.path.is_empty() and person.position.x > 32, "everybody has arrived at home")


func test_leaving_family_walks_off_the_map() -> void:
	_chapter.settlement.families -= 2
	_life.update()
	check_eq(_life.people.size(), 12, "still on their way")
	_run(90.0)
	check_eq(_life.people.size(), 8, "people")


func test_nobody_gets_stuck_when_buildings_change() -> void:
	for corner: Vector2i in [Vector2i(17, 10), Vector2i(19, 9), Vector2i(17, 7), Vector2i(21, 9), Vector2i(19, 7)]:
		_run(4.0)
		_chapter.settlement.stores.add("wood", 12)
		_chapter.settlement.build("khata", corner)
		_life.update()
	_run(5.0)
	_chapter.settlement.demolish(_chapter.settlement.buildings[0])
	_life.update()
	_run_until(NIGHT)
	for person in _life.people:
		check(person.is_inside() or person.family >= _chapter.settlement.housing(), "family %d is at home" % person.family)


func test_life_changes_nothing_in_the_settlement() -> void:
	var before := _chapter.to_save()
	_run(200.0)
	check_eq(_chapter.to_save(), before, "saved game")


func test_light_is_even_from_day_to_day() -> void:
	for season: String in ["spring", "summer", "autumn", "winter"]:
		check_eq(Daylight.tint(0.0, season), Daylight.tint(1.0, season), "tint at sunrise in " + season)
		check_eq(Daylight.glow(NOON, season), 0.0, "windows at noon in " + season)
		check_eq(Daylight.glow(NIGHT, season), 1.0, "windows at night in " + season)
		for i in 200:
			var change := absf(Daylight.tint(i / 200.0, season).v - Daylight.tint((i + 1) / 200.0, season).v)
			check(change < 0.06, "no jump in %s at %d" % [season, i])


func _start() -> void:
	_life = VillageLife.new(_chapter.settlement, _data.buildings,
			Vector2i(_chapter.place.camp_x, _chapter.place.camp_y), _data.time.seconds_per_village_day)


func _run(seconds: float) -> void:
	for i in ceili(seconds * 20.0):
		_life.advance(0.05)


func _run_until(phase: float) -> void:
	while absf(_life.phase - phase) > 0.001:
		_life.advance(0.05)
