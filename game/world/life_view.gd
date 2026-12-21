extends Node2D
## Draws everything that moves on the ground: people, carts, animals, smoke, grain in the wind, water.
## People stand still while the game is paused, nature goes on.

const Calendar := preload("res://core/calendar.gd")
const Palette := preload("res://game/world/palette.gd")
const Settlement := preload("res://core/settlement.gd")
const VillageLife := preload("res://game/world/village_life.gd")
const Villager := preload("res://game/world/villager.gd")
const Walker := preload("res://game/world/walker.gd")

const TILE := 16
const CHIMNEY := Vector2(22, 1) ## From the corner of a khata
const PUFFS := 7
const SMOKE_SECONDS := 4.0

var _life: VillageLife
var _settlement: Settlement
var _camp: Vector2i
var _water: Array[Vector2i] = []
var _time := 0.0
var _skin := Palette.mix(Palette.mix(Palette.LIME_WHITE, Palette.STRAW, 0.45), Palette.KALYNA_RED, 0.12)
var _brown := Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.3)
var _ox := Palette.mix(Palette.LIME_WHITE, Palette.BLACK_EARTH, 0.2)


func show_life(life: VillageLife, settlement: Settlement, camp: Vector2i) -> void:
	_life = life
	_settlement = settlement
	_camp = camp
	_water.clear()
	for y in settlement.grid.size.y:
		for x in settlement.grid.size.x:
			if settlement.grid.terrain_at(Vector2i(x, y)) == "water":
				_water.append(Vector2i(x, y))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if _life == null:
		return
	var winter := _life.season() == Calendar.WINTER
	if not winter:
		_draw_water()
		_draw_wind()
		for i in mini(_life.oxen.size(), 1 + _settlement.families / 6):
			_draw_grazing_ox(_life.oxen[i])
		if _is_light():
			for khata in _life.lived_in():
				var yard: Vector2i = khata.area.position + Vector2i(0, khata.area.size.y)
				if _settlement.building_at(yard).is_empty() and _settlement.building_at(yard + Vector2i.RIGHT).is_empty():
					_draw_hens(khata.area.position * TILE)
	if _settlement.homeless_families() > 0:
		_draw_flames(_camp * TILE + Vector2i(6, 11))
	var walkers: Array[Walker] = []
	walkers.append_array(_life.carts)
	walkers.append_array(_life.people)
	walkers.sort_custom(func(a: Walker, b: Walker) -> bool: return a.position.y < b.position.y)
	for walker in walkers:
		if not walker is Villager:
			_draw_cart(walker)
		elif not walker.is_inside():
			_draw_person(walker, winter)
	_draw_smoke(winter)


func _is_light() -> bool:
	return _life.phase > 0.03 and _life.phase < VillageLife.Daylight.day_share(_life.season()) - 0.04


func _box(at: Vector2i, x: int, y: int, width: int, height: int, color: Color) -> void:
	draw_rect(Rect2(at + Vector2i(x, y), Vector2(width, height)), color)


## Like _box, but mirrored if the figure looks to the left.
func _side(at: Vector2i, faces_left: bool, x: int, y: int, width: int, height: int, color: Color) -> void:
	_box(at, -x - width if faces_left else x, y, width, height, color)


## 4 pixels wide and 9 high. `position` is between the feet.
func _draw_person(person: Villager, winter: bool) -> void:
	var at := Vector2i(person.position.floor())
	var seed_value := person.family * 2 + int(person.is_worker)
	var is_mid_step := person.is_walking() and int(_life.time * 6.0 + seed_value) % 2 == 0
	var coat := Palette.mix(_brown, Palette.LIME_WHITE, 0.12 * (person.family % 3))
	_box(at, -1 if is_mid_step else -2, -2, 1, 2, Palette.BLACK_EARTH)
	_box(at, 0 if is_mid_step else 1, -2, 1, 2, Palette.BLACK_EARTH)
	if person.is_worker:
		_box(at, -2, -6, 4, 4, coat if winter else Palette.LIME_WHITE)
		_box(at, -2, -3, 4, 1, Palette.KALYNA_RED)
		_box(at, -1, -8, 2, 2, _skin)
		_box(at, -2, -9, 4, 1, Palette.BLACK_EARTH if winter else Palette.STRAW)
		_box(at, -1, -10, 2, 1, Palette.BLACK_EARTH if winter else Palette.STRAW)
	else:
		var skirt: Color = [Palette.KALYNA_RED, Palette.DEEP_GREEN, Palette.DNIPRO_BLUE][person.family % 3]
		_box(at, -2, -6, 4, 2, coat if winter else Palette.LIME_WHITE)
		_box(at, -2, -4, 4, 3, skirt)
		_box(at, -1, -8, 2, 2, _skin)
		_box(at, -2, -9, 4, 1, Palette.LIME_WHITE if skirt == Palette.KALYNA_RED else Palette.KALYNA_RED)
		_side(at, person.faces_left, -2, -8, 1, 2, Palette.LIME_WHITE if skirt == Palette.KALYNA_RED else Palette.KALYNA_RED)
	if person.errand == Villager.ROAD: # Carries what is left
		_side(at, person.faces_left, -4, -7, 2, 3, Palette.STRAW)
	elif person.is_working(): # Swings a hoe or an axe
		if int(_life.time * 2.2 + seed_value * 0.7) % 2 == 0:
			_side(at, person.faces_left, 2, -10, 1, 6, _brown)
			_side(at, person.faces_left, 3, -10, 1, 2, Palette.BLACK_EARTH)
		else:
			_side(at, person.faces_left, 2, -4, 4, 1, _brown)
			_side(at, person.faces_left, 5, -3, 1, 2, Palette.BLACK_EARTH)


func _draw_ox(at: Vector2i, faces_left: bool, is_mid_step: bool, is_grazing: bool) -> void:
	for x: int in [-5, -2, 1, 4] if not is_mid_step else [-4, -3, 2, 3]:
		_side(at, faces_left, x, -3, 1, 3, Palette.BLACK_EARTH)
	_side(at, faces_left, -5, -8, 10, 5, _ox)
	_side(at, faces_left, -6, -7, 1, 4, _brown)
	var head := -4 if is_grazing else -9
	_side(at, faces_left, 5, head, 4, 3, _ox)
	_side(at, faces_left, 8, head + 1, 1, 2, _brown)
	_side(at, faces_left, 6, head - 2, 1, 2, Palette.BLACK_EARTH)


func _draw_grazing_ox(tile: Vector2i) -> void:
	var clock := _time / 9.0 + hash(tile) % 100
	var from := _random_spot(tile, floori(clock), 5)
	var to := _random_spot(tile, floori(clock) + 1, 5)
	var way := clampf(fposmod(clock, 1.0) * 4.0, 0.0, 1.0)
	var at := Vector2i(Vector2(tile * TILE) + Vector2(8, 12) + from.lerp(to, way).floor())
	_draw_ox(at, to.x < from.x, way < 1.0 and int(_time * 3.0) % 2 == 0, way >= 1.0)


func _draw_cart(cart: Walker) -> void:
	var at := Vector2i(cart.position.floor())
	var left := cart.faces_left
	_draw_ox(at + Vector2i(-9 if left else 9, 0), left, cart.is_walking() and int(_life.time * 4.0) % 2 == 0, false)
	_side(at, left, -2, -5, 6, 1, _brown)
	_side(at, left, -14, -8, 13, 4, _brown)
	if cart.is_chumak:
		_side(at, left, -13, -11, 11, 3, Palette.LIME_WHITE)
		_side(at, left, -11, -12, 7, 1, Palette.LIME_WHITE)
	else:
		_side(at, left, -13, -11, 6, 3, Palette.STRAW)
		_side(at, left, -7, -10, 5, 2, Palette.KALYNA_RED)
	for x: int in [-13, -6]:
		_side(at, left, x, -5, 5, 5, Palette.BLACK_EARTH)
		_side(at, left, x + 1, -4, 3, 3, _brown)
		_side(at, left, x + 2, -3, 1, 1, Palette.STRAW)
		if cart.is_walking() and int(_life.time * 4.0) % 2 == 0:
			_side(at, left, x + 1, -4, 1, 1, Palette.BLACK_EARTH)
			_side(at, left, x + 3, -2, 1, 1, Palette.BLACK_EARTH)


## Two hens in front of every lived-in khata. They run a little and then peck.
func _draw_hens(corner: Vector2i) -> void:
	for i in 2:
		var clock := _time / 3.0 + (hash(corner) % 97) * 0.31 + i * 0.5
		var from := _random_spot(corner + Vector2i(i, 0), floori(clock), 8)
		var to := _random_spot(corner + Vector2i(i, 0), floori(clock) + 1, 8)
		var way := clampf(fposmod(clock, 1.0) * 3.0, 0.0, 1.0)
		var at := corner + Vector2i(12, 35) + Vector2i((from.lerp(to, way) * Vector2(1.0, 0.5)).floor())
		var color := Palette.LIME_WHITE if (hash(corner) + i) % 2 == 0 else _brown
		var pecks := way >= 1.0 and int(_time * 4.0 + i) % 3 == 0
		_side(at, to.x < from.x, -1, -3, 3, 2, color)
		_side(at, to.x < from.x, 1, -2 if pecks else -4, 1, 1, Palette.KALYNA_RED)
		_box(at, 0, -1, 1, 1, Palette.STRAW)


func _random_spot(place: Vector2i, step: int, reach: int) -> Vector2:
	var noise := hash([place, step])
	return Vector2(noise % (2 * reach + 1) - reach, (noise >> 8) % (2 * reach + 1) - reach)


func _draw_flames(at: Vector2i) -> void:
	for i in 4:
		var height := 2 + int(_time * 7.0 + i * 1.7) % 3 - (1 if i in [0, 3] else 0)
		_box(at, i, -height, 1, height, Palette.KALYNA_RED)
		_box(at, i, -height / 2, 1, height / 2, Palette.STRAW)


## Stoves burn all day in winter, otherwise only for cooking in the morning and evening.
func _draw_smoke(winter: bool) -> void:
	if winter and _settlement.troubles_today.has(Settlement.COLD):
		return
	var evening: float = VillageLife.Daylight.day_share(_life.season()) - 0.12
	var is_cooking := _life.phase < 0.12 or (_life.phase > evening and _life.phase < evening + 0.2)
	if not winter and not is_cooking:
		return
	var color := Palette.mix(Palette.SNOW_BLUE, Palette.BLACK_EARTH, 0.5 if winter else 0.15)
	var wind := 3.0 + 2.0 * sin(_time * 0.21)
	for khata in _life.lived_in():
		var chimney := Vector2(khata.area.position * TILE) + CHIMNEY
		var shift := (hash(khata.area.position) % 100) / 100.0
		for i in PUFFS:
			var age := fposmod(_time / SMOKE_SECONDS + shift + float(i) / PUFFS, 1.0)
			var size := 2 + int(age * 2.0)
			var at := chimney + Vector2(wind * age * 2.0 + sin(age * 9.0 + shift * 6.0), -20.0 * age)
			draw_rect(Rect2(at.floor(), Vector2(size, size)), Color(color, 0.75 * (1.0 - age * age)))


## Brighter stalks run across sown fields like waves.
func _draw_wind() -> void:
	var color := Palette.mix(Palette.STRAW, Palette.LIME_WHITE, 0.45)
	if _life.season() == Calendar.SPRING:
		color = Palette.mix(Palette.DEEP_GREEN, Palette.STEPPE_GRASS, 0.6)
	for building in _settlement.buildings:
		if building.type == "field" and building.sown:
			var corner: Vector2i = building.area.position * TILE
			for row in range(4, 46, 5):
				var x := int(fposmod(_time * 16.0 + corner.x + sin((row + corner.y) * 0.12) * 14.0, 70.0)) - 6
				var start := maxi(x, 0)
				var end := mini(x + 6, 42)
				if end > start:
					_box(corner, 3 + start, row, end - start, 1, color)


func _draw_water() -> void:
	var color := Palette.mix(Palette.DNIPRO_BLUE, Palette.SNOW_BLUE, 0.4)
	for tile in _water:
		var clock := _time * 0.6 + (hash(tile) % 100) / 100.0
		var noise := hash([tile, floori(clock)])
		if noise % 3 == 0:
			var width := 1 + int(sin(fposmod(clock, 1.0) * PI) * 4.0)
			_box(tile * TILE, 1 + (noise >> 4) % 10, 1 + (noise >> 9) % 14, width, 1, color)
