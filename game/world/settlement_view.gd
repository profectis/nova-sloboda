extends Node2D
## Draws buildings and the building preview. Everything that moves is in life_view.gd.
## Call queue_redraw() after every change.

const BuildingArt := preload("res://game/world/building_art.gd")
const Calendar := preload("res://core/calendar.gd")
const Palette := preload("res://game/world/palette.gd")
const Settlement := preload("res://core/settlement.gd")

const TILE := 16

var settlement: Settlement
var camp: Vector2i ## Tile where families without a home stay
var preview := {} ## Empty or { "area", "allowed", "reach" in tiles }

var _art := BuildingArt.new()


func _draw() -> void:
	if settlement == null:
		return
	var homes_in_use := settlement.families - settlement.homeless_families()
	var order := settlement.buildings.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.area.end.y < b.area.end.y)
	var working := settlement.working_buildings()
	_art.season = settlement.calendar.season
	for building: Dictionary in order:
		_art.is_sown = building.sown
		_art.is_working = building in working
		var is_empty: bool = building.type == "khata" and _khata_index(building) >= homes_in_use
		_art.is_lit = _is_winter() and not is_empty and not settlement.troubles_today.has(Settlement.COLD)
		_art.draw(self, building.type, building.area.position * TILE)
	if settlement.homeless_families() > 0:
		_draw_camp()
	if not preview.is_empty():
		_draw_preview()


func _khata_index(building: Dictionary) -> int:
	return settlement.buildings.filter(func(b: Dictionary) -> bool: return b.type == "khata").find(building)


func _is_winter() -> bool:
	return settlement.calendar.season == Calendar.WINTER


func _box(corner: Vector2i, x: int, y: int, width: int, height: int, color: Color) -> void:
	draw_rect(Rect2(corner + Vector2i(x, y), Vector2(width, height)), color)


## The logs of the fire. The flames move, so they are in life_view.gd.
func _draw_camp() -> void:
	_box(camp * TILE, 5, 11, 6, 2, Palette.BLACK_EARTH)


func _draw_preview() -> void:
	var area: Rect2i = preview.area
	var color := Palette.DEEP_GREEN if preview.allowed else Palette.KALYNA_RED
	var rect := Rect2(area.position * TILE, area.size * TILE)
	draw_rect(rect, Color(color, 0.45))
	draw_rect(rect.grow(-0.5), color, false, 1.0)
	if preview.reach > 0:
		var reach := rect.grow(preview.reach * TILE)
		draw_rect(reach.grow(-0.5), Color(Palette.LIME_WHITE, 0.7), false, 1.0)
