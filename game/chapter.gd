extends RefCounted
## One playable chapter: a start place from its first spring for a fixed number of years.

const Calendar := preload("res://core/calendar.gd")
const GameData := preload("res://game/game_data.gd")
const Settlement := preload("res://core/settlement.gd")

var settlement: Settlement
var place: Dictionary


func _init(data: GameData, place_id: String) -> void:
	place = data.start_places[place_id]
	settlement = Settlement.new(Calendar.new(place.start_year, data.time.days_per_season),
			data.maps[place_id], data.buildings, data.economy)
	settlement.families = place.families
	settlement.free_until_year = place.start_year + place.free_years
	for resource: String in place.stock:
		settlement.stores.add(resource, place.stock[resource])
	for building: Dictionary in place.buildings:
		settlement.add_building(building.type, Vector2i(building.x, building.y))


func is_over() -> bool:
	return settlement.families == 0 or settlement.calendar.year >= place.start_year + place.years
