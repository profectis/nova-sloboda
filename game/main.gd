extends Node2D
## The game: connects the chapter with map, HUD and input.

const Chapter := preload("res://game/chapter.gd")
const Clock := preload("res://core/clock.gd")
const DraftTranslation := preload("res://game/draft_translation.gd")
const GameData := preload("res://game/game_data.gd")
const Hud := preload("res://game/ui/hud.gd")
const LifeView := preload("res://game/world/life_view.gd")
const LightView := preload("res://game/world/light_view.gd")
const MapView := preload("res://game/world/map_view.gd")
const Placement := preload("res://core/placement.gd")
const SaveFiles := preload("res://game/save_files.gd")
const Settings := preload("res://game/settings.gd")
const Settlement := preload("res://core/settlement.gd")
const SettlementView := preload("res://game/world/settlement_view.gd")
const Sound := preload("res://game/sound.gd")
const Story := preload("res://game/story.gd")
const UiTheme := preload("res://game/ui/ui_theme.gd")
const VillageLife := preload("res://game/world/village_life.gd")

const FIRST_PLACE := "dykanka" ## Behind the title before the first game
const TILE := 16
const ZOOMS: Array[int] = [3, 4]
const SCROLL_SPEED := 160.0 ## World pixels per second
const VIEW_MARGIN := Vector2(120, 60) ## World pixels that may be seen beyond the map, behind the panels
const START_VIEW := Vector2(0, -48) ## From the camp, so that the forest north of the village is visible

var save_folder := "user://saves" ## Tests use their own
var chapter: Chapter
var clock: Clock
var life: VillageLife
var hud := Hud.new()
var sound: Sound

var _data := GameData.new()
var _files: SaveFiles
var _settings: Settings
var _world := Node2D.new()
var _map_view := MapView.new()
var _settlement_view := SettlementView.new()
var _life_view := LifeView.new()
var _light_view := LightView.new()
var _zoom := ZOOMS[0]
var _center := Vector2.ZERO ## World position in the middle of the window
var _chosen := "" ## Building type, Hud.DEMOLISH or empty
var _hovered := Vector2i(-1, -1)
var _dragging := false
var _speed_before_pause := 1
var _speed_before_dialog := 0
var _is_title_open := false


func _ready() -> void:
	_data.load_all()
	if not _data.errors.is_empty():
		push_error("Broken game data:\n" + "\n".join(_data.errors))
		get_tree().quit(1)
		return
	_files = SaveFiles.new(save_folder)
	_settings = Settings.new(save_folder)
	DraftTranslation.replace("uk")
	TranslationServer.set_locale(_settings.language)
	sound = Sound.new(_data.music)
	sound.has_music = _settings.music
	sound.has_sounds = _settings.sounds
	add_child(sound)
	add_child(_world)
	_world.add_child(_map_view)
	_world.add_child(_settlement_view)
	_world.add_child(_life_view)
	_world.add_child(_light_view.tint)
	add_child(_light_view)
	hud.layer = _light_view.layer + 1
	add_child(hud)
	hud.setup(_data)
	hud.speed_chosen.connect(set_speed)
	hud.tool_chosen.connect(func(id: String) -> void: choose_tool("" if id == _chosen else id))
	hud.end_freedom_chosen.connect(_ask_to_end_freedom)
	hud.menu_chosen.connect(open_menu)
	hud.valka_chosen.connect(_ask_for_valka)
	hud.dialog.closed.connect(_on_dialog_closed)
	hud.region.place_chosen.connect(_begin_new_game)
	hud.region.closed.connect(_on_region_closed)
	start_new_game()
	_open_title()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _is_title_open:
		_autosave()


func start_new_game(place := FIRST_PLACE) -> void:
	_start(Chapter.new(_data, place, randi()))
	hud.show_message(tr("MESSAGE_START"))


func load_game(slot: String) -> void:
	var loaded := _files.load_chapter(slot, _data)
	if loaded == null:
		hud.show_message(tr("MESSAGE_LOAD_FAILED"), true)
		return
	_start(loaded)
	hud.show_message(tr("MESSAGE_LOADED"))
	if chapter.is_over():
		_open_end()
	else:
		_open_card()


func save_game() -> void:
	var error := _files.store(SaveFiles.MANUAL, chapter)
	hud.show_message(tr("MESSAGE_SAVED" if error == OK else "MESSAGE_SAVE_FAILED"), error != OK)


func _start(new_chapter: Chapter) -> void:
	chapter = new_chapter
	clock = Clock.new(_data.time.seconds_per_day)
	_map_view.grid = chapter.settlement.grid
	_settlement_view.settlement = chapter.settlement
	_settlement_view.camp = Vector2i(chapter.place.camp_x, chapter.place.camp_y)
	life = VillageLife.new(chapter.settlement, _data.buildings, _settlement_view.camp, _data.time.seconds_per_village_day)
	_life_view.show_life(life, chapter.settlement, _settlement_view.camp)
	_light_view.show_life(life, chapter.settlement, _settlement_view.camp)
	_center = Vector2(_settlement_view.camp * TILE) + START_VIEW
	hud.start(chapter.place.name)
	choose_tool("")
	set_speed(0)
	_refresh()


func set_speed(speed: int) -> void:
	if chapter.is_over():
		speed = 0
	if speed == 0 and clock.speed != 0:
		_speed_before_pause = clock.speed
	clock.speed = speed
	hud.show_speed(speed)


## Chooses what a click on the map does: a building type, Hud.DEMOLISH or empty for nothing.
func choose_tool(id: String) -> void:
	_chosen = id
	hud.show_tool(id)
	_update_preview()


func build_at(tile: Vector2i) -> String:
	var reason := chapter.settlement.build(_chosen, tile)
	if reason == Placement.OK:
		sound.play("build")
		_refresh()
	return reason


func demolish_at(tile: Vector2i) -> void:
	var building := chapter.settlement.building_at(tile)
	if not building.is_empty():
		chapter.settlement.demolish(building)
		sound.play("demolish")
		_refresh()


func run_day() -> void:
	for event in chapter.advance_day():
		_report(event)
	_refresh()
	if chapter.settlement.calendar.day_of_season == 1:
		_autosave()
	if chapter.is_over():
		choose_tool("")
		_open_end()
	else:
		_open_card()


# --- Dialogs ---

func open_menu() -> void:
	var options := { tr("MENU_BACK"): func() -> void: pass, tr("MENU_SAVE"): save_game }
	for slot in SaveFiles.SLOTS:
		var saved := _files.load_chapter(slot, _data) if _files.has(slot) else null
		if saved:
			var text := tr("MENU_LOAD_SAVE" if slot == SaveFiles.MANUAL else "MENU_LOAD_AUTOSAVE")
			options[text.format({ "date": _saved_text(saved) })] = load_game.bind(slot)
	options[tr("MENU_MUSIC_ON" if _settings.music else "MENU_MUSIC_OFF")] = _toggle_music
	options[tr("MENU_SOUNDS_ON" if _settings.sounds else "MENU_SOUNDS_OFF")] = _toggle_sounds
	options[tr("CODEX_TITLE")] = _open_codex.bind(open_menu)
	options[tr("MENU_NEW")] = _ask_for_new_game
	options[tr("MENU_QUIT")] = _quit
	_open_dialog(tr("MENU"), tr("HUD_HELP"), options)


func _saved_text(saved: Chapter) -> String:
	return tr(saved.place.name) + ", " + hud.date_text(saved.settlement)


func _toggle_music() -> void:
	_settings.music = not _settings.music
	sound.has_music = _settings.music
	_settings.store()
	open_menu()


func _toggle_sounds() -> void:
	_settings.sounds = not _settings.sounds
	sound.has_sounds = _settings.sounds
	_settings.store()
	open_menu()


## The texts are set when the scene starts, so it starts again.
func _change_language(language: String) -> void:
	_settings.language = language
	_settings.store()
	TranslationServer.set_locale(language)
	get_tree().reload_current_scene()


## Short explanations of words and history. `back` is where the way back leads.
func _open_codex(back: Callable) -> void:
	var options := {}
	for id: String in _data.codex:
		options[tr(_data.codex[id].title)] = _open_codex_entry.bind(id, back)
	options[tr("REGION_BACK")] = back
	_open_dialog(tr("CODEX_TITLE"), "", options, false)
	hud.show_panels(back != _open_title)


func _open_codex_entry(id: String, back: Callable) -> void:
	_open_dialog(tr(_data.codex[id].title), tr(_data.codex[id].text), { tr("REGION_BACK"): _open_codex.bind(back) }, false)
	hud.show_panels(back != _open_title)


## The newest saved village lives on behind the title.
func _open_title() -> void:
	var options := {}
	var slot := _files.newest()
	var saved := _files.load_chapter(slot, _data) if not slot.is_empty() else null
	if saved:
		_start(saved)
		options[tr("MENU_CONTINUE").format({ "date": _saved_text(saved) })] = load_game.bind(slot)
	options[tr("MENU_NEW")] = _choose_place
	options[tr("CODEX_TITLE")] = _open_codex.bind(_open_title)
	for language: String in Settings.LANGUAGES:
		if language != _settings.language:
			options[Settings.LANGUAGES[language]] = _change_language.bind(language)
	options[tr("MENU_QUIT_TITLE")] = get_tree().quit
	_open_dialog(tr("GAME_TITLE"), tr("GAME_SUBTITLE"), options, false, UiTheme.TITLE_SIZE)
	_is_title_open = true
	hud.show_panels(false)


func _on_dialog_closed() -> void:
	_is_title_open = false
	hud.show_panels(true)
	set_speed(_speed_before_dialog)


## The region map covers everything. The time stands still.
func _choose_place() -> void:
	set_speed(0)
	hud.region.open()


## Without a game that has begun, the way back leads to the title.
func _on_region_closed() -> void:
	if chapter.is_over():
		_open_end()
	elif chapter.settlement.calendar.elapsed_days == 0:
		_open_title()


func _begin_new_game(place: String) -> void:
	start_new_game(place)
	var text := tr(chapter.place.intro).format({ "year": chapter.place.start_year,
			"families": chapter.place.families, "free_years": chapter.place.free_years })
	_open_dialog(tr(chapter.place.name), text + "\n\n" + tr("HUD_HELP"), { tr("INTRO_BEGIN"): func() -> void: pass })


func _open_end() -> void:
	var now := chapter.settlement.families
	var before: int = chapter.place.families
	var title := "END_THRIVING_TITLE" if now >= before * 3 else "END_GROWN_TITLE" if now > before else "END_HELD_TITLE"
	var lines := PackedStringArray([
		tr("END_CHAPTER").format({ "from": chapter.place.start_year, "to": chapter.place.start_year + chapter.place.years }),
		tr("END_FAMILIES").format({ "start": before, "now": now }),
		tr("END_ARRIVED").format({ "count": chapter.arrived }),
	])
	for trouble: String in chapter.left:
		lines.append(tr("END_LEFT_" + trouble.to_upper()).format({ "count": chapter.left[trouble] }))
	var options := { tr("END_PLAY_ON"): _play_on, tr("END_OTHER_PLACE"): _choose_place }
	if not chapter.place.ending.is_empty():
		options = { tr("ENDING_NEXT"): _open_ending }
	_open_dialog(tr(title), "\n".join(lines), options, false)


## What really happened afterwards, and what remains of it.
func _open_ending() -> void:
	_open_dialog(tr("ENDING_TITLE"), tr(chapter.place.ending), { tr("ENDING_NEXT"): func() -> void:
		_open_dialog(tr("ENDING_NOW_TITLE"), tr("ENDING_NOW"), { tr("END_OTHER_PLACE"): _choose_place }, false) }, false)


func _ask_for_valka() -> void:
	var options := {}
	for count in range(1, _data.trade.most_carts + 1):
		var text := tr_n("VALKA_CARTS", "VALKA_CARTS_PLURAL", count).format({ "count": count }) + "\n%s, %s" % [
				hud.change_text(chapter.valka.cost(count, false), chapter.valka.brings(count)), _risk_text(count, false)]
		options[text] = _ask_for_escort.bind(count) if chapter.valka.check_send(count, false) == chapter.valka.OK else Callable()
	options[tr("HUD_CANCEL")] = func() -> void: pass
	_open_dialog(tr("VALKA_TITLE"), tr("VALKA_TEXT").format({ "days": _data.trade.days }), options)


func _ask_for_escort(count: int) -> void:
	var with_escort := "%s\n%s, %s" % [tr("VALKA_ESCORT_YES"), hud.change_text(_data.trade.escort_cost, {}), _risk_text(count, true)]
	_open_dialog(tr("VALKA_ESCORT_TITLE"), tr("VALKA_ESCORT_TEXT").format({ "percent": _data.trade.loss_percent }), {
		with_escort: _send_valka.bind(count, true) if chapter.valka.check_send(count, true) == chapter.valka.OK else Callable(),
		tr("VALKA_ESCORT_NO") + "\n" + _risk_text(count, false): _send_valka.bind(count, false),
		tr("HUD_CANCEL"): func() -> void: pass,
	})


func _risk_text(count: int, has_escort: bool) -> String:
	return tr("VALKA_RISK").format({ "percent": chapter.valka.risk_percent(count, has_escort) })


func _send_valka(count: int, has_escort: bool) -> void:
	if chapter.valka.send(count, has_escort) == chapter.valka.OK:
		sound.play("valka")
		life.move_valka(count, true)
		hud.show_message(tr("MESSAGE_VALKA_SENT"))
		_refresh()


func _play_on() -> void:
	chapter.plays_on = true
	_open_card()


## Shows the card that waits for an answer, if there is one.
func _open_card() -> void:
	if chapter.story.open_card.is_empty():
		return
	var card: Dictionary = _data.cards[chapter.story.open_card]
	var options := {}
	var is_threat := false
	for i: int in card.choices.size():
		var choice: Dictionary = card.choices[i]
		is_threat = is_threat or choice.threat > 0
		var effects := hud.effects_text(choice, chapter.story)
		var text := tr(choice.text) + ("\n" + effects if effects else "")
		options[text] = _answer_card.bind(i) if chapter.story.can_choose(choice) else Callable()
	sound.play("alarm" if is_threat else "card")
	_open_dialog(_fill(card.title), _fill(card.text), options, false)


func _answer_card(index: int) -> void:
	var outcome := chapter.choose(index)
	if not outcome.text.is_empty():
		hud.show_message(_fill(outcome.text), outcome.is_bad)
	if not outcome.burned.is_empty():
		hud.show_message(tr("MESSAGE_BURNED").format({ "name": tr(_data.buildings[outcome.burned].name) }), true)
	if not outcome.lost.is_empty():
		hud.show_message(tr("MESSAGE_LOST").format({ "goods": hud.goods_text(outcome.lost) }), true)
	_refresh()


## Texts of cards can use these values.
func _fill(key: String) -> String:
	return tr(key).format({ "year": chapter.settlement.calendar.year, "place": tr(chapter.place.name),
			"families": chapter.settlement.families })


func _ask_for_new_game() -> void:
	_open_dialog(tr("MENU_NEW_TITLE"), tr("MENU_NEW_TEXT"),
			{ tr("MENU_NEW"): _choose_place, tr("HUD_CANCEL"): func() -> void: pass })


func _ask_to_end_freedom() -> void:
	var values := { "amount": chapter.settlement.yearly_dues(), "year": chapter.settlement.free_until_year,
			"with_dues": _data.economy.newcomers_with_dues, "in_freedom": _data.economy.newcomers_in_freedom }
	var lines := PackedStringArray()
	for key: String in ["FREEDOM_CONFIRM_GAIN", "FREEDOM_CONFIRM_LOSS", "FREEDOM_CONFIRM_FINAL"]:
		lines.append(tr(key).format(values))
	_open_dialog(tr("FREEDOM_CONFIRM_TITLE"), "\n\n".join(lines),
			{ tr("FREEDOM_CONFIRM_YES"): _end_freedom, tr("HUD_CANCEL"): func() -> void: pass })


func _end_freedom() -> void:
	chapter.settlement.end_freedom()
	_refresh()


## Time stands still while a dialog is open.
func _open_dialog(title: String, text: String, options: Dictionary, can_cancel := true, title_size := UiTheme.HEADING_SIZE) -> void:
	_speed_before_dialog = 0 if chapter.is_over() else clock.speed
	set_speed(0)
	_dragging = false
	hud.dialog.open(title, text, options, can_cancel, title_size)


## Keeps an untouched new game from replacing an older one.
func _autosave() -> void:
	if chapter and chapter.settlement.calendar.elapsed_days > 0:
		_files.store(SaveFiles.AUTOMATIC, chapter)


func _quit() -> void:
	_autosave()
	get_tree().quit()


# --- Input ---


func _process(delta: float) -> void:
	for day in clock.advance(delta):
		if clock.speed > 0: # An event may have stopped the time.
			run_day()
	if not hud.dialog.visible and not hud.region.visible:
		var direction := Vector2(
				int(_is_down(KEY_D, KEY_RIGHT)) - int(_is_down(KEY_A, KEY_LEFT)),
				int(_is_down(KEY_S, KEY_DOWN)) - int(_is_down(KEY_W, KEY_UP)))
		_center += direction * SCROLL_SPEED * delta
	_place_world()
	if clock.speed > 0 or _is_title_open:
		life.advance(delta * (1 + clock.speed) / 2.0) # Less hurried than the calendar
	_light_view.follow(_world.transform)
	sound.follow(life.phase, chapter.settlement.calendar.season)


func _unhandled_input(event: InputEvent) -> void:
	if hud.region.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			hud.region.cancel()
		return
	if hud.dialog.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			hud.dialog.cancel()
		return
	if event is InputEventMouseMotion:
		if _dragging:
			_center -= event.relative / _zoom
		if _hover(event.position) and event.button_mask & MOUSE_BUTTON_MASK_LEFT and _is_small(_chosen):
			build_at(_hovered)
	elif event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventKey and event.pressed and not event.echo:
		_on_key(event.physical_keycode)


func _on_mouse_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if event.pressed and not _chosen.is_empty():
				_hover(event.position)
				if _chosen == Hud.DEMOLISH:
					demolish_at(_hovered)
				else:
					build_at(_hovered)
			else:
				_dragging = event.pressed
		MOUSE_BUTTON_RIGHT:
			if event.pressed:
				choose_tool("")
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				_zoom = ZOOMS[-1] if event.button_index == MOUSE_BUTTON_WHEEL_UP else ZOOMS[0]
				_hover(event.position)


func _on_key(key: Key) -> void:
	if key == KEY_SPACE:
		set_speed(_speed_before_pause if clock.speed == 0 else 0)
	elif key == KEY_ESCAPE:
		if _chosen.is_empty():
			open_menu()
		else:
			choose_tool("")
	else:
		for id: String in _data.buildings.keys() + [Hud.DEMOLISH]:
			if hud.key_name(id) == OS.get_keycode_string(key) and (id == Hud.DEMOLISH or chapter.settlement.is_permitted(id)):
				choose_tool("" if id == _chosen else id)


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


## Pieces of one tile can be built in a row without letting go of the button.
func _is_small(id: String) -> bool:
	return _data.buildings.has(id) and _data.buildings[id].width * _data.buildings[id].height == 1


## Returns whether the mouse has moved to another tile.
func _hover(screen_position: Vector2) -> bool:
	_place_world()
	var tile := Vector2i(((screen_position - _world.position) / _zoom / TILE).floor())
	if tile != _hovered:
		_hovered = tile
		_update_preview()
		return true
	return false


func _update_preview() -> void:
	_settlement_view.preview = {}
	if _chosen == Hud.DEMOLISH:
		var building := chapter.settlement.building_at(_hovered)
		if building.is_empty():
			hud.show_hint(hud.tool_info(_chosen))
		else:
			_settlement_view.preview = { "area": building.area, "allowed": false, "reach": 0 }
			hud.show_hint(hud.demolish_text(building.type, chapter.settlement.refund(building.type)))
	elif not _chosen.is_empty() and chapter.settlement.grid.contains(_hovered):
		var definition: Dictionary = _data.buildings[_chosen]
		var reason := chapter.settlement.check_build(_chosen, _hovered)
		_settlement_view.preview = {
			"area": Placement.area_of(definition, _hovered),
			"allowed": reason == Placement.OK,
			"reach": 0 if definition.near_terrain.is_empty() else definition.near_radius,
		}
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
	return hud.tool_info(_chosen)


func _refresh() -> void:
	life.update()
	_map_view.season = chapter.settlement.calendar.season
	_update_preview()
	hud.refresh(chapter)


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
			hud.show_message(tr("MESSAGE_LEFT_" + event.trouble.to_upper()), true)
		Settlement.EVENT_ARRIVED:
			hud.show_message(tr_n("MESSAGE_ARRIVED", "MESSAGE_ARRIVED_PLURAL", event.count).format({ "count": event.count }))
		Settlement.EVENT_DUES:
			sound.play("coins")
			hud.show_message(tr("MESSAGE_DUES").format({ "amount": event.amount }))
		Settlement.EVENT_FREEDOM_OVER:
			hud.show_message(tr("MESSAGE_FREEDOM_OVER"))
		Chapter.Valka.EVENT_BACK:
			sound.play("valka")
			life.move_valka(event.carts, false)
			hud.show_message(tr("MESSAGE_VALKA_ROBBED" if event.is_robbed else "MESSAGE_VALKA_BACK").format(
					{ "goods": hud.goods_text(event.goods) }), event.is_robbed)
		Story.EVENT_GUEST_LEFT, Story.EVENT_GUEST_STAYED:
			hud.show_message(tr("MESSAGE_" + event.kind.to_upper()).format({ "name": tr(_data.guests[event.guest].name) }))
