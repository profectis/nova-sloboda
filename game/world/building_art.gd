extends RefCounted
## Draws the buildings on any canvas, both on the map and as pictures in the building bar.

const Calendar := preload("res://core/calendar.gd")
const Palette := preload("res://game/world/palette.gd")

const WINDOW_LIGHT := Color("ffe08a")
const SHADOW := Color("3b2a2240")

var season := Calendar.SUMMER
var is_lit := false
var is_sown := true
var is_working := true

var _canvas: CanvasItem
var _corner: Vector2i


func draw(canvas: CanvasItem, type: String, corner: Vector2i) -> void:
	_canvas = canvas
	_corner = corner
	match type:
		"khata": _draw_khata()
		"field": _draw_field()
		"woodcutter": _draw_woodcutter()
		"granary": _draw_granary()
		"church": _draw_church()
		"chumak_yard": _draw_chumak_yard()
		"korchma": _draw_korchma()
		"palisade": _draw_palisade()
		"watchtower": _draw_watchtower()
		"zymivnyk": _draw_zymivnyk()
		"sich": _draw_sich()


func _box(x: int, y: int, width: int, height: int, color: Color) -> void:
	_canvas.draw_rect(Rect2(_corner + Vector2i(x, y), Vector2(width, height)), color)


## Always the same number from 0 to `count` - 1 for the same place and index.
func _pick(index: int, count: int) -> int:
	return hash([_corner, index]) % count


func _is_winter() -> bool:
	return season == Calendar.WINTER


func _wood(share := 0.32) -> Color:
	return Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, share)


## Thatch in layers, narrower at the top. `height` without the eaves.
func _draw_thatch(x: int, y: int, width: int, height: int) -> void:
	var straw := Palette.STRAW
	var dark := Palette.mix(Palette.STRAW, Palette.BLACK_EARTH, 0.28)
	var light := Palette.mix(Palette.STRAW, Palette.LIME_WHITE, 0.4)
	if _is_winter():
		straw = Palette.LIME_WHITE
		dark = Palette.mix(Palette.LIME_WHITE, Palette.DNIPRO_BLUE, 0.22)
		light = Palette.LIME_WHITE
	for row in height:
		var inset := maxi(0, 5 - row) if row < 2 else maxi(0, 4 - row / 2)
		var left := x + inset
		var span := width - 2 * inset
		_box(left - 1, y + row, 1, 1, Palette.BLACK_EARTH)
		_box(left + span, y + row, 1, 1, Palette.BLACK_EARTH)
		_box(left, y + row, span, 1, light if row == 0 else straw)
		if row % 3 == 2:
			_box(left, y + row, span, 1, dark)
			for i in 3: # Gaps make the layers look like bundles.
				_box(left + _pick(row * 5 + i, maxi(1, span - 3)), y + row, 3, 1, straw)
		else:
			_box(left + _pick(row * 7, maxi(1, span - 2)), y + row, 2, 1, dark)
			_box(left + _pick(row * 7 + 1, maxi(1, span - 2)), y + row, 2, 1, light)
		_box(left + span - 2, y + row, 2, 1, dark)
	_box(x - 1, y + height, width + 2, 1, Palette.mix(Palette.STRAW, Palette.BLACK_EARTH, 0.35))
	_box(x, y + height + 1, width, 1, Palette.BLACK_EARTH)


func _draw_khata() -> void:
	var shade := Palette.mix(Palette.LIME_WHITE, Palette.STRAW, 0.22)
	_box(6, 28, 26, 3, SHADOW)
	_box(28, 17, 4, 11, SHADOW)
	_box(21, 1, 4, 7, Palette.BLACK_EARTH)
	_box(22, 2, 2, 5, Palette.LIME_WHITE)
	_box(4, 15, 24, 15, Palette.BLACK_EARTH)
	_box(5, 16, 22, 10, Palette.LIME_WHITE)
	_box(5, 16, 22, 2, shade)
	_box(25, 16, 2, 10, shade)
	_box(5, 26, 22, 3, Palette.KALYNA_RED)
	_box(5, 28, 22, 1, Palette.mix(Palette.KALYNA_RED, Palette.BLACK_EARTH, 0.4))
	_box(17, 18, 7, 11, Palette.BLACK_EARTH)
	_box(18, 19, 5, 10, _wood(0.3))
	_box(20, 19, 1, 10, _wood(0.15))
	_box(22, 24, 1, 1, Palette.STRAW)
	_box(7, 19, 8, 5, Palette.DNIPRO_BLUE) # Shutters
	_box(8, 19, 6, 5, Palette.BLACK_EARTH)
	_box(9, 20, 4, 3, WINDOW_LIGHT if is_lit else Palette.mix(Palette.DNIPRO_BLUE, Palette.SNOW_BLUE, 0.35))
	_box(11, 20, 1, 3, Palette.BLACK_EARTH if not is_lit else _wood())
	_draw_thatch(2, 4, 28, 10)
	match _pick(0, 3):
		0: _draw_kalyna(25, 21)
		1: _draw_fence(-1, 23, 6, true)
		2:
			_draw_fence(27, 24, 5, false)
			_draw_mallow(29, 19)


## Guelder rose with red berries.
func _draw_kalyna(x: int, y: int) -> void:
	if _is_winter():
		for twig: Rect2i in [Rect2i(3, 4, 1, 6), Rect2i(1, 3, 1, 3), Rect2i(2, 6, 1, 1), Rect2i(5, 2, 1, 4), Rect2i(4, 6, 1, 1)]:
			_box(x + twig.position.x, y + twig.position.y, twig.size.x, twig.size.y, Palette.BLACK_EARTH)
	else:
		_box(x + 1, y + 1, 5, 8, Palette.DEEP_GREEN)
		_box(x, y + 2, 7, 6, Palette.DEEP_GREEN)
		_box(x + 1, y + 2, 2, 2, Palette.mix(Palette.DEEP_GREEN, Palette.STEPPE_GRASS, 0.45))
		_box(x + 5, y + 5, 2, 3, Palette.mix(Palette.DEEP_GREEN, Palette.BLACK_EARTH, 0.35))
	var berries := Palette.LIME_WHITE if season == Calendar.SPRING else Palette.KALYNA_RED
	for spot: Vector2i in [Vector2i(2, 3), Vector2i(5, 3), Vector2i(1, 6), Vector2i(4, 6), Vector2i(3, 5)]:
		_box(x + spot.x, y + spot.y, 1, 1, berries)


## A wattle fence. Some have a jug drying on a post.
func _draw_fence(x: int, y: int, width: int, has_jug: bool) -> void:
	var twigs := _wood(0.45)
	_box(x, y + 2, width, 4, twigs)
	for row: int in [3, 5]:
		_box(x, y + row, width, 1, _wood(0.2))
	for post in range(0, width, 2):
		_box(x + post, y, 1, 7, _wood(0.12))
	if _is_winter():
		_box(x, y + 1, width, 1, Palette.LIME_WHITE)
	if has_jug:
		_box(x + 1, y - 2, 3, 3, Palette.mix(Palette.KALYNA_RED, Palette.STRAW, 0.5))
		_box(x + 2, y - 3, 1, 1, Palette.BLACK_EARTH)


func _draw_mallow(x: int, y: int) -> void:
	if _is_winter() or season == Calendar.SPRING:
		return
	_box(x, y, 1, 8, Palette.DEEP_GREEN)
	_box(x + 2, y + 2, 1, 6, Palette.DEEP_GREEN)
	for spot: Vector2i in [Vector2i(0, 0), Vector2i(1, 2), Vector2i(0, 4), Vector2i(2, 2), Vector2i(3, 4)]:
		_box(x + spot.x, y + spot.y, 1, 1, Palette.mix(Palette.KALYNA_RED, Palette.LIME_WHITE, 0.3))


func _draw_field() -> void:
	var earth := _wood(0.16)
	var plants := _wood(0.04)
	var light := _wood(0.26)
	if _is_winter():
		earth = Palette.mix(Palette.SNOW_BLUE, Palette.DNIPRO_BLUE, 0.14)
		plants = Palette.mix(Palette.SNOW_BLUE, Palette.DNIPRO_BLUE, 0.3)
		light = Palette.LIME_WHITE
	elif is_sown and season == Calendar.SUMMER:
		plants = Palette.STRAW
		earth = Palette.mix(Palette.STRAW, Palette.BLACK_EARTH, 0.35)
		light = Palette.mix(Palette.STRAW, Palette.LIME_WHITE, 0.45)
	elif is_sown:
		plants = Palette.DEEP_GREEN
		light = Palette.mix(Palette.DEEP_GREEN, Palette.STEPPE_GRASS, 0.5)
	if not _is_winter():
		_box(1, 1, 46, 46, Palette.mix(Palette.DEEP_GREEN, Palette.STEPPE_GRASS, 0.35))
	_box(2, 2, 44, 44, earth)
	for row in range(4, 45, 5):
		_box(3, row, 42, 3 if is_sown and not _is_winter() else 1, plants)
		for i in 5:
			var x := 3 + _pick(row * 9 + i, 39)
			_box(x, row + _pick(row * 9 + i + 50, 2), 3, 1, light)
			if is_sown and season != Calendar.WINTER: # Stalks stick out here and there.
				_box(3 + _pick(row * 9 + i + 90, 41), row - 1, 1, 1, plants)


func _draw_woodcutter() -> void:
	_box(5, 28, 26, 3, SHADOW)
	_box(3, 15, 18, 15, Palette.BLACK_EARTH)
	for row in range(16, 29, 3):
		_box(4, row, 16, 2, _wood())
	_box(8, 19, 8, 11, Palette.BLACK_EARTH)
	_box(9, 20, 6, 9, _wood(0.12))
	_draw_thatch(2, 6, 20, 8)
	for log_row in 3: # The woodpile
		for column in 3 - log_row:
			var x := 22 + column * 3 + log_row * 2 - (1 if log_row > 0 else 0)
			var y := 26 - log_row * 3
			_box(x, y, 3, 3, _wood(0.2))
			_box(x + 1, y + 1, 1, 1, Palette.STRAW)
	if _is_winter():
		_box(25, 19, 4, 1, Palette.LIME_WHITE)
	if not is_working: # Boarded up while no family works here
		_box(7, 22, 10, 2, Palette.KALYNA_RED)


func _draw_granary() -> void:
	_box(6, 28, 26, 3, SHADOW)
	_box(28, 17, 4, 11, SHADOW)
	_box(4, 14, 24, 14, Palette.BLACK_EARTH)
	for row in range(15, 27, 3):
		_box(5, row, 22, 2, _wood(0.38))
		_box(5 + _pick(row, 19), row, 3, 1, _wood(0.5))
	for x: int in [5, 25]: # Corner beams and feet against mice
		_box(x, 14, 2, 14, _wood(0.22))
		_box(x, 28, 2, 2, Palette.BLACK_EARTH)
	_box(11, 18, 10, 10, Palette.BLACK_EARTH)
	_box(12, 19, 8, 9, _wood(0.18))
	_box(15, 19, 1, 9, Palette.BLACK_EARTH)
	_draw_thatch(2, 3, 28, 10)
	if not _is_winter():
		_box(22, 25, 4, 4, Palette.mix(Palette.LIME_WHITE, Palette.STRAW, 0.3)) # A sack of grain
		_box(23, 24, 2, 1, Palette.STRAW)


## A shed, a hay stack and an ox cart behind a wattle fence, 3 by 2 tiles.
func _draw_chumak_yard() -> void:
	_box(3, 28, 44, 3, SHADOW)
	_box(1, 12, 46, 17, Palette.mix(_wood(0.38), Palette.SNOW_BLUE, 0.55) if _is_winter() else Palette.mix(_wood(0.38), Palette.STEPPE_GRASS, 0.35))
	_box(3, 13, 18, 14, Palette.BLACK_EARTH)
	for row in range(14, 26, 3):
		_box(4, row, 16, 2, _wood(0.36))
	_box(7, 17, 10, 10, Palette.BLACK_EARTH) # Open front
	_box(8, 22, 8, 5, Palette.mix(Palette.STRAW, Palette.BLACK_EARTH, 0.3))
	_draw_thatch(2, 4, 20, 8)
	_draw_cart(25, 14)
	for x: int in [0, 39]:
		_draw_fence(x, 24, 8, false)


## An empty ox cart with a long pole.
func _draw_cart(x: int, y: int) -> void:
	_box(x, y + 2, 16, 5, Palette.BLACK_EARTH)
	_box(x + 1, y + 3, 14, 3, _wood(0.5))
	_box(x + 1, y + 1, 14, 2, Palette.LIME_WHITE)
	_box(x + 3, y, 10, 1, Palette.LIME_WHITE)
	_box(x + 16, y + 6, 5, 1, _wood(0.4))
	for wheel: int in [x + 1, x + 10]:
		_box(wheel, y + 6, 5, 5, Palette.BLACK_EARTH)
		_box(wheel + 1, y + 7, 3, 3, _wood(0.45))
		_box(wheel + 2, y + 8, 1, 1, Palette.STRAW)


## A long inn with a lantern, a bench and barrels, 3 by 2 tiles.
func _draw_korchma() -> void:
	var shade := Palette.mix(Palette.LIME_WHITE, Palette.STRAW, 0.22)
	_box(5, 28, 42, 3, SHADOW)
	_box(33, 0, 4, 7, Palette.BLACK_EARTH)
	_box(34, 1, 2, 5, Palette.LIME_WHITE)
	_box(3, 14, 42, 16, Palette.BLACK_EARTH)
	_box(4, 15, 40, 11, Palette.LIME_WHITE)
	_box(4, 15, 40, 2, shade)
	_box(4, 26, 40, 3, Palette.DNIPRO_BLUE)
	_box(19, 17, 9, 12, Palette.BLACK_EARTH)
	_box(20, 18, 7, 11, _wood(0.3))
	_box(23, 18, 1, 11, Palette.BLACK_EARTH)
	for x: int in [7, 33]:
		_box(x, 18, 8, 6, Palette.KALYNA_RED)
		_box(x + 1, 18, 6, 6, Palette.BLACK_EARTH)
		_box(x + 2, 19, 4, 4, WINDOW_LIGHT if is_lit else Palette.mix(Palette.DNIPRO_BLUE, Palette.SNOW_BLUE, 0.35))
		_box(x + 4, 19, 1, 4, Palette.BLACK_EARTH)
	_draw_thatch(1, 4, 46, 9)
	_box(29, 15, 1, 3, Palette.BLACK_EARTH) # The sign: a jug
	_box(28, 18, 4, 4, Palette.STRAW)
	_box(29, 17, 2, 1, Palette.BLACK_EARTH)
	for x: int in [36, 41]: # Barrels
		_box(x, 25, 5, 6, Palette.BLACK_EARTH)
		_box(x + 1, 26, 3, 4, _wood(0.4))
		_box(x + 1, 28, 3, 1, Palette.BLACK_EARTH)


## Four pointed stakes. Neighbouring pieces join into a wall.
func _draw_palisade() -> void:
	_box(0, 14, 16, 2, SHADOW)
	for i in 4:
		var x := i * 4
		var top := _pick(i, 2)
		_box(x, 2 + top, 4, 13 - top, Palette.BLACK_EARTH)
		_box(x + 1, top + 1, 2, 2, Palette.BLACK_EARTH)
		_box(x + 1, 3 + top, 2, 11 - top, _wood(0.42))
		_box(x + 1, 3 + top, 1, 11 - top, _wood(0.55))
		if _is_winter():
			_box(x + 1, top + 1, 2, 2, Palette.LIME_WHITE)
	_box(0, 9, 16, 1, _wood(0.15))


## Four legs, a platform with a roof and a basket for the signal fire.
func _draw_watchtower() -> void:
	_box(6, 29, 22, 3, SHADOW)
	for x: int in [7, 22]:
		_box(x, 13, 3, 18, Palette.BLACK_EARTH)
		_box(x + 1, 13, 1, 17, _wood(0.4))
	for i in 11: # Crossed beams
		_box(10 + i, 17 + i, 2, 1, _wood(0.3))
		_box(20 - i, 17 + i, 2, 1, _wood(0.3))
	_box(4, 9, 24, 7, Palette.BLACK_EARTH)
	for x in range(5, 27, 3):
		_box(x, 10, 2, 5, _wood(0.42))
	for x: int in [6, 24]:
		_box(x, 4, 2, 6, Palette.BLACK_EARTH)
	for row in 5:
		_box(13 - row * 2, row, 6 + row * 4, 1, Palette.LIME_WHITE if _is_winter() else Palette.STRAW)
	_box(5, 5, 22, 1, Palette.BLACK_EARTH)
	_box(15, 6, 3, 3, WINDOW_LIGHT if is_lit else Palette.BLACK_EARTH)
	if is_lit:
		_box(16, 6, 1, 2, Palette.KALYNA_RED)


## A low farmhouse, a hay stack and a horse behind the fence, 3 by 2 tiles.
func _draw_zymivnyk() -> void:
	_box(3, 28, 44, 3, SHADOW)
	_box(3, 16, 22, 14, Palette.BLACK_EARTH)
	_box(4, 17, 20, 9, Palette.LIME_WHITE)
	_box(4, 26, 20, 3, _wood(0.3))
	_box(14, 19, 6, 10, Palette.BLACK_EARTH)
	_box(15, 20, 4, 9, _wood(0.3))
	_box(6, 19, 6, 5, Palette.BLACK_EARTH)
	_box(7, 20, 4, 3, WINDOW_LIGHT if is_lit else Palette.mix(Palette.DNIPRO_BLUE, Palette.SNOW_BLUE, 0.35))
	_draw_thatch(1, 7, 26, 8)
	for row in 8: # Hay
		var half := 2 + row / 2 + (1 if row > 2 else 0)
		_box(41 - half, 8 + row, half * 2, 1, Palette.LIME_WHITE if _is_winter() and row < 3 else Palette.mix(Palette.STRAW, Palette.STEPPE_GRASS, 0.4))
	var horse := Palette.mix(Palette.KALYNA_RED, Palette.BLACK_EARTH, 0.6)
	_box(31, 18, 9, 4, horse)
	_box(39, 14, 3, 5, horse)
	_box(41, 15, 3, 2, horse)
	_box(38, 13, 2, 5, Palette.BLACK_EARTH)
	_box(30, 18, 1, 5, Palette.BLACK_EARTH)
	for x: int in [31, 33, 37, 39]:
		_box(x, 22, 1, 5, Palette.BLACK_EARTH)
	_draw_fence(28, 23, 20, false)


## The camp of the Cossacks: a gate tower with a flag between palisades, long huts behind, 4 by 3 tiles.
func _draw_sich() -> void:
	_box(3, 45, 60, 3, SHADOW)
	_box(1, 12, 62, 32, Palette.mix(Palette.SNOW_BLUE, _wood(0.38), 0.3) if _is_winter() else Palette.mix(_wood(0.38), Palette.STEPPE_GRASS, 0.3))
	for x: int in [4, 38]: # Two huts
		_box(x + 1, 17, 20, 12, Palette.BLACK_EARTH)
		for row in range(18, 28, 3):
			_box(x + 2, row, 18, 2, _wood(0.36))
		_box(x + 8, 20, 6, 9, Palette.BLACK_EARTH)
		_draw_thatch(x - 1, 9, 24, 7)
	for x in range(0, 64, 4):
		if x < 24 or x >= 40:
			_box(x, 30 + _pick(x, 2), 4, 16, Palette.BLACK_EARTH)
			_box(x + 1, 29 + _pick(x, 2), 2, 16, _wood(0.42))
			_box(x + 1, 29 + _pick(x, 2), 1, 16, _wood(0.55))
	_box(0, 38, 64, 1, _wood(0.15))
	_box(23, 14, 18, 33, Palette.BLACK_EARTH)
	for row in range(15, 45, 3):
		_box(24, row, 16, 2, _wood(0.4))
	_box(27, 30, 10, 17, Palette.BLACK_EARTH)
	_box(28, 31, 8, 16, _wood(0.22))
	_box(31, 31, 1, 16, Palette.BLACK_EARTH)
	_box(29, 19, 6, 5, Palette.BLACK_EARTH)
	_box(30, 20, 4, 3, WINDOW_LIGHT if is_lit else Palette.DNIPRO_BLUE)
	for row in 6:
		_box(30 - row * 2, 8 + row, 4 + row * 4, 1, Palette.LIME_WHITE if _is_winter() else Palette.STRAW)
	_box(31, 0, 1, 9, Palette.BLACK_EARTH)
	_box(32, 0, 10, 5, Palette.KALYNA_RED)
	_box(35, 1, 3, 3, Palette.LIME_WHITE)


## Wooden church with three domes, 3 by 3 tiles.
func _draw_church() -> void:
	_box(6, 44, 42, 4, SHADOW)
	_box(45, 26, 3, 18, SHADOW)
	_draw_tower(7, 13, 10, 18)
	_draw_tower(31, 13, 10, 18)
	_draw_tower(17, 3, 14, 28)
	_box(3, 27, 42, 19, Palette.BLACK_EARTH)
	for row in range(30, 45, 3):
		_box(4, row, 40, 2, _wood(0.34))
		for i in 3:
			_box(4 + _pick(row + i, 37), row, 3, 1, _wood(0.46))
	var eaves := Palette.LIME_WHITE if _is_winter() else _wood(0.18)
	_box(1, 26, 46, 3, Palette.BLACK_EARTH)
	_box(2, 26, 44, 2, eaves)
	_box(19, 33, 10, 13, Palette.BLACK_EARTH)
	_box(20, 34, 8, 12, _wood(0.2))
	_box(23, 34, 1, 12, Palette.BLACK_EARTH)
	_box(23, 31, 2, 1, Palette.STRAW)
	for x: int in [9, 33]:
		_box(x, 33, 6, 6, Palette.BLACK_EARTH)
		_box(x + 1, 34, 4, 4, WINDOW_LIGHT if is_lit else Palette.DNIPRO_BLUE)


func _draw_tower(x: int, y: int, width: int, height: int) -> void:
	var dome := Palette.LIME_WHITE if _is_winter() else Palette.DEEP_GREEN
	var dome_light := Palette.LIME_WHITE if _is_winter() else Palette.mix(Palette.DEEP_GREEN, Palette.STEPPE_GRASS, 0.45)
	var dome_dark := Palette.mix(dome, Palette.DNIPRO_BLUE if _is_winter() else Palette.BLACK_EARTH, 0.3)
	_box(x, y + 6, width, height - 6, Palette.BLACK_EARTH)
	for row in range(y + 7, y + height, 3):
		_box(x + 1, row, width - 2, 2, _wood(0.4))
	_box(x + width / 2 - 1, y + 9, 2, 4, Palette.BLACK_EARTH)
	for row in 7: # Pear-shaped dome
		var inset: int = [4, 2, 1, 0, 0, 1, -1][row]
		if width < 12:
			inset = mini(inset, 3)
		_box(x + inset, y + row, width - 2 * inset, 1, dome)
		_box(x + inset, y + row, 2, 1, dome_light)
		_box(x + width - inset - 2, y + row, 2, 1, dome_dark)
	var middle := x + width / 2 - 1
	_box(middle, y - 6, 1, 7, Palette.STRAW)
	_box(middle - 1, y - 4, 3, 1, Palette.STRAW)
