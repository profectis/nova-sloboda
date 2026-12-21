extends "res://tests/support/test_case.gd"
## Runs the real game scene without a window, with saved games in a temporary folder.

const Contentment := preload("res://core/contentment.gd")
const Main := preload("res://game/main.gd")
const Placement := preload("res://core/placement.gd")

var _temp := DirAccess.create_temp("sloboda")
var _main: Main


func _init() -> void:
	_open_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_main.free()


func test_building_and_demolishing_through_the_scene() -> void:
	_main.choose_tool("khata")
	check_eq(_main.build_at(Vector2i(20, 14)), Placement.OK, "free meadow")
	check_eq(_main.build_at(Vector2i(20, 14)), Placement.OCCUPIED, "same place again")
	check_eq(_main.chapter.settlement.homeless_families(), 2, "homeless families")
	_main.choose_tool(Main.Hud.DEMOLISH)
	_main.demolish_at(Vector2i(21, 15))
	_main.demolish_at(Vector2i(0, 0))
	check_eq(_main.chapter.settlement.homeless_families(), 3, "homeless families after demolishing")


func test_the_chapter_ends_and_the_player_can_go_on() -> void:
	_run_days(10 * 120 - 1)
	check(not _main.hud.dialog.visible, "no dialog before the end")
	_run_days(1)
	check(_main.hud.dialog.visible, "result is shown")
	_main.set_speed(1)
	check_eq(_main.clock.speed, 0, "time stands still")
	_main.hud.dialog.cancel()
	check(_main.hud.dialog.visible, "the result needs a decision")
	_choose("END_PLAY_ON")
	check(not _main.hud.dialog.visible, "result is closed")
	_run_days(130)
	check_eq(_main.chapter.settlement.calendar.year, 1669, "year")
	check(not _main.hud.dialog.visible, "the result does not come back")


func test_the_sich_ends_in_1775() -> void:
	_main.open_menu()
	_choose("MENU_NEW")
	_begin("khortytsia")
	check_eq(_main.chapter.place_id, "khortytsia", "place")
	check(_main.chapter.settlement.is_permitted("sich"), "a Sich can be built")
	_run_days(1200)
	check_eq(_main.hud.dialog.option_texts(), PackedStringArray([_main.tr("ENDING_NEXT")]), "nobody can play on")
	_choose("ENDING_NEXT")
	_choose("ENDING_NEXT")
	_choose("END_OTHER_PLACE")
	check(_main.hud.region.visible, "other places are offered")
	_main.hud.region.cancel()
	check(_main.hud.dialog.visible, "back to the result")


func test_the_way_back_from_the_region_map() -> void:
	_main.start_new_game()
	_main._choose_place()
	_main.hud.region.cancel()
	check(_main._is_title_open and _main.hud.dialog.visible, "title without a game")
	_begin("poltava")
	_run_days(3)
	_main._choose_place()
	_main.hud.region.cancel()
	check(not _main.hud.dialog.visible, "the game goes on")
	check_eq(_main.chapter.place_id, "poltava", "place")


func test_new_game_starts_from_the_beginning() -> void:
	_run_days(10)
	_main.start_new_game()
	check_eq(_main.chapter.settlement.calendar.elapsed_days, 0, "days")
	check_eq(_main.chapter.settlement.families, 6, "families")


func test_ending_the_freedom_needs_a_confirmation() -> void:
	_main.set_speed(2)
	_main.hud.end_freedom_chosen.emit()
	check_eq(_main.clock.speed, 0, "speed while asking")
	_choose("HUD_CANCEL")
	check_eq(_main.chapter.settlement.is_free(), true, "free after cancelling")
	check_eq(_main.clock.speed, 2, "speed after asking")
	_main.hud.end_freedom_chosen.emit()
	_choose("FREEDOM_CONFIRM_YES")
	check_eq(_main.chapter.settlement.is_free(), false, "free after confirming")


func test_the_freedom_is_explained() -> void:
	var settlement := _main.chapter.settlement
	check_eq(_main.hud.freedom_info(settlement), _main.tr("FREEDOM_ABOUT"), "small settlement")
	settlement.families = 11
	check(_main.hud.freedom_info(settlement).contains("20 silver"), "church is wanted but silver is missing")
	settlement.stores.add("silver", 20)
	check_eq(_main.hud.freedom_info(settlement), _main.tr("FREEDOM_ABOUT"), "enough silver")


func test_saved_game_is_offered_after_closing() -> void:
	_run_days(35)
	var saved := _main.chapter.to_save()
	_main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_main.free()
	_open_title()
	check_eq(_main.hud.dialog.option_texts().size(), 5, "options with a saved game")
	_main._process(0.0)
	check_eq(_main._world.scale, Vector2(3, 3), "zoom of the map behind the dialog")
	_main.hud.dialog.choose(_main.load_game.bind("autosave"))
	check_eq(_main.chapter.to_save(), saved, "game after loading")


func test_save_and_load_from_the_menu() -> void:
	_run_days(3)
	_main.open_menu()
	_choose("MENU_SAVE")
	_run_days(5)
	_main.load_game("save")
	check_eq(_main.chapter.settlement.calendar.elapsed_days, 3, "days after loading")
	FileAccess.open(_temp.get_current_dir().path_join("save.json"), FileAccess.WRITE).store_string("{ broken")
	_main.open_menu()
	check_eq(_main.hud.dialog.option_texts().size(), 7, "a broken file is not offered")
	_main.hud.dialog.cancel()
	_main.load_game("save")
	check_eq(_main.chapter.settlement.calendar.elapsed_days, 3, "a broken file changes nothing")


func test_sounds_follow_the_settings() -> void:
	_main.choose_tool("khata")
	_main.build_at(Vector2i(20, 14))
	check_eq(_main.sound.played.get("build", 0), 1, "sound of building")
	_main.open_menu()
	_choose("MENU_SOUNDS_ON")
	_choose("MENU_MUSIC_ON")
	_main.hud.dialog.cancel()
	_main.demolish_at(Vector2i(20, 14))
	check_eq(_main.sound.played.get("demolish", 0), 0, "no sound when it is off")
	_main.free()
	_open_title()
	check_eq([_main.sound.has_music, _main.sound.has_sounds], [false, false], "settings after a restart")


func test_valka_leaves_and_comes_back() -> void:
	var settlement := _main.chapter.settlement
	check_eq(_main.hud._valka_part.visible, false, "without a yard")
	settlement.stores.add("wood", 20)
	_main.choose_tool("chumak_yard")
	check_eq(_main.build_at(Vector2i(20, 14)), Placement.OK, "yard")
	_main.hud.valka_chosen.emit()
	_choose_starting_with("2 carts")
	_choose_starting_with(_main.tr("VALKA_ESCORT_NO"))
	check_eq(_main.chapter.valka.carts, 2, "carts on the road")
	check_eq(settlement.stores.amount("grain"), 30, "grain left")
	for second in 100:
		_main.life.advance(1.0)
	check_eq(_main.life.carts.size(), 0, "carts are out of sight")
	_run_days(28)
	check_eq(_main.chapter.valka.is_away(), false, "back")
	check(settlement.stores.amount("salt") >= 3, "salt: %d" % settlement.stores.amount("salt"))


func test_codex_leads_back_to_where_it_was_opened() -> void:
	_main.open_menu()
	_choose("CODEX_TITLE")
	_choose("CODEX_MUSCOVY_TITLE")
	_choose("REGION_BACK")
	_choose("REGION_BACK")
	_choose("MENU_BACK")
	check(not _main.hud.dialog.visible, "back in the game")
	_main._open_title()
	_choose("CODEX_TITLE")
	_choose("REGION_BACK")
	check(_main._is_title_open, "back at the title")


func test_untouched_game_does_not_replace_the_autosave() -> void:
	_main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check_eq(DirAccess.get_files_at(_temp.get_current_dir()), PackedStringArray(), "files")


func test_every_shown_text_exists() -> void:
	var shown := PackedStringArray()
	for reason: String in ["outside", "terrain", "occupied", "near_terrain", "no_family", "cost", "limit", "permit"]:
		shown.append("REASON_" + reason.to_upper())
	for trouble in Main.Settlement.TROUBLES:
		for key: String in ["OUTLOOK_%s", "OUTLOOK_%s_FINE", "MESSAGE_WARNING_%s", "MESSAGE_LEFT_%s", "END_LEFT_%s"]:
			shown.append(key % trouble.to_upper())
	for effect: String in ["contentment", "standing", "families"]:
		shown.append("EFFECT_" + effect.to_upper())
	for kind: String in ["guest_left", "guest_stayed"]:
		shown.append("MESSAGE_" + kind.to_upper())
	for need: String in Contentment.NEEDS + [Contentment.MOOD]:
		shown.append("NEED_%s_MET" % need.to_upper())
		shown.append("NEED_%s_MISSING" % need.to_upper())
	for season: String in Main.Chapter.Calendar.SEASONS:
		shown.append("SEASON_" + season.to_upper())
	var literal := RegEx.create_from_string("\"([A-Z]+(_[A-Z]+)*_[A-Z]+|MENU)\"")
	for file: String in ["res://game/main.gd", "res://game/ui/hud.gd"]:
		for found in literal.search_all(FileAccess.get_file_as_string(file)):
			if not found.get_string(1).ends_with("_PLURAL"):
				shown.append(found.get_string(1))
	check(shown.size() > 80, "texts are found in the code")
	for key in shown:
		check(_main.tr(key) != key, "%s has a text" % key)


func test_plural_forms() -> void:
	check_eq(_main.tr_n("MESSAGE_ARRIVED", "MESSAGE_ARRIVED_PLURAL", 1), "{count} family has moved in.", "one")
	check_eq(_main.tr_n("VALKA_CARTS", "VALKA_CARTS_PLURAL", 3), "{count} carts", "three with three rows")
	check_eq(_main.tr_n("MESSAGE_ARRIVED", "MESSAGE_ARRIVED_PLURAL", 2), "{count} families have moved in.", "two")


func _open_game() -> void:
	_open_title()
	check_eq(_main.hud.dialog.option_texts().size(), 4, "options without a saved game")
	_begin("dykanka")


func _begin(place: String) -> void:
	_choose("MENU_NEW")
	check(_main.hud.region.visible, "region map is open")
	_main.hud.region.select(place)
	_main.hud.region.hide()
	_main.hud.region.place_chosen.emit(_main.hud.region.chosen)
	_choose("INTRO_BEGIN")


func _open_title() -> void:
	_main = load("res://game/main.tscn").instantiate()
	_main.save_folder = _temp.get_current_dir()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)


func _run_days(count: int) -> void:
	for day in count:
		_main.run_day()
		var story := _main.chapter.story
		if not story.open_card.is_empty() and not _main.chapter.is_over():
			check(_main.hud.dialog.visible, "the card is shown: " + story.open_card)
			_first_free_button().pressed.emit()


func _first_free_button() -> Button:
	for button: Button in _main.hud.dialog.find_children("*", "Button", true, false):
		if not button.disabled:
			return button
	return null


func _choose_starting_with(text: String) -> void:
	for button: Button in _main.hud.dialog.find_children("*", "Button", true, false):
		if button.text.begins_with(text):
			check(not button.disabled, "possible: " + text)
			button.pressed.emit()
			return
	check(false, "dialog has an option that starts with " + text)


## Presses the button with this text in the open dialog.
func _choose(key: String) -> void:
	for button: Button in _main.hud.dialog.find_children("*", "Button", true, false):
		if button.text == _main.tr(key):
			button.pressed.emit()
			return
	check(false, "dialog has the option " + key)
