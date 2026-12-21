extends Node2D
## Draws the ground, the bridges and the trees.

const Calendar := preload("res://core/calendar.gd")
const Ground := preload("res://game/world/ground.gd")
const Palette := preload("res://game/world/palette.gd")
const TileGrid := preload("res://core/tile_grid.gd")

const TILE := 16
## Left edge and width of each pixel row of a round tree crown.
const CROWN: Array[Vector2i] = [Vector2i(4, 6), Vector2i(2, 10), Vector2i(1, 12), Vector2i(1, 13), Vector2i(0, 14), Vector2i(0, 14),
		Vector2i(0, 14), Vector2i(0, 14), Vector2i(1, 13), Vector2i(1, 12), Vector2i(2, 10), Vector2i(4, 7)]

var grid: TileGrid:
	set(value):
		grid = value
		queue_redraw()

var season := Calendar.SPRING:
	set(value):
		if season != value:
			season = value
			queue_redraw()

var _ground := Sprite2D.new()


func _init() -> void:
	var material_with_colors := ShaderMaterial.new()
	material_with_colors.shader = Shader.new()
	material_with_colors.shader.code = Ground.SHADER
	_ground.material = material_with_colors
	_ground.centered = false
	_ground.show_behind_parent = true
	add_child(_ground)


func _draw() -> void:
	if grid == null:
		return
	_ground.texture = Ground.picture(grid)
	_ground.material.set_shader_parameter("colors", Ground.colors(season))
	for tile in Ground.bridges(grid):
		_draw_bridge(tile * TILE)
	for y in grid.size.y:
		for x in grid.size.x:
			if grid.terrain_at(Vector2i(x, y)) == "forest":
				_draw_tree(Vector2i(x, y) * TILE)


func _box(corner: Vector2i, x: int, y: int, width: int, height: int, color: Color) -> void:
	draw_rect(Rect2(corner + Vector2i(x, y), Vector2(width, height)), color)


func _draw_bridge(corner: Vector2i) -> void:
	var wood := Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.45)
	if season == Calendar.WINTER:
		wood = Palette.mix(wood, Palette.SNOW_BLUE, 0.6)
	_box(corner, 0, 14, 16, 3, Color(Palette.BLACK_EARTH, 0.3))
	_box(corner, 0, 2, 16, 12, wood)
	for x in range(3, 16, 4):
		_box(corner, x, 2, 1, 12, Palette.mix(wood, Palette.BLACK_EARTH, 0.35))
	for y: int in [1, 13]:
		_box(corner, 0, y, 16, 1, Palette.BLACK_EARTH)
		_box(corner, 1, y - 2, 1, 3, Palette.BLACK_EARTH)
		_box(corner, 9, y - 2, 1, 3, Palette.BLACK_EARTH)


func _draw_tree(tile_corner: Vector2i) -> void:
	var noise := hash(tile_corner)
	var corner := tile_corner + Vector2i(noise % 5 - 2, (noise >> 4) % 5 - 6)
	_box(corner, 3, 18, 11, 2, Color(Palette.BLACK_EARTH, 0.22))
	_box(corner, 6, 11, 2, 8, Palette.mix(Palette.BLACK_EARTH, Palette.STRAW, 0.12))
	_box(corner, 7, 11, 1, 8, Palette.BLACK_EARTH)
	if season == Calendar.WINTER:
		for branch: Rect2i in [Rect2i(6, 3, 2, 8), Rect2i(3, 9, 3, 1), Rect2i(2, 5, 1, 4), Rect2i(8, 8, 3, 1),
				Rect2i(11, 4, 1, 4), Rect2i(4, 4, 1, 3), Rect2i(9, 3, 1, 3), Rect2i(5, 6, 1, 1), Rect2i(8, 5, 1, 1)]:
			_box(corner, branch.position.x, branch.position.y, branch.size.x, branch.size.y, Palette.BLACK_EARTH)
		for snow: Vector2i in [Vector2i(6, 2), Vector2i(3, 8), Vector2i(9, 7), Vector2i(2, 4), Vector2i(11, 3)]:
			_box(corner, snow.x, snow.y, 2, 1, Palette.LIME_WHITE)
		return
	var leaves := Palette.DEEP_GREEN
	if season == Calendar.AUTUMN:
		leaves = Palette.mix(leaves, [Palette.STRAW, Palette.STRAW, Palette.KALYNA_RED][noise % 3], [0.25, 0.75, 0.5][noise % 3])
	elif season == Calendar.SPRING:
		leaves = Palette.mix(leaves, Palette.STEPPE_GRASS, 0.25)
	var light := Palette.mix(leaves, Palette.STEPPE_GRASS if season != Calendar.AUTUMN else Palette.STRAW, 0.4)
	var dark := Palette.mix(leaves, Palette.BLACK_EARTH, 0.35)
	for row in CROWN.size():
		var line := CROWN[row]
		_box(corner, line.x, row, line.y, 1, leaves)
		var shade := 2 + row / 3 # The light comes from the upper left.
		_box(corner, line.x + line.y - shade, row, shade, 1, dark)
	for spot: Vector3i in [Vector3i(4, 1, 4), Vector3i(2, 3, 5), Vector3i(2, 4, 3), Vector3i(6, 5, 2), Vector3i(3, 7, 3)]:
		_box(corner, spot.x, spot.y, spot.z, 1, light)
	if season == Calendar.SPRING and noise % 4 == 0: # Blossoms
		for i in 7:
			_box(corner, 2 + (noise >> i) % 10, 1 + (noise >> (i + 5)) % 9, 1, 1, Palette.LIME_WHITE)
