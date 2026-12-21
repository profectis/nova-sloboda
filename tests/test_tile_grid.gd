extends "res://tests/support/test_case.gd"

const DataReader := preload("res://core/data_reader.gd")
const TileGrid := preload("res://core/tile_grid.gd")
const GameData := preload("res://game/game_data.gd")
const TERRAIN := { "meadow": { "buildable": true }, "forest": { "buildable": false } }
const LEGEND := { ".": "meadow", "T": "forest" }


func test_terrain_can_be_queried() -> void:
	var grid := TileGrid.from_record({ "legend": LEGEND, "rows": ["..T", "T.."] }, TERRAIN, DataReader.new(), "x")
	check_eq(grid.size, Vector2i(3, 2), "size")
	check_eq(grid.terrain_at(Vector2i(2, 0)), "forest", "terrain")
	check_eq(grid.terrain_at(Vector2i(3, 0)), "", "terrain outside")
	check_eq(grid.is_buildable(Vector2i(0, 0)), true, "meadow is buildable")
	check_eq(grid.is_buildable(Vector2i(0, 1)), false, "forest is not buildable")
	check_eq(grid.is_buildable(Vector2i(-1, 0)), false, "outside is not buildable")


func test_nearby_terrain_is_counted_up_to_the_map_edge() -> void:
	var grid := TileGrid.from_record({ "legend": LEGEND, "rows": ["T...T", ".....", "..T.."] }, TERRAIN, DataReader.new(), "x")
	check_eq(grid.count_near(Rect2i(0, 1, 1, 1), "forest", 1), 1, "radius 1")
	check_eq(grid.count_near(Rect2i(0, 1, 1, 1), "forest", 2), 2, "radius 2")
	check_eq(grid.count_near(Rect2i(0, 0, 1, 1), "forest", 1), 0, "the area itself does not count")


func test_broken_maps_are_reported() -> void:
	var reader := DataReader.new()
	TileGrid.from_record({ "legend": { ".": "meadow", "S": "swamp" }, "rows": ["..", ".", ".x"] }, TERRAIN, reader, "x")
	check_eq(reader.errors, PackedStringArray([
		"x: legend.S is not a known terrain: swamp",
		"x: rows[1] has 1 tiles instead of 2",
		"x: rows[2] uses 'x', which is not in the legend",
	]), "errors")


func test_dykanka_has_all_terrains() -> void:
	var data := GameData.new()
	data.load_all()
	var grid: TileGrid = data.maps.dykanka
	check_eq(grid.size, Vector2i(40, 24), "size")
	for terrain: String in data.terrain:
		check(grid.count_near(Rect2i(0, 0, 0, 0), terrain, 40) > 0, "%s exists on the map" % terrain)
