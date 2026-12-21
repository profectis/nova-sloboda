extends CanvasLayer
## Darkens the world at night, and draws above it what stays bright: windows, fires and snow.

const Calendar := preload("res://core/calendar.gd")
const Daylight := preload("res://game/world/daylight.gd")
const Palette := preload("res://game/world/palette.gd")
const Settlement := preload("res://core/settlement.gd")
const VillageLife := preload("res://game/world/village_life.gd")

const TILE := 16
const WARM := Color("ffe08a")
const PIXELS_PER_FLAKE := 260

var tint := CanvasModulate.new() ## Has to be a child of the world, not of this layer

var _life: VillageLife
var _settlement: Settlement
var _camp: Vector2i
var _time := 0.0
var _snowfall := 0.0 ## 0 to 1
var _lights := Node2D.new()
var _snow := Node2D.new()


func _init() -> void:
	add_child(_lights)
	add_child(_snow)
	_lights.draw.connect(_draw_lights)
	_snow.draw.connect(_draw_snow)


func show_life(life: VillageLife, settlement: Settlement, camp: Vector2i) -> void:
	_life = life
	_settlement = settlement
	_camp = camp


## The snow falls in whole world pixels as well, so everything on screen has the same pixel size.
func follow(world: Transform2D) -> void:
	_lights.transform = world
	_snow.scale = world.get_scale()


func _process(delta: float) -> void:
	if _life == null:
		return
	_time += delta
	var snows := 0.0
	if _life.season() == Calendar.WINTER:
		snows = clampf(0.6 + 0.7 * sin(_settlement.calendar.elapsed_days * 0.3), 0.0, 1.0) # Comes and goes
	_snowfall = move_toward(_snowfall, snows, delta * 0.25)
	tint.color = Daylight.tint(_life.phase, _life.season())
	_lights.queue_redraw()
	_snow.queue_redraw()


func _draw_lights() -> void:
	if _life == null:
		return
	var glow := Daylight.glow(_life.phase, _life.season())
	if glow <= 0.02:
		return
	for khata in _life.lived_in():
		_draw_light(Rect2(khata.area.position * TILE + Vector2i(9, 20), Vector2(4, 3)), glow)
	for building in _settlement.buildings:
		if building.type == "church":
			for x: int in [10, 34]:
				_draw_light(Rect2(building.area.position * TILE + Vector2i(x, 34), Vector2(4, 4)), glow)
	if _settlement.homeless_families() > 0:
		_draw_light(Rect2(_camp * TILE + Vector2i(6, 8), Vector2(4, 3)), glow, 3)


## A bright core with a stepped shine around it.
func _draw_light(core: Rect2, glow: float, steps := 2) -> void:
	var flicker := 0.9 + 0.1 * sin(_time * 5.0 + core.position.x)
	for step in range(1, steps + 1):
		var reach := step * 3
		var shine := Color(WARM, 0.16 * glow * flicker)
		_lights.draw_rect(core.grow_individual(reach, reach - 2, reach, reach - 2), shine)
		_lights.draw_rect(core.grow_individual(reach - 2, reach, reach - 2, reach), shine)
	_lights.draw_rect(core, Color(WARM, glow))


func _draw_snow() -> void:
	if _snowfall <= 0.0:
		return
	var view := (_snow.get_viewport_rect().size / _snow.scale).ceil()
	var moved := _lights.position / _snow.scale # Flakes stay behind when the map is moved
	for i in int(_snowfall * view.x * view.y / PIXELS_PER_FLAKE):
		var noise := hash(i)
		var is_near := noise % 3 == 0
		var speed := 24.0 if is_near else 14.0
		var x := noise % 997 + _time * 5.0 + sin(_time * 0.8 + i) * 4.0 + moved.x
		var y := (noise >> 10) % 991 + _time * speed + moved.y
		_snow.draw_rect(Rect2(floorf(fposmod(x, view.x)), floorf(fposmod(y, view.y)), 2 if is_near else 1, 2 if is_near else 1),
				Color(Palette.LIME_WHITE, 0.9 if is_near else 0.65))
