extends RefCounted
## A small piece for plucked strings, written as text such as "A4/1 C#5/.5 -/2":
## note and octave, or - for a rest, then the length in beats.

const SEMITONES := { "C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2 }

## Records with "time" in seconds and "semitones" from A3, in the order they sound.
var notes: Array[Dictionary] = []
var seconds := 0.0


## `errors` collects words that are not notes.
func _init(record: Dictionary, errors: PackedStringArray = []) -> void:
	for voice: String in ["melody", "bass"]:
		var beat := 0.0
		for word: String in record[voice].split(" ", false):
			var parts := word.split("/")
			if parts.size() != 2 or parts[1].to_float() <= 0.0 or parts[0] != "-" and not is_note(parts[0]):
				errors.append(word)
				continue
			if parts[0] != "-":
				notes.append({ "time": beat * 60.0 / record.beats_per_minute, "semitones": _semitones(parts[0]), "voice": voice })
			beat += parts[1].to_float()
		seconds = maxf(seconds, beat * 60.0 / record.beats_per_minute)
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)


static func is_note(text: String) -> bool:
	return text.length() in [2, 3] and SEMITONES.has(text[0]) and text[-1].is_valid_int() and (text.length() == 2 or text[1] == "#")


static func _semitones(note: String) -> int:
	return SEMITONES[note[0]] + int(note.length() == 3) + (int(note[-1]) - 3) * 12
