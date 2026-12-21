extends CenterContainer
## A window in the middle that blocks everything behind it until it is closed.

signal closed

const Icons := preload("res://game/ui/icons.gd")
const Palette := preload("res://game/world/palette.gd")
const UiTheme := preload("res://game/ui/ui_theme.gd")

var _can_cancel := false
var _title := Label.new()
var _text := Label.new()
var _options := VBoxContainer.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var panel := PanelContainer.new()
	add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 540
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var heading := HBoxContainer.new()
	var room := MarginContainer.new() # Between the embroidery and large titles
	room.add_theme_constant_override("margin_top", 10)
	column.add_child(room)
	room.add_child(heading)
	heading.add_child(_flower())
	heading.add_child(_title)
	heading.add_child(_flower())
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_color_override("font_color", Palette.KALYNA_RED)
	for label: Label in [_title, _text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_text)
	column.add_child(_options)


## `options` maps button texts to what they do after the dialog has closed.
## An option with an empty Callable cannot be chosen now.
func open(title: String, text: String, options: Dictionary, can_cancel := true, title_size := UiTheme.HEADING_SIZE) -> void:
	_title.add_theme_font_size_override("font_size", title_size)
	_can_cancel = can_cancel
	_title.text = title
	_text.text = text
	_text.visible = not text.is_empty()
	for old in _options.get_children():
		_options.remove_child(old)
		old.queue_free()
	for option: String in options:
		var button := Button.new()
		button.text = option
		button.focus_mode = Control.FOCUS_NONE
		button.disabled = not options[option].is_valid()
		button.pressed.connect(choose.bind(options[option]))
		_options.add_child(button)
	show()


func choose(action: Callable) -> void:
	hide()
	closed.emit()
	action.call()


func cancel() -> void:
	if _can_cancel:
		hide()
		closed.emit()


func option_texts() -> PackedStringArray:
	return _options.get_children().map(func(button: Button) -> String: return button.text)


func _flower() -> TextureRect:
	var flower := TextureRect.new()
	flower.texture = Icons.texture("flower")
	flower.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return flower
