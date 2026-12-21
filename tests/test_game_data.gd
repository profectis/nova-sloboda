extends "res://tests/support/test_case.gd"

const GameData := preload("res://game/game_data.gd")


func test_shipped_data_is_valid() -> void:
	var data := GameData.new()
	data.load_all()
	check_eq(data.errors, PackedStringArray(), "errors in data/")


func test_unknown_resources_are_reported() -> void:
	var data := GameData.new()
	data.load_all("res://tests/fixtures/unknown_resource")
	check_eq(data.errors, PackedStringArray([
		"res://tests/fixtures/unknown_resource/events/daily_life.json: visit.choices[0].cost.beer is not a resource from resources.json",
		"res://tests/fixtures/unknown_resource/events/daily_life.json: visit.choices[0].guest is not from guests.json",
		"res://tests/fixtures/unknown_resource/events: visit.next is not a card: nothing",
		"res://tests/fixtures/unknown_resource/buildings.json: hut.cost.wod is not a resource from resources.json",
		"res://tests/fixtures/unknown_resource/start_places.json: village.stock.gold is not a resource from resources.json",
	]), "errors")


func test_all_names_have_an_english_text() -> void:
	var texts := {}
	var file := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	var english := Array(file.get_csv_line()).find("en")
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() > 1 and not line[0].is_empty(): # Empty for further plural forms
			check(not texts.has(line[0]), "key %s exists only once" % line[0])
			texts[line[0]] = line[english]

	var data := GameData.new()
	data.load_all()
	for table: Dictionary in [data.resources, data.buildings, data.start_places, data.guests]:
		for id: String in table:
			_check_text(texts, table[id].name)
			if table[id].has("info"):
				_check_text(texts, table[id].info)
	for id: String in data.codex:
		_check_text(texts, data.codex[id].title)
		_check_text(texts, data.codex[id].text)
	for label: Dictionary in data.region.labels:
		_check_text(texts, label.text)
	for id: String in data.start_places:
		_check_text(texts, data.start_places[id].intro)
		_check_text(texts, "DIFFICULTY_" + data.start_places[id].difficulty.to_upper())
	for id: String in data.cards:
		var card: Dictionary = data.cards[id]
		_check_text(texts, card.title)
		_check_text(texts, card.text)
		for choice: Dictionary in card.choices:
			for field: String in ["text", "result", "defeat"]:
				if not choice[field].is_empty():
					_check_text(texts, choice[field])


func _check_text(texts: Dictionary, key: String) -> void:
	check(not texts.get(key, "").is_empty(), "%s has an English text in strings.csv" % key)
