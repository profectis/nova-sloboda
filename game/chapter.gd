extends RefCounted
## One playable chapter: a start place from its first spring for a fixed number of years.
## After that the player may go on without an end.

const Calendar := preload("res://core/calendar.gd")
const DataReader := preload("res://core/data_reader.gd")
const GameData := preload("res://game/game_data.gd")
const Settlement := preload("res://core/settlement.gd")
const Valka := preload("res://game/valka.gd")
const Story := preload("res://game/story.gd")

const SAVE_SCHEMA := {
	"place": { "type": DataReader.TEXT },
	"plays_on": { "type": DataReader.FLAG },
	"arrived": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"left": { "type": DataReader.AMOUNTS },
	"random": { "type": DataReader.TEXT, "default": "1" }, ## JSON cannot hold such large numbers
	"story": { "type": DataReader.RECORD, "schema": Story.SAVE_SCHEMA, "default": {} }, ## Empty in old saves
	"valka": { "type": DataReader.RECORD, "schema": Valka.SAVE_SCHEMA, "default": {} },
	"settlement": { "type": DataReader.RECORD, "schema": Settlement.SAVE_SCHEMA },
}

var place_id: String
var settlement: Settlement
var story: Story
var valka: Valka
var place: Dictionary
## The player went on after the last year.
var plays_on := false
## Families that arrived, and families that left by trouble.
var arrived := 0
var left := {}

var _random := RandomNumberGenerator.new()


## The same `luck` always brings the same chances.
func _init(data: GameData, new_place_id: String, luck := 1) -> void:
	_random.seed = luck
	place_id = new_place_id
	place = data.start_places[place_id]
	settlement = Settlement.new(Calendar.new(place.start_year, data.time.days_per_season),
			data.maps[place_id], data.buildings, data.economy)
	settlement.families = place.families
	settlement.permits.assign(place.permits)
	settlement.free_until_year = place.start_year + place.free_years
	for resource: String in place.stock:
		settlement.stores.add(resource, place.stock[resource])
	for building: Dictionary in place.buildings:
		settlement.add_building(building.type, Vector2i(building.x, building.y))
	story = Story.new(data, place_id, settlement, _random)
	valka = Valka.new(data.trade, settlement, _random)


func advance_day() -> Array[Dictionary]:
	var events := settlement.advance_day()
	events.append_array(valka.advance_day())
	events.append_array(story.advance_day())
	for event in events:
		if event.kind == Settlement.EVENT_ARRIVED:
			arrived += event.count
		elif event.kind == Settlement.EVENT_FAMILY_LEFT:
			left[event.trouble] = left.get(event.trouble, 0) + 1
		elif event.kind == Story.EVENT_GUEST_STAYED:
			arrived += 1
	return events


## Answers the open card, see Story.choose().
func choose(index: int) -> Dictionary:
	var before := settlement.families
	var outcome := story.choose(index)
	arrived += maxi(0, settlement.families - before)
	return outcome


func is_over() -> bool:
	return not plays_on and settlement.calendar.year >= place.start_year + place.years


func to_save() -> Dictionary:
	return { "place": place_id, "plays_on": plays_on, "arrived": arrived, "left": left.duplicate(),
			"random": str(_random.state), "story": story.to_save(), "valka": valka.to_save(),
			"settlement": settlement.to_save() }


## Returns null if the record does not fit the game data.
static func from_save(data: GameData, save: Dictionary) -> RefCounted:
	if not data.start_places.has(save.place):
		return null
	for building: Dictionary in save.settlement.buildings:
		if not data.buildings.has(building.type):
			return null
	var chapter := new(data, save.place)
	chapter.plays_on = save.plays_on
	chapter.arrived = save.arrived
	chapter.left = save.left
	chapter.settlement.restore(save.settlement)
	for permit: String in chapter.place.permits:
		if not permit in chapter.settlement.permits:
			chapter.settlement.permits.append(permit)
	if not save.story.is_empty():
		chapter._random.state = int(save.random)
		chapter.story.restore(save.story)
	if not save.valka.is_empty():
		chapter.valka.restore(save.valka)
	return chapter
