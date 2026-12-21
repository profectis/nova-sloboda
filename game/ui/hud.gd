extends CanvasLayer
## Everything around the map: goods, date, speed, outlook, contentment, messages, building bar.
## Reads the settlement and reports clicks, but never changes the settlement itself.

signal speed_chosen(speed: int)
signal tool_chosen(id: String)
signal end_freedom_chosen
signal menu_chosen
signal valka_chosen

const BuildingPicture := preload("res://game/ui/building_picture.gd")
const Contentment := preload("res://core/contentment.gd")
const Dialog := preload("res://game/ui/dialog.gd")
const GameData := preload("res://game/game_data.gd")
const Icons := preload("res://game/ui/icons.gd")
const Palette := preload("res://game/world/palette.gd")
const Settlement := preload("res://core/settlement.gd")
const Chapter := preload("res://game/chapter.gd")
const RegionScreen := preload("res://game/ui/region_screen.gd")
const UiTheme := preload("res://game/ui/ui_theme.gd")

const DEMOLISH := "demolish" ## Tool besides the building types
const SPEEDS: Array[int] = [0, 1, 2, 4]
const MAX_MESSAGES := 4
const SIDE_WIDTH := 324
const SILVER := "silver"
const TOP := 74 ## Where the side panels begin
const OUTLOOK_ICONS := { "homeless": "home", "cold": "wood", "hunger": "grain" }

var dialog := Dialog.new()
var region := RegionScreen.new()

var _resources: Dictionary
var _buildings: Dictionary
var _place := Label.new()
var _goods := {}
var _families := Label.new()
var _date := Label.new()
var _speed_buttons := {}
var _outlook := {}
var _contentment := Label.new() ## Its icon row has a tooltip with all needs
var _missing_needs := Label.new()
var _newcomers := Label.new()
var _freedom := Label.new()
var _freedom_info := Label.new()
var _end_freedom: Button
var _protection := Label.new()
var _standing := Label.new()
var _guest := Label.new()
var _guests: Dictionary
var _tool_costs := {} ## Labels by building and resource
var _families_per_defender := 1
var _valka_part := VBoxContainer.new() ## Only with a chumak yard
var _valka := Label.new()
var _send_valka: Button
var _messages := VBoxContainer.new()
var _tool_buttons := {}
var _tool_contents := {}
var _chosen_tool := ""
var _panels := Control.new() ## Everything but the dialog
var _hint := Label.new()
var _hint_panel := PanelContainer.new()


func setup(data: GameData) -> void:
	_resources = data.resources
	_buildings = data.buildings
	_guests = data.guests
	_families_per_defender = data.economy.families_per_defender
	var root := Control.new()
	root.theme = UiTheme.create()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_panels.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_panels)
	_build_top_bar(_panels)
	_build_state(_panels)
	_build_right_side(_panels)
	_build_tools(_panels)
	root.add_child(region)
	region.setup(data)
	root.add_child(dialog)


func start(place_name: String) -> void:
	_place.text = tr(place_name)
	for message in _messages.get_children():
		message.free()
	_messages.get_parent().hide()


## Without panels only the map and the dialog are visible.
func show_panels(are_visible: bool) -> void:
	_panels.visible = are_visible


func refresh(chapter: Chapter) -> void:
	var settlement := chapter.settlement
	_refresh_valka(chapter)
	_refresh_protection(chapter)
	for id: String in _goods:
		var amount := settlement.stores.amount(id)
		var needs_room := not settlement.stores.needs_no_room(id)
		var values := { "name": tr(_resources[id].name), "amount": amount, "capacity": settlement.stores.capacity }
		_goods[id].text = tr("HUD_STOCK" if needs_room else "HUD_NUMBER").format(values)
		_goods[id].get_parent().tooltip_text = tr("HUD_RESOURCE" if needs_room else "HUD_AMOUNT").format(values)
	_families.text = tr("HUD_NUMBER").format({ "amount": settlement.families })
	_families.get_parent().tooltip_text = tr("HUD_FAMILIES").format({ "count": settlement.families })
	for id: String in _tool_contents:
		var cost := settlement.cost_of(id)
		_tool_buttons[id].get_parent().visible = settlement.is_permitted(id)
		_tool_contents[id].modulate.a = 1.0 if settlement.stores.can_pay(cost) else 0.45
		for resource: String in cost:
			_tool_costs[id][resource].text = tr("HUD_NUMBER").format({ "amount": cost[resource] })
	_date.text = date_text(settlement)
	_refresh_outlook(settlement)
	_refresh_contentment(settlement)
	_end_freedom.visible = settlement.is_free()
	_freedom_info.visible = settlement.is_free()
	_freedom_info.text = freedom_info(settlement)
	if settlement.is_free():
		_freedom.text = tr("FREEDOM_UNTIL").format({ "year": settlement.free_until_year })
	else:
		_freedom.text = tr("FREEDOM_DUES").format({ "amount": settlement.yearly_dues() })


func _refresh_protection(chapter: Chapter) -> void:
	var story := chapter.story
	_protection.text = tr("OUTLOOK_PROTECTION").format({ "count": story.protection() })
	_protection.get_parent().tooltip_text = tr("PROTECTION_ABOUT").format({ "count": _families_per_defender })
	_standing.get_parent().visible = story.standing > 0
	_standing.text = tr("OUTLOOK_HELP" if story.has_help() else "OUTLOOK_STANDING").format({ "count": story.standing })
	_guest.get_parent().visible = not story.guest.is_empty()
	if not story.guest.is_empty():
		var guest: Dictionary = _guests[story.guest]
		_guest.text = tr("OUTLOOK_GUEST").format({ "name": tr(guest.name), "info": tr(guest.info) })


func _refresh_valka(chapter: Chapter) -> void:
	var reason := chapter.valka.check_send(1, false)
	_valka_part.visible = reason != Chapter.Valka.NO_YARD
	_send_valka.visible = reason in [Chapter.Valka.OK, Chapter.Valka.COST]
	if chapter.valka.is_away():
		_valka.text = tr_n("VALKA_AWAY", "VALKA_AWAY_PLURAL", chapter.valka.days_left).format({ "days": chapter.valka.days_left })
	else:
		_valka.text = tr("VALKA_WINTER" if reason == Chapter.Valka.WINTER else "VALKA_READY")


func show_speed(speed: int) -> void:
	for value: int in _speed_buttons:
		_speed_buttons[value].set_pressed_no_signal(value == speed)


func show_tool(id: String) -> void:
	_chosen_tool = id
	for tool: String in _tool_buttons:
		_tool_buttons[tool].set_pressed_no_signal(tool == id)
	show_hint("" if id.is_empty() else tool_info(id))


func show_hint(text: String) -> void:
	_hint.text = text
	_hint_panel.visible = not text.is_empty()


func show_message(text: String, is_bad := false) -> void:
	var label := _wrapping(Label.new(), text)
	if is_bad:
		label.add_theme_color_override("font_color", Palette.KALYNA_RED)
	_messages.add_child(label)
	if _messages.get_child_count() > MAX_MESSAGES:
		_messages.get_child(0).free()
	_messages.get_parent().show()


func date_text(settlement: Settlement) -> String:
	return tr("HUD_DATE").format({ "season": season_name(settlement.calendar.season),
			"year": settlement.calendar.year, "day": settlement.calendar.day_of_season })


func season_name(season: String) -> String:
	return tr("SEASON_" + season.to_upper())


func reason_text(reason: String) -> String:
	return tr("REASON_" + reason.to_upper())


func tool_info(id: String) -> String:
	if id == DEMOLISH:
		return tr("DEMOLISH_HINT")
	var building: Dictionary = _buildings[id]
	return tr("HUD_TOOL").format({ "name": tr(building.name), "info": tr(building.info) }).format({ "storage": building.storage,
			"harvest": building.harvest.values().max(), "produces": building.produces.values().max(), "defence": building.defence })


## Number keys for the first ten buildings.
func key_name(id: String) -> String:
	var number := _buildings.keys().find(id) + 1
	return "X" if id == DEMOLISH else str(number % 10) if number <= 10 else ""


## Explains the freedom from dues, and points out when it stands in the way of a church.
func freedom_info(settlement: Settlement) -> String:
	if settlement.contentment_points()[Contentment.COMMUNITY] < 0:
		for building: Dictionary in _buildings.values():
			var cost: int = building.cost.get(SILVER, 0)
			if building.community > 0 and settlement.stores.amount(SILVER) < cost:
				return tr("FREEDOM_ADVICE").format({ "cost": cost })
	return tr("FREEDOM_ABOUT")


func demolish_text(type: String, refund: Dictionary) -> String:
	return tr("DEMOLISH_BACK" if refund else "DEMOLISH_NOTHING_BACK").format(
			{ "name": tr(_buildings[type].name), "goods": goods_text(refund) })


func goods_text(goods: Dictionary) -> String:
	var parts := PackedStringArray()
	for id: String in goods:
		parts.append("%s %d" % [tr(_resources[id].name), goods[id]])
	return ", ".join(parts)


## The second line of a choice on a card: everything it costs and brings.
func effects_text(choice: Dictionary, story: Chapter.Story) -> String:
	var parts := PackedStringArray()
	if choice.threat > 0:
		parts.append(tr("EFFECT_THREAT").format({ "protection": story.protection(), "threat": story.threat_of(choice) }))
	if choice.cost or choice.gain:
		parts.append(change_text(choice.cost, choice.gain))
	for field: String in ["contentment", "standing"]:
		if choice[field] != 0:
			parts.append("%+d " % choice[field] + tr("EFFECT_" + field.to_upper()))
	if choice.families != 0:
		parts.append("%+d " % choice.families + tr_n("EFFECT_FAMILIES", "EFFECT_FAMILIES_PLURAL", absi(choice.families)))
	if choice.threat == 0 and choice.loses_percent > 0:
		parts.append("-%d %% %s" % [choice.loses_percent, tr("EFFECT_GOODS")])
	if choice.threat == 0 and not choice.burns.is_empty():
		parts.append(tr("EFFECT_BURNS").format({ "name": tr(_buildings[choice.burns].name) }))
	return ", ".join(parts)


func change_text(cost: Dictionary, gain: Dictionary) -> String:
	var parts := PackedStringArray()
	for goods: Array in [[cost, "-"], [gain, "+"]]:
		for id: String in goods[0]:
			parts.append("%s%d %s" % [goods[1], goods[0][id], tr(_resources[id].name)])
	return ", ".join(parts)


func _refresh_outlook(settlement: Settlement) -> void:
	var forecast := settlement.forecast()
	for trouble: String in _outlook:
		var is_coming := forecast.has(trouble)
		var values := { "count": settlement.homeless_families() }
		if is_coming:
			values.season = season_name(forecast[trouble].season)
			values.day = forecast[trouble].day
		_outlook[trouble].text = tr("OUTLOOK_" + trouble.to_upper() + ("" if is_coming else "_FINE")).format(values)
		_color(_outlook[trouble], not is_coming)


func _refresh_contentment(settlement: Settlement) -> void:
	var target := settlement.contentment_target()
	_contentment.text = tr("CONTENTMENT_NOW" if target == settlement.contentment else "CONTENTMENT_CHANGING").format(
			{ "now": settlement.contentment, "target": target })
	var points := settlement.contentment_points()
	var all := PackedStringArray()
	var missing := PackedStringArray()
	for need: String in Contentment.NEEDS + [Contentment.MOOD]:
		if points[need] != 0:
			var line := "%+d  %s" % [points[need], tr("NEED_%s_%s" % [need.to_upper(), "MET" if points[need] > 0 else "MISSING"])]
			all.append(line)
			if points[need] < 0:
				missing.append(line)
	_contentment.get_parent().tooltip_text = tr("CONTENTMENT_TITLE") + "\n" + "\n".join(all)
	_missing_needs.text = "\n".join(missing)
	_missing_needs.visible = not missing.is_empty()
	var willing := settlement.willing_newcomers()
	_newcomers.text = tr("NEWCOMERS_WILLING" if willing else "NEWCOMERS_NONE").format(
			{ "count": willing, "free": settlement.free_homes() })
	_color(_newcomers, willing > 0)


func _color(label: Label, is_good: bool) -> void:
	label.add_theme_color_override("font_color", Palette.DEEP_GREEN if is_good else Palette.KALYNA_RED)


func _build_top_bar(root: Control) -> void:
	var panel := PanelContainer.new()
	var linen := UiTheme.embroidered(12, 8)
	linen.has_top_stitches = false
	linen.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", linen)
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	root.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	panel.add_child(row)
	_place.add_theme_color_override("font_color", Palette.KALYNA_RED)
	_place.add_theme_font_size_override("font_size", UiTheme.HEADING_SIZE)
	row.add_child(_with_icon("flower", _place))
	for id: String in _resources:
		_goods[id] = Label.new()
		row.add_child(_with_icon(id, _goods[id]))
	row.add_child(_with_icon("families", _families))
	row.add_child(_with_icon("contentment", _contentment))
	_date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_date)
	var buttons := HBoxContainer.new()
	row.add_child(buttons)
	for speed in SPEEDS:
		var button := _button("", func() -> void: speed_chosen.emit(speed), true)
		button.icon = Icons.texture("pause" if speed == 0 else "speed_%d" % speed)
		button.tooltip_text = tr("HUD_PAUSE") if speed == 0 else tr("HUD_SPEED").format({ "speed": speed })
		_speed_buttons[speed] = button
		buttons.add_child(button)
	buttons.add_child(_button(tr("MENU"), func() -> void: menu_chosen.emit()))


func _build_state(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(12, TOP)
	panel.custom_minimum_size.x = SIDE_WIDTH
	root.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := _wrapping(Label.new(), tr("OUTLOOK_TITLE"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Palette.KALYNA_RED)
	column.add_child(title)
	for trouble in Settlement.TROUBLES:
		_outlook[trouble] = _wrapping(Label.new(), "")
		_outlook[trouble].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(_with_icon(OUTLOOK_ICONS[trouble], _outlook[trouble]))
	column.add_child(HSeparator.new())
	column.add_child(_wrapping(_newcomers, ""))
	_color(_missing_needs, false)
	column.add_child(_wrapping(_missing_needs, ""))
	column.add_child(HSeparator.new())
	column.add_child(_wrapping(_freedom, ""))
	_freedom_info.theme_type_variation = UiTheme.SMALL_PRINT
	column.add_child(_wrapping(_freedom_info, ""))
	_end_freedom = _button(tr("FREEDOM_END"), func() -> void: end_freedom_chosen.emit())
	column.add_child(_end_freedom)


## The messages, and below them everything about protection, guests and trade.
func _build_right_side(root: Control) -> void:
	var side := VBoxContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	side.offset_top = TOP
	side.add_theme_constant_override("separation", 10)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(side)
	for content: Control in [_messages, VBoxContainer.new()]:
		var panel := PanelContainer.new()
		panel.custom_minimum_size.x = SIDE_WIDTH
		panel.add_child(content)
		side.add_child(panel)
	var column: VBoxContainer = side.get_child(1).get_child(0)
	for row: Array in [["protection", _protection], ["standing", _standing], ["guest", _guest]]:
		_wrapping(row[1], "")
		row[1].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(_with_icon(row[0], row[1]))
	column.add_child(_valka_part)
	_valka_part.add_child(HSeparator.new())
	_valka_part.add_child(_wrapping(_valka, ""))
	_send_valka = _button(tr("VALKA_SEND"), func() -> void: valka_chosen.emit())
	_valka_part.add_child(_send_valka)


func _build_tools(root: Control) -> void:
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 12)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	_hint_panel.theme_type_variation = UiTheme.PLAIN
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
	for id: String in _buildings.keys() + [DEMOLISH]:
		row.add_child(_build_tool(id, key_name(id)))


## A button with a picture, its number key and what the building costs.
func _build_tool(id: String, key_text: String) -> Control:
	var tool := MarginContainer.new() # Lays the content over the button
	var button := _button("", func() -> void: tool_chosen.emit(id), true)
	button.mouse_entered.connect(func() -> void:
		if _chosen_tool.is_empty():
			show_hint(tool_info(id)))
	button.mouse_exited.connect(func() -> void:
		if _chosen_tool.is_empty():
			show_hint(""))
	_tool_buttons[id] = button
	tool.add_child(button)
	var content := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		content.add_theme_constant_override("margin_" + side, 5)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tool.add_child(content)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(column)
	var costs := HBoxContainer.new()
	costs.alignment = BoxContainer.ALIGNMENT_CENTER
	costs.custom_minimum_size.y = 26
	costs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if id == DEMOLISH:
		var picture := _icon("demolish")
		picture.custom_minimum_size = BuildingPicture.SIZE
		column.add_child(picture)
	else:
		var building: Dictionary = _buildings[id]
		column.add_child(BuildingPicture.new(id, Vector2i(building.width, building.height)))
		_tool_contents[id] = column
		_tool_costs[id] = {}
		for resource: String in building.cost:
			var amount := Label.new()
			amount.text = tr("HUD_NUMBER").format({ "amount": building.cost[resource] })
			costs.add_child(_icon(resource))
			costs.add_child(amount)
			_tool_costs[id][resource] = amount
	column.add_child(costs)
	var key := Label.new()
	key.text = key_text
	key.theme_type_variation = UiTheme.SMALL_PRINT
	key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	content.add_child(key)
	return tool


func _icon(id: String) -> TextureRect:
	var icon := TextureRect.new()
	if Icons.has(id):
		icon.texture = Icons.texture(id)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _with_icon(id: String, label: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_STOP # For tooltips
	row.add_child(_icon(id))
	row.add_child(label)
	return row


## Without focus, so that Space always pauses instead of pressing a button.
func _button(text: String, action: Callable, is_toggle := false) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = is_toggle
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _wrapping(label: Label, text: String) -> Label:
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
