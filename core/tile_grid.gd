extends RefCounted
## The terrain of a map: one terrain ID per tile. The file format has a legend
## (one character per terrain) and one text per row, so maps stay readable.

const DataReader := preload("res://core/data_reader.gd")
const SCHEMA := {
	"legend": { "type": DataReader.TEXT_BY_ID },
	"rows": { "type": DataReader.TEXTS },
}

var size := Vector2i.ZERO

var _terrain: PackedStringArray = [] # Row by row
var _terrain_types := {}


## Problems are added to the reader. `terrain_types` maps terrain IDs to their properties.
static func from_record(record: Dictionary, terrain_types: Dictionary, reader: DataReader, source: String) -> RefCounted:
	var grid := new()
	grid._terrain_types = terrain_types
	var legend: Dictionary = record.get("legend", {})
	var rows: Array = record.get("rows", [])
	for mark: String in legend:
		if not terrain_types.has(legend[mark]):
			reader.add_error(source, "legend." + mark, "is not a known terrain: " + legend[mark])
	if rows.is_empty():
		return grid
	grid.size = Vector2i(rows[0].length(), rows.size())
	for y in rows.size():
		if rows[y].length() != grid.size.x:
			reader.add_error(source, "rows[%d]" % y, "has %d tiles instead of %d" % [rows[y].length(), grid.size.x])
		for mark: String in rows[y]:
			if not legend.has(mark):
				reader.add_error(source, "rows[%d]" % y, "uses '%s', which is not in the legend" % mark)
			grid._terrain.append(legend.get(mark, ""))
	return grid


func contains(tile: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(tile)


## Empty outside of the map.
func terrain_at(tile: Vector2i) -> String:
	return _terrain[tile.y * size.x + tile.x] if contains(tile) else ""


func is_buildable(tile: Vector2i) -> bool:
	return contains(tile) and _terrain_types[terrain_at(tile)].buildable


## Counts tiles of a terrain in a square around the area, without the area itself.
func count_near(area: Rect2i, terrain: String, radius: int) -> int:
	var count := 0
	var search := area.grow(radius).intersection(Rect2i(Vector2i.ZERO, size))
	for y in range(search.position.y, search.end.y):
		for x in range(search.position.x, search.end.x):
			var tile := Vector2i(x, y)
			if terrain_at(tile) == terrain and not area.has_point(tile):
				count += 1
	return count
