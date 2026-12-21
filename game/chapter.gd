extends RefCounted
## One playable chapter: a start place from its first spring for a fixed number of years.
## After that the player may go on without an end.

const Calendar := preload("res://core/calendar.gd")
const DataReader := preload("res://core/data_reader.gd")
const GameData := preload("res://game/game_data.gd")
const Settlement := preload("res://core/settlement.gd")

const SAVE_SCHEMA := {
	"place": { "type": DataReader.TEXT },
	"plays_on": { "type": DataReader.FLAG },
	"arrived": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"left": { "type": DataReader.AMOUNTS },
	"settlement": { "type": DataReader.RECORD, "schema": Settlement.SAVE_SCHEMA },
}

var settlement: Settlement
var place: Dictionary
## The player went on after the last year.
var plays_on := false
## Families that arrived, and families that left by trouble.
var arrived := 0
var left := {}

var _place_id: String


func _init(data: GameData, place_id: String) -> void:
	_place_id = place_id
	place = data.start_places[place_id]
	settlement = Settlement.new(Calendar.new(place.start_year, data.time.days_per_season),
			data.maps[place_id], data.buildings, data.economy)
	settlement.families = place.families
	settlement.free_until_year = place.start_year + place.free_years
	for resource: String in place.stock:
		settlement.stores.add(resource, place.stock[resource])
	for building: Dictionary in place.buildings:
		settlement.add_building(building.type, Vector2i(building.x, building.y))


func advance_day() -> Array[Dictionary]:
	var events := settlement.advance_day()
	for event in events:
		if event.kind == Settlement.EVENT_ARRIVED:
			arrived += event.count
		elif event.kind == Settlement.EVENT_FAMILY_LEFT:
			left[event.trouble] = left.get(event.trouble, 0) + 1
	return events


func is_abandoned() -> bool:
	return settlement.families == 0


func is_over() -> bool:
	return is_abandoned() or (not plays_on and settlement.calendar.year >= place.start_year + place.years)


func to_save() -> Dictionary:
	return { "place": _place_id, "plays_on": plays_on, "arrived": arrived, "left": left.duplicate(),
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
	return chapter
