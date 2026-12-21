extends CanvasLayer
## Everything around the map: goods, date, speed, outlook, messages, building bar and the end.
## Reads the chapter and reports clicks, but never changes the chapter itself.

signal speed_chosen(speed: int)
signal building_chosen(type: String)
signal restart_chosen

const Chapter := preload("res://game/chapter.gd")
const Palette := preload("res://game/world/palette.gd")
const Placement := preload("res://core/placement.gd")
const Settlement := preload("res://core/settlement.gd")
const UiTheme := preload("res://game/ui/ui_theme.gd")

const SPEEDS: Array[int] = [0, 1, 2, 4]
const MAX_MESSAGES := 5

var _data_resources: Dictionary
var _data_buildings: Dictionary
var _place := Label.new()
var _goods := {}
var _families := Label.new()
var _date := Label.new()
var _speed_buttons := {}
var _outlook := {}
var _messages := VBoxContainer.new()
var _messages_panel: PanelContainer
var _building_buttons := {}
var _hint := Label.new()
var _hint_panel: PanelContainer
var _end_panel: CenterContainer
var _end_title := Label.new()
var _end_text := Label.new()


func setup(resources: Dictionary, buildings: Dictionary) -> void:
	_data_resources = resources
	_data_buildings = buildings
	var root := Control.new()
	root.theme = UiTheme.create()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_top_bar(root)
	_build_side(root)
	_build_bottom(root)
	_build_end(root)


func start(chapter: Chapter) -> void:
	_place.text = tr(chapter.place.name)
	for message in _messages.get_children():
		message.free()
	_end_panel.hide()
	show_message(tr("MESSAGE_START"))


func refresh(settlement: Settlement) -> void:
	for id: String in _goods:
		_goods[id].text = tr("HUD_RESOURCE").format({ "name": tr(_data_resources[id].name),
				"amount": settlement.stores.amount(id), "capacity": settlement.stores.capacity })
	_families.text = tr("HUD_FAMILIES").format({ "count": settlement.families })
	_date.text = tr("HUD_DATE").format({ "season": season_name(settlement.calendar.season),
			"year": settlement.calendar.year, "day": settlement.calendar.day_of_season })
	var forecast := settlement.forecast()
	for trouble: String in _outlook:
		var label: Label = _outlook[trouble]
		var is_coming := forecast.has(trouble)
		label.text = tr("OUTLOOK_" + trouble.to_upper() + ("" if is_coming else "_FINE"))
		if is_coming:
			label.text = label.text.format({ "count": settlement.homeless_families(),
					"season": season_name(forecast[trouble].season), "day": forecast[trouble].day })
		label.add_theme_color_override("font_color", Palette.KALYNA_RED if is_coming else Palette.DEEP_GREEN)


func show_speed(speed: int) -> void:
	for value: int in _speed_buttons:
		_speed_buttons[value].set_pressed_no_signal(value == speed)


func show_chosen_building(type: String) -> void:
	for id: String in _building_buttons:
		_building_buttons[id].set_pressed_no_signal(id == type)
	show_hint("" if type.is_empty() else building_info(type))


func show_hint(text: String) -> void:
	_hint.text = text
	_hint_panel.visible = not text.is_empty()


func show_message(text: String, is_bad := false) -> void:
	var label := _wrapping_label(text)
	if is_bad:
		label.add_theme_color_override("font_color", Palette.KALYNA_RED)
	_messages.add_child(label)
	if _messages.get_child_count() > MAX_MESSAGES:
		_messages.get_child(0).free()


## `left` counts the families that left by trouble.
func show_end(families_at_start: int, families_now: int, left: Dictionary) -> void:
	if families_now == 0:
		_end_title.text = tr("END_ABANDONED_TITLE")
	elif families_now < families_at_start:
		_end_title.text = tr("END_SOME_STAYED_TITLE")
	else:
		_end_title.text = tr("END_ALL_STAYED_TITLE")
	var lines := PackedStringArray([tr("END_FAMILIES").format({ "start": families_at_start, "now": families_now })])
	for trouble: String in left:
		lines.append(tr("END_LEFT_" + trouble.to_upper()).format({ "count": left[trouble] }))
	_end_text.text = "\n".join(lines)
	_end_panel.show()


func is_end_shown() -> bool:
	return _end_panel.visible


func season_name(season: String) -> String:
	return tr("SEASON_" + season.to_upper())


func reason_text(reason: String) -> String:
	return tr("REASON_" + reason.to_upper())


func building_info(type: String) -> String:
	var building: Dictionary = _data_buildings[type]
	return tr(building.info).format({ "storage": building.storage,
			"harvest": building.harvest.values().max(), "produces": building.produces.values().max() })


func _build_top_bar(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	root.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	panel.add_child(row)
	_place.add_theme_color_override("font_color", Palette.KALYNA_RED)
	row.add_child(_place)
	for id: String in _data_resources:
		_goods[id] = Label.new()
		row.add_child(_goods[id])
	row.add_child(_families)
	_date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_date)
	var speeds := HBoxContainer.new()
	row.add_child(speeds)
	for speed in SPEEDS:
		var text := tr("HUD_PAUSE") if speed == 0 else tr("HUD_SPEED").format({ "speed": speed })
		_speed_buttons[speed] = _toggle_button(text, func() -> void: speed_chosen.emit(speed))
		speeds.add_child(_speed_buttons[speed])


func _build_side(root: Control) -> void:
	var side := VBoxContainer.new()
	side.position = Vector2(12, 68)
	side.custom_minimum_size.x = 330
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(side)
	var outlook_panel := PanelContainer.new()
	side.add_child(outlook_panel)
	var outlook := VBoxContainer.new()
	outlook_panel.add_child(outlook)
	outlook.add_child(_wrapping_label(tr("OUTLOOK_TITLE")))
	for trouble in Settlement.TROUBLES:
		_outlook[trouble] = _wrapping_label("")
		outlook.add_child(_outlook[trouble])
	_messages_panel = PanelContainer.new()
	_messages_panel.add_child(_messages)
	side.add_child(_messages_panel)


func _build_bottom(root: Control) -> void:
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 12)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	_hint_panel = PanelContainer.new()
	_hint_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hint_panel.add_child(_hint)
	_hint_panel.hide()
	bottom.add_child(_hint_panel)
	var panel := PanelContainer.new()
	bottom.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	var number := 0
	for type: String in _data_buildings:
		number += 1
		var cost := PackedStringArray()
		for resource: String in _data_buildings[type].cost:
			cost.append("%s %d" % [tr(_data_resources[resource].name), _data_buildings[type].cost[resource]])
		var text := "%d  %s\n%s" % [number, tr(_data_buildings[type].name), ", ".join(cost) if cost else tr("HUD_FREE")]
		var button := _toggle_button(text, func() -> void: building_chosen.emit(type))
		button.tooltip_text = building_info(type)
		_building_buttons[type] = button
		row.add_child(button)
	var help := Label.new()
	help.text = tr("HUD_HELP")
	help.add_theme_font_size_override("font_size", 13)
	column.add_child(help)


func _build_end(root: Control) -> void:
	_end_panel = CenterContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_panel.mouse_filter = Control.MOUSE_FILTER_STOP # No building behind the result
	_end_panel.hide()
	root.add_child(_end_panel)
	var panel := PanelContainer.new()
	_end_panel.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	_end_title.add_theme_font_size_override("font_size", 26)
	_end_title.add_theme_color_override("font_color", Palette.KALYNA_RED)
	for label: Label in [_end_title, _end_text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)
	var button := Button.new()
	button.text = tr("END_PLAY_AGAIN")
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: restart_chosen.emit())
	column.add_child(button)


## Without focus, so that Space always pauses instead of pressing a button.
func _toggle_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _wrapping_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
