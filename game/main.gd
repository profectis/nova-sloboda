extends Node2D
## The game: connects the chapter with map, HUD and input.

const Chapter := preload("res://game/chapter.gd")
const Clock := preload("res://core/clock.gd")
const GameData := preload("res://game/game_data.gd")
const Hud := preload("res://game/ui/hud.gd")
const MapView := preload("res://game/world/map_view.gd")
const Placement := preload("res://core/placement.gd")
const Settlement := preload("res://core/settlement.gd")
const SettlementView := preload("res://game/world/settlement_view.gd")

const PLACE := "dykanka"
const TILE := 16
const ZOOMS: Array[int] = [3, 4]
const SCROLL_SPEED := 160.0 ## World pixels per second
const VIEW_MARGIN := Vector2(120, 60) ## World pixels that may be seen beyond the map, behind the panels
const START_VIEW := Vector2(0, -48) ## From the camp, so that the forest north of the village is visible

var chapter: Chapter
var clock: Clock
var hud := Hud.new()

var _data := GameData.new()
var _world := Node2D.new()
var _map_view := MapView.new()
var _settlement_view := SettlementView.new()
var _zoom := ZOOMS[0]
var _center := Vector2.ZERO ## World position in the middle of the window
var _chosen := ""
var _hovered := Vector2i(-1, -1)
var _dragging := false
var _speed_before_pause := 1
var _left := {}


func _ready() -> void:
	_data.load_all()
	if not _data.errors.is_empty():
		push_error("Broken game data:\n" + "\n".join(_data.errors))
		get_tree().quit(1)
		return
	add_child(_world)
	_world.add_child(_map_view)
	_world.add_child(_settlement_view)
	add_child(hud)
	hud.setup(_data.resources, _data.buildings)
	hud.speed_chosen.connect(set_speed)
	hud.building_chosen.connect(func(type: String) -> void: choose_building("" if type == _chosen else type))
	hud.restart_chosen.connect(start_chapter)
	start_chapter()


func start_chapter() -> void:
	chapter = Chapter.new(_data, PLACE)
	clock = Clock.new(_data.time.seconds_per_day)
	_left = {}
	_map_view.grid = chapter.settlement.grid
	_settlement_view.settlement = chapter.settlement
	_settlement_view.camp = Vector2i(chapter.place.camp_x, chapter.place.camp_y)
	_center = Vector2(_settlement_view.camp * TILE) + START_VIEW
	hud.start(chapter)
	choose_building("")
	set_speed(0)
	_refresh()


func set_speed(speed: int) -> void:
	if chapter.is_over():
		speed = 0
	elif speed == 0 and clock.speed != 0:
		_speed_before_pause = clock.speed
	clock.speed = speed
	hud.show_speed(speed)


## Chooses what a click on the map builds. Empty for nothing.
func choose_building(type: String) -> void:
	_chosen = type
	hud.show_chosen_building(type)
	_update_preview()


func build_at(tile: Vector2i) -> String:
	var reason := chapter.settlement.build(_chosen, tile)
	if reason == Placement.OK:
		_refresh()
	return reason


func run_day() -> void:
	for event in chapter.settlement.advance_day():
		_report(event)
	_refresh()
	if chapter.is_over():
		choose_building("")
		set_speed(0)
		hud.show_end(chapter.place.families, chapter.settlement.families, _left)


func _process(delta: float) -> void:
	for day in clock.advance(delta):
		if not chapter.is_over():
			run_day()
	var direction := Vector2(
			int(_is_down(KEY_D, KEY_RIGHT)) - int(_is_down(KEY_A, KEY_LEFT)),
			int(_is_down(KEY_S, KEY_DOWN)) - int(_is_down(KEY_W, KEY_UP)))
	_center += direction * SCROLL_SPEED * delta
	_place_world()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _dragging:
			_center -= event.relative / _zoom
		_hover(event.position)
	elif event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventKey and event.pressed and not event.echo:
		_on_key(event.physical_keycode)


func _on_mouse_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if event.pressed and not _chosen.is_empty():
				_hover(event.position)
				build_at(_hovered)
			else:
				_dragging = event.pressed
		MOUSE_BUTTON_RIGHT:
			if event.pressed:
				choose_building("")
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				_zoom = ZOOMS[-1] if event.button_index == MOUSE_BUTTON_WHEEL_UP else ZOOMS[0]
				_hover(event.position)


func _on_key(key: Key) -> void:
	var types := _data.buildings.keys()
	if key == KEY_SPACE:
		set_speed(_speed_before_pause if clock.speed == 0 else 0)
	elif key == KEY_ESCAPE:
		choose_building("")
	elif key >= KEY_1 and key < KEY_1 + types.size() and not chapter.is_over():
		var type: String = types[key - KEY_1]
		choose_building("" if type == _chosen else type)


func _is_down(key: Key, other: Key) -> bool:
	return Input.is_physical_key_pressed(key) or Input.is_physical_key_pressed(other)


## Moves the world in whole world pixels, so that pixels stay sharp and never crawl.
func _place_world() -> void:
	var half_view := get_viewport_rect().size / _zoom / 2.0
	var map_size := Vector2(chapter.settlement.grid.size * TILE)
	var low := half_view - VIEW_MARGIN
	var high := map_size - half_view + VIEW_MARGIN
	for axis in 2:
		_center[axis] = map_size[axis] / 2.0 if low[axis] > high[axis] else clampf(_center[axis], low[axis], high[axis])
	_world.scale = Vector2(_zoom, _zoom)
	_world.position = -(_center - half_view).floor() * _zoom


func _hover(screen_position: Vector2) -> void:
	_place_world()
	var tile := Vector2i(((screen_position - _world.position) / _zoom / TILE).floor())
	if tile != _hovered:
		_hovered = tile
		_update_preview()


func _update_preview() -> void:
	_settlement_view.preview = {}
	if not _chosen.is_empty() and chapter.settlement.grid.contains(_hovered):
		var reason := chapter.settlement.check_build(_chosen, _hovered)
		_settlement_view.preview = {
			"definition": _data.buildings[_chosen], "position": _hovered, "allowed": reason == Placement.OK }
		hud.show_hint(_preview_text(reason))
	_settlement_view.queue_redraw()


func _preview_text(reason: String) -> String:
	if reason != Placement.OK:
		return hud.reason_text(reason)
	var building: Dictionary = _data.buildings[_chosen]
	if not building.near_terrain.is_empty():
		return tr("PREVIEW_YIELD").format({ "percent": roundi(chapter.settlement.yield_share_at(_chosen, _hovered) * 100) })
	if not building.harvest.is_empty() and not chapter.settlement.is_sowing_time():
		return tr("PREVIEW_LATE_FIELD")
	return hud.building_info(_chosen)


func _refresh() -> void:
	_map_view.season = chapter.settlement.calendar.season
	_update_preview()
	hud.refresh(chapter.settlement)


func _report(event: Dictionary) -> void:
	match event.kind:
		Settlement.EVENT_HARVEST:
			var stored: int = event.stored.get("grain", 0)
			var spoiled: int = event.spoiled.get("grain", 0)
			if stored + spoiled > 0:
				hud.show_message(tr("MESSAGE_HARVEST_SPOILED" if spoiled else "MESSAGE_HARVEST").format(
						{ "stored": stored, "spoiled": spoiled }), spoiled > 0)
		Settlement.EVENT_WARNING:
			hud.show_message(tr("MESSAGE_WARNING_" + event.trouble.to_upper()), true)
		Settlement.EVENT_FAMILY_LEFT:
			_left[event.trouble] = _left.get(event.trouble, 0) + 1
			hud.show_message(tr("MESSAGE_LEFT_" + event.trouble.to_upper()), true)
