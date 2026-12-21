extends RefCounted
## Linen panels with embroidery, a dark frame and kalyna red accents.

const EmbroideredBox := preload("res://game/ui/embroidered_box.gd")
const Palette := preload("res://game/world/palette.gd")

const PLAIN := "PlainPanel" ## Type variation without embroidery, for hints


static func create() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 17
	theme.set_stylebox("panel", "PanelContainer", embroidered(12, 22))
	theme.set_type_variation(PLAIN, "PanelContainer")
	theme.set_stylebox("panel", PLAIN, _box(Palette.LIME_WHITE, Palette.BLACK_EARTH, 10))
	theme.set_color("font_color", "Label", Palette.BLACK_EARTH)
	theme.set_stylebox("panel", "TooltipPanel", _box(Palette.LIME_WHITE, Palette.BLACK_EARTH, 8))
	theme.set_color("font_color", "TooltipLabel", Palette.BLACK_EARTH)
	theme.set_color("font_shadow_color", "TooltipLabel", Color.TRANSPARENT)

	var line := StyleBoxLine.new()
	line.color = Palette.mix(Palette.LIME_WHITE, Palette.BLACK_EARTH, 0.25)
	line.thickness = 2
	theme.set_stylebox("separator", "HSeparator", line)

	theme.set_stylebox("normal", "Button", _box(Palette.mix(Palette.LIME_WHITE, Color.WHITE, 0.6), Palette.BLACK_EARTH, 8))
	theme.set_stylebox("hover", "Button", _box(Palette.mix(Palette.STRAW, Palette.LIME_WHITE, 0.6), Palette.BLACK_EARTH, 8))
	var chosen := _box(Palette.mix(Palette.STRAW, Palette.LIME_WHITE, 0.4), Palette.KALYNA_RED, 8)
	for state: String in ["pressed", "hover_pressed"]:
		theme.set_stylebox(state, "Button", chosen)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(color, "Button", Palette.BLACK_EARTH)
	return theme


static func embroidered(side_margin: int, end_margin: int) -> EmbroideredBox:
	var box := EmbroideredBox.new()
	box.content_margin_left = side_margin
	box.content_margin_right = side_margin
	box.content_margin_top = end_margin
	box.content_margin_bottom = end_margin
	return box


static func _box(fill: Color, frame: Color, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = frame
	box.set_border_width_all(2)
	box.set_content_margin_all(margin)
	box.anti_aliasing = false
	return box
