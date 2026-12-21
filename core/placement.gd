extends RefCounted
## Rules for where a building may stand. A refusal is an ID, the UI has the text for it.

const TileGrid := preload("res://core/tile_grid.gd")

const OK := ""
const OUTSIDE := "outside"
const TERRAIN := "terrain"
const OCCUPIED := "occupied"
const NEAR_TERRAIN := "near_terrain"


static func area_of(definition: Dictionary, position: Vector2i) -> Rect2i:
	return Rect2i(position, Vector2i(definition.width, definition.height))


## `buildings` are records with an "area". Returns OK or the first reason against it.
static func check_site(grid: TileGrid, buildings: Array[Dictionary], definition: Dictionary, position: Vector2i) -> String:
	var area := area_of(definition, position)
	if not Rect2i(Vector2i.ZERO, grid.size).encloses(area):
		return OUTSIDE
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if not grid.is_buildable(Vector2i(x, y)):
				return TERRAIN
	for building in buildings:
		if building.area.intersects(area):
			return OCCUPIED
	if yield_share(grid, definition, position) <= 0.0:
		return NEAR_TERRAIN
	return OK


## How well a building works here, from 0 to 1. Only buildings that need
## a terrain nearby depend on their site.
static func yield_share(grid: TileGrid, definition: Dictionary, position: Vector2i) -> float:
	if definition.near_terrain.is_empty():
		return 1.0
	var found := grid.count_near(area_of(definition, position), definition.near_terrain, definition.near_radius)
	return minf(1.0, float(found) / definition.near_tiles_needed)
