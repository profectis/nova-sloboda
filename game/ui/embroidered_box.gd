extends StyleBox
## Linen with a dark frame. Rows of cross-stitch decorate the upper and lower edge.

const Icons := preload("res://game/ui/icons.gd")
const Palette := preload("res://game/world/palette.gd")

const STITCH_STEP := 14
const SHADOW := Color("3b2a2259")

var fill := Palette.LIME_WHITE
var frame := Palette.BLACK_EARTH
var has_top_stitches := true
var has_bottom_stitches := true
var has_shadow := true


func _draw(canvas: RID, rect: Rect2) -> void:
	rect = Rect2(rect.position.round(), rect.size.round())
	if has_shadow:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(rect.position + Vector2(4, 4), rect.size), SHADOW)
	RenderingServer.canvas_item_add_rect(canvas, rect, frame)
	RenderingServer.canvas_item_add_rect(canvas, rect.grow(-2), Palette.mix(fill, Palette.STRAW, 0.3))
	RenderingServer.canvas_item_add_rect(canvas, rect.grow(-4), fill)
	if has_top_stitches:
		_draw_stitches(canvas, rect, rect.position.y + 7)
	if has_bottom_stitches:
		_draw_stitches(canvas, rect, rect.end.y - 17)


func _draw_stitches(canvas: RID, rect: Rect2, y: float) -> void:
	var stitch := Icons.texture("stitch")
	var count := int((rect.size.x - 20) / STITCH_STEP)
	var x := rect.position.x + roundf((rect.size.x - count * STITCH_STEP + 4) / 2.0)
	for i in count:
		stitch.draw(canvas, Vector2(x + i * STITCH_STEP, y))
