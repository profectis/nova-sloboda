extends RefCounted
## All Sloboda content from data/. Use it only if `errors` is empty after load_all().

const DataReader := preload("res://core/data_reader.gd")
const TileGrid := preload("res://core/tile_grid.gd")

const TIME_FILE := "balance/time.json"
const ECONOMY_FILE := "balance/economy.json"
const RESOURCES_FILE := "resources.json"
const BUILDINGS_FILE := "buildings.json"
const START_PLACES_FILE := "start_places.json"
const TERRAIN_FILE := "terrain.json"
const MAP_FILE := "maps/%s.json"

const TIME_SCHEMA := {
	"days_per_season": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"seconds_per_day": { "type": DataReader.NUMBER, "above": 0 },
}
## Food, fuel and yields are amounts per season.
const ECONOMY_SCHEMA := {
	"food": { "type": DataReader.TEXT },
	"food_per_family": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"fuel": { "type": DataReader.TEXT },
	"fuel_per_home": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"base_storage": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"harvest_day": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"trouble_check_days": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
}
const RESOURCE_SCHEMA := {
	"name": { "type": DataReader.TEXT },
}
const BUILDING_SCHEMA := {
	"name": { "type": DataReader.TEXT },
	"info": { "type": DataReader.TEXT },
	"width": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"height": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"cost": { "type": DataReader.AMOUNTS },
	"housing": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"workers": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"storage": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"produces": { "type": DataReader.AMOUNTS, "default": {} },
	"harvest": { "type": DataReader.AMOUNTS, "default": {} },
	"near_terrain": { "type": DataReader.TEXT, "default": "" },
	"near_radius": { "type": DataReader.WHOLE_NUMBER, "min": 1, "default": 1 },
	"near_tiles_needed": { "type": DataReader.WHOLE_NUMBER, "min": 1, "default": 1 },
}
const TERRAIN_SCHEMA := {
	"buildable": { "type": DataReader.FLAG },
}
const START_PLACE_SCHEMA := {
	"name": { "type": DataReader.TEXT },
	"start_year": { "type": DataReader.WHOLE_NUMBER, "min": 1648 },
	"years": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"camp_x": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"camp_y": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"families": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"stock": { "type": DataReader.AMOUNTS },
	"buildings": { "type": DataReader.RECORDS, "schema": {
		"type": { "type": DataReader.TEXT },
		"x": { "type": DataReader.WHOLE_NUMBER },
		"y": { "type": DataReader.WHOLE_NUMBER },
	} },
}

var time := {}
var economy := {}
var resources := {}
var buildings := {}
var start_places := {}
var terrain := {}
var maps := {} ## TileGrid by start place
var errors: PackedStringArray = []


func load_all(folder := "res://data") -> void:
	var reader := DataReader.new()
	time = reader.read_record(folder.path_join(TIME_FILE), TIME_SCHEMA)
	economy = reader.read_record(folder.path_join(ECONOMY_FILE), ECONOMY_SCHEMA)
	resources = reader.read_table(folder.path_join(RESOURCES_FILE), RESOURCE_SCHEMA)
	buildings = reader.read_table(folder.path_join(BUILDINGS_FILE), BUILDING_SCHEMA)
	start_places = reader.read_table(folder.path_join(START_PLACES_FILE), START_PLACE_SCHEMA)
	terrain = reader.read_table(folder.path_join(TERRAIN_FILE), TERRAIN_SCHEMA)
	for place: String in start_places:
		var path := folder.path_join(MAP_FILE % place)
		maps[place] = TileGrid.from_record(reader.read_record(path, TileGrid.SCHEMA), terrain, reader, path)
	if not resources.is_empty(): # Otherwise its own error is enough.
		for field: String in ["cost", "produces", "harvest"]:
			_check_resource_ids(reader, buildings, field, folder.path_join(BUILDINGS_FILE))
		for field: String in ["food", "fuel"]:
			if economy.has(field) and not resources.has(economy[field]):
				reader.add_error(folder.path_join(ECONOMY_FILE), field, "is not a resource from " + RESOURCES_FILE)
		_check_resource_ids(reader, start_places, "stock", folder.path_join(START_PLACES_FILE))
	for id: String in buildings:
		var near: String = buildings[id].get("near_terrain", "")
		if not near.is_empty() and not terrain.has(near):
			reader.add_error(folder.path_join(BUILDINGS_FILE), id + ".near_terrain", "is not a terrain from " + TERRAIN_FILE)
	for id: String in start_places:
		for building: Dictionary in start_places[id].get("buildings", []):
			if not buildings.has(building.get("type", "")):
				reader.add_error(folder.path_join(START_PLACES_FILE), id + ".buildings", "has an unknown type: %s" % building.get("type", ""))
	errors = reader.errors


func _check_resource_ids(reader: DataReader, table: Dictionary, field: String, source: String) -> void:
	for id: String in table:
		for resource: String in table[id].get(field, {}):
			if not resources.has(resource):
				reader.add_error(source, "%s.%s.%s" % [id, field, resource],
						"is not a resource from " + RESOURCES_FILE)
