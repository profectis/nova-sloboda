extends "res://tests/support/test_case.gd"

const Chapter := preload("res://game/chapter.gd")
const GameData := preload("res://game/game_data.gd")
const SaveFiles := preload("res://game/save_files.gd")
const ScriptedPlayer := preload("res://tests/support/scripted_player.gd")

var _data := GameData.new()
var _temp := DirAccess.create_temp("sloboda")
var _files := SaveFiles.new(_temp.get_current_dir())


func _init() -> void:
	_data.load_all()


func test_loaded_game_goes_on_exactly_like_the_original() -> void:
	# In the middle of a season, with troubles and unfinished amounts.
	for plan: String in ["good play", "no granary", "nothing"]:
		var original: Chapter = ScriptedPlayer.play(_data, ScriptedPlayer.PLANS[plan]).chapter
		original.settlement.families = maxi(2, original.settlement.families)
		for day in 73:
			original.advance_day()
		check_eq(_files.store(SaveFiles.MANUAL, original), OK, "saving")
		var loaded := _files.load_chapter(SaveFiles.MANUAL, _data)
		check_eq(loaded.to_save(), original.to_save(), "right after loading, " + plan)
		for day in 200:
			check_eq(loaded.advance_day(), original.advance_day(), "events of day %d, %s" % [day, plan])
		check_eq(loaded.to_save(), original.to_save(), "200 days later, " + plan)


func test_story_goes_on_after_loading() -> void:
	var original := Chapter.new(_data, "dykanka", 5)
	for day in 400:
		original.advance_day()
		if not original.story.open_card.is_empty() and day < 390:
			original.choose(-1) # The last choice is always possible.
	_files.store(SaveFiles.MANUAL, original)
	var loaded := _files.load_chapter(SaveFiles.MANUAL, _data)
	check_eq(loaded.to_save(), original.to_save(), "right after loading")
	for day in 400:
		check_eq(loaded.advance_day(), original.advance_day(), "events of day %d" % day)
		if not original.story.open_card.is_empty():
			loaded.choose(-1)
			original.choose(-1)
	check_eq(loaded.to_save(), original.to_save(), "400 days later")


func test_saves_from_before_the_stories_still_work() -> void:
	var save := Chapter.new(_data, "dykanka").to_save()
	save.erase("story")
	save.erase("random")
	save.settlement.erase("moods")
	save.settlement.erase("permits")
	_write(_temp.get_current_dir().path_join("save.json"), JSON.stringify({ "version": 1, "chapter": save }))
	check(_files.load_chapter(SaveFiles.MANUAL, _data) != null, "old save")


func test_missing_and_damaged_files_are_refused() -> void:
	check_eq(_files.newest(), "", "newest without files")
	check(_files.load_chapter(SaveFiles.MANUAL, _data) == null, "missing file")
	_files.store(SaveFiles.MANUAL, Chapter.new(_data, "dykanka"))
	var path := _temp.get_current_dir().path_join("save.json")
	var good := FileAccess.get_file_as_string(path)
	check(_files.load_chapter(SaveFiles.MANUAL, _data) != null, "good file")
	for damage: Array in [[good.left(100), "cut off"], ["", "empty"], [good.replace('"version": 1', '"version": 2'), "other version"],
			[good.replace('"khata"', '"palace"'), "unknown building"], [good.replace('"families": 6', '"families": "x"'), "wrong value"],
			[good.replace('"dykanka"', '"nowhere"'), "unknown place"]]:
		check(damage[0] != good, "the example changes the file: " + damage[1])
		_write(path, damage[0])
		check(_files.load_chapter(SaveFiles.MANUAL, _data) == null, damage[1])


func test_saving_replaces_the_old_file() -> void:
	var chapter := Chapter.new(_data, "dykanka")
	_files.store(SaveFiles.AUTOMATIC, chapter)
	chapter.advance_day()
	_files.store(SaveFiles.AUTOMATIC, chapter)
	check_eq(_files.load_chapter(SaveFiles.AUTOMATIC, _data).settlement.calendar.elapsed_days, 1, "days")
	check_eq(_files.newest(), SaveFiles.AUTOMATIC, "newest")
	check_eq(DirAccess.get_files_at(_temp.get_current_dir()), PackedStringArray(["autosave.json"]), "files")


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
