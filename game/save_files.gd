extends RefCounted
## Saved games as JSON files in one folder: one saved by the player and one automatic.

const Chapter := preload("res://game/chapter.gd")
const DataReader := preload("res://core/data_reader.gd")
const GameData := preload("res://game/game_data.gd")

const MANUAL := "save"
const AUTOMATIC := "autosave"
const SLOTS: Array[String] = [MANUAL, AUTOMATIC]

## Raise this when the format changes, and convert older files in load_chapter().
const VERSION := 1
const SCHEMA := {
	"version": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"chapter": { "type": DataReader.RECORD, "schema": Chapter.SAVE_SCHEMA },
}

var _folder: String


func _init(folder: String) -> void:
	_folder = folder


func has(slot: String) -> bool:
	return FileAccess.file_exists(_path(slot))


## The slot that was written last, or empty if there is none.
func newest() -> String:
	var existing := SLOTS.filter(has)
	existing.sort_custom(func(a: String, b: String) -> bool:
		return FileAccess.get_modified_time(_path(a)) > FileAccess.get_modified_time(_path(b)))
	return existing[0] if existing else ""


## Writes a new file first and then swaps it in, so that a crash never destroys the old one.
func store(slot: String, chapter: Chapter) -> Error:
	DirAccess.make_dir_recursive_absolute(_folder)
	var new_path := _path(slot) + ".new"
	var file := FileAccess.open(new_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({ "version": VERSION, "chapter": chapter.to_save() }, "\t"))
	var error := file.get_error()
	file.close()
	return error if error != OK else DirAccess.rename_absolute(new_path, _path(slot))


## Returns null if the file is missing, damaged or from another version of the game.
func load_chapter(slot: String, data: GameData) -> Chapter:
	var reader := DataReader.new()
	var save := reader.read_record(_path(slot), SCHEMA)
	if not reader.errors.is_empty() or save.version != VERSION:
		return null
	return Chapter.from_save(data, save.chapter)


func _path(slot: String) -> String:
	return _folder.path_join(slot + ".json")
