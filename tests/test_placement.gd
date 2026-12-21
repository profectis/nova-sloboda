extends "res://tests/support/test_case.gd"

const DataReader := preload("res://core/data_reader.gd")
const TileGrid := preload("res://core/tile_grid.gd")
const Placement := preload("res://core/placement.gd")
const HUT := { "width": 2, "height": 2, "near_terrain": "", "near_radius": 1, "near_tiles_needed": 1 }
const CUTTER := { "width": 1, "height": 1, "near_terrain": "forest", "near_radius": 1, "near_tiles_needed": 4 }

var _grid: TileGrid = TileGrid.from_record({
	"legend": { ".": "meadow", "T": "forest" },
	"rows": ["TT....", "T.....", "......", "......"],
}, { "meadow": { "buildable": true }, "forest": { "buildable": false } }, DataReader.new(), "x")


func test_free_meadow_is_allowed() -> void:
	_check_reason(HUT, Vector2i(2, 0), Placement.OK)
	_check_reason(HUT, Vector2i(4, 2), Placement.OK)


func test_every_refusal_has_its_reason() -> void:
	_check_reason(HUT, Vector2i(5, 0), Placement.OUTSIDE)
	_check_reason(HUT, Vector2i(-1, 0), Placement.OUTSIDE)
	_check_reason(HUT, Vector2i(1, 0), Placement.TERRAIN)
	_check_reason(HUT, Vector2i(3, 2), Placement.OCCUPIED, [{ "area": Rect2i(4, 2, 2, 2) }])
	_check_reason(CUTTER, Vector2i(5, 3), Placement.NEAR_TERRAIN)


func test_neighbours_may_touch() -> void:
	_check_reason(HUT, Vector2i(2, 2), Placement.OK, [{ "area": Rect2i(4, 2, 2, 2) }])


func test_yield_depends_on_the_terrain_nearby() -> void:
	check_eq(Placement.yield_share(_grid, CUTTER, Vector2i(1, 1)), 0.75, "3 of 4 forest tiles")
	check_eq(Placement.yield_share(_grid, CUTTER, Vector2i(2, 1)), 0.25, "1 of 4 forest tiles")
	check_eq(Placement.yield_share(_grid, HUT, Vector2i(4, 2)), 1.0, "building without a need")


func _check_reason(definition: Dictionary, at: Vector2i, expected: String, buildings: Array[Dictionary] = []) -> void:
	check_eq(Placement.check_site(_grid, buildings, definition, at), expected, "reason at %s" % at)
