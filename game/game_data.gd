extends RefCounted
## All Sloboda content from data/. Use it only if `errors` is empty after load_all().

const Calendar := preload("res://core/calendar.gd")
const DataReader := preload("res://core/data_reader.gd")
const TileGrid := preload("res://core/tile_grid.gd")

const TIME_FILE := "balance/time.json"
const ECONOMY_FILE := "balance/economy.json"
const CONTENTMENT_FILE := "balance/contentment.json"
const RESOURCES_FILE := "resources.json"
const BUILDINGS_FILE := "buildings.json"
const START_PLACES_FILE := "start_places.json"
const TERRAIN_FILE := "terrain.json"
const MAP_FILE := "maps/%s.json"
const TRADE_FILE := "balance/trade.json"
const STORY_FILE := "balance/story.json"
const GUESTS_FILE := "guests.json"
const CARDS_FOLDER := "events"
const CODEX_FILE := "codex.json"
const REGION_FILE := "region.json"
const MUSIC_FILE := "music.json"

const TIME_SCHEMA := {
	"days_per_season": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"seconds_per_day": { "type": DataReader.NUMBER, "above": 0 },
	"seconds_per_village_day": { "type": DataReader.NUMBER, "above": 0 }, ## Sunrise to sunrise, only for show
}
## Food, fuel and yields are amounts per season.
const ECONOMY_SCHEMA := {
	"food": { "type": DataReader.TEXT },
	"food_per_family": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"fuel": { "type": DataReader.TEXT },
	"fuel_per_home": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"base_storage": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"harvest_day": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"trouble_check_days": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"loyal_families": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"preservative": { "type": DataReader.TEXT }, ## Saves food in winter
	"preservative_per_family": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"food_saved_percent": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"families_per_defender": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"currency": { "type": DataReader.TEXT },
	"dues_per_family": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"newcomers_in_freedom": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"newcomers_bring": { "type": DataReader.AMOUNTS }, ## Per family
	"newcomers_with_dues": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"contentment_for_newcomers": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"contentment_for_all_newcomers": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
}
## All in points of contentment, except for the number of families in "expected above".
const CONTENTMENT_SCHEMA := {
	"start": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"base": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"home_met": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"home_missing": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"food_met": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"food_missing": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"warmth_met": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"warmth_missing": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"community_met": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"community_missing_per_family": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"community_missing_max": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"community_expected_above": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"freedom_met": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"freedom_missing": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
}
## Days, points of contentment and points of protection.
const STORY_SCHEMA := {
	"first_day": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"days_between": { "type": DataReader.WHOLE_NUMBER, "min": 0 }, ## At least, between a card and the next by chance
	"chance_percent": { "type": DataReader.WHOLE_NUMBER, "min": 1 }, ## Per day after that
	"certain_after_days": { "type": DataReader.WHOLE_NUMBER, "min": 1 }, ## Between a card and a historical event
	"defeat_contentment": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"defeat_days": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"guest_days": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"most_standing": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"help_standing": { "type": DataReader.WHOLE_NUMBER, "min": 0 }, ## From here on the Sich helps to defend
	"help_defence": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"stay_standing": { "type": DataReader.WHOLE_NUMBER, "min": 0 }, ## From here on guests settle down
}
const TRADE_SCHEMA := {
	"building": { "type": DataReader.TEXT },
	"cart_load": { "type": DataReader.AMOUNTS }, ## Per cart, like the next one
	"cart_brings": { "type": DataReader.AMOUNTS },
	"most_carts": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"days": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"seasons": { "type": DataReader.TEXTS },
	"risk_percent": { "type": DataReader.WHOLE_NUMBER, "min": 0 }, ## With one cart
	"risk_percent_per_cart": { "type": DataReader.WHOLE_NUMBER, "min": 0 }, ## More for each further cart
	"escort_cost": { "type": DataReader.AMOUNTS },
	"escort_risk_percent": { "type": DataReader.WHOLE_NUMBER, "min": -100 }, ## Change of the risk
	"loss_percent": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
}
const TUNE_SCHEMA := { ## See tune.gd
	"beats_per_minute": { "type": DataReader.NUMBER, "above": 0 },
	"melody": { "type": DataReader.TEXT },
	"bass": { "type": DataReader.TEXT },
}
const GUEST_SCHEMA := {
	"name": { "type": DataReader.TEXT },
	"info": { "type": DataReader.TEXT },
	"bonus_percent": { "type": DataReader.CHANGES, "default": {} },
	"permit": { "type": DataReader.TEXT, "default": "" }, ## Buildings that this guest makes possible for good
}
const CHOICE_SCHEMA := {
	"text": { "type": DataReader.TEXT },
	"result": { "type": DataReader.TEXT, "default": "" },
	"cost": { "type": DataReader.AMOUNTS, "default": {} },
	"gain": { "type": DataReader.AMOUNTS, "default": {} },
	"contentment": { "type": DataReader.WHOLE_NUMBER, "default": 0 },
	"days": { "type": DataReader.WHOLE_NUMBER, "min": 1, "default": 30 }, ## How long the contentment lasts
	"standing": { "type": DataReader.WHOLE_NUMBER, "default": 0 },
	"families": { "type": DataReader.WHOLE_NUMBER, "default": 0 },
	"guest": { "type": DataReader.TEXT, "default": "" },
	"threat": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 }, ## In the first year; beaten with as much protection
	"defeat": { "type": DataReader.TEXT, "default": "" }, ## Instead of "result" if the threat is not beaten
	"loses_percent": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 }, ## Of all goods; with a threat only in defeat
	"burns": { "type": DataReader.TEXT, "default": "" }, ## Building type; with a threat only in defeat
	"next": { "type": DataReader.TEXT, "default": "" }, ## Card that follows
	"next_days": { "type": DataReader.WHOLE_NUMBER, "min": 1, "default": 30 },
}
const CARD_SCHEMA := {
	"title": { "type": DataReader.TEXT },
	"text": { "type": DataReader.TEXT },
	"places": { "type": DataReader.TEXTS, "default": [] }, ## Empty for all
	"seasons": { "type": DataReader.TEXTS, "default": [] }, ## Empty for all
	"from_year": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"to_year": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 }, ## 0 for no end
	"game_year": { "type": DataReader.WHOLE_NUMBER, "min": 1, "default": 1 }, ## Not before this year of the chapter
	"min_families": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"min_standing": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"building": { "type": DataReader.TEXT, "default": "" }, ## Only if there is one
	"brings_guest": { "type": DataReader.FLAG, "default": false }, ## Only while no other guest is here
	"certain": { "type": DataReader.FLAG, "default": false }, ## Comes as soon as it can, not by chance
	"is_sequel": { "type": DataReader.FLAG, "default": false }, ## Only follows from a choice
	"pause_years": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 }, ## 0 if it comes only once
	"weight": { "type": DataReader.NUMBER, "above": 0, "default": 1.0 },
	"choices": { "type": DataReader.RECORDS, "schema": CHOICE_SCHEMA },
}
## The picture of the lands around the start places, in the format of a map with labels.
const REGION_SCHEMA := {
	"legend": { "type": DataReader.TEXT_BY_ID },
	"rows": { "type": DataReader.TEXTS },
	"labels": { "type": DataReader.RECORDS, "schema": {
		"text": { "type": DataReader.TEXT },
		"kind": { "type": DataReader.TEXT },
		"x": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
		"y": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	} },
	"start_places": { "type": DataReader.RECORDS, "schema": {
		"id": { "type": DataReader.TEXT },
		"x": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
		"y": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	} },
}
const CODEX_SCHEMA := {
	"title": { "type": DataReader.TEXT },
	"text": { "type": DataReader.TEXT },
}
const RESOURCE_SCHEMA := {
	"name": { "type": DataReader.TEXT },
	"needs_storage": { "type": DataReader.FLAG, "default": true },
}
const BUILDING_SCHEMA := {
	"name": { "type": DataReader.TEXT },
	"info": { "type": DataReader.TEXT },
	"width": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"height": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"cost": { "type": DataReader.AMOUNTS },
	"housing": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"workers": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"limit": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 }, ## 0 for any number
	"community": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"defence": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"permit": { "type": DataReader.TEXT, "default": "" }, ## Hidden until this is permitted
	"storage": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 },
	"produces": { "type": DataReader.AMOUNTS, "default": {} },
	"harvest": { "type": DataReader.AMOUNTS, "default": {} },
	"near_terrain": { "type": DataReader.TEXT, "default": "" },
	"near_radius": { "type": DataReader.WHOLE_NUMBER, "min": 1, "default": 1 },
	"near_tiles_needed": { "type": DataReader.WHOLE_NUMBER, "min": 1, "default": 1 },
}
const TERRAIN_SCHEMA := {
	"buildable": { "type": DataReader.FLAG },
}
const START_PLACE_SCHEMA := {
	"name": { "type": DataReader.TEXT },
	"intro": { "type": DataReader.TEXT },
	"ending": { "type": DataReader.TEXT, "default": "" }, ## The chapter really ends with this text, without playing on
	"difficulty": { "type": DataReader.TEXT },
	"danger_percent_per_year": { "type": DataReader.WHOLE_NUMBER, "min": 0, "default": 0 }, ## How much bolder threats become each year
	"permits": { "type": DataReader.TEXTS, "default": [] }, ## Buildings that only exist here
	"start_year": { "type": DataReader.WHOLE_NUMBER, "min": 1648 },
	"years": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"free_years": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"camp_x": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"camp_y": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"families": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"stock": { "type": DataReader.AMOUNTS },
	"buildings": { "type": DataReader.RECORDS, "schema": {
		"type": { "type": DataReader.TEXT },
		"x": { "type": DataReader.WHOLE_NUMBER },
		"y": { "type": DataReader.WHOLE_NUMBER },
	} },
}

var time := {}
var economy := {} ## With "contentment" and "unlimited" (resources without storage), as Settlement needs it
var resources := {}
var buildings := {}
var start_places := {}
var terrain := {}
var maps := {} ## TileGrid by start place
var region := {}
var codex := {}
var trade := {}
var story := {} ## Rules for cards and guests
var guests := {}
var music := {} ## One tune for each season
var cards := {} ## From all files in events/
var errors: PackedStringArray = []


func load_all(folder := "res://data") -> void:
	var reader := DataReader.new()
	time = reader.read_record(folder.path_join(TIME_FILE), TIME_SCHEMA)
	economy = reader.read_record(folder.path_join(ECONOMY_FILE), ECONOMY_SCHEMA)
	economy.contentment = reader.read_record(folder.path_join(CONTENTMENT_FILE), CONTENTMENT_SCHEMA)
	resources = reader.read_table(folder.path_join(RESOURCES_FILE), RESOURCE_SCHEMA)
	economy.unlimited = resources.keys().filter(func(id: String) -> bool: return not resources[id].get("needs_storage", true))
	buildings = reader.read_table(folder.path_join(BUILDINGS_FILE), BUILDING_SCHEMA)
	start_places = reader.read_table(folder.path_join(START_PLACES_FILE), START_PLACE_SCHEMA)
	terrain = reader.read_table(folder.path_join(TERRAIN_FILE), TERRAIN_SCHEMA)
	codex = reader.read_table(folder.path_join(CODEX_FILE), CODEX_SCHEMA)
	region = reader.read_record(folder.path_join(REGION_FILE), REGION_SCHEMA)
	for place: Dictionary in region.get("start_places", []):
		if not start_places.has(place.get("id", "")):
			reader.add_error(folder.path_join(REGION_FILE), "start_places", "has an unknown place: %s" % place.get("id", ""))
	trade = reader.read_record(folder.path_join(TRADE_FILE), TRADE_SCHEMA)
	for field: String in ["cart_load", "cart_brings", "escort_cost"]:
		_check_resource_ids(reader, { "trade": trade }, field, folder.path_join(TRADE_FILE))
	if not buildings.has(trade.get("building", "")):
		reader.add_error(folder.path_join(TRADE_FILE), "building", "is not from " + BUILDINGS_FILE)
	story = reader.read_record(folder.path_join(STORY_FILE), STORY_SCHEMA)
	guests = reader.read_table(folder.path_join(GUESTS_FILE), GUEST_SCHEMA)
	music = reader.read_table(folder.path_join(MUSIC_FILE), TUNE_SCHEMA)
	for season: String in Calendar.SEASONS:
		if not music.has(season):
			reader.add_error(folder.path_join(MUSIC_FILE), season, "is missing")
	_load_cards(reader, folder.path_join(CARDS_FOLDER))
	for place: String in start_places:
		var path := folder.path_join(MAP_FILE % place)
		maps[place] = TileGrid.from_record(reader.read_record(path, TileGrid.SCHEMA), terrain, reader, path)
	if not resources.is_empty(): # Otherwise its own error is enough.
		for field: String in ["cost", "produces", "harvest"]:
			_check_resource_ids(reader, buildings, field, folder.path_join(BUILDINGS_FILE))
		for field: String in ["food", "fuel", "currency", "preservative"]:
			if economy.has(field) and not resources.has(economy[field]):
				reader.add_error(folder.path_join(ECONOMY_FILE), field, "is not a resource from " + RESOURCES_FILE)
		_check_resource_ids(reader, start_places, "stock", folder.path_join(START_PLACES_FILE))
		_check_resource_ids(reader, { "economy": economy }, "newcomers_bring", folder.path_join(ECONOMY_FILE))
	for id: String in buildings:
		var near: String = buildings[id].get("near_terrain", "")
		if not near.is_empty() and not terrain.has(near):
			reader.add_error(folder.path_join(BUILDINGS_FILE), id + ".near_terrain", "is not a terrain from " + TERRAIN_FILE)
	for id: String in start_places:
		for building: Dictionary in start_places[id].get("buildings", []):
			if not buildings.has(building.get("type", "")):
				reader.add_error(folder.path_join(START_PLACES_FILE), id + ".buildings", "has an unknown type: %s" % building.get("type", ""))
	errors = reader.errors


func _load_cards(reader: DataReader, folder: String) -> void:
	for file in ResourceLoader.list_directory(folder):
		if file.get_extension() != "json":
			continue
		var path := folder.path_join(file)
		var table := reader.read_table(path, CARD_SCHEMA)
		for field: String in ["cost", "gain"]:
			for id: String in table:
				for i: int in table[id].get("choices", []).size():
					_check_resource_ids(reader, { "%s.choices[%d]" % [id, i]: table[id].choices[i] }, field, path)
		for id: String in table:
			if cards.has(id):
				reader.add_error(path, id, "exists in another file")
			for i: int in table[id].get("choices", []).size():
				var choice: Dictionary = table[id].choices[i]
				for reference: Array in [["guest", guests, GUESTS_FILE], ["burns", buildings, BUILDINGS_FILE]]:
					var value: String = choice.get(reference[0], "")
					if not value.is_empty() and not reference[1].has(value):
						reader.add_error(path, "%s.choices[%d].%s" % [id, i, reference[0]], "is not from " + reference[2])
		cards.merge(table)
	for id: String in cards:
		for choice: Dictionary in cards[id].get("choices", []):
			if not choice.get("next", "").is_empty() and not cards.has(choice.next):
				reader.add_error(folder, id + ".next", "is not a card: " + choice.next)


func _check_resource_ids(reader: DataReader, table: Dictionary, field: String, source: String) -> void:
	for id: String in table:
		for resource: String in table[id].get(field, {}):
			if not resources.has(resource):
				reader.add_error(source, "%s.%s.%s" % [id, field, resource],
						"is not a resource from " + RESOURCES_FILE)
