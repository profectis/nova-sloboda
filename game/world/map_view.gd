extends Node2D
## Draws the terrain with placeholder tiles, 16 world pixels each.

const Calendar := preload("res://core/calendar.gd")
const Palette := preload("res://game/world/palette.gd")
const TileGrid := preload("res://core/tile_grid.gd")

const TILE := 16

var grid: TileGrid:
	set(value):
		grid = value
		queue_redraw()

var season := Calendar.SPRING:
	set(value):
		if season != value:
			season = value
			queue_redraw()


static func ground_color(for_season: String) -> Color:
	match for_season:
		Calendar.SPRING: return Palette.mix(Palette.STEPPE_GRASS, Palette.DEEP_GREEN, 0.3)
		Calendar.AUTUMN: return Palette.mix(Palette.STEPPE_GRASS, Palette.STRAW, 0.45)
		Calendar.WINTER: return Palette.SNOW_BLUE
		_: return Palette.STEPPE_GRASS


func _draw() -> void:
	if grid == null:
		return
	for y in grid.size.y:
		for x in grid.size.x:
			_draw_ground(Vector2i(x, y))
	for y in grid.size.y: # Trees overlap the row above, so they come last.
		for x in grid.size.x:
			if grid.terrain_at(Vector2i(x, y)) == "forest":
				_draw_tree(Vector2i(x, y) * TILE)


func _draw_ground(tile: Vector2i) -> void:
	var winter := season == Calendar.WINTER
	var base := ground_color(season)
	var speck := Palette.mix(base, Palette.DEEP_GREEN, 0.25)
	match grid.terrain_at(tile):
		"water":
			base = Palette.mix(Palette.DNIPRO_BLUE, Palette.SNOW_BLUE, 0.45 if winter else 0.0)
			speck = Palette.mix(base, Palette.SNOW_BLUE, 0.3)
		"road":
			base = Palette.mix(base, Palette.BLACK_EARTH, 0.25 if winter else 0.45)
			speck = Palette.mix(base, Palette.BLACK_EARTH, 0.15)
		"forest":
			base = Palette.mix(base, Palette.DEEP_GREEN, 0.1 if winter else 0.35)
	var corner := tile * TILE
	draw_rect(Rect2(corner, Vector2(TILE, TILE)), base)
	var noise := hash(tile)
	for i in 3:
		var spot := Vector2i(noise >> (i * 8) & 15, noise >> (i * 8 + 4) & 15)
		draw_rect(Rect2(corner + spot, Vector2(mini(2, TILE - spot.x), 1)), speck)


func _draw_tree(corner: Vector2i) -> void:
	var shift := Vector2i(hash(corner) % 3, 0)
	var trunk := Palette.BLACK_EARTH
	draw_rect(Rect2(corner + shift + Vector2i(6, 8), Vector2(2, 7)), trunk)
	if season == Calendar.WINTER:
		for branch: Rect2 in [Rect2(4, 4, 1, 4), Rect2(9, 3, 1, 5), Rect2(5, 7, 4, 1), Rect2(6, 2, 1, 6)]:
			draw_rect(Rect2(branch.position + Vector2(corner + shift), branch.size), trunk)
		return
	var leaves := Palette.DEEP_GREEN
	if season == Calendar.AUTUMN:
		leaves = Palette.mix(leaves, Palette.STRAW, 0.2 + 0.5 * (hash(corner) % 2))
	for part: Rect2 in [Rect2(3, -2, 8, 11), Rect2(1, 0, 12, 7)]:
		draw_rect(Rect2(part.position + Vector2(corner + shift), part.size), leaves)
	draw_rect(Rect2(corner + shift + Vector2i(4, 0), Vector2(4, 3)), Palette.mix(leaves, Palette.STEPPE_GRASS, 0.4))
