extends "res://tests/support/test_case.gd"
## Pictures that are made in code: they have to be complete and well-formed.

const Calendar := preload("res://core/calendar.gd")
const Chapter := preload("res://game/chapter.gd")
const GameData := preload("res://game/game_data.gd")
const Ground := preload("res://game/world/ground.gd")
const Icons := preload("res://game/ui/icons.gd")
const UiTheme := preload("res://game/ui/ui_theme.gd")

var _data := GameData.new()


func _init() -> void:
	_data.load_all()


func test_icons_are_rectangles_of_known_colors() -> void:
	for id: String in Icons.PICTURES:
		var rows: Array = Icons.PICTURES[id]
		for row: String in rows:
			check_eq(row.length(), rows[0].length(), "row length in " + id)
			for mark in row:
				check(mark == "." or Icons._color(mark) != Color.TRANSPARENT, "color '%s' in %s" % [mark, id])
		check_eq(Icons.texture(id).get_size(), Vector2(rows[0].length(), rows.size()) * Icons.SCALE, "size of " + id)


func test_every_resource_has_an_icon() -> void:
	for id: String in _data.resources:
		check(Icons.has(id), "icon for " + id)


func test_fonts_have_every_character() -> void:
	UiTheme.create()
	var needed := "АБВГҐДЕЄЖЗИІЇЙКЛМНОПРСТУФХЦЧШЩЬЮЯабвгґдеєжзиіїйклмнопрстуфхцчшщьюяʼ«»—"
	needed += FileAccess.get_file_as_string("res://locale/strings.csv").replace("\n", "").replace("\r", "")
	for font: FontFile in [UiTheme.BOLD, UiTheme.REGULAR]:
		var extra: FontFile = font.fallbacks[0]
		var missing := ""
		for character in needed:
			if not font.has_char(character.unicode_at(0)) and not extra.has_char(character.unicode_at(0)) and not character in missing:
				missing += character
		check_eq(missing, "", "characters missing in " + font.resource_path.get_file())
	for size: int in [UiTheme.TEXT_SIZE, UiTheme.HEADING_SIZE, UiTheme.TITLE_SIZE]:
		check_eq(size % 16, 0, "font size %d is sharp" % size)


func test_ground_picture_covers_the_map() -> void:
	var grid := Chapter.new(_data, "dykanka").settlement.grid
	var image := Ground.picture(grid).get_image()
	check_eq(image.get_size(), grid.size * 16, "size")
	var highest := 0
	for color in image.get_data():
		highest = maxi(highest, color)
	for season: String in Calendar.SEASONS:
		check(highest < Ground.colors(season).size(), "every pixel has a color in " + season)


func test_bridge_leads_across_the_river() -> void:
	var bridges := Ground.bridges(Chapter.new(_data, "dykanka").settlement.grid)
	check(bridges.size() >= 2, "bridge is as wide as the river")
	for tile in bridges:
		check_eq(tile.y, bridges[0].y, "bridge is straight")
