extends "res://tests/support/test_case.gd"

const GameData := preload("res://game/game_data.gd")
const Sound := preload("res://game/sound.gd")
const Tune := preload("res://game/tune.gd")

var _data := GameData.new()


func _init() -> void:
	_data.load_all()


func test_notes_are_read() -> void:
	var tune := Tune.new({ "beats_per_minute": 120, "melody": "A3/1 -/.5 C#4/1.5", "bass": "A2/4" })
	check_eq(tune.notes.map(func(note: Dictionary) -> Array: return [note.time, note.semitones]), [[0.0, 0], [0.0, -12], [0.75, 4]], "notes")
	check_eq(tune.seconds, 2.0, "length")


func test_shipped_tunes_have_no_wrong_notes() -> void:
	for season: String in _data.music:
		var errors := PackedStringArray()
		var tune := Tune.new(_data.music[season], errors)
		check_eq(errors, PackedStringArray(), "wrong notes in " + season)
		var ends := {}
		for voice: String in ["melody", "bass"]:
			ends[voice] = 0.0
			for word: String in _data.music[season][voice].split(" ", false):
				ends[voice] += word.split("/")[1].to_float()
		check_eq(ends.melody, ends.bass, "beats of both voices in " + season)
		for note in tune.notes:
			check(note.semitones >= -14 and note.semitones <= 24, "%s stays in the range of the strings" % season)


func test_recordings_are_neither_silent_nor_too_loud() -> void:
	for table: Dictionary in [Sound.SOUNDS, Sound.NATURE, { "string": Sound.STRING }]:
		for id: String in table:
			var loudest := 0
			var file := FileAccess.get_file_as_bytes("res://game/sound/%s.wav" % id)
			for at in range(44, file.size(), 2):
				loudest = maxi(loudest, absi(file.decode_s16(at)))
			check(loudest > 5000 and loudest < 32000, "loudness of %s: %d" % [id, loudest])
