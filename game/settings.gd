extends RefCounted
## What the player has set for all games, in a file next to the saved games.

var music := true
var sounds := true
var language := "en"

const LANGUAGES := { "en": "English", "uk": "Українська" } ## Each in its own words, whatever is chosen

var _path: String


func _init(folder: String) -> void:
	_path = folder.path_join("settings.cfg")
	var file := ConfigFile.new()
	if FileAccess.file_exists(_path) and file.load(_path) == OK:
		music = bool(file.get_value("sound", "music", music))
		sounds = bool(file.get_value("sound", "sounds", sounds))
		language = str(file.get_value("text", "language", language))
	if not LANGUAGES.has(language):
		language = "en"


func store() -> void:
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	var file := ConfigFile.new()
	file.set_value("sound", "music", music)
	file.set_value("sound", "sounds", sounds)
	file.set_value("text", "language", language)
	file.save(_path)
