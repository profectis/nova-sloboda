extends Control
## A building as it looks on the map in summer. Large ones show their most typical part.

const BuildingArt := preload("res://game/world/building_art.gd")

const SCALE := 2
const SIZE := Vector2(72, 68)

var _type: String
var _building_size: Vector2i ## In tiles


func _init(type: String, building_size: Vector2i) -> void:
	_type = type
	_building_size = building_size
	custom_minimum_size = SIZE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var drawn := Vector2(_building_size * 16 * SCALE)
	var top := 14.0 if drawn.y > SIZE.y else (SIZE.y - drawn.y) / (1.0 if drawn.y > 40.0 else 2.0) # Room for the cross on the church
	draw_set_transform(Vector2(roundf((SIZE.x - drawn.x) / 2.0), top), 0.0, Vector2.ONE * SCALE)
	BuildingArt.new().draw(self, _type, Vector2i.ZERO)
