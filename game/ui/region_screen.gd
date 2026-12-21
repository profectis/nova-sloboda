extends Control
## The region map that fills the window, for choosing where to begin.

signal place_chosen(id: String)
signal closed

const GameData := preload("res://game/game_data.gd")
const Palette := preload("res://game/world/palette.gd")
const RegionPicture := preload("res://game/ui/region_picture.gd")
const UiTheme := preload("res://game/ui/ui_theme.gd")

const SCALE := 4
const MARKER := Vector2(30, 30)
## Neighbours would cover each other: where a marker is drawn, in window pixels from its place.
const MARKER_SHIFTS := { "dykanka": Vector2(-18, -22), "poltava": Vector2(-18, 14), "khortytsia": Vector2(20, -16) }

var chosen := ""

var _data: GameData
var _map := TextureRect.new()
var _panel := VBoxContainer.new()
var _markers := {}
var _place_buttons := {}
var _name := Label.new()
var _chapter := Label.new()
var _intro := Label.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()


func setup(data: GameData) -> void:
	_data = data
	var paper := ColorRect.new()
	paper.color = Palette.LIME_WHITE
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	var map_size := Vector2(data.region.rows[0].length(), data.region.rows.size()) * SCALE
	_map.texture = ImageTexture.create_from_image(RegionPicture.paint(data.region))
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map.custom_minimum_size = map_size
	_map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_map)
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(frame)
	frame.add_child(_panel)
	_panel.add_theme_constant_override("separation", 10)
	for label: Dictionary in data.region.labels:
		_add_label(label)
	_build_panel()
	for place: Dictionary in data.region.start_places:
		_add_marker(place)
	select(data.region.start_places[0].id)


func open() -> void:
	show()


func select(id: String) -> void:
	chosen = id
	var place: Dictionary = _data.start_places[id]
	for other: String in _markers:
		_markers[other].set_pressed_no_signal(other == id)
		_place_buttons[other].set_pressed_no_signal(other == id)
	_name.text = tr(place.name)
	_chapter.text = tr("REGION_CHAPTER").format({ "from": place.start_year, "to": place.start_year + place.years,
			"difficulty": tr("DIFFICULTY_" + place.difficulty.to_upper()) })
	_intro.text = tr(place.intro).format({ "year": place.start_year, "families": place.families, "free_years": place.free_years })


func cancel() -> void:
	hide()
	closed.emit()


func _build_panel() -> void:
	var title := _text(tr("REGION_TITLE"))
	title.add_theme_color_override("font_color", Palette.KALYNA_RED)
	_panel.add_child(title)
	for place: Dictionary in _data.region.start_places:
		var button := _button("%d  %s" % [_place_buttons.size() + 1, tr(_data.start_places[place.id].name)], select.bind(place.id), true)
		_place_buttons[place.id] = button
		_panel.add_child(button)
	_panel.add_child(HSeparator.new())
	_name.add_theme_font_size_override("font_size", UiTheme.HEADING_SIZE)
	_name.add_theme_color_override("font_color", Palette.KALYNA_RED)
	_panel.add_child(_name)
	_panel.add_child(_chapter)
	_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_intro)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.add_child(space)
	_panel.add_child(_button(tr("REGION_START"), func() -> void:
		hide()
		place_chosen.emit(chosen)))
	_panel.add_child(_button(tr("REGION_BACK"), cancel))
	var note := _text(tr("REGION_NOTE"))
	note.theme_type_variation = UiTheme.SMALL_PRINT
	_panel.add_child(note)


func _add_marker(place: Dictionary) -> void:
	var button := _button(str(_markers.size() + 1), select.bind(place.id), true)
	button.custom_minimum_size = MARKER
	button.position = Vector2(place.x, place.y) * SCALE + MARKER_SHIFTS.get(place.id, Vector2.ZERO) - MARKER / 2.0
	button.tooltip_text = tr(_data.start_places[place.id].name)
	_markers[place.id] = button
	_add_dot(place, Palette.KALYNA_RED)
	_map.add_child(button)


func _add_dot(place: Dictionary, color: Color) -> void:
	for size: int in [10, 6]:
		var dot := ColorRect.new()
		dot.color = Palette.BLACK_EARTH if size == 10 else color
		dot.size = Vector2(size, size)
		dot.position = Vector2(place.x, place.y) * SCALE - dot.size / 2.0
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map.add_child(dot)


## Lands and seas are written over their middle, towns to the right of their dot.
func _add_label(record: Dictionary) -> void:
	var label := Label.new()
	label.text = tr(record.text)
	label.add_theme_color_override("font_outline_color", Palette.LIME_WHITE)
	label.add_theme_constant_override("outline_size", 4)
	var at := Vector2(record.x, record.y) * SCALE
	if record.kind in ["land", "sea"]:
		label.add_theme_color_override("font_color", Palette.KALYNA_RED if record.kind == "land" else Palette.DNIPRO_BLUE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD
		label.size.x = 200
		at.x -= 100
	else:
		label.theme_type_variation = UiTheme.SMALL_PRINT
		_add_dot(record, Palette.KALYNA_RED if record.kind == "sich" else Palette.LIME_WHITE)
		at += Vector2(9, -13)
	label.position = at
	_map.add_child(label)


func _button(text: String, action: Callable, is_toggle := false) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = is_toggle
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _text(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
