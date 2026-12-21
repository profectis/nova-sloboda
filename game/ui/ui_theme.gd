extends RefCounted
## Placeholder theme: linen panels with a dark frame and kalyna red accents.

const Palette := preload("res://game/world/palette.gd")


static func create() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 17
	theme.set_stylebox("panel", "PanelContainer", _box(Palette.LIME_WHITE, Palette.BLACK_EARTH, 10))
	theme.set_color("font_color", "Label", Palette.BLACK_EARTH)

	theme.set_stylebox("normal", "Button", _box(Color.WHITE.lerp(Palette.LIME_WHITE, 0.4), Palette.BLACK_EARTH, 8))
	theme.set_stylebox("hover", "Button", _box(Palette.STRAW.lerp(Palette.LIME_WHITE, 0.6), Palette.BLACK_EARTH, 8))
	var chosen := _box(Palette.STRAW.lerp(Palette.LIME_WHITE, 0.4), Palette.KALYNA_RED, 8)
	for state: String in ["pressed", "hover_pressed"]:
		theme.set_stylebox(state, "Button", chosen)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(color, "Button", Palette.BLACK_EARTH)
	return theme


static func _box(fill: Color, frame: Color, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = frame
	box.set_border_width_all(2)
	box.set_content_margin_all(margin)
	box.anti_aliasing = false
	return box
