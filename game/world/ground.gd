extends RefCounted
## Turns the tiles of a map into one ground picture with soft edges. The picture only holds
## the number of a colour for each pixel. A shader looks the colours up, so seasons cost nothing.

const Calendar := preload("res://core/calendar.gd")
const Palette := preload("res://game/world/palette.gd")
const TileGrid := preload("res://core/tile_grid.gd")

const TILE := 16
const POINTS := 2 ## Per tile and direction, for rounding the edges

enum { GRASS, GRASS_DARK, GRASS_LIGHT, WOOD, WOOD_DARK, ROAD, ROAD_DARK, ROAD_LIGHT, WATER, WATER_LIGHT, BANK, POPPY, FEATHER }

const SHADER := "
shader_type canvas_item;
uniform vec4 colors[13];
void fragment() {
	COLOR = colors[int(texture(TEXTURE, UV).r * 255.0 + 0.5)];
}
"

## Pictures of maps that were already made, as making one takes a moment.
static var _pictures := {}


static func picture(grid: TileGrid) -> Texture2D:
	var key := hash(range(grid.size.x * grid.size.y).map(func(i: int) -> String:
		return grid.terrain_at(Vector2i(i % grid.size.x, i / grid.size.x))))
	if not _pictures.has(key):
		_pictures[key] = ImageTexture.create_from_image(_paint(grid))
	return _pictures[key]


static func colors(season: String) -> PackedColorArray:
	var grass := grass_color(season)
	var earth := Palette.mix(Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.38), Palette.LIME_WHITE, 0.16)
	var result := PackedColorArray()
	result.resize(13)
	result[GRASS] = grass
	result[GRASS_DARK] = Palette.mix(grass, Palette.DEEP_GREEN, 0.3)
	result[GRASS_LIGHT] = Palette.mix(grass, Palette.STRAW, 0.35)
	result[WOOD] = Palette.mix(grass, Palette.DEEP_GREEN, 0.4)
	result[WOOD_DARK] = Palette.mix(grass, Palette.DEEP_GREEN, 0.62)
	result[ROAD] = earth
	result[ROAD_DARK] = Palette.mix(earth, Palette.BLACK_EARTH, 0.22)
	result[ROAD_LIGHT] = Palette.mix(earth, Palette.STRAW, 0.3)
	result[WATER] = Palette.DNIPRO_BLUE
	result[WATER_LIGHT] = Palette.mix(Palette.DNIPRO_BLUE, Palette.SNOW_BLUE, 0.22)
	result[BANK] = Palette.mix(earth, grass, 0.3)
	result[POPPY] = Palette.KALYNA_RED if season == Calendar.SUMMER else result[GRASS_LIGHT]
	result[FEATHER] = Palette.mix(grass, Palette.LIME_WHITE, 0.7 if season != Calendar.AUTUMN else 0.3)
	if season == Calendar.WINTER:
		var shade := Palette.mix(Palette.SNOW_BLUE, Palette.DNIPRO_BLUE, 0.16)
		result[GRASS_DARK] = shade
		result[GRASS_LIGHT] = Palette.mix(Palette.SNOW_BLUE, Palette.LIME_WHITE, 0.6)
		result[WOOD] = Palette.mix(Palette.SNOW_BLUE, Palette.DEEP_GREEN, 0.1)
		result[WOOD_DARK] = Palette.mix(shade, Palette.DEEP_GREEN, 0.15)
		result[ROAD] = Palette.mix(Palette.SNOW_BLUE, earth, 0.3)
		result[ROAD_DARK] = Palette.mix(Palette.SNOW_BLUE, earth, 0.5)
		result[ROAD_LIGHT] = Palette.SNOW_BLUE
		result[WATER] = Palette.mix(Palette.DNIPRO_BLUE, Palette.SNOW_BLUE, 0.5)
		result[WATER_LIGHT] = Palette.mix(Palette.DNIPRO_BLUE, Palette.SNOW_BLUE, 0.75)
		result[BANK] = Palette.mix(Palette.SNOW_BLUE, Palette.DNIPRO_BLUE, 0.4)
		result[POPPY] = Palette.SNOW_BLUE
		result[FEATHER] = result[GRASS_LIGHT]
	return result


static func grass_color(season: String) -> Color:
	match season:
		Calendar.SPRING: return Palette.mix(Palette.STEPPE_GRASS, Palette.DEEP_GREEN, 0.34)
		Calendar.AUTUMN: return Palette.mix(Palette.STEPPE_GRASS, Palette.STRAW, 0.35)
		Calendar.WINTER: return Palette.SNOW_BLUE
		_: return Palette.mix(Palette.STEPPE_GRASS, Palette.DEEP_GREEN, 0.14)


## Road tiles with water above or below them.
static func bridges(grid: TileGrid) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in grid.size.y:
		for x in grid.size.x:
			var tile := Vector2i(x, y)
			if grid.terrain_at(tile) == "road" and "water" in [grid.terrain_at(tile + Vector2i.UP), grid.terrain_at(tile + Vector2i.DOWN)]:
				result.append(tile)
	return result


static func _paint(grid: TileGrid) -> Image:
	var size := grid.size * TILE
	var under_bridges := bridges(grid)
	var water := _soft_mask(grid, "water", under_bridges)
	var road := _soft_mask(grid, "road", [])
	var wood := _soft_mask(grid, "forest", [])
	var random := RandomNumberGenerator.new()
	random.seed = 1648
	var patches := FastNoiseLite.new()
	patches.seed = 7
	patches.frequency = 0.02
	var patch := PackedFloat32Array() # One value for 4 by 4 pixels is fine enough.
	for y in size.y / 4:
		for x in size.x / 4:
			patch.append(patches.get_noise_2d(x * 4, y * 4))
	var pixels := PackedByteArray()
	pixels.resize(size.x * size.y)
	var i := 0
	for y in size.y:
		for x in size.x:
			var chance := random.randf()
			var rough := (chance - 0.5) * 0.09 # Frays the edges
			var color := GRASS
			if water[i] + rough * 0.6 > 0.46:
				color = WATER_LIGHT if chance < 0.05 else WATER
			elif water[i] + rough > 0.33:
				color = BANK
			elif road[i] + rough > 0.4:
				color = ROAD_DARK if chance < 0.1 else ROAD_LIGHT if chance > 0.9 else ROAD
			elif wood[i] + rough * 2.0 > 0.45:
				color = WOOD_DARK if chance < 0.14 else WOOD
			else:
				var meadow := patch[(y / 4) * (size.x / 4) + x / 4]
				if chance < 0.07 + meadow * 0.1:
					color = GRASS_DARK
				elif chance > 0.955 + meadow * 0.06:
					color = GRASS_LIGHT
				elif meadow > 0.3 and chance > 0.9:
					color = POPPY
				elif meadow < -0.32 and chance > 0.88:
					color = FEATHER
			pixels[i] = color
			i += 1
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, pixels)


## For each pixel how much of the terrain is around it, from 0 to 1.
static func _soft_mask(grid: TileGrid, terrain: String, extra: Array[Vector2i]) -> PackedFloat32Array:
	var size := grid.size * POINTS
	var values := PackedFloat32Array()
	for y in size.y:
		for x in size.x:
			var tile := Vector2i(x, y) / POINTS
			values.append(1.0 if grid.terrain_at(tile) == terrain or tile in extra else 0.0)
	for pass_number in 2:
		var blurred := PackedFloat32Array()
		for y in size.y:
			for x in size.x:
				var sum := 0.0
				for around_y in range(y - 1, y + 2):
					for around_x in range(x - 1, x + 2):
						sum += values[clampi(around_y, 0, size.y - 1) * size.x + clampi(around_x, 0, size.x - 1)]
				blurred.append(sum / 9.0)
		values = blurred
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF, values.to_byte_array())
	image.resize(grid.size.x * TILE, grid.size.y * TILE, Image.INTERPOLATE_BILINEAR)
	return image.get_data().to_float32_array()
