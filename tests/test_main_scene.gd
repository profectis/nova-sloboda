extends "res://tests/support/test_case.gd"
## Runs the real game scene without a window.

const Main := preload("res://game/main.gd")
const Placement := preload("res://core/placement.gd")

var _main: Main


func _init() -> void:
	_main = load("res://game/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_main.free()


func test_building_through_the_scene() -> void:
	_main.choose_building("khata")
	check_eq(_main.build_at(Vector2i(20, 14)), Placement.OK, "free meadow")
	check_eq(_main.build_at(Vector2i(20, 14)), Placement.OCCUPIED, "same place again")
	check_eq(_main.chapter.settlement.homeless_families(), 2, "homeless families")


func test_a_chapter_ends_with_the_result_and_can_be_restarted() -> void:
	for day in 1300:
		if not _main.chapter.is_over():
			_main.run_day()
	check(_main.hud.is_end_shown(), "result is shown")
	_main.set_speed(1)
	check_eq(_main.clock.speed, 0, "time stands still after the end")
	_main.start_chapter()
	check(not _main.hud.is_end_shown(), "result is hidden after the restart")
	check_eq(_main.chapter.settlement.families, 6, "families after the restart")
	check_eq(_main.chapter.settlement.calendar.elapsed_days, 0, "days after the restart")


func test_every_shown_text_exists() -> void:
	var shown := PackedStringArray()
	for reason: String in ["outside", "terrain", "occupied", "near_terrain", "no_family", "cost", "limit"]:
		shown.append("REASON_" + reason.to_upper())
	for trouble in Main.Settlement.TROUBLES:
		for key: String in ["OUTLOOK_%s", "OUTLOOK_%s_FINE", "MESSAGE_WARNING_%s", "MESSAGE_LEFT_%s", "END_LEFT_%s"]:
			shown.append(key % trouble.to_upper())
	for season: String in Main.Chapter.Calendar.SEASONS:
		shown.append("SEASON_" + season.to_upper())
	var literal := RegEx.create_from_string("\"([A-Z]+_[A-Z_]*[A-Z])\"")
	for file: String in ["res://game/main.gd", "res://game/ui/hud.gd"]:
		for found in literal.search_all(FileAccess.get_file_as_string(file)):
			shown.append(found.get_string(1))
	check(shown.size() > 40, "texts are found in the code")
	for key in shown:
		check(_main.tr(key) != key, "%s has a text" % key)
