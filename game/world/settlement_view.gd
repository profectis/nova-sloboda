extends Node2D
## Draws buildings, families and the building preview with placeholder shapes.
## Call queue_redraw() after every change.

const Calendar := preload("res://core/calendar.gd")
const Palette := preload("res://game/world/palette.gd")
const Settlement := preload("res://core/settlement.gd")

const TILE := 16
const WINDOW_LIGHT := Color("ffe08a")

var settlement: Settlement
var camp: Vector2i ## Tile where families without a home stay
var preview := {} ## Empty or { "area", "allowed", "reach" in tiles }


func _draw() -> void:
	if settlement == null:
		return
	var homes_in_use := settlement.families - settlement.homeless_families()
	var order := settlement.buildings.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.area.end.y < b.area.end.y)
	var working := settlement.working_buildings()
	for building: Dictionary in order:
		var corner: Vector2i = building.area.position * TILE
		match building.type:
			"khata":
				var in_use := _khata_index(building) < homes_in_use
				_draw_khata(corner, in_use)
				if in_use:
					_draw_family(corner + Vector2i(24, 26))
			"field": _draw_field(corner, building)
			"woodcutter": _draw_woodcutter(corner, building in working)
			"granary": _draw_granary(corner)
			"church": _draw_church(corner)
	if settlement.homeless_families() > 0:
		_draw_camp(settlement.homeless_families())
	if not preview.is_empty():
		_draw_preview()


func _khata_index(building: Dictionary) -> int:
	return settlement.buildings.filter(func(b: Dictionary) -> bool: return b.type == "khata").find(building)


func _is_winter() -> bool:
	return settlement.calendar.season == Calendar.WINTER


func _box(corner: Vector2i, x: int, y: int, width: int, height: int, color: Color) -> void:
	draw_rect(Rect2(corner + Vector2i(x, y), Vector2(width, height)), color)


func _draw_roof(corner: Vector2i, x: int, y: int, width: int, height: int) -> void:
	var color := Palette.STRAW
	var line := Palette.mix(Palette.STRAW, Palette.BLACK_EARTH, 0.3)
	if _is_winter():
		color = Palette.LIME_WHITE
		line = Palette.mix(Palette.LIME_WHITE, Palette.DNIPRO_BLUE, 0.25)
	for row in height:
		var inset := maxi(0, 4 - row)
		_box(corner, x + inset, y + row, width - 2 * inset, 1, line if row % 4 == 3 else color)
	_box(corner, x, y + height, width, 1, Palette.mix(Palette.STRAW, Palette.BLACK_EARTH, 0.4))


func _draw_khata(corner: Vector2i, in_use: bool) -> void:
	var heated := in_use and _is_winter() and not settlement.troubles_today.has(Settlement.COLD)
	_box(corner, 4, 15, 24, 14, Palette.BLACK_EARTH)
	_box(corner, 5, 15, 22, 11, Palette.LIME_WHITE)
	_box(corner, 5, 26, 22, 2, Palette.KALYNA_RED)
	_box(corner, 18, 19, 5, 9, Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.25))
	_box(corner, 8, 19, 6, 5, Palette.BLACK_EARTH)
	_box(corner, 9, 20, 4, 3, WINDOW_LIGHT if heated else Palette.DNIPRO_BLUE)
	_box(corner, 21, 2, 3, 6, Palette.BLACK_EARTH)
	_draw_roof(corner, 2, 5, 28, 10)
	if heated:
		var smoke := Palette.mix(Palette.SNOW_BLUE, Palette.BLACK_EARTH, 0.35)
		_box(corner, 22, -1, 1, 2, smoke)
		_box(corner, 23, -4, 1, 2, smoke)
		_box(corner, 22, -7, 1, 2, smoke)


func _draw_field(corner: Vector2i, building: Dictionary) -> void:
	var earth := Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.2)
	var plants := Palette.BLACK_EARTH
	if _is_winter():
		earth = Palette.mix(Palette.SNOW_BLUE, Palette.BLACK_EARTH, 0.12)
		plants = Palette.mix(Palette.SNOW_BLUE, Palette.BLACK_EARTH, 0.25)
	elif building.sown:
		plants = Palette.STRAW if settlement.calendar.season == Calendar.SUMMER else Palette.DEEP_GREEN
	_box(corner, 1, 1, 46, 46, earth)
	for row in range(4, 46, 5):
		_box(corner, 3, row, 42, 3 if building.sown else 1, plants)


func _draw_woodcutter(corner: Vector2i, working: bool) -> void:
	var wood := Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.35)
	_box(corner, 3, 15, 18, 14, Palette.BLACK_EARTH)
	_box(corner, 4, 16, 16, 12, wood)
	_box(corner, 9, 19, 6, 9, Palette.BLACK_EARTH)
	_draw_roof(corner, 1, 7, 22, 8)
	for row in 3:
		_box(corner, 23, 28 - row * 4, 8, 3, wood)
		_box(corner, 23, 28 - row * 4, 2, 3, Palette.STRAW)
	if not working: # Boarded up while no family works here
		_box(corner, 8, 22, 8, 2, Palette.KALYNA_RED)


func _draw_granary(corner: Vector2i) -> void:
	var wood := Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.25)
	_box(corner, 4, 14, 24, 15, Palette.BLACK_EARTH)
	for row in range(15, 28, 3):
		_box(corner, 5, row, 22, 2, wood)
	_box(corner, 12, 19, 8, 9, Palette.BLACK_EARTH)
	_draw_roof(corner, 2, 3, 28, 11)


## Wooden church with three domes, 3 by 3 tiles.
func _draw_church(corner: Vector2i) -> void:
	var wood := Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.3)
	var dome := Palette.LIME_WHITE if _is_winter() else Palette.DEEP_GREEN
	for part: Array in [[7, 14, 10], [31, 14, 10], [18, 4, 12]]: # x, y and width of each tower
		var x: int = part[0]
		var y: int = part[1]
		var width: int = part[2]
		_box(corner, x, y + 6, width, 24, Palette.BLACK_EARTH)
		_box(corner, x + 1, y + 7, width - 2, 22, wood)
		_box(corner, x, y + 1, width, 5, dome)
		_box(corner, x + 2, y - 1, width - 4, 2, dome)
		@warning_ignore("integer_division")
		var middle := x + width / 2
		_box(corner, middle, y - 6, 1, 5, Palette.STRAW)
		_box(corner, middle - 1, y - 5, 3, 1, Palette.STRAW)
	_box(corner, 3, 28, 42, 18, Palette.BLACK_EARTH)
	for row in range(29, 45, 3):
		_box(corner, 4, row, 40, 2, wood)
	_box(corner, 20, 34, 8, 12, Palette.BLACK_EARTH)
	for x: int in [10, 34]:
		_box(corner, x, 34, 4, 4, WINDOW_LIGHT if _is_winter() else Palette.DNIPRO_BLUE)


## One figure stands for one family.
func _draw_family(at: Vector2i) -> void:
	_box(at, 0, 0, 3, 2, Palette.STRAW)
	_box(at, 0, 2, 3, 2, Palette.LIME_WHITE)
	_box(at, 0, 4, 3, 2, Palette.KALYNA_RED)
	_box(at, 0, 6, 3, 1, Palette.BLACK_EARTH)


func _draw_camp(count: int) -> void:
	var fire := camp * TILE + Vector2i(6, 8)
	_box(fire, -1, 3, 6, 2, Palette.BLACK_EARTH)
	_box(fire, 0, 0, 4, 3, Palette.KALYNA_RED)
	_box(fire, 1, 1, 2, 2, WINDOW_LIGHT)
	for i in count:
		var side := -1 if i % 2 == 0 else 1
		@warning_ignore("integer_division")
		_draw_family(fire + Vector2i(1 + side * (7 + i / 2 * 5), i % 3))


func _draw_preview() -> void:
	var area: Rect2i = preview.area
	var color := Palette.DEEP_GREEN if preview.allowed else Palette.KALYNA_RED
	var rect := Rect2(area.position * TILE, area.size * TILE)
	draw_rect(rect, Color(color, 0.45))
	draw_rect(rect.grow(-0.5), color, false, 1.0)
	if preview.reach > 0:
		var reach := rect.grow(preview.reach * TILE)
		draw_rect(reach.grow(-0.5), Color(Palette.LIME_WHITE, 0.7), false, 1.0)
