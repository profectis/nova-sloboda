extends RefCounted
## Linen panels with embroidery, a dark frame and kalyna red accents.

const BOLD := preload("res://game/ui/fonts/pixel-ultima-bold.ttf")
const REGULAR := preload("res://game/ui/fonts/pixel-ultima-regular.ttf")
const EmbroideredBox := preload("res://game/ui/embroidered_box.gd")
const ExtraGlyphs := preload("res://game/ui/fonts/extra_glyphs.gd")
const Palette := preload("res://game/world/palette.gd")

const PLAIN := "PlainPanel" ## Type variation without embroidery, for hints
const SMALL_PRINT := "SmallPrint" ## Type variation of Label for explanations
## The pixel font is only sharp in multiples of 16.
const TEXT_SIZE := 16
const HEADING_SIZE := 32
const TITLE_SIZE := 96


static func create() -> Theme:
	var theme := Theme.new()
	for font: FontFile in [BOLD, REGULAR]:
		if font.fallbacks.is_empty():
			font.fallbacks = [ExtraGlyphs.create()]
	theme.default_font = _with_wider_spaces(BOLD)
	theme.default_font_size = TEXT_SIZE
	theme.set_type_variation(SMALL_PRINT, "Label")
	theme.set_font("font", SMALL_PRINT, _with_wider_spaces(REGULAR))
	theme.set_constant("line_spacing", "Label", 5)
	theme.set_constant("line_spacing", "Button", 5)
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
	theme.set_stylebox("disabled", "Button", _box(Palette.LIME_WHITE, Palette.mix(Palette.LIME_WHITE, Palette.BLACK_EARTH, 0.35), 8))
	theme.set_color("font_disabled_color", "Button", Palette.mix(Palette.LIME_WHITE, Palette.BLACK_EARTH, 0.5))
	var chosen := _box(Palette.mix(Palette.STRAW, Palette.LIME_WHITE, 0.4), Palette.KALYNA_RED, 8)
	for state: String in ["pressed", "hover_pressed"]:
		theme.set_stylebox(state, "Button", chosen)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(color, "Button", Palette.BLACK_EARTH)
	return theme


## The spaces of the font are so narrow that words run together.
static func _with_wider_spaces(font: FontFile) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = font
	variation.spacing_space = 3
	return variation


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
