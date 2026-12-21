extends RefCounted
## The few characters that Pixel Ultima lacks, drawn in the same style.

const SIZE := 16
const ASCENT := 13
const GLYPHS := {
	"ʼ": ["....", ".XX.", ".XX.", "..X.", ".X..", "....", "....", "....", "....", "....", "....", "...."],
	"→": ["........", "........", "........", "........", "....XX..", "....XXX.", "XXXXXXXX", "XXXXXXXX", "....XXX.", "....XX..", "........", "........"],
}


static func create() -> FontFile:
	var font := FontFile.new()
	var size := Vector2i(SIZE, 0)
	font.fixed_size = SIZE
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.set_cache_ascent(0, SIZE, ASCENT)
	font.set_cache_descent(0, SIZE, SIZE - ASCENT)
	var image := Image.create_empty(32, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 0))
	var left := 0
	for character: String in GLYPHS:
		var rows: Array = GLYPHS[character]
		var glyph := character.unicode_at(0)
		var glyph_size := Vector2(rows[0].length(), rows.size())
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "X":
					image.set_pixel(left + x, y, Color.WHITE)
		font.set_glyph_advance(0, SIZE, glyph, Vector2(glyph_size.x, 0))
		font.set_glyph_offset(0, size, glyph, Vector2(0, -glyph_size.y))
		font.set_glyph_size(0, size, glyph, glyph_size)
		font.set_glyph_uv_rect(0, size, glyph, Rect2(Vector2(left, 0), glyph_size))
		font.set_glyph_texture_idx(0, size, glyph, 0)
		left += rows[0].length() + 1
	font.set_texture_image(0, size, 0, image)
	return font
