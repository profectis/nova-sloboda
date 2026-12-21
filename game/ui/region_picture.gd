extends RefCounted
## Paints the region map on parchment: lands, seas, rivers, mountains and dashed borders.

const Palette := preload("res://game/world/palette.gd")

const LANDS: Array[String] = ["hetmanate", "poland", "zaporizhzhia", "muscovy", "crimea", "ottoman", "hungary"]


static func paint(region: Dictionary) -> Image:
	var rows: Array = region.rows
	var size := Vector2i(rows[0].length(), rows.size())
	var colors := _colors()
	var border := Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.3)
	var shore := Palette.mix(Palette.DNIPRO_BLUE, Palette.SNOW_BLUE, 0.3)
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	for y in size.y:
		for x in size.x:
			var land: String = region.legend[rows[y][x]]
			var color: Color = colors[land]
			var noise := hash(Vector2i(x, y)) % 100
			if land in LANDS:
				if noise < 12:
					color = Palette.mix(color, Palette.STRAW, 0.18)
				elif noise > 90:
					color = Palette.mix(color, Palette.LIME_WHITE, 0.35)
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var next := Vector2i(x, y) + step
				if next.x < size.x and next.y < size.y:
					var other: String = region.legend[rows[next.y][next.x]]
					if other != land and land in LANDS and other in LANDS and (x + y) % 3 != 0:
						color = border
					elif (land == "sea") != (other == "sea"):
						color = shore
			image.set_pixel(x, y, color)
	return image


static func _colors() -> Dictionary:
	return {
		"hetmanate": Palette.mix(Palette.LIME_WHITE, Palette.STRAW, 0.45),
		"poland": Palette.mix(Palette.mix(Palette.LIME_WHITE, Palette.KALYNA_RED, 0.16), Palette.STRAW, 0.1),
		"zaporizhzhia": Palette.mix(Palette.LIME_WHITE, Palette.STEPPE_GRASS, 0.5),
		"muscovy": Palette.mix(Palette.LIME_WHITE, Palette.BLACK_EARTH, 0.16),
		"crimea": Palette.mix(Palette.mix(Palette.LIME_WHITE, Palette.STRAW, 0.3), Palette.BLACK_EARTH, 0.06),
		"ottoman": Palette.mix(Palette.mix(Palette.LIME_WHITE, Palette.KALYNA_RED, 0.08), Palette.DNIPRO_BLUE, 0.14),
		"hungary": Palette.mix(Palette.mix(Palette.LIME_WHITE, Palette.STEPPE_GRASS, 0.25), Palette.BLACK_EARTH, 0.05),
		"sea": Palette.mix(Palette.DNIPRO_BLUE, Palette.SNOW_BLUE, 0.6),
		"river": Palette.DNIPRO_BLUE,
		"mountains": Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.35),
	}
