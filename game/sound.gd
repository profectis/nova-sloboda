extends Node
## Everything you hear: single sounds, the voices of nature and quiet music with long pauses.
## The files come from tools/sound/make_sounds.py, the tunes from data/music.json.

const Calendar := preload("res://core/calendar.gd")
const Daylight := preload("res://game/world/daylight.gd")
const Tune := preload("res://game/tune.gd")

const SOUNDS := {
	"build": preload("res://game/sound/build.wav"),
	"demolish": preload("res://game/sound/demolish.wav"),
	"card": preload("res://game/sound/card.wav"),
	"valka": preload("res://game/sound/valka.wav"),
	"coins": preload("res://game/sound/coins.wav"),
	"alarm": preload("res://game/sound/alarm.wav"),
}
const NATURE := {
	"birds": preload("res://game/sound/birds.wav"),
	"crickets": preload("res://game/sound/crickets.wav"),
	"wind": preload("res://game/sound/wind.wav"),
}
const STRING := preload("res://game/sound/string.wav") ## Sounds as A3
const LOUDNESS := { "birds": 0.35, "crickets": 0.12, "wind": 0.3 }
const EFFECT_DB := -8.0
const MELODY_DB := -13.0
const BASS_DB := -17.0
const FIRST_PAUSE := 2.0
const PAUSE := Vector2(20.0, 45.0) ## Shortest and longest silence between two tunes, in seconds
const FADING := 0.4 ## Share of full loudness per second

var has_music := true
var has_sounds := true
var played := {} ## How often each sound was played, for tests

var _effects := AudioStreamPlayer.new()
var _strings := AudioStreamPlayer.new()
var _nature := {}
var _wanted := { "birds": 0.0, "crickets": 0.0, "wind": 0.0 }
var _tunes := {}
var _tune: Tune
var _next_note := 0
var _season := Calendar.SPRING
var _tune_time := -FIRST_PAUSE ## Below 0 during a pause


func _init(music: Dictionary) -> void:
	for season: String in music:
		_tunes[season] = Tune.new(music[season])
	for player: AudioStreamPlayer in [_effects, _strings]:
		player.stream = AudioStreamPolyphonic.new()
		player.stream.polyphony = 16
		add_child(player)
	for id: String in NATURE:
		var player := AudioStreamPlayer.new()
		player.stream = NATURE[id].duplicate()
		player.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		player.stream.loop_end = roundi(player.stream.get_length() * player.stream.mix_rate)
		player.volume_linear = 0.0
		_nature[id] = player
		add_child(player)


func _ready() -> void:
	_effects.play()
	_strings.play()
	for id: String in _nature:
		_nature[id].play()


## Otherwise their playbacks would outlive the game.
func _exit_tree() -> void:
	for player: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", true, false):
		player.stop()


func play(id: String) -> void:
	if has_sounds:
		played[id] = played.get(id, 0) + 1
		_effects.get_stream_playback().play_stream(SOUNDS[id], 0.0, EFFECT_DB)


## Tells what time of day and year it is in the village.
func follow(phase: float, season: String) -> void:
	_season = season
	var is_day := phase > 0.02 and phase < Daylight.day_share(season) - 0.03
	_wanted.birds = float(is_day and season != Calendar.WINTER) * (1.0 if season != Calendar.AUTUMN else 0.4)
	_wanted.crickets = float(not is_day and season == Calendar.SUMMER)
	_wanted.wind = 1.0 if season == Calendar.WINTER else 0.6 if season == Calendar.AUTUMN else 0.25


func _process(delta: float) -> void:
	for id: String in _nature:
		var goal: float = _wanted[id] * LOUDNESS[id] * float(has_sounds)
		_nature[id].volume_linear = move_toward(_nature[id].volume_linear, goal, FADING * LOUDNESS[id] * delta)
	if has_music:
		_play_music(delta)


func _play_music(delta: float) -> void:
	_tune_time += delta
	if _tune_time < 0.0:
		return
	if _tune == null:
		_tune = _tunes[_season]
		_next_note = 0
	while _next_note < _tune.notes.size() and _tune.notes[_next_note].time <= _tune_time:
		var note: Dictionary = _tune.notes[_next_note]
		_strings.get_stream_playback().play_stream(STRING, 0.0, MELODY_DB if note.voice == "melody" else BASS_DB,
				pow(2.0, note.semitones / 12.0))
		_next_note += 1
	if _tune_time > _tune.seconds:
		_tune = null
		_tune_time = -randf_range(PAUSE.x, PAUSE.y)
