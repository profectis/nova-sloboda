extends RefCounted
## All Sloboda content from data/. Use it only if `errors` is empty after load_all().

const DataReader := preload("res://core/data_reader.gd")
const TileGrid := preload("res://core/tile_grid.gd")

const TIME_FILE := "balance/time.json"
const RESOURCES_FILE := "resources.json"
const BUILDINGS_FILE := "buildings.json"
const START_PLACES_FILE := "start_places.json"
const TERRAIN_FILE := "terrain.json"
const MAP_FILE := "maps/%s.json"

const TIME_SCHEMA := {
	"days_per_season": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"seconds_per_day": { "type": DataReader.NUMBER, "above": 0 },
}
const RESOURCE_SCHEMA := {
	"name": { "type": DataReader.TEXT },
}
const BUILDING_SCHEMA := {
	"name": { "type": DataReader.TEXT },
	"width": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"height": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"cost": { "type": DataReader.AMOUNTS },
}
const TERRAIN_SCHEMA := {
	"buildable": { "type": DataReader.FLAG },
}
const START_PLACE_SCHEMA := {
	"name": { "type": DataReader.TEXT },
	"start_year": { "type": DataReader.WHOLE_NUMBER, "min": 1648 },
	"families": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"stock": { "type": DataReader.AMOUNTS },
}

var time := {}
var resources := {}
var buildings := {}
var start_places := {}
var terrain := {}
var maps := {} ## TileGrid by start place
var errors: PackedStringArray = []


func load_all(folder := "res://data") -> void:
	var reader := DataReader.new()
	time = reader.read_record(folder.path_join(TIME_FILE), TIME_SCHEMA)
	resources = reader.read_table(folder.path_join(RESOURCES_FILE), RESOURCE_SCHEMA)
	buildings = reader.read_table(folder.path_join(BUILDINGS_FILE), BUILDING_SCHEMA)
	start_places = reader.read_table(folder.path_join(START_PLACES_FILE), START_PLACE_SCHEMA)
	terrain = reader.read_table(folder.path_join(TERRAIN_FILE), TERRAIN_SCHEMA)
	for place: String in start_places:
		var path := folder.path_join(MAP_FILE % place)
		maps[place] = TileGrid.from_record(reader.read_record(path, TileGrid.SCHEMA), terrain, reader, path)
	if not resources.is_empty(): # Otherwise its own error is enough.
		_check_resource_ids(reader, buildings, "cost", folder.path_join(BUILDINGS_FILE))
		_check_resource_ids(reader, start_places, "stock", folder.path_join(START_PLACES_FILE))
	errors = reader.errors


func _check_resource_ids(reader: DataReader, table: Dictionary, field: String, source: String) -> void:
	for id: String in table:
		for resource: String in table[id].get(field, {}):
			if not resources.has(resource):
				reader.add_error(source, "%s.%s.%s" % [id, field, resource],
						"is not a resource from " + RESOURCES_FILE)
